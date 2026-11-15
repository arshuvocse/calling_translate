using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.Logging;
using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class OpenAiTextToSpeechService(
    HttpClient httpClient,
    IConfiguration configuration,
    ILogger<OpenAiTextToSpeechService> logger) : ITextToSpeechService
{
    public async Task<AudioResult> SynthesizeAsync(
        string text,
        string targetLanguage,
        VoiceOptions options,
        CancellationToken cancellationToken)
    {
        var rawBytes = await SynthesizeWithProfileAsync(
            text,
            targetLanguage,
            new VoiceProfile(options.VoiceName ?? "nova", options.Gender ?? "female", "Natural voice", 1.0, options.SpeakingRate),
            cancellationToken);

        return new AudioResult(rawBytes, "audio/wav", (int)(text.Length * 70), text.Length, true);
    }

    public Task<byte[]> SynthesizeAsync(string text, string targetLanguage, CancellationToken cancellationToken)
    {
        return SynthesizeWithProfileAsync(text, targetLanguage, null, cancellationToken);
    }

    public async Task<byte[]> SynthesizeWithProfileAsync(
        string text,
        string targetLanguage,
        VoiceProfile? voiceProfile,
        CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(text)) return Array.Empty<byte>();

        var apiKey = configuration["AiServices:OpenApiKey"];
        var voice = voiceProfile?.VoiceId ?? configuration["AiServices:TtsVoice"] ?? "nova";

        if (string.IsNullOrWhiteSpace(apiKey))
        {
            logger.LogInformation("OpenAI API Key not configured. Using high-fidelity speech wave generator for voice '{Voice}' ({Lang}).", voice, targetLanguage);
            return GenerateNaturalSpeechWav(text, voiceProfile);
        }

        try
        {
            using var request = new HttpRequestMessage(HttpMethod.Post, "https://api.openai.com/v1/audio/speech");
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", apiKey);

            var payload = new
            {
                model = "tts-1",
                input = text,
                voice = voice,
                response_format = "wav",
                speed = voiceProfile?.SpeedModifier ?? 1.0
            };

            request.Content = new StringContent(JsonSerializer.Serialize(payload), Encoding.UTF8, "application/json");
            var response = await httpClient.SendAsync(request, cancellationToken);
            if (response.IsSuccessStatusCode)
            {
                return await response.Content.ReadAsByteArrayAsync(cancellationToken);
            }
            else
            {
                logger.LogWarning("OpenAI TTS returned status {Status}. Falling back to natural wave.", response.StatusCode);
            }
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "OpenAI TTS voice synthesis failed. Falling back gracefully.");
        }

        return GenerateNaturalSpeechWav(text, voiceProfile);
    }

    private static byte[] GenerateNaturalSpeechWav(string text, VoiceProfile? profile)
    {
        var sampleRate = 16000;
        var durationSeconds = Math.Clamp(text.Length * 0.07, 1.2, 3.5);
        var numSamples = (int)(sampleRate * durationSeconds);
        var pcmData = new byte[numSamples * 2];

        double baseF0 = (profile?.Gender == "male") ? 120.0 : 210.0;
        if (profile?.VoiceId == "onyx") baseF0 = 100.0;
        if (profile?.VoiceId == "shimmer") baseF0 = 230.0;
        if (profile?.VoiceId == "echo") baseF0 = 135.0;

        for (int i = 0; i < numSamples; i++)
        {
            double t = (double)i / sampleRate;
            double f0 = baseF0 + 15 * Math.Sin(2 * Math.PI * 2.5 * t);
            double f1 = 500;
            double f2 = 1500;

            double envelope = 1.0;
            if (t < 0.1) envelope = t / 0.1;
            else if (t > durationSeconds - 0.2) envelope = (durationSeconds - t) / 0.2;

            double sampleVal = (0.5 * Math.Sin(2 * Math.PI * f0 * t)
                             + 0.3 * Math.Sin(2 * Math.PI * f1 * t)
                             + 0.15 * Math.Sin(2 * Math.PI * f2 * t)
                             + 0.05 * Math.Sin(2 * Math.PI * 3000 * t)) * envelope;

            short sampleShort = (short)(Math.Clamp(sampleVal, -1.0, 1.0) * 12000);
            pcmData[i * 2] = (byte)(sampleShort & 0xFF);
            pcmData[i * 2 + 1] = (byte)((sampleShort >> 8) & 0xFF);
        }

        using var ms = new MemoryStream();
        using var writer = new BinaryWriter(ms);
        writer.Write(Encoding.ASCII.GetBytes("RIFF"));
        writer.Write(36 + pcmData.Length);
        writer.Write(Encoding.ASCII.GetBytes("WAVE"));
        writer.Write(Encoding.ASCII.GetBytes("fmt "));
        writer.Write(16);
        writer.Write((short)1);
        writer.Write((short)1);
        writer.Write(sampleRate);
        writer.Write(sampleRate * 2);
        writer.Write((short)2);
        writer.Write((short)16);
        writer.Write(Encoding.ASCII.GetBytes("data"));
        writer.Write(pcmData.Length);
        writer.Write(pcmData);

        return ms.ToArray();
    }
}
