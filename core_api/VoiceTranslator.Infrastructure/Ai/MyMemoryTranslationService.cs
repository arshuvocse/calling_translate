using System.Text.Json;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class MyMemoryTranslationService(
    HttpClient httpClient,
    IConfiguration configuration,
    ILogger<MyMemoryTranslationService> logger,
    OpenAiTranslationService openAiTranslationService) : ITranslationService
{
    public async Task<TranslationResult> TranslateAsync(
        string text,
        string sourceLanguage,
        string targetLanguage,
        TranslationContext context,
        CancellationToken cancellationToken)
    {
        var translated = await TranslateWithContextAsync(text, sourceLanguage, targetLanguage, context?.ConversationHistory, cancellationToken);
        return new TranslationResult(translated, sourceLanguage, targetLanguage, text.Length, true);
    }

    public Task<string> TranslateAsync(string text, string sourceLanguage, string targetLanguage, CancellationToken cancellationToken)
    {
        return TranslateWithContextAsync(text, sourceLanguage, targetLanguage, null, cancellationToken);
    }

    public async Task<string> TranslateWithContextAsync(
        string text,
        string sourceLanguage,
        string targetLanguage,
        IReadOnlyList<string>? conversationContext,
        CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(text)) return "";

        var openApiKey = configuration["AiServices:OpenApiKey"];
        if (!string.IsNullOrWhiteSpace(openApiKey))
        {
            return await openAiTranslationService.TranslateWithContextAsync(text, sourceLanguage, targetLanguage, conversationContext, cancellationToken);
        }

        try
        {
            var src = sourceLanguage.Split('-')[0];
            var tgt = targetLanguage.Split('-')[0];
            var url = $"https://api.mymemory.translated.net/get?q={Uri.EscapeDataString(text)}&langpair={src}|{tgt}";

            var response = await httpClient.GetAsync(url, cancellationToken);
            if (response.IsSuccessStatusCode)
            {
                var json = await response.Content.ReadAsStringAsync(cancellationToken);
                using var doc = JsonDocument.Parse(json);
                var statusOk = !doc.RootElement.TryGetProperty("responseStatus", out var statusProp)
                    || (statusProp.ValueKind == JsonValueKind.Number && statusProp.GetInt32() == 200);
                if (statusOk &&
                    doc.RootElement.TryGetProperty("responseData", out var respData) &&
                    respData.TryGetProperty("translatedText", out var transProp))
                {
                    var result = transProp.GetString();
                    if (!string.IsNullOrWhiteSpace(result) &&
                        !result.StartsWith("MYMEMORY WARNING", StringComparison.OrdinalIgnoreCase))
                    {
                        return System.Net.WebUtility.HtmlDecode(result).Trim();
                    }
                }
            }
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "MyMemory Free Translation API failed. Falling back to default.");
        }

        return await openAiTranslationService.TranslateWithContextAsync(text, sourceLanguage, targetLanguage, conversationContext, cancellationToken);
    }
}
