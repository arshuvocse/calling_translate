namespace VoiceTranslator.Application.Abstractions;

public sealed record VoiceOptions(
    string? VoiceName = null,
    string? Gender = null,
    double SpeakingRate = 1.0,
    double Pitch = 0.0,
    string AudioEncoding = "LINEAR16",
    int SampleRateHertz = 16000);

public sealed record AudioResult(
    byte[] AudioBytes,
    string ContentType,
    int DurationMs = 0,
    int CharactersSynthesized = 0,
    bool IsSuccess = true,
    bool IsFallbackTone = false);

public interface ITextToSpeechService
{
    Task<AudioResult> SynthesizeAsync(
        string text,
        string targetLanguage,
        VoiceOptions options,
        CancellationToken cancellationToken);

    // Compatibility overloads
    Task<byte[]> SynthesizeAsync(
        string text,
        string targetLanguage,
        CancellationToken cancellationToken)
    {
        return SynthesizeAsync(text, targetLanguage, new VoiceOptions(), cancellationToken)
            .ContinueWith(t => t.Result.AudioBytes, cancellationToken);
    }

    Task<byte[]> SynthesizeWithProfileAsync(
        string text,
        string targetLanguage,
        VoiceProfile? voiceProfile,
        CancellationToken cancellationToken)
    {
        var options = new VoiceOptions(
            VoiceName: voiceProfile?.VoiceId,
            Gender: voiceProfile?.Gender,
            SpeakingRate: voiceProfile?.SpeedModifier ?? 1.0);

        return SynthesizeAsync(text, targetLanguage, options, cancellationToken)
            .ContinueWith(t => t.Result.AudioBytes, cancellationToken);
    }
}
