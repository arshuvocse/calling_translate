using System.Text.Json;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Caching.Memory;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;

namespace VoiceTranslator.Api.Services;

/// <summary>
/// Replaces oversized inline data: URIs in feed/post DTOs with lightweight
/// media endpoints so feed payloads stay small and fast on mobile networks.
/// </summary>
public static class InlineMediaSanitizer
{
    public const int InlineThresholdChars = 4096;
    public const string InlineImageSentinel = "__INLINE_IMAGE__";
    public const string InlineMediaSentinel = "__INLINE_MEDIA__";

    public static async Task<List<PostDto>> SanitizePostDtosAsync(
        IApplicationDbContext dbContext,
        IMemoryCache? cache,
        HttpRequest request,
        List<PostDto> posts,
        CancellationToken ct = default)
    {
        if (posts.Count == 0) return posts;

        var hostKey = $"{request.Scheme}://{request.Host}";
        var resolvedMedia = new Dictionary<Guid, string?>();
        var missingIds = new List<Guid>();

        foreach (var p in posts)
        {
            if (p.MediaUrlsJson == InlineMediaSentinel)
            {
                var cacheKey = $"post_media_sanitized:{hostKey}:{p.Id}";
                if (cache != null && cache.TryGetValue(cacheKey, out string? cached))
                {
                    resolvedMedia[p.Id] = cached;
                }
                else
                {
                    missingIds.Add(p.Id);
                }
            }
        }

        if (missingIds.Count > 0)
        {
            var rawRows = await dbContext.ChannelPosts
                .AsNoTracking()
                .Where(x => missingIds.Contains(x.Id))
                .Select(x => new { x.Id, x.MediaUrlsJson })
                .ToListAsync(ct);

            foreach (var row in rawRows)
            {
                var sanitized = SanitizePostMediaUrlsJson(request, row.Id, row.MediaUrlsJson);
                resolvedMedia[row.Id] = sanitized;
                cache?.Set(
                    $"post_media_sanitized:{hostKey}:{row.Id}",
                    sanitized,
                    new MemoryCacheEntryOptions { SlidingExpiration = TimeSpan.FromHours(1) });
            }
        }

        return posts.Select(p =>
        {
            var img = p.ImageUrl == InlineImageSentinel
                ? BuildPostMediaUrl(request, p.Id, "image")
                : SanitizePostImageUrl(request, p.Id, p.ImageUrl);

            var media = p.MediaUrlsJson == InlineMediaSentinel
                ? (resolvedMedia.TryGetValue(p.Id, out var m) ? m : null)
                : SanitizePostMediaUrlsJson(request, p.Id, p.MediaUrlsJson);

            return p with { ImageUrl = img, MediaUrlsJson = media };
        }).ToList();
    }

    public static void InvalidatePostMediaCache(IMemoryCache? cache, HttpRequest? request, Guid postId)
    {
        if (cache is null || request is null) return;
        var hostKey = $"{request.Scheme}://{request.Host}";
        cache.Remove($"post_media_sanitized:{hostKey}:{postId}");
    }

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

