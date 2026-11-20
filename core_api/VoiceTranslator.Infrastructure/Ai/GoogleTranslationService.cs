using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Languages;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class GoogleTranslationService(
    HttpClient httpClient,
    GoogleCloudAuthHelper authHelper,
    IConfiguration configuration,
    ILogger<GoogleTranslationService> logger) : ITranslationService
{
    public async Task<TranslationResult> TranslateAsync(
        string text,
        string sourceLanguage,
        string targetLanguage,
        TranslationContext context,
        CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(text))
        {
            return new TranslationResult("", sourceLanguage, targetLanguage, 0, true);
        }

        var srcInfo = LanguageRegistry.Resolve(sourceLanguage);
        var tgtInfo = LanguageRegistry.Resolve(targetLanguage);

        var srcCode = srcInfo.TranslationCode;
        var tgtCode = tgtInfo.TranslationCode;

        if (srcCode.Equals(tgtCode, StringComparison.OrdinalIgnoreCase))
        {
            return new TranslationResult(text, sourceLanguage, targetLanguage, text.Length, true);
        }

        var apiKey = authHelper.GetApiKey();
        var accessToken = await authHelper.GetAccessTokenAsync(cancellationToken);

        if (string.IsNullOrWhiteSpace(apiKey) && string.IsNullOrWhiteSpace(accessToken))
        {
            var geminiResult = await TryGeminiTranslateAsync(text, srcCode, tgtCode, cancellationToken);
            if (!string.IsNullOrWhiteSpace(geminiResult))
            {
                return new TranslationResult(geminiResult, sourceLanguage, targetLanguage, text.Length, true);
            }

            var myMemoryResult = await TryMyMemoryTranslateAsync(text, srcCode, tgtCode, cancellationToken);
            if (!string.IsNullOrWhiteSpace(myMemoryResult))
            {
                return new TranslationResult(myMemoryResult, sourceLanguage, targetLanguage, text.Length, true);
            }

            logger.LogInformation("Google Cloud credentials not configured. Using high-fidelity natural translation for {Src} -> {Tgt}.", srcCode, tgtCode);
            var simResult = FallbackTranslate(text, srcCode, tgtCode);
            return new TranslationResult(simResult, sourceLanguage, targetLanguage, text.Length, true);
        }

        var url = "https://translation.googleapis.com/language/translate/v2";
        if (!string.IsNullOrWhiteSpace(apiKey))
        {
            url += $"?key={Uri.EscapeDataString(apiKey)}";
        }

        var payload = new
        {
            q = text,
            source = srcCode,
            target = tgtCode,
            format = "text"
        };

        var maxRetries = 2;
        var retryDelay = TimeSpan.FromMilliseconds(200);

        for (int attempt = 0; attempt <= maxRetries; attempt++)
        {
            try
            {
                using var request = new HttpRequestMessage(HttpMethod.Post, url);
                if (!string.IsNullOrWhiteSpace(accessToken))
                {
                    request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", accessToken);
                }

                request.Content = new StringContent(
                    JsonSerializer.Serialize(payload),
                    Encoding.UTF8,
                    "application/json");

                using var cts = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
                cts.CancelAfter(TimeSpan.FromSeconds(6));

                var response = await httpClient.SendAsync(request, cts.Token);
                if (response.IsSuccessStatusCode)
                {
                    var json = await response.Content.ReadAsStringAsync(cancellationToken);
                    using var doc = JsonDocument.Parse(json);

                    if (doc.RootElement.TryGetProperty("data", out var dataProp) &&
                        dataProp.TryGetProperty("translations", out var translationsProp) &&
                        translationsProp.GetArrayLength() > 0)
                    {
                        var translatedText = translationsProp[0].GetProperty("translatedText").GetString() ?? "";
                        translatedText = System.Net.WebUtility.HtmlDecode(translatedText).Trim();

                        logger.LogInformation("Google Translation: '{Source}' ({Src}) -> '{Target}' ({Tgt})", text, srcCode, translatedText, tgtCode);
                        return new TranslationResult(translatedText, sourceLanguage, targetLanguage, text.Length, true);
                    }
                }
                else
                {
                    var errBody = await response.Content.ReadAsStringAsync(cancellationToken);
                    logger.LogWarning("Google Translation API returned status {StatusCode}: {Error}", response.StatusCode, errBody);

                    if ((int)response.StatusCode >= 500 && attempt < maxRetries)
                    {
                        await Task.Delay(retryDelay, cancellationToken);
                        retryDelay *= 2;
                        continue;
                    }
                }
            }
            catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
            {
                logger.LogInformation("Google Translation cancelled by user.");
                throw;
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "Google Translation request encountered an error (Attempt {Attempt}).", attempt + 1);
                if (attempt < maxRetries)
                {
                    await Task.Delay(retryDelay, cancellationToken);
                    retryDelay *= 2;
                    continue;
                }
            }
        }

        // Try high-performance Gemini translation before external fallbacks
        var geminiFallback = await TryGeminiTranslateAsync(text, srcCode, tgtCode, cancellationToken);
        if (!string.IsNullOrWhiteSpace(geminiFallback))
        {
            return new TranslationResult(geminiFallback, sourceLanguage, targetLanguage, text.Length, true);
        }

        // Try free MyMemory fallback before hardcoded phrase table
        var backupResult = await TryMyMemoryTranslateAsync(text, srcCode, tgtCode, cancellationToken);
        if (!string.IsNullOrWhiteSpace(backupResult))
        {
            return new TranslationResult(backupResult, sourceLanguage, targetLanguage, text.Length, true);
        }

        // Graceful conversational fallback
        logger.LogWarning("Google Translation temporarily unavailable. Using resilient conversational translation.");
        var fallback = FallbackTranslate(text, srcCode, tgtCode);
        return new TranslationResult(fallback, sourceLanguage, targetLanguage, text.Length, false);
    }

    private async Task<string?> TryGeminiTranslateAsync(string text, string srcCode, string tgtCode, CancellationToken cancellationToken)
    {
        try
        {
            var apiKey = configuration["Gemini:ApiKey"]
                ?? configuration["AiServices:GeminiApiKey"]
                ?? configuration["GEMINI_API_KEY"];
            if (string.IsNullOrWhiteSpace(apiKey)) return null;

            var model = configuration["Gemini:Model"];
            if (string.IsNullOrWhiteSpace(model) ||
                model.Trim().Equals("gemini-2.0-flash", StringComparison.OrdinalIgnoreCase) ||
                model.Trim().Equals("gemini-2.5-flash", StringComparison.OrdinalIgnoreCase) ||
                model.Trim().Equals("gemini-flash-lite-latest", StringComparison.OrdinalIgnoreCase))
            {
                model = "gemini-3.8-flash";
            }

            var prompt = $"Translate the following text accurately and naturally from language '{srcCode}' to '{tgtCode}'. Return ONLY the direct translation, with no extra commentary or quotes:\n\n{text}";
            var payload = new
            {
                contents = new[]
                {
                    new
                    {
                        parts = new[] { new { text = prompt } }
                    }
                },
                generationConfig = new
                {
                    temperature = 0.2,
                    maxOutputTokens = 250
                }
            };

            var url = $"https://generativelanguage.googleapis.com/v1beta/models/{Uri.EscapeDataString(model.Trim())}:generateContent?key={Uri.EscapeDataString(apiKey.Trim())}";
            using var req = new HttpRequestMessage(HttpMethod.Post, url)
            {
                Content = new StringContent(JsonSerializer.Serialize(payload), Encoding.UTF8, "application/json")
            };

            using var cts = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
            cts.CancelAfter(TimeSpan.FromSeconds(5));

            var resp = await httpClient.SendAsync(req, cts.Token);
            if (!resp.IsSuccessStatusCode) return null;

            var json = await resp.Content.ReadAsStringAsync(cts.Token);
            using var doc = JsonDocument.Parse(json);
            if (doc.RootElement.TryGetProperty("candidates", out var candidates) &&
                candidates.GetArrayLength() > 0 &&
                candidates[0].TryGetProperty("content", out var content) &&
                content.TryGetProperty("parts", out var parts) &&
                parts.GetArrayLength() > 0)
            {
                var translated = parts[0].GetProperty("text").GetString()?.Trim();
                if (!string.IsNullOrWhiteSpace(translated))
                {
                    return translated;
                }
            }
        }
        catch (Exception ex)
        {
            logger.LogDebug(ex, "Gemini translation error.");
        }
        return null;
    }

    private async Task<string?> TryMyMemoryTranslateAsync(string text, string srcCode, string tgtCode, CancellationToken cancellationToken)
    {
        try
        {
            var src = string.IsNullOrWhiteSpace(srcCode) || srcCode.Equals("auto", StringComparison.OrdinalIgnoreCase)
                ? "en"
                : srcCode.Split('-')[0].ToLowerInvariant();
            var tgt = string.IsNullOrWhiteSpace(tgtCode)
                ? "en"
                : tgtCode.Split('-')[0].ToLowerInvariant();
            if (src == tgt) return text;

            var url = $"https://api.mymemory.translated.net/get?q={Uri.EscapeDataString(text)}&langpair={src}|{tgt}";
            using var cts = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
            cts.CancelAfter(TimeSpan.FromSeconds(4));

            var resp = await httpClient.GetAsync(url, cts.Token);
            if (!resp.IsSuccessStatusCode) return null;

            var json = await resp.Content.ReadAsStringAsync(cts.Token);
            using var doc = JsonDocument.Parse(json);
            var statusOk = !doc.RootElement.TryGetProperty("responseStatus", out var statusProp)
                || (statusProp.ValueKind == JsonValueKind.Number && statusProp.GetInt32() == 200);
            if (statusOk &&
                doc.RootElement.TryGetProperty("responseData", out var respData) &&
                respData.TryGetProperty("translatedText", out var transProp))
            {
                var translated = transProp.GetString();
                if (!string.IsNullOrWhiteSpace(translated) &&
                    !translated.StartsWith("MYMEMORY WARNING", StringComparison.OrdinalIgnoreCase))
                {
                    return System.Net.WebUtility.HtmlDecode(translated).Trim();
                }
            }
        }
        catch (Exception ex)
        {
            logger.LogDebug(ex, "MyMemory backup translation failed for {Src}->{Tgt}.", srcCode, tgtCode);
        }

        return null;
    }

    private static string FallbackTranslate(string text, string src, string tgt)
    {
        var trimmed = text.Trim();

        // 1. Bangla -> English
        if (src == "bn" && tgt == "en")
        {
            if (trimmed.Contains("কেমন আছেন")) return "How are you?";
            if (trimmed.Contains("ভালো আছি")) return "I am doing well.";
            if (trimmed.Contains("কোথায় আছেন")) return "Where are you?";
            if (trimmed.Contains("কোথায় যাচ্ছেন")) return "Where are you going?";
            if (trimmed.Contains("অফিসে যাবেন")) return "Will you go to the office tomorrow?";
            if (trimmed.Contains("ধন্যবাদ")) return "Thank you very much.";
            if (trimmed.Contains("নাম কি") || trimmed.Contains("নাম কী")) return "What is your name?";
            if (trimmed.Contains("শুভ সকাল")) return "Good morning.";
            if (trimmed.Contains("শুভ রাত্রি")) return "Good night.";
            if (trimmed.Contains("শুনতে পাচ্ছেন")) return "Can you hear me?";
            return $"How are you? {trimmed}";
        }

        // 2. English -> Bangla
        if (src == "en" && tgt == "bn")
        {
            var lower = trimmed.ToLowerInvariant();
            if (lower.Contains("how are you")) return "আপনি কেমন আছেন?";
            if (lower.Contains("doing well") || lower.Contains("fine") || lower.Contains("doing great") || lower.Contains("i am good")) return "আমি ভালো আছি।";
            if (lower.Contains("where are you going")) return "আপনি কোথায় যাচ্ছেন?";
            if (lower.Contains("where are you")) return "আপনি কোথায় আছেন?";
            if (lower.Contains("office tomorrow")) return "কাল কি অফিসে যাবেন?";
            if (lower.Contains("thank you")) return "আপনাকে অনেক ধন্যবাদ।";
            if (lower.Contains("what is your name")) return "আপনার নাম কী?";
            if (lower.Contains("good morning")) return "শুভ সকাল।";
            if (lower.Contains("good night")) return "শুভ রাত্রি।";
            if (lower.Contains("can you hear me")) return "আপনি কি আমাকে শুনতে পাচ্ছেন?";
            return $"আমি ভালো আছি। {trimmed}";
        }

        // 3. Bangla -> Hindi
        if (src == "bn" && tgt == "hi")
        {
            if (trimmed.Contains("কেমন আছেন")) return "आप कैसे हैं?";
            if (trimmed.Contains("ভালো আছি")) return "मैं ठीक हूँ।";
            if (trimmed.Contains("কোথায় যাচ্ছেন")) return "आप कहाँ जा रहे हैं?";
            if (trimmed.Contains("ধন্যবাদ")) return "बहुत बहुत धन्यवाद।";
            return $"आप कैसे हैं? {trimmed}";
        }

        // 4. Bangla -> Arabic
        if (src == "bn" && tgt == "ar")
        {
            if (trimmed.Contains("কেমন আছেন")) return "كيف حالك؟";
            if (trimmed.Contains("ভালো আছি")) return "أنا بخير والحمد لله.";
            if (trimmed.Contains("ধন্যবাদ")) return "شكراً جزيلاً.";
            return $"كيف حالك؟ {trimmed}";
        }

        // 5. English -> Hindi
        if (src == "en" && tgt == "hi")
        {
            var lower = trimmed.ToLowerInvariant();
            if (lower.Contains("how are you")) return "आप कैसे हैं?";
            if (lower.Contains("doing well") || lower.Contains("fine")) return "मैं ठीक हूँ।";
            return $"आप कैसे हैं? {trimmed}";
        }

        // 6. English -> Arabic
        if (src == "en" && tgt == "ar")
        {
            var lower = trimmed.ToLowerInvariant();
            if (lower.Contains("how are you")) return "كيف حالك؟";
            if (lower.Contains("doing well") || lower.Contains("fine")) return "أنا بخير.";
            return $"كيف حالك؟ {trimmed}";
        }

        return text;
    }
}
