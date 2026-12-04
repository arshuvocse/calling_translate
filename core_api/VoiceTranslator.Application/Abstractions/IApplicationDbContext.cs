using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Application.Abstractions;

public interface IApplicationDbContext
{
    DbSet<AppUser> Users { get; }
    DbSet<CallSession> CallSessions { get; }
    DbSet<CallParticipant> CallParticipants { get; }
    DbSet<TranslationLog> TranslationLogs { get; }
    DbSet<ChatMessage> ChatMessages { get; }
    DbSet<Space> Spaces { get; }
    DbSet<SpaceMember> SpaceMembers { get; }
    DbSet<Room> Rooms { get; }
    DbSet<RoomParticipant> RoomParticipants { get; }
    DbSet<VideoItem> VideoItems { get; }
    DbSet<VideoComment> VideoComments { get; }
    DbSet<Channel> Channels { get; }
    DbSet<ChannelPost> ChannelPosts { get; }
    DbSet<LiveStream> LiveStreams { get; }

    // Social Platform Collections
    DbSet<UserFollower> UserFollowers { get; }
    DbSet<ChannelSubscriber> ChannelSubscribers { get; }
    DbSet<FriendRequest> FriendRequests { get; }
    DbSet<PostReaction> PostReactions { get; }
    DbSet<PostComment> PostComments { get; }
    DbSet<CommentReply> CommentReplies { get; }
    DbSet<SavedContent> SavedContents { get; }
    DbSet<WatchHistory> WatchHistories { get; }
    DbSet<Playlist> Playlists { get; }
    DbSet<PlaylistItem> PlaylistItems { get; }
    DbSet<Hashtag> Hashtags { get; }
    DbSet<ContentHashtag> ContentHashtags { get; }
    DbSet<NotificationItem> Notifications { get; }
    DbSet<Report> Reports { get; }
    DbSet<BlockedUser> BlockedUsers { get; }
    DbSet<MutedUser> MutedUsers { get; }
    DbSet<CreatorAnalyticsRecord> CreatorAnalytics { get; }
    DbSet<VideoView> VideoViews { get; }
    DbSet<UsernameHistory> UsernameHistories { get; }
    DbSet<ChatGroup> ChatGroups { get; }
    DbSet<ChatGroupMember> ChatGroupMembers { get; }

    // Boost & Advertising System
    DbSet<BoostCampaign> BoostCampaigns { get; }
    DbSet<BoostWallet> BoostWallets { get; }
    DbSet<BoostWalletTransaction> BoostWalletTransactions { get; }

    // International KYC Verification System
    DbSet<KycVerification> KycVerifications { get; }
    DbSet<KycVerificationLog> KycVerificationLogs { get; }

    // Stories & Notes
    DbSet<UserStory> UserStories { get; }
    DbSet<UserNote> UserNotes { get; }

    // Creator Dashboard Usage, Stars & Gifts
    DbSet<CreatorUsageSession> CreatorUsageSessions { get; }
    DbSet<CreatorStarGiftTransaction> CreatorStarGiftTransactions { get; }

    // Marketplace
    DbSet<MarketListing> MarketListings { get; }

    // Live Stream Chat & Guests
    DbSet<LiveStreamChatMessage> LiveStreamChats { get; }
    DbSet<LiveStreamGuest> LiveStreamGuests { get; }

    // SecureDeal Escrow System
    DbSet<SecureDeal> SecureDeals { get; }
    DbSet<DealTransaction> DealTransactions { get; }
    DbSet<DealProposal> DealProposals { get; }

    // Social Pages
    DbSet<SocialPage> SocialPages { get; }
    DbSet<SocialPagePost> SocialPagePosts { get; }
    DbSet<SocialPageAdmin> SocialPageAdmins { get; }
    DbSet<SocialPageFollower> SocialPageFollowers { get; }

    // Marketplace Orders
    DbSet<MarketOrder> MarketOrders { get; }

    // Group Posts
    DbSet<GroupPost> GroupPosts { get; }

    // Story Interactions
    DbSet<StoryReaction> StoryReactions { get; }
    DbSet<StoryReply> StoryReplies { get; }

    // KYC OTP Records
    DbSet<KycOtpRecord> KycOtpRecords { get; }

    Task<int> SaveChangesAsync(CancellationToken cancellationToken = default);
}
