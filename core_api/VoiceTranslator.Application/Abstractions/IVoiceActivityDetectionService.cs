namespace VoiceTranslator.Application.Abstractions;

public sealed record VoiceActivityAnalysis(
    bool IsSpeaking,
    double RmsEnergy,
    double ZeroCrossingRate,
    int DurationMs,
    byte[] TrimmedAudio);

public interface IVoiceActivityDetectionService
{
    VoiceActivityAnalysis Analyze(byte[] audioBytes, double energyThreshold = 0.015);
}
