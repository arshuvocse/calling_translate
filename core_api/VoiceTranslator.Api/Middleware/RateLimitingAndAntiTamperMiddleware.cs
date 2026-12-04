using System.Collections.Concurrent;
using System.Text.RegularExpressions;

namespace VoiceTranslator.Api.Middleware;

/// <summary>
/// Defends against SQL injection probes, XSS injection, path traversal,
/// and brute-force volumetric denial-of-service / credential stuffing.
/// </summary>
public sealed class RateLimitingAndAntiTamperMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<RateLimitingAndAntiTamperMiddleware> _logger;

    // Sliding window request tracking per IP: (IP, (RequestCount, WindowStart))
    private static readonly ConcurrentDictionary<string, (int Count, DateTime WindowStart)> _rateLimitStore = new();

    // Regex for common malicious injection attacks (avoid false positives on normal search words like "update"/"select")
    private static readonly Regex _maliciousPayloadRegex = new(
        @"((\bunion(\s+all)?\s+select\b|\bselect\b.+\bfrom\b|\binsert\s+into\b|\bupdate\s+\w+\s+set\b|\bdelete\s+from\b|\bdrop\s+(table|database|schema)\b|\balter\s+table\b|\btruncate\s+table\b|;\s*exec\b|\bxp_cmdshell\b)|(--|\bwaitfor\s+delay\b|\bbenchmark\s*\()|(<script\b)|(javascript:)|(\.\./|\.\.\\))",
        RegexOptions.IgnoreCase | RegexOptions.Compiled);

    public RateLimitingAndAntiTamperMiddleware(RequestDelegate next, ILogger<RateLimitingAndAntiTamperMiddleware> logger)
    {
        _next = next;
        _logger = logger;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        var path = context.Request.Path.Value ?? string.Empty;
        var query = context.Request.QueryString.Value ?? string.Empty;

        // 1. MALICIOUS INJECTION PROBE INSPECTION
        if (_maliciousPayloadRegex.IsMatch(path) || _maliciousPayloadRegex.IsMatch(query))
        {
            _logger.LogWarning("Malicious attack payload detected and blocked! Path: {Path}, Query: {Query}, IP: {IP}",
                path, query, context.Connection.RemoteIpAddress);

            context.Response.StatusCode = StatusCodes.Status400BadRequest;
            context.Response.ContentType = "application/json";
            await context.Response.WriteAsync("{\"error\":\"Malicious request blocked by Security Armor Firewall.\"}");
            return;
        }

        // 2. RATE LIMITING FOR SENSITIVE AUTH & FINANCIAL ENDPOINTS
        var ip = context.Connection.RemoteIpAddress?.ToString() ?? "unknown_client";
        var isSensitiveEndpoint = path.StartsWith("/api/auth", StringComparison.OrdinalIgnoreCase) ||
                                  path.StartsWith("/api/kyc", StringComparison.OrdinalIgnoreCase) ||
                                  path.StartsWith("/api/exchange/wallet", StringComparison.OrdinalIgnoreCase) ||
                                  path.StartsWith("/api/boost/wallet", StringComparison.OrdinalIgnoreCase);

        if (isSensitiveEndpoint)
        {
            var now = DateTime.UtcNow;
            var windowKey = $"{ip}:{path}";

            var entry = _rateLimitStore.AddOrUpdate(
                windowKey,
                _ => (1, now),
                (_, old) =>
                {
                    if (now - old.WindowStart > TimeSpan.FromMinutes(1))
                    {
                        return (1, now);
                    }
                    return (old.Count + 1, old.WindowStart);
                });

            // Limit: 40 requests per minute on sensitive endpoints
            if (entry.Count > 40)
            {
                _logger.LogWarning("Rate limit exceeded for IP {IP} on sensitive endpoint {Path}", ip, path);
                context.Response.StatusCode = StatusCodes.Status429TooManyRequests;
                context.Response.Headers["Retry-After"] = "60";
                context.Response.ContentType = "application/json";
                await context.Response.WriteAsync("{\"error\":\"Rate limit exceeded. Too many requests. Please wait 60 seconds.\"}");
                return;
            }
        }

        await _next(context);
    }
}

