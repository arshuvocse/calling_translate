using Microsoft.Extensions.Logging;
using VoiceTranslator.Application.Abstractions;

namespace VoiceTranslator.Infrastructure.Ai;

public sealed class AiUsageTrackingService(
    ILogger<AiUsageTrackingService> logger,
    IApplicationDbContext? dbContext = null) : IAiUsageTrackingService
{
    public async Task TrackUsageAsync(AiUsageRecord record, CancellationToken cancellationToken = default)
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

        if (dbContext != null && record.UserId != Guid.Empty)
        {
            try
            {
                var today = DateTime.UtcNow.Date;
                var session = dbContext.CreatorUsageSessions
                    .FirstOrDefault(s => s.UserId == record.UserId && s.Date == today);

                var addedSeconds = Math.Max(1, (int)Math.Ceiling(record.LatencyMs / 1000.0));
                if (session == null)
                {
                    var userExists = dbContext.Users.Any(u => u.Id == record.UserId);
                    if (userExists)
                    {
                        dbContext.CreatorUsageSessions.Add(new Domain.Entities.CreatorUsageSession
                        {
                            UserId = record.UserId,
                            Date = today,
                            DurationSeconds = addedSeconds
                        });
                        await dbContext.SaveChangesAsync(cancellationToken);
                    }
                }
                else
                {
                    session.DurationSeconds += addedSeconds;
                    await dbContext.SaveChangesAsync(cancellationToken);
                }
            }
            catch (Exception ex)
            {
                logger.LogDebug(ex, "Skipping AI usage DB telemetry persistence for User={UserId}.", record.UserId);
            }
        }
    }
}
