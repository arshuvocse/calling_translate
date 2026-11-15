namespace VoiceTranslator.Application.Abstractions;

public sealed record TranslationContext(
    Guid? CallSessionId = null,
    Guid? SenderUserId = null,
    IReadOnlyList<string>? ConversationHistory = null,
    string? Domain = null);

public sealed record TranslationResult(
    string TranslatedText,
    string SourceLanguage,
    string TargetLanguage,
    int CharactersCount = 0,
    bool IsSuccess = true);

public interface ITranslationService
{
    Task<TranslationResult> TranslateAsync(
        string text,
        string sourceLanguage,
        string targetLanguage,
        TranslationContext context,
        CancellationToken cancellationToken);

    // Compatibility overloads
    Task<string> TranslateAsync(
        string text,
        string sourceLanguage,
        string targetLanguage,
        CancellationToken cancellationToken)
    {
        return TranslateAsync(text, sourceLanguage, targetLanguage, new TranslationContext(), cancellationToken)
            .ContinueWith(t => t.Result.TranslatedText, cancellationToken);
    }

    Task<string> TranslateWithContextAsync(
        string text,
        string sourceLanguage,
        string targetLanguage,
        IReadOnlyList<string>? conversationContext,
        CancellationToken cancellationToken)
    {
        return TranslateAsync(
            text,
            sourceLanguage,
            targetLanguage,
            new TranslationContext(ConversationHistory: conversationContext),
            cancellationToken)
            .ContinueWith(t => t.Result.TranslatedText, cancellationToken);
    }
}
