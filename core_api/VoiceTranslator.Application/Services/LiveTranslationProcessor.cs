using System.Diagnostics;
using Microsoft.Extensions.Logging;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Application.Services;

public sealed class LiveTranslationProcessor(
    IApplicationDbContext dbContext,
    IGeminiLiveTranslationService geminiLiveService,
    ITranslationService translationService,
    ITextToSpeechService textToSpeechService,
    IVoicePreservationService voicePreservationService,
    IVoiceActivityDetectionService vadService,
    ILogger<LiveTranslationProcessor> logger)
{
    public async Task<LiveAudioResponse> ProcessAsync(LiveAudioRequest request, CancellationToken cancellationToken)
    {
        var correlationId = Guid.NewGuid();
        var utteranceId = request.UtteranceId ?? Guid.NewGuid();

        if (request.CallSessionId == Guid.Empty || request.SenderUserId == Guid.Empty)
            throw new ArgumentException("Call session and sender user are required.");

        if (string.IsNullOrWhiteSpace(request.SourceLanguage) || string.IsNullOrWhiteSpace(request.TargetLanguage))
            throw new ArgumentException("Source and target languages are required.");

        byte[] rawAudioBytes;
        try
        {
            rawAudioBytes = Convert.FromBase64String(request.AudioBase64);
        }
        catch (FormatException ex)
        {
            throw new ArgumentException("audioBase64 is not valid Base64.", ex);
        }

        if (rawAudioBytes.Length == 0)
        {
            return new LiveAudioResponse(request.CallSessionId, "", "", "", request.Sequence, "none", false, 0, utteranceId);
        }

        // 1. Voice Activity Detection (VAD) & Silence Trimming
        var vadAnalysis = vadService.Analyze(rawAudioBytes);
        if (!vadAnalysis.IsSpeaking && rawAudioBytes.Length < 4000)
        {
            logger.LogDebug("[{CorrelationId}] Silence detected for CallId={CallId}, Speaker={SpeakerId}, Utterance={UtteranceId}. Skipping pipeline.",
                correlationId, request.CallSessionId, request.SenderUserId, utteranceId);
            return new LiveAudioResponse(request.CallSessionId, "", "", "", request.Sequence, "none", false, 0, utteranceId);
        }

        var processAudioBytes = vadAnalysis.TrimmedAudio.Length > 0 ? vadAnalysis.TrimmedAudio : rawAudioBytes;

        // 2. Execute Gemini Live Real-Time Speech-to-Speech Translation
        logger.LogInformation("[{CorrelationId}] GeminiLiveStarted: CallId={CallId}, Speaker={SpeakerId}, Utterance={UtteranceId}, Pair={Src}->{Tgt}",
            correlationId, request.CallSessionId, request.SenderUserId, utteranceId, request.SourceLanguage, request.TargetLanguage);

        var stopwatch = Stopwatch.StartNew();
        var geminiResult = await geminiLiveService.TranslateLiveAudioAsync(
            new GeminiTranslateRequest(
                CallSessionId: request.CallSessionId,
                SenderUserId: request.SenderUserId,
                SourceLanguage: request.SourceLanguage,
                TargetLanguage: request.TargetLanguage,
                AudioPcmBytes: processAudioBytes,
                Sequence: request.Sequence,
                UtteranceId: utteranceId,
                SampleRate: 16000,
                VoicePreset: request.VoicePreset),
            cancellationToken);
        stopwatch.Stop();

        var sourceText = geminiResult.RecognizedText?.Trim() ?? "";
        var translatedText = geminiResult.TranslatedText?.Trim() ?? "";
        var translatedAudio = geminiResult.TranslatedAudioBytes ?? Array.Empty<byte>();
        var audioFormat = geminiResult.AudioFormat;

        // 3. Fallback to modular pipeline if Gemini output or translation is incomplete
        var voiceProfile = voicePreservationService.ResolveVoiceProfile(processAudioBytes, request.TargetLanguage, request.VoicePreset);
        var srcPrimary = request.SourceLanguage.Split('-', '_')[0];
        var tgtPrimary = request.TargetLanguage.Split('-', '_')[0];
        var missingTranslation = !string.IsNullOrWhiteSpace(sourceText) &&
            (string.IsNullOrWhiteSpace(translatedText) ||
             (string.Equals(translatedText, sourceText, StringComparison.OrdinalIgnoreCase) &&
              !string.Equals(srcPrimary, tgtPrimary, StringComparison.OrdinalIgnoreCase)));

        if (missingTranslation || (translatedAudio.Length == 0 && !string.IsNullOrWhiteSpace(sourceText)))
        {
            logger.LogInformation("[{CorrelationId}] Generating translation/voice fallback via modular pipeline.", correlationId);
            if (missingTranslation)
            {
                translatedText = await translationService.TranslateAsync(sourceText, request.SourceLanguage, request.TargetLanguage, cancellationToken);
            }

            if (!string.IsNullOrWhiteSpace(translatedText) && (translatedAudio.Length == 0 || missingTranslation))
            {
                var audioResult = await textToSpeechService.SynthesizeAsync(
                    translatedText,
                    request.TargetLanguage,
                    new VoiceOptions(
                        VoiceName: voiceProfile.VoiceId,
                        Gender: voiceProfile.Gender,
                        SpeakingRate: voiceProfile.SpeedModifier,
                        Pitch: (voiceProfile.PitchModifier - 1.0) * 10.0),
                    cancellationToken);

                translatedAudio = audioResult.AudioBytes;
                audioFormat = audioResult.IsFallbackTone
                    ? "synthetic-wav"
                    : (audioResult.ContentType.Contains("mpeg", StringComparison.OrdinalIgnoreCase) ||
                       audioResult.ContentType.Contains("mp3", StringComparison.OrdinalIgnoreCase)
                        ? "mp3"
                        : "wav");
            }
        }

        logger.LogInformation("[{CorrelationId}] GeminiLiveCompleted: CallId={CallId}, Speaker={SpeakerId}, Utterance={UtteranceId}, Source='{SrcText}', Translated='{TransText}', Latency={Latency}ms",
            correlationId, request.CallSessionId, request.SenderUserId, utteranceId, sourceText, translatedText, stopwatch.ElapsedMilliseconds);

        // 4. Persistence in TranslationLog
        try
        {
            if (!string.IsNullOrWhiteSpace(sourceText) || !string.IsNullOrWhiteSpace(translatedText))
            {
                dbContext.TranslationLogs.Add(new TranslationLog
                {
                    CallSessionId = request.CallSessionId,
                    SenderUserId = request.SenderUserId,
                    SourceLanguage = request.SourceLanguage,
                    TargetLanguage = request.TargetLanguage,
                    SourceText = sourceText,
                    TranslatedText = translatedText
                });
                await dbContext.SaveChangesAsync(cancellationToken);
            }
        }
        catch (Exception ex)
        {
            logger.LogWarning(ex, "Failed to persist translation log for call {SessionId}.", request.CallSessionId);
        }

        return new LiveAudioResponse(
            CallSessionId: request.CallSessionId,
            TranslatedText: translatedText,
            TranslatedAudioBase64: Convert.ToBase64String(translatedAudio),
            SourceText: sourceText,
            Sequence: request.Sequence,
            VoiceProfileUsed: !string.IsNullOrWhiteSpace(request.VoicePreset) ? request.VoicePreset : voiceProfile.VoiceId,
            IsSpeaking: !string.IsNullOrWhiteSpace(translatedText) && translatedAudio.Length > 0,
            DurationMs: geminiResult.DurationMs > 0 ? geminiResult.DurationMs : vadAnalysis.DurationMs,
            UtteranceId: utteranceId,
            AudioFormat: string.IsNullOrWhiteSpace(audioFormat) ? "wav" : audioFormat);
    }
}
