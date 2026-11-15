namespace VoiceTranslator.Application.Abstractions;

public sealed record VoiceProfile(
    string VoiceId,
    string Gender,
    string Description,
    double PitchModifier = 1.0,
    double SpeedModifier = 1.0);

public interface IVoicePreservationService
{
    VoiceProfile ResolveVoiceProfile(byte[] audioBytes, string targetLanguage, string? voicePreset = null);

    VoiceProfile ResolveVoiceProfile(byte[] audioBytes, string targetLanguage) =>
        ResolveVoiceProfile(audioBytes, targetLanguage, null);
}
