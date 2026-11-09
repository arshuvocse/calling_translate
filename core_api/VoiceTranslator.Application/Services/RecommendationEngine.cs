using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Application.Services;

public sealed class RecommendationEngine(IApplicationDbContext dbContext)
{
    public async Task<List<VideoItem>> GetRecommendedVideosAsync(Guid? userId, int limit = 20, CancellationToken ct = default)
    {
        var baseQuery = dbContext.VideoItems
            .AsNoTracking()
            .Include(v => v.Author)
            .Include(v => v.Channel)
            .Where(v => v.VideoType.ToLower() == "full" && v.Privacy.ToLower() == "public");

        if (userId == null || userId == Guid.Empty)
        {
            // Anonymous / Unauthenticated fallback: popular & recent weighted
            return await baseQuery
                .OrderByDescending(v => (v.ViewsCount * 2) + (v.LikesCount * 5))
                .ThenByDescending(v => v.CreatedAt)
                .Take(limit)
                .ToListAsync(ct);
        }

        var uid = userId.Value;

        // 1. Get user's followed creator IDs and subscribed channel IDs
        var followedUserIds = await dbContext.UserFollowers
            .Where(f => f.FollowerUserId == uid)
            .Select(f => f.FollowingUserId)
            .ToListAsync(ct);

        var subscribedChannelIds = await dbContext.ChannelSubscribers
            .Where(s => s.SubscriberUserId == uid)
            .Select(s => s.ChannelId)
            .ToListAsync(ct);

        // 2. Get user's preferred language
        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == uid, ct);
        var prefLang = user?.PreferredSourceLanguage ?? "bn";

        // 3. Get categories user has frequently watched
        var watchedCategoryAffinity = await dbContext.WatchHistories
            .Where(w => w.UserId == uid)
            .Include(w => w.Video)
            .Where(w => w.Video != null)
            .GroupBy(w => w.Video!.Category)
            .Select(g => new { Category = g.Key, Count = g.Count() })
            .OrderByDescending(x => x.Count)
            .Take(3)
            .Select(x => x.Category.ToLower())
            .ToListAsync(ct);

        var allCandidates = await baseQuery
            .OrderByDescending(v => v.CreatedAt)
            .Take(100)
            .ToListAsync(ct);

        // 4. Calculate weighted score per video
        var scoredVideos = allCandidates.Select(v =>
        {
            double score = 0;

            // Followed author / Subscribed channel boost (+50 pts)
            if (followedUserIds.Contains(v.AuthorId)) score += 50;
            if (v.ChannelId.HasValue && subscribedChannelIds.Contains(v.ChannelId.Value)) score += 60;

            // Category affinity boost (+30 pts)
            if (watchedCategoryAffinity.Contains(v.Category.ToLower())) score += 30;

            // Language match boost (+20 pts)
            if (string.Equals(v.OriginalLanguage, prefLang, StringComparison.OrdinalIgnoreCase)) score += 20;

            // Engagement metric signals
            score += Math.Log(Math.Max(1, v.ViewsCount)) * 3;
            score += Math.Log(Math.Max(1, v.LikesCount)) * 5;

            // Recency freshness decay (newer videos get a bump)
            var hoursOld = (DateTimeOffset.UtcNow - v.CreatedAt).TotalHours;
            score += Math.Max(0, 48 - (hoursOld * 0.5));

            return new { Video = v, Score = score };
        })
        .OrderByDescending(x => x.Score)
        .Select(x => x.Video)
        .Take(limit)
        .ToList();

        return scoredVideos;
    }

    public async Task<List<VideoItem>> GetRecommendedShortsAsync(Guid? userId, int limit = 20, CancellationToken ct = default)
    {
        var baseQuery = dbContext.VideoItems
            .AsNoTracking()
            .Include(v => v.Author)
            .Include(v => v.Channel)
            .Where(v => v.VideoType.ToLower() == "quick" && v.Privacy.ToLower() == "public");

        return await baseQuery
            .OrderByDescending(v => (v.LikesCount * 4) + (v.ViewsCount * 1))
            .ThenByDescending(v => v.CreatedAt)
            .Take(limit)
            .ToListAsync(ct);
    }
}
