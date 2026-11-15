using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class VoicePreservationService : IVoicePreservationService
{
    public VoiceProfile ResolveVoiceProfile(byte[] audioBytes, string targetLanguage, string? voicePreset = null)
    {
        // 1. Check if an explicit voice changer effect preset was requested
        if (!string.IsNullOrWhiteSpace(voicePreset) && !voicePreset.Equals("natural", StringComparison.OrdinalIgnoreCase))
        {
            switch (voicePreset.Trim().ToLowerInvariant())
            {
                case "deep_studio":
                    return new VoiceProfile("onyx", "male", "Deep Studio Bass Baritone (-4.5 st)", 0.82, 0.94);
                case "warm_clear":
                    return new VoiceProfile("nova", "female", "Warm Melodic Clear (+2.5 st)", 1.15, 1.03);
                case "bright_high":
                    return new VoiceProfile("shimmer", "female", "Bright High Pitch (+6.0 st)", 1.35, 1.12);
                case "robotic_ai":
                    return new VoiceProfile("alloy", "neutral", "Cyber Robotic Modulated Synth", 0.90, 0.98);
                case "broadcast_pro":
                    return new VoiceProfile("echo", "male", "Broadcast Pro FM Studio Presence", 0.95, 1.0);
                case "galaxy_echo":
                    return new VoiceProfile("fable", "neutral", "Galaxy Echo Spatial Reverb", 0.92, 0.96);
            }
        }

        if (audioBytes == null || audioBytes.Length < 100)
        {
            return new VoiceProfile("nova", "female", "Natural balanced voice", 1.0, 1.0);
        }

        // Estimate fundamental frequency (F0) from 16-bit PCM samples via autocorrelation
        var sampleCount = Math.Min(audioBytes.Length / 2, 4000);
        var samples = new double[sampleCount];
        for (int i = 0; i < sampleCount; i++)
        {
            samples[i] = BitConverter.ToInt16(audioBytes, i * 2) / 32768.0;
        }

        double estimatedPitchHz = EstimateFundamentalFrequency(samples, 16000);

        // Typical human voice pitch ranges:
        // Adult male: ~85Hz - 165Hz
        // Adult female: ~165Hz - 255Hz
        // Child / Higher pitch: > 255Hz
        if (estimatedPitchHz > 0 && estimatedPitchHz < 165)
        {
            // Male voice characteristics
            // Map to warm/deep male OpenAI voices: "onyx" (deep male) or "echo" (warm male)
            var voiceId = estimatedPitchHz < 125 ? "onyx" : "echo";
            return new VoiceProfile(voiceId, "male", $"Preserved male timbre (F0 ~{estimatedPitchHz:F0}Hz)", 0.95, 1.0);
        }
        else if (estimatedPitchHz >= 165 && estimatedPitchHz <= 280)
        {
            // Female voice characteristics
            // Map to expressive female OpenAI voices: "nova" (warm female) or "shimmer" (clear female)
            var voiceId = estimatedPitchHz > 210 ? "shimmer" : "nova";
            return new VoiceProfile(voiceId, "female", $"Preserved female timbre (F0 ~{estimatedPitchHz:F0}Hz)", 1.05, 1.0);
        }

        // Neutral / versatile fallback
        return new VoiceProfile("alloy", "neutral", "Preserved versatile voice", 1.0, 1.0);
    }

    private static double EstimateFundamentalFrequency(double[] samples, int sampleRate)
    {
        int minLag = sampleRate / 350; // Max ~350Hz
        int maxLag = sampleRate / 80;  // Min ~80Hz

        if (samples.Length < maxLag * 2) return 170.0;

        double maxCorr = 0;
        int bestLag = -1;

        for (int lag = minLag; lag <= maxLag; lag++)
        {
            double corr = 0;
            for (int i = 0; i < samples.Length - lag; i++)
            {
                corr += samples[i] * samples[i + lag];
            }

            if (corr > maxCorr)
            {
                maxCorr = corr;
                bestLag = lag;
            }
        }

        if (bestLag > 0 && maxCorr > 0.05)
        {
            return (double)sampleRate / bestLag;
        }

        return 175.0; // Standard neutral baseline
    }
}
