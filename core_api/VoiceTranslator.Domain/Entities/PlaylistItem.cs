namespace VoiceTranslator.Domain.Entities;

public sealed class PlaylistItem
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid PlaylistId { get; set; }
    public Guid VideoId { get; set; }
    public int Position { get; set; } = 0;
    public DateTime AddedAt { get; set; } = DateTime.UtcNow;

    public Playlist? Playlist { get; set; }
    public VideoItem? Video { get; set; }
}
