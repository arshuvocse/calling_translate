using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Api.Controllers;

[ApiController]
[Route("api/livestreams/{streamId:guid}/chats")]
[Route("api/livestreams/{streamId:guid}/chat")]
[Route("api/live/{streamId:guid}/chats")]
[Route("api/live/{streamId:guid}/chat")]
public sealed class LiveStreamChatController : ControllerBase
{
    private static readonly List<LiveStreamChatMessageDto> InMemoryChats = new()
    {
        new(Guid.NewGuid(), Guid.NewGuid(), "Traveler Rahim", "https://i.pravatar.cc/150?img=3", "Awesome live stream! 🌅", DateTime.UtcNow.AddMinutes(-5)),
        new(Guid.NewGuid(), Guid.NewGuid(), "Farhana Tech", "https://i.pravatar.cc/150?img=9", "Love the Cox's Bazar view! ❤️", DateTime.UtcNow.AddMinutes(-2))
    };

    [HttpGet]
    public IActionResult GetLiveChats(Guid streamId)
    {
        return Ok(InMemoryChats.OrderBy(x => x.SentAt).ToList());
    }

    [HttpPost]
    [Authorize]
    public IActionResult SendLiveChat(Guid streamId, [FromBody] SendLiveChatRequest request)
    {
        if (string.IsNullOrWhiteSpace(request.Message))
            return BadRequest("Message is required.");

        var userId = GetUserId();
        var displayName = User.FindFirstValue(ClaimTypes.Name) ?? User.FindFirstValue("DisplayName") ?? "Viewer";

        var chat = new LiveStreamChatMessageDto(
            Guid.NewGuid(),
            userId,
            displayName,
            "https://i.pravatar.cc/150?img=8",
            request.Message.Trim(),
            DateTime.UtcNow
        );

        InMemoryChats.Add(chat);
        return Ok(chat);
    }

    private Guid GetUserId()
    {
        var val = User.FindFirstValue(JwtRegisteredClaimNames.Sub) ?? User.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(val, out var id) ? id : Guid.Empty;
    }
}

public record SendLiveChatRequest(string Message);
public record LiveStreamChatMessageDto(Guid Id, Guid SenderId, string SenderName, string SenderAvatar, string Message, DateTime SentAt);
