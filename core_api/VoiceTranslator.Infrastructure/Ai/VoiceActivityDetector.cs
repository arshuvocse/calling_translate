using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class VoiceActivityDetector : IVoiceActivityDetectionService
{
    public VoiceActivityAnalysis Analyze(byte[] audioBytes, double energyThreshold = 0.005)
    {
        if (audioBytes == null || audioBytes.Length < 4)
        {
            return new VoiceActivityAnalysis(false, 0, 0, 0, Array.Empty<byte>());
        }

        int headerOffset = 0;
        if (audioBytes.Length >= 44 &&
            audioBytes[0] == (byte)'R' && audioBytes[1] == (byte)'I' && audioBytes[2] == (byte)'F' && audioBytes[3] == (byte)'F' &&
            audioBytes[8] == (byte)'W' && audioBytes[9] == (byte)'A' && audioBytes[10] == (byte)'V' && audioBytes[11] == (byte)'E')
        {
            headerOffset = 44;
        }

        var pcmLength = audioBytes.Length - headerOffset;
        var sampleCount = pcmLength / 2;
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
            short sample = BitConverter.ToInt16(audioBytes, headerOffset + i * 2);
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
                lastSpeechIndex = Math.Min(pcmLength, (i + 200) * 2); // 200 samples post-roll
            }
        }

        double rms = Math.Sqrt(sumSquares / sampleCount);
        double zcr = (double)zeroCrossings / sampleCount;
        bool isSpeaking = rms >= energyThreshold;

        int sampleRate = 16000;
        int durationMs = (int)((double)sampleCount / sampleRate * 1000);

        byte[] trimmedAudio = headerOffset > 0 ? audioBytes[headerOffset..] : audioBytes;
        if (firstSpeechIndex >= 0 && lastSpeechIndex > firstSpeechIndex && lastSpeechIndex <= pcmLength)
        {
            // Keep 250ms (8000 bytes @ 16kHz 16-bit mono) pre/post roll padding so word onsets/endings aren't clipped,
            // and never trim down to tiny sub-0.25s fragments when the chunk contains speech.
            const int paddingBytes = 8000;
            int paddedStart = Math.Max(0, firstSpeechIndex - paddingBytes);
            int paddedEnd = Math.Min(pcmLength, lastSpeechIndex + paddingBytes);
            int length = (paddedEnd - paddedStart) & ~1;
            if (length >= 8000)
            {
                trimmedAudio = new byte[length];
                Array.Copy(audioBytes, headerOffset + paddedStart, trimmedAudio, 0, length);
            }
        }

        return new VoiceActivityAnalysis(isSpeaking, rms, zcr, durationMs, trimmedAudio);
    }
}
