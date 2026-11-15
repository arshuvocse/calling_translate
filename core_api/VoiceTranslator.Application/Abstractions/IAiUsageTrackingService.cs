namespace VoiceTranslator.Application.Abstractions;

public sealed record AiUsageRecord(
    Guid CallSessionId,
    Guid UserId,
    string ServiceType, // "STT", "Translation", "TTS"
    string SourceLanguage,
    string TargetLanguage,
    int InputUnits, // ms of audio or characters
    int OutputUnits, // characters or bytes
    int LatencyMs,
    bool Success,
    string? Error = null);

public interface IAiUsageTrackingService
{
    Task TrackUsageAsync(AiUsageRecord record, CancellationToken cancellationToken = default);
}
