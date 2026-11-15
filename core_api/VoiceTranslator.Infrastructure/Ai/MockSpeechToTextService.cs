using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class MockSpeechToTextService : ISpeechToTextService
{
    public Task<SpeechRecognitionResult> RecognizeAsync(AudioInput audio, string languageCode, CancellationToken cancellationToken)
    {
        var text = languageCode.StartsWith("bn", StringComparison.OrdinalIgnoreCase) ? "আপনি কেমন আছেন?" : "How are you?";
        return Task.FromResult(new SpeechRecognitionResult(text, languageCode, 0.95, true, 1000));
    }
}
