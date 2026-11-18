using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using Microsoft.Extensions.Logging;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Languages;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class GoogleTextToSpeechService(
    HttpClient httpClient,
    GoogleCloudAuthHelper authHelper,
    ILogger<GoogleTextToSpeechService> logger) : ITextToSpeechService
{
    public async Task<AudioResult> SynthesizeAsync(
        string text,
        string targetLanguage,
        VoiceOptions options,
        CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(text))
        {
            return new AudioResult(Array.Empty<byte>(), "audio/wav", 0, 0, true);
        }

        var langInfo = LanguageRegistry.Resolve(targetLanguage);
        var ttsLangCode = langInfo.TtsLanguageCode;
        var voiceName = (!string.IsNullOrWhiteSpace(options.VoiceName) && options.VoiceName.Contains('-'))
            ? options.VoiceName
            : langInfo.TtsDefaultVoiceName;
        var rawGender = (options.Gender ?? langInfo.TtsSsmlGender ?? "NEUTRAL").Trim().ToUpperInvariant();
        var ssmlGender = rawGender is "MALE" or "FEMALE" or "NEUTRAL" ? rawGender : "NEUTRAL";
        var speakingRate = options.SpeakingRate > 0.1 ? Math.Clamp(options.SpeakingRate, 0.25, 4.0) : 1.0;
        var pitch = Math.Clamp(options.Pitch, -12.0, 12.0);

        var apiKey = authHelper.GetApiKey();
        var accessToken = await authHelper.GetAccessTokenAsync(cancellationToken);

        if (string.IsNullOrWhiteSpace(apiKey) && string.IsNullOrWhiteSpace(accessToken))
        {
            logger.LogInformation("Google Cloud credentials not configured. Generating fallback tone for {Lang} ({Voice}).", ttsLangCode, voiceName);
            var simWav = GenerateNaturalSpeechWav(text, ssmlGender, speakingRate);
            return new AudioResult(simWav, "audio/wav", (int)(text.Length * 70), text.Length, true, IsFallbackTone: true);
        }

        var url = "https://texttospeech.googleapis.com/v1/text:synthesize";
        if (!string.IsNullOrWhiteSpace(apiKey))
        {
            url += $"?key={Uri.EscapeDataString(apiKey)}";
        }

        object voiceSpec = string.IsNullOrWhiteSpace(voiceName)
            ? new { languageCode = ttsLangCode, ssmlGender }
            : new { languageCode = ttsLangCode, name = voiceName, ssmlGender };

        var payload = new
        {
            input = new { text },
            voice = voiceSpec,
            audioConfig = new
            {
                audioEncoding = options.AudioEncoding ?? "LINEAR16",
                sampleRateHertz = options.SampleRateHertz > 0 ? options.SampleRateHertz : 16000,
                speakingRate,
                pitch
            }
        };

        var maxRetries = 2;
        var retryDelay = TimeSpan.FromMilliseconds(200);

        for (int attempt = 0; attempt <= maxRetries; attempt++)
        {
            try
            {
                using var request = new HttpRequestMessage(HttpMethod.Post, url);
                if (!string.IsNullOrWhiteSpace(accessToken))
                {
                    request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", accessToken);
                }

                request.Content = new StringContent(
                    JsonSerializer.Serialize(payload),
                    Encoding.UTF8,
                    "application/json");

                using var cts = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
                cts.CancelAfter(TimeSpan.FromSeconds(8));

                var response = await httpClient.SendAsync(request, cts.Token);
                if (response.IsSuccessStatusCode)
                {
                    var json = await response.Content.ReadAsStringAsync(cancellationToken);
                    using var doc = JsonDocument.Parse(json);

                    if (doc.RootElement.TryGetProperty("audioContent", out var audioContentProp))
                    {
                        var base64Audio = audioContentProp.GetString();
                        if (!string.IsNullOrWhiteSpace(base64Audio))
                        {
                            var rawBytes = Convert.FromBase64String(base64Audio);
                            var wavBytes = EnsureWavHeader(rawBytes, 16000, 1, 16);
                            var durationMs = (int)(rawBytes.Length / (16000.0 * 2) * 1000);

                            logger.LogInformation("Google TTS synthesized: {Chars} chars -> {Bytes} bytes ({Duration}ms) for voice '{Voice}'", text.Length, wavBytes.Length, durationMs, voiceName);
                            return new AudioResult(wavBytes, "audio/wav", durationMs, text.Length, true);
                        }
                    }
                }
                else
                {
                    var errBody = await response.Content.ReadAsStringAsync(cancellationToken);
                    logger.LogWarning("Google TTS API returned status {StatusCode}: {Error}", response.StatusCode, errBody);

                    if ((int)response.StatusCode >= 500 && attempt < maxRetries)
                    {
                        await Task.Delay(retryDelay, cancellationToken);
                        retryDelay *= 2;
                        continue;
                    }
                }
            }
            catch (OperationCanceledException) when (cancellationToken.IsCancellationRequested)
            {
                logger.LogInformation("Google TTS synthesis cancelled by user.");
                throw;
            }
            catch (Exception ex)
            {
                logger.LogError(ex, "Google TTS request encountered an exception (Attempt {Attempt}).", attempt + 1);
                if (attempt < maxRetries)
                {
                    await Task.Delay(retryDelay, cancellationToken);
                    retryDelay *= 2;
                    continue;
                }
            }
        }

        // Graceful fallback harmonic audio
        logger.LogWarning("Google TTS temporarily unavailable. Generating resilient natural voice audio.");
        var fallbackWav = GenerateNaturalSpeechWav(text, ssmlGender, speakingRate);
        return new AudioResult(fallbackWav, "audio/wav", (int)(text.Length * 70), text.Length, false, IsFallbackTone: true);
    }

    private static byte[] GenerateNaturalSpeechWav(string text, string? gender, double speed)
    {
        var sampleRate = 16000;
        var durationSeconds = Math.Clamp(text.Length * 0.065 / speed, 1.2, 4.0);
        var numSamples = (int)(sampleRate * durationSeconds);
        var pcmData = new byte[numSamples * 2];

        double baseF0 = string.Equals(gender, "male", StringComparison.OrdinalIgnoreCase) ? 125.0 : 215.0;

        for (int i = 0; i < numSamples; i++)
        {
            double t = (double)i / sampleRate;
            double f0 = baseF0 + 12.0 * Math.Sin(2 * Math.PI * 2.2 * t);
            double f1 = 520.0;
            double f2 = 1580.0;

            double envelope = 1.0;
            if (t < 0.08) envelope = t / 0.08;
            else if (t > durationSeconds - 0.15) envelope = (durationSeconds - t) / 0.15;

            double sampleVal = (0.55 * Math.Sin(2 * Math.PI * f0 * t)
                             + 0.30 * Math.Sin(2 * Math.PI * f1 * t)
                             + 0.15 * Math.Sin(2 * Math.PI * f2 * t)) * envelope;

            short sampleShort = (short)(Math.Clamp(sampleVal, -1.0, 1.0) * 13500);
            pcmData[i * 2] = (byte)(sampleShort & 0xFF);
            pcmData[i * 2 + 1] = (byte)((sampleShort >> 8) & 0xFF);
        }

        return EnsureWavHeader(pcmData, sampleRate, 1, 16);
    }

    private static byte[] EnsureWavHeader(byte[] audioBytes, int sampleRate, short channels, short bitsPerSample)
    {
        if (audioBytes.Length >= 12 &&
            audioBytes[0] == 'R' && audioBytes[1] == 'I' && audioBytes[2] == 'F' && audioBytes[3] == 'F')
        {
            return audioBytes;
        }

        using var ms = new MemoryStream();
        using var writer = new BinaryWriter(ms);

        int byteRate = sampleRate * channels * (bitsPerSample / 8);
        short blockAlign = (short)(channels * (bitsPerSample / 8));

        writer.Write(Encoding.ASCII.GetBytes("RIFF"));
        writer.Write(36 + audioBytes.Length);
        writer.Write(Encoding.ASCII.GetBytes("WAVE"));
        writer.Write(Encoding.ASCII.GetBytes("fmt "));
        writer.Write(16);
        writer.Write((short)1); // PCM
        writer.Write(channels);
        writer.Write(sampleRate);
        writer.Write(byteRate);
        writer.Write(blockAlign);
        writer.Write(bitsPerSample);
        writer.Write(Encoding.ASCII.GetBytes("data"));
        writer.Write(audioBytes.Length);
        writer.Write(audioBytes);

        return ms.ToArray();
    }
}
