using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using Microsoft.IdentityModel.Tokens;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class GoogleCloudAuthHelper(
    HttpClient httpClient,
    IConfiguration configuration,
    ILogger<GoogleCloudAuthHelper> logger)
{
    private static string? _cachedAccessToken;
    private static DateTimeOffset _tokenExpiresAt = DateTimeOffset.MinValue;
    private static readonly SemaphoreSlim TokenLock = new(1, 1);

    public string? GetApiKey()
    {
        var apiKey = configuration["GoogleCloud:ApiKey"]
            ?? configuration["GOOGLE_API_KEY"]
            ?? Environment.GetEnvironmentVariable("GOOGLE_API_KEY");

        return string.IsNullOrWhiteSpace(apiKey) ? null : apiKey.Trim();
    }

    public bool HasLiveAiConfiguration()
    {
        var geminiKey = configuration["Gemini:ApiKey"]
            ?? configuration["AiServices:GeminiApiKey"]
            ?? configuration["GEMINI_API_KEY"]
            ?? Environment.GetEnvironmentVariable("GEMINI_API_KEY");

        if (!string.IsNullOrWhiteSpace(geminiKey)) return true;

        var googleKey = GetApiKey();
        if (!string.IsNullOrWhiteSpace(googleKey)) return true;

        var sa = ResolveServiceAccountJson();
        return !string.IsNullOrWhiteSpace(sa);
    }

    public async Task<string?> GetAccessTokenAsync(CancellationToken cancellationToken = default)
    {
        if (!string.IsNullOrEmpty(_cachedAccessToken) && DateTimeOffset.UtcNow < _tokenExpiresAt.AddMinutes(-5))
        {
            return _cachedAccessToken;
        }

        await TokenLock.WaitAsync(cancellationToken);
        try
        {
            if (!string.IsNullOrEmpty(_cachedAccessToken) && DateTimeOffset.UtcNow < _tokenExpiresAt.AddMinutes(-5))
            {
                return _cachedAccessToken;
            }

            var serviceAccountJson = ResolveServiceAccountJson();
            if (string.IsNullOrWhiteSpace(serviceAccountJson))
            {
                return null;
            }

            using var doc = JsonDocument.Parse(serviceAccountJson);
            var root = doc.RootElement;

            if (!root.TryGetProperty("client_email", out var clientEmailProp) ||
                !root.TryGetProperty("private_key", out var privateKeyProp) ||
                !root.TryGetProperty("token_uri", out var tokenUriProp))
            {
                logger.LogWarning("Service account JSON is missing required client_email, private_key, or token_uri properties.");
                return null;
            }

            var clientEmail = clientEmailProp.GetString();
            var privateKeyPem = privateKeyProp.GetString();
            var tokenUri = tokenUriProp.GetString() ?? "https://oauth2.googleapis.com/token";

            if (string.IsNullOrEmpty(clientEmail) || string.IsNullOrEmpty(privateKeyPem))
            {
                return null;
            }

            var assertion = CreateSignedJwtAssertion(clientEmail, tokenUri, privateKeyPem);
            if (string.IsNullOrEmpty(assertion))
            {
                return null;
            }

            var postData = new Dictionary<string, string>
            {
                ["grant_type"] = "urn:ietf:params:oauth:grant-type:jwt-bearer",
                ["assertion"] = assertion
            };

            using var request = new HttpRequestMessage(HttpMethod.Post, tokenUri)
            {
                Content = new FormUrlEncodedContent(postData)
            };

            var response = await httpClient.SendAsync(request, cancellationToken);
            if (!response.IsSuccessStatusCode)
            {
                var errorBody = await response.Content.ReadAsStringAsync(cancellationToken);
                logger.LogError("Google Cloud OAuth2 token exchange failed with status {StatusCode}: {Error}", response.StatusCode, errorBody);
                return null;
            }

            var json = await response.Content.ReadAsStringAsync(cancellationToken);
            using var respDoc = JsonDocument.Parse(json);
            if (respDoc.RootElement.TryGetProperty("access_token", out var tokenProp))
            {
                _cachedAccessToken = tokenProp.GetString();
                var expiresIn = respDoc.RootElement.TryGetProperty("expires_in", out var expProp) ? expProp.GetInt32() : 3600;
                _tokenExpiresAt = DateTimeOffset.UtcNow.AddSeconds(expiresIn);
                logger.LogInformation("Successfully acquired and cached Google Cloud OAuth2 access token.");
                return _cachedAccessToken;
            }

            return null;
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Failed to authenticate with Google Cloud using Service Account credentials.");
            return null;
        }
        finally
        {
            TokenLock.Release();
        }
    }

    private string? ResolveServiceAccountJson()
    {
        // 1. Direct configuration in appsettings
        var directJson = configuration["GoogleCloud:CredentialsJson"];
        if (!string.IsNullOrWhiteSpace(directJson)) return directJson.Trim();

        // 2. Direct environment variable
        var envJson = Environment.GetEnvironmentVariable("GOOGLE_APPLICATION_CREDENTIALS_JSON");
        if (!string.IsNullOrWhiteSpace(envJson)) return envJson.Trim();

        // 3. File path from config or GOOGLE_APPLICATION_CREDENTIALS env var
        var filePath = configuration["GoogleCloud:CredentialsFilePath"]
            ?? configuration["GOOGLE_APPLICATION_CREDENTIALS"]
            ?? Environment.GetEnvironmentVariable("GOOGLE_APPLICATION_CREDENTIALS");

        if (!string.IsNullOrWhiteSpace(filePath) && File.Exists(filePath))
        {
            try
            {
                return File.ReadAllText(filePath);
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "Could not read Google Cloud credentials file from {Path}", filePath);
            }
        }

        return null;
    }

    private string? CreateSignedJwtAssertion(string clientEmail, string audience, string privateKeyPem)
    {
        try
        {
            var cleanKey = privateKeyPem
                .Replace("-----BEGIN PRIVATE KEY-----", "")
                .Replace("-----END PRIVATE KEY-----", "")
                .Replace("-----BEGIN RSA PRIVATE KEY-----", "")
                .Replace("-----END RSA PRIVATE KEY-----", "")
                .Replace("\r", "")
                .Replace("\n", "")
                .Trim();

            var keyBytes = Convert.FromBase64String(cleanKey);
            using var rsa = RSA.Create();
            rsa.ImportPkcs8PrivateKey(keyBytes, out _);

            var signingKey = new RsaSecurityKey(rsa);
            var now = DateTime.UtcNow;

            var header = new JwtHeader(new SigningCredentials(signingKey, SecurityAlgorithms.RsaSha256));
            var payload = new JwtPayload
            {
                { "iss", clientEmail },
                { "sub", clientEmail },
                { "aud", audience },
                { "scope", "https://www.googleapis.com/auth/cloud-platform" },
                { "iat", EpochTime.GetIntDate(now) },
                { "exp", EpochTime.GetIntDate(now.AddHours(1)) }
            };

            var secToken = new JwtSecurityToken(header, payload);
            var handler = new JwtSecurityTokenHandler();
            return handler.WriteToken(secToken);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Failed to create signed JWT assertion for Google Cloud Service Account.");
            return null;
        }
    }
}
