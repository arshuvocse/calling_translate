using Microsoft.Extensions.Logging;
using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class AiUsageTrackingService(ILogger<AiUsageTrackingService> logger) : IAiUsageTrackingService
{
    public Task TrackUsageAsync(AiUsageRecord record, CancellationToken cancellationToken = default)
    {
        logger.LogInformation(
            "AI_USAGE_TELEMETRY: CallId={CallId}, User={UserId}, Service={Service}, Pair={Src}->{Tgt}, InUnits={InUnits}, OutUnits={OutUnits}, Latency={Latency}ms, Success={Success}, Error={Error}",
            record.CallSessionId,
            record.UserId,
            record.ServiceType,
            record.SourceLanguage,
            record.TargetLanguage,
            record.InputUnits,
            record.OutputUnits,
            record.LatencyMs,
            record.Success,
            record.Error ?? "none");

        return Task.CompletedTask;
    }
}
