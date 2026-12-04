namespace VoiceTranslator.Domain.Entities;

public sealed class ChannelPost
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid? ChannelId { get; set; }
    public Guid AuthorId { get; set; }
    public required string Content { get; set; }
    public string? ImageUrl { get; set; }
    public string? MediaUrlsJson { get; set; } // JSON array of images or video
    public string PostType { get; set; } = "Text"; // Text, Image, MultipleImages, Video, Poll, Link, Location
    public string? PollDataJson { get; set; } // JSON object with poll options, votes
    public string? LocationName { get; set; }
    public string Privacy { get; set; } = "Public"; // Public, Followers, Friends, OnlyMe
    public string? FilterConfig { get; set; } // Original, Vintage, Warm, Cool, Cinema, Black & White, Bright, Contrast
    public string? OriginalLanguage { get; set; } = "bn";
    public int LikesCount { get; set; } = 0;
    public int CommentsCount { get; set; } = 0;
    public int SharesCount { get; set; } = 0;
    public int ViewsCount { get; set; } = 0;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? UpdatedAt { get; set; }

    public Channel? Channel { get; set; }
    public AppUser? Author { get; set; }
    public ICollection<PostComment> Comments { get; set; } = [];
    public ICollection<PostReaction> Reactions { get; set; } = [];
}

