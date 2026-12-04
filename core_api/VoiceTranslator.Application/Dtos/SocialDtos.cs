namespace VoiceTranslator.Application.Dtos;

public record SocialUserProfileDto(
    Guid Id,
    string DisplayName,
    string Email,
    string PreferredSourceLanguage,
    string PreferredTargetLanguage,
    string? AvatarUrl,
    string? CoverPhotoUrl,
    string? Bio,
    string? Country,
    string? Username,
    bool IsVerified,
    int FollowersCount,
    int FollowingCount,
    int FriendsCount,
    int PostsCount,
    int VideosCount,
    int LiveStreamsCount,
    bool IsFollowing,
    bool IsFriend,
    string FriendRequestStatus,
    DateTimeOffset CreatedAt,
    string? Profession = null,
    string? Company = null,
    string? SkillsJson = null,
    string? WebsiteUrl = null,
    string? SocialLinksJson = null,
    bool IsPrivateProfile = false,
    string AllowDirectMessages = "Everyone",
    bool ShowOnlineStatus = true,
    bool ShowLastSeen = true
);

public record UpdateUserProfileRequest(
    string? DisplayName,
    string? Bio,
    string? Country,
    string? Username,
    string? AvatarUrl,
    string? CoverPhotoUrl,
    string? PreferredSourceLanguage,
    string? PreferredTargetLanguage,
    string? Profession = null,
    string? Company = null,
    string? SkillsJson = null,
    string? WebsiteUrl = null,
    string? SocialLinksJson = null,
    bool? IsPrivateProfile = null,
    string? AllowDirectMessages = null,
    bool? ShowOnlineStatus = null,
    bool? ShowLastSeen = null
);

public record CheckUsernameRequest(string Username);
public record CheckUsernameResponse(bool IsAvailable, string NormalizedUsername, string? Reason);
public record UsernameHistoryDto(Guid Id, string OldUsername, string NewUsername, DateTimeOffset ChangedAt);

public record ChannelDto(
    Guid Id,
    Guid UserId,
    string Name,
    string Handle,
    string? Description,
    string? AvatarUrl,
    string? CoverPhotoUrl,
    string Category,
    string? WebsiteUrl,
    string? SocialLinksJson,
    string? ContactEmail,
    bool IsVerified,
    int SubscribersCount,
    int VideosCount,
    int ShortsCount,
    int LiveCount,
    bool IsSubscribed,
    DateTime CreatedAt
);

public record CreateChannelDto(
    string Name,
    string? Handle,
    string? Description,
    string? AvatarUrl,
    string? CoverPhotoUrl,
    string? Category,
    string? WebsiteUrl,
    string? ContactEmail
);

public record PostDto(
    Guid Id,
    Guid? ChannelId,
    Guid AuthorId,
    string AuthorName,
    string AuthorAvatar,
    string? ChannelName,
    string? ChannelHandle,
    string? ChannelAvatar,
    string Content,
    string? ImageUrl,
    string? MediaUrlsJson,
    string PostType,
    string? PollDataJson,
    string? LocationName,
    string Privacy,
    string? FilterConfig,
    string OriginalLanguage,
    int LikesCount,
    int CommentsCount,
    int SharesCount,
    string? UserReaction,
    bool IsSaved,
    DateTime CreatedAt
)
{
    public int ViewsCount { get; init; } = 0;

    public PostDto(
        Guid Id,
        Guid? ChannelId,
        Guid AuthorId,
        string AuthorName,
        string AuthorAvatar,
        string? ChannelName,
        string? ChannelHandle,
        string? ChannelAvatar,
        string Content,
        string? ImageUrl,
        string? MediaUrlsJson,
        string PostType,
        string? PollDataJson,
        string? LocationName,
        string Privacy,
        string? FilterConfig,
        string OriginalLanguage,
        int LikesCount,
        int CommentsCount,
        int SharesCount,
        string? UserReaction,
        bool IsSaved,
        DateTime CreatedAt,
        int ViewsCount
    ) : this(
        Id,
        ChannelId,
        AuthorId,
        AuthorName,
        AuthorAvatar,
        ChannelName,
        ChannelHandle,
        ChannelAvatar,
        Content,
        ImageUrl,
        MediaUrlsJson,
        PostType,
        PollDataJson,
        LocationName,
        Privacy,
        FilterConfig,
        OriginalLanguage,
        LikesCount,
        CommentsCount,
        SharesCount,
        UserReaction,
        IsSaved,
        CreatedAt)
    {
        this.ViewsCount = ViewsCount;
    }
}

public record CreatePostRequest(
    Guid? ChannelId,
    string Content,
    string? ImageUrl,
    string? MediaUrlsJson,
    string? PostType,
    string? PollDataJson,
    string? LocationName,
    string? Privacy,
    string? FilterConfig,
    string? OriginalLanguage
);

public record PostReactionRequest(string ReactionType);

public record PostCommentDto(
    Guid Id,
    Guid PostId,
    Guid UserId,
    string AuthorName,
    string AuthorAvatar,
    string Content,
    int LikesCount,
    int RepliesCount,
    DateTime CreatedAt,
    List<CommentReplyDto> Replies
);

public record CommentReplyDto(
    Guid Id,
    Guid CommentId,
    Guid UserId,
    string AuthorName,
    string AuthorAvatar,
    string Content,
    int LikesCount,
    DateTime CreatedAt
);

public record AddCommentRequest(string Content);
public record AddReplyRequest(string Content);

public record QuickVideoDto(
    Guid Id,
    Guid AuthorId,
    Guid? ChannelId,
    string AuthorName,
    string AuthorAvatar,
    string? ChannelName,
    string? ChannelHandle,
    string Title,
    string? Description,
    string Category,
    string VideoUrl,
    string ThumbnailUrl,
    string Duration,
    string OriginalLanguage,
    long ViewsCount,
    long LikesCount,
    int CommentsCount,
    int SharesCount,
    bool IsLiked,
    bool IsSaved,
    bool IsFollowing,
    DateTimeOffset CreatedAt
);

public record FullVideoDto(
    Guid Id,
    Guid AuthorId,
    Guid? ChannelId,
    string AuthorName,
    string AuthorAvatar,
    string? ChannelName,
    string? ChannelHandle,
    string Title,
    string? Description,
    string Category,
    string VideoUrl,
    string ThumbnailUrl,
    string Duration,
    string Privacy,
    string OriginalLanguage,
    string? QualityLevelsJson,
    string? CaptionsJson,
    long ViewsCount,
    long LikesCount,
    int CommentsCount,
    int SharesCount,
    bool IsLiked,
    bool IsSaved,
    bool IsSubscribed,
    DateTimeOffset CreatedAt,
    List<FullVideoDto>? RelatedVideos
);

public record LiveStreamDto(
    Guid Id,
    Guid? ChannelId,
    Guid HostUserId,
    string HostName,
    string HostAvatar,
    string? ChannelName,
    string? ChannelAvatar,
    int ChannelSubscribers,
    string Title,
    string? Description,
    string Category,
    string? ThumbnailUrl,
    string StreamKey,
    string Status,
    string Visibility,
    string SpeakingLanguage,
    string? TranslatedLanguagesJson,
    bool EnableChat,
    bool AllowComments,
    bool SaveReplay,
    string? ReplayVideoUrl,
    int ViewersCount,
    int LikesCount,
    DateTime StartedAt,
    DateTime? EndedAt
);

public record StartLiveStreamDto(
    Guid? ChannelId,
    string Title,
    string? Description,
    string? Category,
    string? ThumbnailUrl,
    string? Visibility,
    string? SpeakingLanguage,
    bool EnableChat = true,
    bool AllowComments = true,
    bool SaveReplay = true
);

public record PlaylistDto(
    Guid Id,
    Guid UserId,
    Guid? ChannelId,
    string Name,
    string? Description,
    string Visibility,
    int VideoCount,
    string? CoverThumbnailUrl,
    DateTime CreatedAt,
    List<PlaylistItemDto> Items
);

public record PlaylistItemDto(
    Guid Id,
    Guid VideoId,
    string Title,
    string ThumbnailUrl,
    string Duration,
    string AuthorName,
    int Position,
    DateTime AddedAt
);

public record CreatePlaylistRequest(string Name, string? Description, string? Visibility, Guid? ChannelId);
public record AddPlaylistItemRequest(Guid VideoId);

public record WatchProgressRequest(Guid VideoId, int StartPositionSeconds, int WatchDurationSeconds, bool Completed);

public record WatchHistoryItemDto(
    Guid Id,
    Guid VideoId,
    string Title,
    string ThumbnailUrl,
    string Duration,
    string AuthorName,
    int StartPositionSeconds,
    int WatchDurationSeconds,
    bool Completed,
    DateTime LastWatchedAt
);

public record HomeFeedDto(
    List<LiveStreamDto> LiveNow,
    List<QuickVideoDto> TrendingShorts,
    List<PostDto> FollowingPosts,
    List<PostDto> LatestPosts,
    List<FullVideoDto> RecommendedVideos,
    List<QuickVideoDto> ForYouShorts
);

public record DramaSeriesDto(
    string SeriesName,
    string BannerUrl,
    string CreatorName,
    string? CreatorAvatar,
    int TotalEpisodes,
    List<FullVideoDto> Episodes,
    List<FullVideoDto> RelatedVideos
);

public record SearchResultDto(
    List<SocialUserProfileDto> People,
    List<ChannelDto> Channels,
    List<PostDto> Posts,
    List<QuickVideoDto> Shorts,
    List<FullVideoDto> Videos,
    List<LiveStreamDto> LiveStreams,
    List<string> Hashtags,
    DramaSeriesDto? SeriesResult = null
);

public record NotificationDto(
    Guid Id,
    Guid UserId,
    Guid? ActorUserId,
    string? ActorName,
    string? ActorAvatar,
    string Type,
    string Category,
    string Title,
    string Body,
    string? TargetType,
    Guid? TargetId,
    string? DeepLinkUrl,
    bool IsRead,
    DateTime CreatedAt
);

public record CreateReportRequest(string TargetType, Guid TargetId, string Reason, string? Details);

public record CreatorAnalyticsDto(
    long TotalViews,
    long TotalWatchTimeHours,
    int TotalSubscribers,
    int TotalFollowers,
    long TotalLikes,
    long TotalComments,
    long TotalShares,
    int TotalVideos,
    int TotalShorts,
    int PeakLiveViewers,
    double AverageWatchDurationSeconds,
    List<DailyAnalyticsPoint> DailyTrend
);

public record DailyAnalyticsPoint(string Date, long Views, long WatchTimeMinutes, int SubscribersGained);

public record VideoResolutionDto(string Quality, string Url, int BitrateKbps, string Resolution);

public record VideoTranscodePipelineRequest(Guid VideoId);

public record CameraFilterPresetDto(string Id, string Name, string Category, string MatrixConfigJson, string? Description = null);

public record ReportVideoRequest(string Reason, string? Details = null);

public record LeaderboardEntryDto(
    int Rank,
    Guid CreatorId,
    string Name,
    string? AvatarUrl,
    int Xp,
    string Country,
    string CountryCode,
    string CountryFlag,
    string Badge,
    string SubscribersCount,
    string Category,
    bool IsCurrentUser,
    int RankChange
);

public record CountryTrendingTopicDto(
    string Tag,
    string TopicTitle,
    string Category,
    string Country,
    string CountryCode,
    string CountryFlag,
    long PostCount,
    string FormattedPostCount,
    string TrendBadge,
    string Summary,
    bool IsNationalIssue
);

public record CreatorHubDashboardDto(
    string Country,
    string CountryCode,
    string CountryFlag,
    int UserCountryRank,
    int UserGlobalRank,
    int UserXp,
    string RankWeeklyChange,
    List<LeaderboardEntryDto> CountryLeaderboard,
    List<LeaderboardEntryDto> GlobalLeaderboard,
    List<CountryTrendingTopicDto> CountryTrendingTopics,
    List<string> AvailableCountries
);

public record UserStoryDto(
    Guid Id,
    Guid AuthorId,
    string AuthorName,
    string? AuthorAvatar,
    string MediaUrl,
    string MediaType,
    string? MusicTitle,
    string? MusicArtist,
    string? Caption,
    int DurationSeconds,
    int ViewsCount,
    DateTimeOffset CreatedAt,
    DateTimeOffset ExpiresAt
);

public record CreateStoryRequest(
    string MediaUrl,
    string? MediaType = "image",
    string? MusicTitle = null,
    string? MusicArtist = null,
    string? Caption = null,
    int? DurationSeconds = 5
);

public record UserNoteDto(
    Guid Id,
    Guid UserId,
    string UserName,
    string? UserAvatar,
    string NoteText,
    string? EmojiTag,
    DateTimeOffset CreatedAt,
    DateTimeOffset ExpiresAt
);

public record SetUserNoteRequest(
    string NoteText,
    string? EmojiTag = null
);

public record SetBellPreferenceRequest(
    string BellPreference
);

public record DailyUsageBarDto(
    string DateLabel,
    string IsoDate,
    int Minutes,
    string FormattedDuration,
    bool IsPeak
);

public record TimeSpentSummaryDto(
    int TotalMinutes,
    string FormattedTotal,
    int GrowthPercent,
    int DailyAverageMinutes,
    string FormattedDailyAverage,
    int TodayMinutes,
    int TodayGrowthPercent,
    List<double> TodaySparkline,
    int WeekMinutes,
    int WeekGrowthPercent,
    List<double> WeekSparkline,
    int MonthMinutes,
    int MonthGrowthPercent,
    List<double> MonthSparkline,
    int TotalUsageMinutes,
    string FormattedTotalUsage,
    List<double> TotalSparkline,
    List<DailyUsageBarDto> DailyBars
);

public record StarGiftActivityDto(
    Guid Id,
    string SenderName,
    string SourceType,
    int StarsCount,
    string? GiftName,
    string? GiftIcon,
    int GiftCount,
    decimal EstimatedUsd,
    DateTimeOffset CreatedAt
);

public record StarsDashboardDto(
    int TotalStars,
    int GrowthPercent,
    decimal EstimatedUsd,
    int LiveStars,
    int CommentStars,
    int GiftStars,
    string LevelName,
    int LevelCurrentProgress,
    int LevelTarget,
    List<StarGiftActivityDto> RecentTransactions
);

public record RecentLiveSummaryItemDto(
    Guid Id,
    string Title,
    string Status,
    int DurationMinutes,
    string FormattedDuration,
    int ViewersCount,
    int LikesCount,
    DateTime StartedAt
);

public record LiveSummaryDto(
    int TotalLiveMinutes,
    string FormattedTotalLiveTime,
    int TotalLives,
    int TodayLiveMinutes,
    string FormattedTodayLiveTime,
    int PeakViewers,
    int TotalLiveLikes,
    List<RecentLiveSummaryItemDto> RecentLives
);

public record GiftBreakdownItemDto(
    string GiftName,
    string GiftIcon,
    int TotalCount,
    int TotalStars,
    decimal EstimatedUsd
);

public record GiftsReceivedDto(
    int TotalGifts,
    decimal EstimatedEarningsUsd,
    List<GiftBreakdownItemDto> TopGiftTypes,
    List<StarGiftActivityDto> RecentGifts
);

public record CreatorTopContentItemDto(
    Guid Id,
    string Title,
    string VideoType,
    string ThumbnailUrl,
    long ViewsCount,
    long LikesCount,
    int CommentsCount,
    DateTimeOffset CreatedAt
);

public record ContentPerformanceSummaryDto(
    long TotalViews,
    long TotalLikes,
    int TotalComments,
    long TotalShares,
    int TotalVideos,
    int TotalShorts,
    int Subscribers,
    int Followers,
    double AverageWatchDurationSeconds,
    List<CreatorTopContentItemDto> TopContent
);

public record MonetizationSummaryDto(
    decimal TotalEstimatedEarningsUsd,
    decimal AvailableWalletUsd,
    decimal StarsEarningsUsd,
    decimal GiftsEarningsUsd
);

public record SkayHighCreatorDashboardDto(
    string Timeframe,
    string StarsTimeframe,
    int UnreadNotificationsCount,
    string MotivationalTitle,
    string MotivationalSubtitle,
    TimeSpentSummaryDto TimeSpent,
    StarsDashboardDto Stars,
    LiveSummaryDto LiveSummary,
    GiftsReceivedDto GiftsReceived,
    ContentPerformanceSummaryDto Content,
    MonetizationSummaryDto Monetization
);

public record RecordUsageHeartbeatRequest(int DurationSeconds);

public record RecordStarGiftRequest(
    Guid? CreatorUserId,
    string SourceType,
    int StarsCount,
    string? GiftName = null,
    string? GiftIcon = null,
    int GiftCount = 1,
    Guid? LiveStreamId = null
);
