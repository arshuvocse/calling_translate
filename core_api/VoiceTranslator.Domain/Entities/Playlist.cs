namespace VoiceTranslator.Domain.Entities;

public sealed class Playlist
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid UserId { get; set; }
    public Guid? ChannelId { get; set; }
    public required string Name { get; set; }
    public string? Description { get; set; }
    public string Visibility { get; set; } = "Public"; // Public, Private, Unlisted
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public AppUser? User { get; set; }
    public Channel? Channel { get; set; }
    public ICollection<PlaylistItem> Items { get; set; } = [];
}
