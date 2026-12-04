namespace VoiceTranslator.Domain.Entities;

public sealed class AppUser
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public string DisplayName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? PhoneNumber { get; set; }
    public string PasswordHash { get; set; } = string.Empty;
    public string PreferredSourceLanguage { get; set; } = "bn";
    public string PreferredTargetLanguage { get; set; } = "en";
    public string? AvatarUrl { get; set; }
    public string? CoverPhotoUrl { get; set; }
    public string? Bio { get; set; }
    public string? Country { get; set; } = "Bangladesh";
    public double? Latitude { get; set; }
    public double? Longitude { get; set; }
    public string? Username { get; set; }
    public string? NormalizedUsername { get; set; }
    public DateTimeOffset? UsernameChangedAt { get; set; }
    public bool IsVerified { get; set; } = false;
    public string? Profession { get; set; }
    public string? Company { get; set; }
    public string? SkillsJson { get; set; }
    public string? WebsiteUrl { get; set; }
    public string? SocialLinksJson { get; set; }
    public bool IsPrivateProfile { get; set; } = false;
    public string AllowDirectMessages { get; set; } = "Everyone";
    public bool ShowOnlineStatus { get; set; } = true;
    public bool ShowLastSeen { get; set; } = true;
    public string Role { get; set; } = "User";
    public bool IsDeactivated { get; set; } = false;
    public bool TwoFactorEnabled { get; set; } = false;
    public string? NotificationSettingsJson { get; set; }
    public DateTimeOffset? LastLoginAt { get; set; }
    public int FollowersCount { get; set; } = 0;
    public int FollowingCount { get; set; } = 0;
    public int FriendsCount { get; set; } = 0;
    public int PostsCount { get; set; } = 0;
    public int VideosCount { get; set; } = 0;
    public int LiveStreamsCount { get; set; } = 0;
    public DateTimeOffset CreatedAt { get; set; } = DateTimeOffset.UtcNow;
    public ICollection<CallParticipant> CallParticipants { get; set; } = [];
    public ICollection<ChatMessage> SentChatMessages { get; set; } = [];
    public ICollection<ChatMessage> ReceivedChatMessages { get; set; } = [];
    public ICollection<UsernameHistory> UsernameHistories { get; set; } = [];
}

