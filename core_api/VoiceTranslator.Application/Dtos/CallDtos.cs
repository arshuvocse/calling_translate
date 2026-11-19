using System.Text.Json.Serialization;

namespace VoiceTranslator.Application.Dtos;

public sealed record CreateCallSessionRequest(
    Guid StartedByUserId,
    Guid ParticipantUserId,
    string SourceLanguage,
    string TargetLanguage);

public sealed record CallSessionResponse(Guid CallSessionId, string Status);

public sealed record EndCallRequest(Guid CallSessionId);

public sealed record LiveAudioRequest(
    Guid CallSessionId,
    Guid SenderUserId,
    string SourceLanguage,
    string TargetLanguage,
    string AudioBase64,
    long Sequence = 0,
    long Timestamp = 0,
    string AudioFormat = "pcm16",
    Guid? UtteranceId = null,
    string? VoicePreset = null);

public sealed record LiveAudioResponse(
    Guid CallSessionId,
    string TranslatedText,
    string TranslatedAudioBase64,
    string SourceText = "",
    long Sequence = 0,
    string VoiceProfileUsed = "natural",
    bool IsSpeaking = true,
    int DurationMs = 0,
    Guid? UtteranceId = null,
    string AudioFormat = "wav");

public sealed record TranslatedAudioChunkDto(
    [property: JsonPropertyName("callId")] Guid CallId,
    [property: JsonPropertyName("speakerId")] Guid SpeakerId,
    [property: JsonPropertyName("utteranceId")] Guid UtteranceId,
    [property: JsonPropertyName("sequence")] long Sequence,
    [property: JsonPropertyName("sourceLanguage")] string SourceLanguage,
    [property: JsonPropertyName("targetLanguage")] string TargetLanguage,
    [property: JsonPropertyName("audioFormat")] string AudioFormat,
    [property: JsonPropertyName("subtitle")] string Subtitle,
    [property: JsonPropertyName("audioData")] string AudioData,
    // Backward-compatible properties:
    [property: JsonPropertyName("callSessionId")] Guid CallSessionId,
    [property: JsonPropertyName("senderUserId")] Guid SenderUserId,
    [property: JsonPropertyName("originalSubtitle")] string OriginalSubtitle,
    [property: JsonPropertyName("translatedSubtitle")] string TranslatedSubtitle,
    [property: JsonPropertyName("audioBase64")] string AudioBase64,
    [property: JsonPropertyName("timestamp")] long Timestamp = 0,
    [property: JsonPropertyName("durationMs")] int DurationMs = 0,
    [property: JsonPropertyName("isFinal")] bool IsFinal = true,
    [property: JsonPropertyName("voicePreset")] string? VoicePreset = null);

public sealed record SpeechRecognitionEventDto(
    Guid CallSessionId,
    Guid SenderUserId,
    string SourceLanguage,
    string RecognizedText,
    bool IsFinal,
    long Timestamp,
    Guid? UtteranceId = null,
    string? TranslatedText = null,
    string? TargetLanguage = null);

public sealed record TranslationStatusDto(
    Guid CallSessionId,
    Guid SenderUserId,
    string Status, // listening, translating, speaking, idle, error
    string? Message = null,
    Guid? UtteranceId = null);
