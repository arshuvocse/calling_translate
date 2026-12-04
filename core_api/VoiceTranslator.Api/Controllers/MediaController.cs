using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/[controller]")]
public sealed class MediaController(IWebHostEnvironment env) : ControllerBase
{
    private static readonly HashSet<string> AllowedImageExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".jpg", ".jpeg", ".png", ".webp", ".gif", ".heic", ".heif"
    };

    private static readonly HashSet<string> AllowedVideoExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".mp4", ".mov", ".webm", ".m4v", ".avi", ".mkv", ".3gp"
    };

    private static readonly HashSet<string> AllowedAudioExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".mp3", ".wav", ".aac", ".m4a", ".ogg"
    };

    [HttpPost("upload")]
    [RequestSizeLimit(200_000_000)]
    [RequestFormLimits(MultipartBodyLengthLimit = 200_000_000)]
    [Consumes("multipart/form-data")]
    public async Task<IActionResult> Upload(IFormFile? file, [FromForm] string? folder = null, CancellationToken ct = default)
    {
        if (file is null || file.Length == 0)
            return BadRequest(new { message = "A non-empty media file is required." });

        var ext = Path.GetExtension(file.FileName);
        if (string.IsNullOrWhiteSpace(ext))
        {
            var ctType = file.ContentType ?? string.Empty;
            ext = ctType.StartsWith("video/", StringComparison.OrdinalIgnoreCase)
                ? ".mp4"
                : (ctType.StartsWith("audio/", StringComparison.OrdinalIgnoreCase) ? ".mp3" : ".jpg");
        }

        var isImage = AllowedImageExtensions.Contains(ext);
        var isVideo = AllowedVideoExtensions.Contains(ext);
        var isAudio = AllowedAudioExtensions.Contains(ext);
        if (!isImage && !isVideo && !isAudio)
            return BadRequest(new { message = $"Unsupported media file extension: {ext}" });

        if (isImage && file.Length > 25_000_000)
            return BadRequest(new { message = "Image size must be 25 MB or less." });

        if (isAudio && file.Length > 30_000_000)
            return BadRequest(new { message = "Audio size must be 30 MB or less." });

        if (isVideo && file.Length > 200_000_000)
            return BadRequest(new { message = "Video size must be 200 MB or less." });

        var category = string.Equals(folder, "videos", StringComparison.OrdinalIgnoreCase) || isVideo
            ? "videos"
            : (isAudio ? "audio" : "images");

        var webRoot = string.IsNullOrWhiteSpace(env.WebRootPath)
            ? Path.Combine(env.ContentRootPath, "wwwroot")
            : env.WebRootPath;

        var targetDir = Path.Combine(webRoot, "uploads", category);
        Directory.CreateDirectory(targetDir);

        var safeFileName = $"{Guid.NewGuid():N}{ext.ToLowerInvariant()}";
        var fullPath = Path.Combine(targetDir, safeFileName);

        await using (var stream = new FileStream(fullPath, FileMode.Create, FileAccess.Write, FileShare.None, 81920, useAsync: true))
        {
            await file.CopyToAsync(stream, ct);
        }

        var relativeUrl = $"/uploads/{category}/{safeFileName}";
        var absoluteUrl = $"{Request.Scheme}://{Request.Host}{relativeUrl}";

        return Ok(new
        {
            url = absoluteUrl,
            relativeUrl,
            fileName = file.FileName,
            mimeType = file.ContentType,
            size = file.Length,
            mediaType = isVideo ? "video" : (isAudio ? "audio" : "image")
        });
    }
}
