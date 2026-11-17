using System.Text.Json;

namespace VoiceTranslator.Api.Services;

/// <summary>
/// Replaces oversized inline data: URIs in feed/post DTOs with lightweight
/// media endpoints so feed payloads stay small and fast on mobile networks.
/// </summary>
public static class InlineMediaSanitizer
{
    public const int InlineThresholdChars = 4096;

    public static string? SanitizePostImageUrl(HttpRequest request, Guid postId, string? imageUrl)
    {
        if (string.IsNullOrWhiteSpace(imageUrl)) return imageUrl;
        if (IsLargeDataUri(imageUrl))
        {
            return BuildPostMediaUrl(request, postId, "image");
        }
        return imageUrl;
    }

    public static string? SanitizePostMediaUrlsJson(HttpRequest request, Guid postId, string? mediaUrlsJson)
    {
        if (string.IsNullOrWhiteSpace(mediaUrlsJson)) return mediaUrlsJson;
        if (!mediaUrlsJson.Contains("data:", StringComparison.OrdinalIgnoreCase)) return mediaUrlsJson;

        try
        {
            var items = JsonSerializer.Deserialize<List<string>>(mediaUrlsJson);
            if (items is null || items.Count == 0) return mediaUrlsJson;

            bool changed = false;
            for (int i = 0; i < items.Count; i++)
            {
                if (IsLargeDataUri(items[i]))
                {
                    items[i] = BuildPostMediaUrl(request, postId, i.ToString());
                    changed = true;
                }
            }
            return changed ? JsonSerializer.Serialize(items) : mediaUrlsJson;
        }
        catch
        {
            return IsLargeDataUri(mediaUrlsJson)
                ? BuildPostMediaUrl(request, postId, "0")
                : mediaUrlsJson;
        }
    }

    public static bool IsLargeDataUri(string? value) =>
        !string.IsNullOrWhiteSpace(value) &&
        value.StartsWith("data:", StringComparison.OrdinalIgnoreCase) &&
        value.Length > InlineThresholdChars;

    public static string BuildPostMediaUrl(HttpRequest request, Guid postId, string slot) =>
        $"{request.Scheme}://{request.Host}/api/posts/{postId}/media/{slot}";

    public static bool TryDecodeDataUri(string? dataUri, out byte[] bytes, out string contentType)
    {
        bytes = Array.Empty<byte>();
        contentType = "application/octet-stream";
        if (string.IsNullOrWhiteSpace(dataUri) || !dataUri.StartsWith("data:", StringComparison.OrdinalIgnoreCase))
            return false;

        var commaIndex = dataUri.IndexOf(',');
        if (commaIndex <= 5) return false;

        var meta = dataUri.Substring(5, commaIndex - 5);
        var isBase64 = meta.Contains(";base64", StringComparison.OrdinalIgnoreCase);
        var mimePart = meta.Split(';')[0].Trim();
        if (!string.IsNullOrWhiteSpace(mimePart))
        {
            contentType = mimePart;
        }

        if (!isBase64) return false;

        var payload = dataUri.Substring(commaIndex + 1).Trim();
        try
        {
            bytes = Convert.FromBase64String(payload);
            return bytes.Length > 0;
        }
        catch
        {
            return false;
        }
    }
}

