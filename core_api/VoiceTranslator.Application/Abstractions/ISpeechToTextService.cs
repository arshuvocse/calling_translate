namespace VoiceTranslator.Application.Abstractions;

public sealed record AudioInput(
    byte[] AudioBytes,
    string AudioFormat = "pcm16",
    int SampleRate = 16000,
    int Channels = 1);

public sealed record SpeechRecognitionResult(
    string Text,
    string LanguageCode,
    double Confidence = 1.0,
    bool IsFinal = true,
    int DurationMs = 0);

public interface ISpeechToTextService
{
    Task<SpeechRecognitionResult> RecognizeAsync(
        AudioInput audio,
        string languageCode,
        CancellationToken cancellationToken);

    // Compatibility overload for simple byte arrays
    Task<string> TranscribeAsync(
        byte[] audioBytes,
        string sourceLanguage,
        CancellationToken cancellationToken)
    {
        return RecognizeAsync(new AudioInput(audioBytes), sourceLanguage, cancellationToken)
            .ContinueWith(t => t.Result.Text, cancellationToken);
    }
}
