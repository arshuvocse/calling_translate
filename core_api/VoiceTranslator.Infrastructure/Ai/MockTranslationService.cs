using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class MockTranslationService : ITranslationService
{
    public Task<TranslationResult> TranslateAsync(
        string text,
        string sourceLanguage,
        string targetLanguage,
        TranslationContext context,
        CancellationToken cancellationToken)
    {
        var translated = targetLanguage.Split('-', '_')[0].ToLowerInvariant() switch
        {
            "bn" => "আমি ভালো আছি।",
            "en" => "I am doing well.",
            "hi" => "मैं ठीक हूँ।",
            "ar" => "أنا بخير.",
            _ => $"[{targetLanguage}] {text}"
        };
        return Task.FromResult(new TranslationResult(translated, sourceLanguage, targetLanguage, text.Length, true));
    }
}
