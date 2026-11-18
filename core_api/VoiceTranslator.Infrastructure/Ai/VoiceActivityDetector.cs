using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class VoiceActivityDetector : IVoiceActivityDetectionService
{
    public VoiceActivityAnalysis Analyze(byte[] audioBytes, double energyThreshold = 0.012)
    {
        if (audioBytes == null || audioBytes.Length < 4)
        {
            return new VoiceActivityAnalysis(false, 0, 0, 0, Array.Empty<byte>());
        }

        // We assume 16-bit PCM (2 bytes per sample, Little Endian)
        var sampleCount = audioBytes.Length / 2;
        if (sampleCount == 0)
        {
            return new VoiceActivityAnalysis(false, 0, 0, 0, Array.Empty<byte>());
        }

        double sumSquares = 0;
        int zeroCrossings = 0;
        short previousSample = 0;

        int firstSpeechIndex = -1;
        int lastSpeechIndex = -1;

        for (int i = 0; i < sampleCount; i++)
        {
            short sample = BitConverter.ToInt16(audioBytes, i * 2);
            double normalized = sample / 32768.0;
            sumSquares += normalized * normalized;

            if (i > 0 && ((sample >= 0 && previousSample < 0) || (sample < 0 && previousSample >= 0)))
            {
                zeroCrossings++;
            }
            previousSample = sample;

            // Simple sample amplitude threshold for bounding speech
            if (Math.Abs(normalized) > energyThreshold * 1.5)
            {
                if (firstSpeechIndex == -1)
                {
                    firstSpeechIndex = Math.Max(0, (i - 200) * 2); // 200 samples pre-roll
                }
                lastSpeechIndex = Math.Min(audioBytes.Length, (i + 200) * 2); // 200 samples post-roll
            }
        }

        double rms = Math.Sqrt(sumSquares / sampleCount);
        double zcr = (double)zeroCrossings / sampleCount;
        bool isSpeaking = rms >= energyThreshold;

        int sampleRate = 16000;
        int durationMs = (int)((double)sampleCount / sampleRate * 1000);

        byte[] trimmedAudio = audioBytes;
        if (firstSpeechIndex >= 0 && lastSpeechIndex > firstSpeechIndex && lastSpeechIndex <= audioBytes.Length)
        {
            // Keep 250ms (8000 bytes @ 16kHz 16-bit mono) pre/post roll padding so word onsets/endings aren't clipped,
            // and never trim down to tiny sub-0.25s fragments when the chunk contains speech.
            const int paddingBytes = 8000;
            int paddedStart = Math.Max(0, firstSpeechIndex - paddingBytes);
            int paddedEnd = Math.Min(audioBytes.Length, lastSpeechIndex + paddingBytes);
            int length = (paddedEnd - paddedStart) & ~1;
            if (length >= 8000)
            {
                trimmedAudio = new byte[length];
                Array.Copy(audioBytes, paddedStart, trimmedAudio, 0, length);
            }
        }

        return new VoiceActivityAnalysis(isSpeaking, rms, zcr, durationMs, trimmedAudio);
    }
}
