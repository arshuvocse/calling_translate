namespace VoiceTranslator.Application.Abstractions;

public sealed record GeminiTranslateRequest(
    Guid CallSessionId,
    Guid SenderUserId,
    string SourceLanguage,
    string TargetLanguage,
    byte[] AudioPcmBytes,
    long Sequence = 0,
    Guid? UtteranceId = null,
    int SampleRate = 16000,
    string? VoicePreset = null);

public sealed record GeminiTranslateResult(
    string RecognizedText,
    string TranslatedText,
    byte[] TranslatedAudioBytes,
    string SourceLanguage,
    string TargetLanguage,
    long Sequence,
    int DurationMs,
    bool IsSuccess,
    string AudioFormat = "wav",
    Guid? UtteranceId = null,
    string? Error = null);

public interface IGeminiLiveTranslationService
{
    Task<GeminiTranslateResult> TranslateLiveAudioAsync(
        GeminiTranslateRequest request,
        CancellationToken cancellationToken);

    Task UpdateSessionLanguagesAsync(
        Guid callSessionId,
        Guid userId,
        string sourceLanguage,
        string targetLanguage,
        CancellationToken cancellationToken);

    Task CloseSessionAsync(
        Guid callSessionId,
        Guid userId,
        CancellationToken cancellationToken);
}
