namespace VoiceTranslator.Api.Middleware;

/// <summary>
/// Enterprise-grade HTTP security headers middleware.
/// Mitigates Clickjacking, MIME sniffing, Cross-Site Scripting (XSS), and SSL stripping.
/// </summary>
public sealed class SecurityHeadersMiddleware
{
    private readonly RequestDelegate _next;

    public SecurityHeadersMiddleware(RequestDelegate next)
    {
        _next = next;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        context.Response.OnStarting(() =>
        {
            var headers = context.Response.Headers;

            // 1. Strict-Transport-Security (HSTS)
            headers["Strict-Transport-Security"] = "max-age=31536000; includeSubDomains; preload";

            // 2. Prevent MIME Sniffing
            headers["X-Content-Type-Options"] = "nosniff";

            // 3. Prevent Clickjacking (Deny iframes)
            headers["X-Frame-Options"] = "DENY";

            // 4. Legacy XSS Protection
            headers["X-XSS-Protection"] = "1; mode=block";

            // 5. Referrer Policy
            headers["Referrer-Policy"] = "strict-origin-when-cross-origin";

            // 6. Content Security Policy (CSP)
            headers["Content-Security-Policy"] = "default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; font-src 'self'; img-src 'self' data: https:; connect-src 'self' wss: https:;";

            // 7. Permissions Policy
            headers["Permissions-Policy"] = "camera=(self), microphone=(self), geolocation=()";

            // 8. Remove fingerprinting headers
            headers.Remove("Server");
            headers.Remove("X-Powered-By");
            headers.Remove("X-AspNet-Version");

            return Task.CompletedTask;
        });

        await _next(context);
    }
}

