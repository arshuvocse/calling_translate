using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Infrastructure.Persistence;

public sealed class ApplicationDbContext(DbContextOptions<ApplicationDbContext> options)
    : DbContext(options), IApplicationDbContext
{
    public DbSet<AppUser> Users => Set<AppUser>();
    public DbSet<CallSession> CallSessions => Set<CallSession>();
    public DbSet<CallParticipant> CallParticipants => Set<CallParticipant>();
    public DbSet<TranslationLog> TranslationLogs => Set<TranslationLog>();
    public DbSet<ChatMessage> ChatMessages => Set<ChatMessage>();
    public DbSet<Space> Spaces => Set<Space>();
    public DbSet<SpaceMember> SpaceMembers => Set<SpaceMember>();
    public DbSet<Room> Rooms => Set<Room>();
    public DbSet<RoomParticipant> RoomParticipants => Set<RoomParticipant>();
    public DbSet<VideoItem> VideoItems => Set<VideoItem>();
    public DbSet<VideoComment> VideoComments => Set<VideoComment>();
    public DbSet<Channel> Channels => Set<Channel>();
    public DbSet<ChannelPost> ChannelPosts => Set<ChannelPost>();
    public DbSet<LiveStream> LiveStreams => Set<LiveStream>();

    // New Social Media Collections
    public DbSet<UserFollower> UserFollowers => Set<UserFollower>();
    public DbSet<ChannelSubscriber> ChannelSubscribers => Set<ChannelSubscriber>();
    public DbSet<FriendRequest> FriendRequests => Set<FriendRequest>();
    public DbSet<PostReaction> PostReactions => Set<PostReaction>();
    public DbSet<PostComment> PostComments => Set<PostComment>();
    public DbSet<CommentReply> CommentReplies => Set<CommentReply>();
    public DbSet<SavedContent> SavedContents => Set<SavedContent>();
    public DbSet<WatchHistory> WatchHistories => Set<WatchHistory>();
    public DbSet<Playlist> Playlists => Set<Playlist>();
    public DbSet<PlaylistItem> PlaylistItems => Set<PlaylistItem>();
    public DbSet<Hashtag> Hashtags => Set<Hashtag>();
    public DbSet<ContentHashtag> ContentHashtags => Set<ContentHashtag>();
    public DbSet<NotificationItem> Notifications => Set<NotificationItem>();
    public DbSet<Report> Reports => Set<Report>();
    public DbSet<BlockedUser> BlockedUsers => Set<BlockedUser>();
    public DbSet<MutedUser> MutedUsers => Set<MutedUser>();
    public DbSet<CreatorAnalyticsRecord> CreatorAnalytics => Set<CreatorAnalyticsRecord>();
    public DbSet<VideoView> VideoViews => Set<VideoView>();
    public DbSet<UsernameHistory> UsernameHistories => Set<UsernameHistory>();
    public DbSet<ChatGroup> ChatGroups => Set<ChatGroup>();
    public DbSet<ChatGroupMember> ChatGroupMembers => Set<ChatGroupMember>();

    // Boost & Advertising System
    public DbSet<BoostCampaign> BoostCampaigns => Set<BoostCampaign>();
    public DbSet<BoostWallet> BoostWallets => Set<BoostWallet>();
    public DbSet<BoostWalletTransaction> BoostWalletTransactions => Set<BoostWalletTransaction>();

    // International KYC Verification System
    public DbSet<KycVerification> KycVerifications => Set<KycVerification>();
    public DbSet<KycVerificationLog> KycVerificationLogs => Set<KycVerificationLog>();

    // Stories & Notes
    public DbSet<UserStory> UserStories => Set<UserStory>();
    public DbSet<UserNote> UserNotes => Set<UserNote>();

    // Creator Dashboard Usage, Stars & Gifts
    public DbSet<CreatorUsageSession> CreatorUsageSessions => Set<CreatorUsageSession>();
    public DbSet<CreatorStarGiftTransaction> CreatorStarGiftTransactions => Set<CreatorStarGiftTransaction>();

    // Marketplace
    public DbSet<MarketListing> MarketListings => Set<MarketListing>();

    // Live Stream Chat & Guests
    public DbSet<LiveStreamChatMessage> LiveStreamChats => Set<LiveStreamChatMessage>();
    public DbSet<LiveStreamGuest> LiveStreamGuests => Set<LiveStreamGuest>();

    // SecureDeal Escrow System
    public DbSet<SecureDeal> SecureDeals => Set<SecureDeal>();
    public DbSet<DealTransaction> DealTransactions => Set<DealTransaction>();
    public DbSet<DealProposal> DealProposals => Set<DealProposal>();

    // Social Pages
    public DbSet<SocialPage> SocialPages => Set<SocialPage>();
    public DbSet<SocialPagePost> SocialPagePosts => Set<SocialPagePost>();
    public DbSet<SocialPageAdmin> SocialPageAdmins => Set<SocialPageAdmin>();
    public DbSet<SocialPageFollower> SocialPageFollowers => Set<SocialPageFollower>();

    // Marketplace Orders
    public DbSet<MarketOrder> MarketOrders => Set<MarketOrder>();

    // Group Posts
    public DbSet<GroupPost> GroupPosts => Set<GroupPost>();

    // Story Interactions
    public DbSet<StoryReaction> StoryReactions => Set<StoryReaction>();
    public DbSet<StoryReply> StoryReplies => Set<StoryReply>();

    // KYC OTP Records
    public DbSet<KycOtpRecord> KycOtpRecords => Set<KycOtpRecord>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<AppUser>(entity =>
        {
            entity.ToTable("tbltrans_Users");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => x.Email).IsUnique();
            entity.HasIndex(x => x.NormalizedUsername).IsUnique();
            entity.HasIndex(x => x.PhoneNumber).IsUnique().HasFilter("[PhoneNumber] IS NOT NULL AND [PhoneNumber] <> ''");
            entity.Property(x => x.DisplayName).HasMaxLength(120).IsRequired();
            entity.Property(x => x.Email).HasMaxLength(180).IsRequired();
            entity.Property(x => x.PhoneNumber).HasMaxLength(32);
            entity.Property(x => x.PasswordHash).HasMaxLength(500).IsRequired();
            entity.Property(x => x.PreferredSourceLanguage).HasMaxLength(12).IsRequired();
            entity.Property(x => x.PreferredTargetLanguage).HasMaxLength(12).IsRequired();
            entity.Property(x => x.Country).HasMaxLength(100);
            entity.Property(x => x.Username).HasMaxLength(100);
            entity.Property(x => x.NormalizedUsername).HasMaxLength(100);
            entity.Property(x => x.Profession).HasMaxLength(150);
            entity.Property(x => x.Company).HasMaxLength(150);
            entity.Property(x => x.WebsiteUrl).HasMaxLength(500);
            entity.Property(x => x.AllowDirectMessages).HasMaxLength(32).HasDefaultValue("Everyone");
            entity.HasMany(x => x.UsernameHistories).WithOne(x => x.User).HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<UsernameHistory>(entity =>
        {
            entity.ToTable("tbltrans_UsernameHistory");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.OldUsername).HasMaxLength(100).IsRequired();
            entity.Property(x => x.NewUsername).HasMaxLength(100).IsRequired();
            entity.HasIndex(x => new { x.UserId, x.ChangedAt });
        });

        modelBuilder.Entity<CallSession>(entity =>
        {
            entity.ToTable("tbltrans_CallSessions");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Status).HasMaxLength(32).IsRequired();
        });

        modelBuilder.Entity<CallParticipant>(entity =>
        {
            entity.ToTable("tbltrans_CallParticipants");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.SourceLanguage).HasMaxLength(12).IsRequired();
            entity.Property(x => x.TargetLanguage).HasMaxLength(12).IsRequired();
            entity.HasOne(x => x.CallSession).WithMany(x => x.Participants).HasForeignKey(x => x.CallSessionId);
            entity.HasOne(x => x.User).WithMany(x => x.CallParticipants).HasForeignKey(x => x.UserId);
        });

        modelBuilder.Entity<TranslationLog>(entity =>
        {
            entity.ToTable("tbltrans_TranslationLogs");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.SourceLanguage).HasMaxLength(12).IsRequired();
            entity.Property(x => x.TargetLanguage).HasMaxLength(12).IsRequired();
            entity.Property(x => x.SourceText).HasMaxLength(4000).IsRequired();
            entity.Property(x => x.TranslatedText).HasMaxLength(4000).IsRequired();
            entity.HasOne(x => x.CallSession).WithMany(x => x.TranslationLogs).HasForeignKey(x => x.CallSessionId);
        });

        modelBuilder.Entity<ChatMessage>(entity =>
        {
            entity.ToTable("tbltrans_ChatMessages");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Message).HasMaxLength(4000).IsRequired();
            entity.Property(x => x.MessageType).HasMaxLength(32).IsRequired();
            entity.Property(x => x.RecipientPhone).HasMaxLength(32);
            entity.Property(x => x.ClientMessageId).HasMaxLength(64);
            entity.Property(x => x.DeliveryStatus).HasMaxLength(20).HasDefaultValue("Sent");
            entity.Property(x => x.FileName).HasMaxLength(250);
            entity.HasIndex(x => new { x.SenderUserId, x.RecipientUserId, x.CreatedAt });
            entity.HasIndex(x => new { x.RecipientUserId, x.SenderUserId, x.CreatedAt });
            entity.HasIndex(x => new { x.SenderUserId, x.RecipientPhone, x.CreatedAt });
            entity.HasIndex(x => new { x.SenderUserId, x.ClientMessageId });
            entity.HasIndex(x => new { x.GroupId, x.CreatedAt });
            entity.HasOne(x => x.SenderUser)
                .WithMany(x => x.SentChatMessages)
                .HasForeignKey(x => x.SenderUserId)
                .OnDelete(DeleteBehavior.Restrict);
            entity.HasOne(x => x.RecipientUser)
                .WithMany(x => x.ReceivedChatMessages)
                .HasForeignKey(x => x.RecipientUserId)
                .IsRequired(false)
                .OnDelete(DeleteBehavior.Restrict);
            entity.HasOne(x => x.Group)
                .WithMany(x => x.Messages)
                .HasForeignKey(x => x.GroupId)
                .OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<ChatGroup>(entity =>
        {
            entity.ToTable("tbltrans_ChatGroups");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Name).HasMaxLength(150).IsRequired();
            entity.Property(x => x.Description).HasMaxLength(500);
            entity.Property(x => x.InviteCode).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => x.InviteCode).IsUnique();
            entity.HasMany(x => x.Members).WithOne(x => x.Group).HasForeignKey(x => x.GroupId).OnDelete(DeleteBehavior.Cascade);
            entity.HasMany(x => x.Messages).WithOne(x => x.Group).HasForeignKey(x => x.GroupId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<ChatGroupMember>(entity =>
        {
            entity.ToTable("tbltrans_ChatGroupMembers");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Role).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.GroupId, x.UserId }).IsUnique();
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<Space>(entity =>
        {
            entity.ToTable("tbltrans_Spaces");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Name).HasMaxLength(150).IsRequired();
            entity.Property(x => x.Code).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => x.Code).IsUnique();
        });

        modelBuilder.Entity<SpaceMember>(entity =>
        {
            entity.ToTable("tbltrans_SpaceMembers");
            entity.HasKey(x => x.Id);
            entity.HasOne(x => x.Space).WithMany(x => x.Members).HasForeignKey(x => x.SpaceId);
        });

        modelBuilder.Entity<Room>(entity =>
        {
            entity.ToTable("tbltrans_Rooms");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Name).HasMaxLength(150).IsRequired();
            entity.Property(x => x.RoomType).HasMaxLength(32).IsRequired();
            entity.Property(x => x.MeetingCode).HasMaxLength(32);
        });

        modelBuilder.Entity<RoomParticipant>(entity =>
        {
            entity.ToTable("tbltrans_RoomParticipants");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Role).HasMaxLength(32).IsRequired().HasDefaultValue("Participant");
            entity.HasOne(x => x.Room).WithMany(x => x.Participants).HasForeignKey(x => x.RoomId);
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        });


        modelBuilder.Entity<Channel>(entity =>
        {
            entity.ToTable("tbltrans_Channels");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Name).HasMaxLength(150).IsRequired();
            entity.Property(x => x.Handle).HasMaxLength(100).IsRequired();
            entity.Property(x => x.Category).HasMaxLength(64).IsRequired();
            entity.HasIndex(x => x.Handle).IsUnique();
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<ChannelPost>(entity =>
        {
            entity.ToTable("tbltrans_ChannelPosts");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Content).HasMaxLength(4000).IsRequired();
            entity.Property(x => x.PostType).HasMaxLength(32).IsRequired();
            entity.Property(x => x.Privacy).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => x.CreatedAt);
            entity.HasOne(x => x.Channel).WithMany().HasForeignKey(x => x.ChannelId).OnDelete(DeleteBehavior.SetNull);
            entity.HasOne(x => x.Author).WithMany().HasForeignKey(x => x.AuthorId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<VideoItem>(entity =>
        {
            entity.ToTable("tbltrans_VideoItems");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Title).HasMaxLength(250).IsRequired();
            entity.Property(x => x.VideoType).HasMaxLength(32).IsRequired();
            entity.Property(x => x.Category).HasMaxLength(64).IsRequired();
            entity.Property(x => x.Privacy).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.VideoType, x.CreatedAt });
            entity.HasOne(x => x.Author).WithMany().HasForeignKey(x => x.AuthorId).OnDelete(DeleteBehavior.Restrict);
            entity.HasOne(x => x.Channel).WithMany().HasForeignKey(x => x.ChannelId).OnDelete(DeleteBehavior.SetNull);
        });

        modelBuilder.Entity<VideoComment>(entity =>
        {
            entity.ToTable("tbltrans_VideoComments");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.CommentText).HasMaxLength(1000).IsRequired();
            entity.HasIndex(x => x.ParentCommentId);
            entity.HasOne(x => x.Video).WithMany(x => x.Comments).HasForeignKey(x => x.VideoId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
            entity.HasOne(x => x.ParentComment).WithMany(x => x.Replies).HasForeignKey(x => x.ParentCommentId).OnDelete(DeleteBehavior.NoAction);
        });

        modelBuilder.Entity<LiveStream>(entity =>
        {
            entity.ToTable("tbltrans_LiveStreams");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Title).HasMaxLength(250).IsRequired();
            entity.Property(x => x.Status).HasMaxLength(32).IsRequired();
            entity.Property(x => x.Visibility).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.Status, x.StartedAt });
            entity.HasOne(x => x.Channel).WithMany().HasForeignKey(x => x.ChannelId).OnDelete(DeleteBehavior.SetNull);
            entity.HasOne(x => x.HostUser).WithMany().HasForeignKey(x => x.HostUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<UserFollower>(entity =>
        {
            entity.ToTable("tbltrans_UserFollowers");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.FollowerUserId, x.FollowingUserId }).IsUnique();
            entity.HasOne(x => x.FollowerUser).WithMany().HasForeignKey(x => x.FollowerUserId).OnDelete(DeleteBehavior.Restrict);
            entity.HasOne(x => x.FollowingUser).WithMany().HasForeignKey(x => x.FollowingUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<ChannelSubscriber>(entity =>
        {
            entity.ToTable("tbltrans_ChannelSubscribers");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.BellPreference).HasMaxLength(20).HasDefaultValue("All");
            entity.HasIndex(x => new { x.ChannelId, x.SubscriberUserId }).IsUnique();
            entity.HasOne(x => x.Channel).WithMany().HasForeignKey(x => x.ChannelId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.SubscriberUser).WithMany().HasForeignKey(x => x.SubscriberUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<FriendRequest>(entity =>
        {
            entity.ToTable("tbltrans_FriendRequests");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.SenderUserId, x.ReceiverUserId });
            entity.Property(x => x.Status).HasMaxLength(32).IsRequired();
            entity.HasOne(x => x.SenderUser).WithMany().HasForeignKey(x => x.SenderUserId).OnDelete(DeleteBehavior.Restrict);
            entity.HasOne(x => x.ReceiverUser).WithMany().HasForeignKey(x => x.ReceiverUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<PostReaction>(entity =>
        {
            entity.ToTable("tbltrans_PostReactions");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.PostId, x.UserId }).IsUnique();
            entity.Property(x => x.ReactionType).HasMaxLength(32).IsRequired();
            entity.HasOne(x => x.Post).WithMany(x => x.Reactions).HasForeignKey(x => x.PostId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<PostComment>(entity =>
        {
            entity.ToTable("tbltrans_PostComments");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Content).HasMaxLength(2000).IsRequired();
            entity.HasIndex(x => new { x.PostId, x.CreatedAt });
            entity.HasOne(x => x.Post).WithMany(x => x.Comments).HasForeignKey(x => x.PostId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<CommentReply>(entity =>
        {
            entity.ToTable("tbltrans_CommentReplies");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Content).HasMaxLength(2000).IsRequired();
            entity.HasIndex(x => new { x.CommentId, x.CreatedAt });
            entity.HasOne(x => x.Comment).WithMany(x => x.Replies).HasForeignKey(x => x.CommentId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<SavedContent>(entity =>
        {
            entity.ToTable("tbltrans_SavedContents");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.UserId, x.ContentType, x.ContentId }).IsUnique();
            entity.Property(x => x.ContentType).HasMaxLength(32).IsRequired();
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<WatchHistory>(entity =>
        {
            entity.ToTable("tbltrans_WatchHistory");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.UserId, x.VideoId }).IsUnique();
            entity.HasIndex(x => new { x.UserId, x.LastWatchedAt });
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.Video).WithMany().HasForeignKey(x => x.VideoId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<Playlist>(entity =>
        {
            entity.ToTable("tbltrans_Playlists");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Name).HasMaxLength(150).IsRequired();
            entity.Property(x => x.Visibility).HasMaxLength(32).IsRequired();
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.Channel).WithMany().HasForeignKey(x => x.ChannelId).OnDelete(DeleteBehavior.SetNull);
        });

        modelBuilder.Entity<PlaylistItem>(entity =>
        {
            entity.ToTable("tbltrans_PlaylistItems");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.PlaylistId, x.VideoId }).IsUnique();
            entity.HasOne(x => x.Playlist).WithMany(x => x.Items).HasForeignKey(x => x.PlaylistId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.Video).WithMany().HasForeignKey(x => x.VideoId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<Hashtag>(entity =>
        {
            entity.ToTable("tbltrans_Hashtags");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Tag).HasMaxLength(100).IsRequired();
            entity.HasIndex(x => x.Tag).IsUnique();
            entity.HasIndex(x => x.UsageCount);
        });

        modelBuilder.Entity<ContentHashtag>(entity =>
        {
            entity.ToTable("tbltrans_ContentHashtags");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.HashtagId, x.ContentType, x.ContentId }).IsUnique();
            entity.Property(x => x.ContentType).HasMaxLength(32).IsRequired();
            entity.HasOne(x => x.Hashtag).WithMany().HasForeignKey(x => x.HashtagId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<NotificationItem>(entity =>
        {
            entity.ToTable("tbltrans_Notifications");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Title).HasMaxLength(200).IsRequired();
            entity.Property(x => x.Body).HasMaxLength(1000).IsRequired();
            entity.Property(x => x.Type).HasMaxLength(64).IsRequired();
            entity.Property(x => x.Category).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.UserId, x.CreatedAt });
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.ActorUser).WithMany().HasForeignKey(x => x.ActorUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<Report>(entity =>
        {
            entity.ToTable("tbltrans_Reports");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.TargetType).HasMaxLength(32).IsRequired();
            entity.Property(x => x.Reason).HasMaxLength(64).IsRequired();
            entity.Property(x => x.Status).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.Status, x.CreatedAt });
            entity.HasOne(x => x.ReporterUser).WithMany().HasForeignKey(x => x.ReporterUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<BlockedUser>(entity =>
        {
            entity.ToTable("tbltrans_BlockedUsers");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.UserId, x.BlockedUserId }).IsUnique();
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
            entity.HasOne(x => x.BlockedAppUser).WithMany().HasForeignKey(x => x.BlockedUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<MutedUser>(entity =>
        {
            entity.ToTable("tbltrans_MutedUsers");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.UserId, x.MutedUserId }).IsUnique();
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
            entity.HasOne(x => x.MutedAppUser).WithMany().HasForeignKey(x => x.MutedUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<CreatorAnalyticsRecord>(entity =>
        {
            entity.ToTable("tbltrans_CreatorAnalytics");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.UserId, x.Date });
            entity.HasIndex(x => new { x.ChannelId, x.Date });
        });

        modelBuilder.Entity<VideoView>(entity =>
        {
            entity.ToTable("tbltrans_VideoViews");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.VideoId, x.ViewedAt });
            entity.HasOne(x => x.Video).WithMany().HasForeignKey(x => x.VideoId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<BoostCampaign>(entity =>
        {
            entity.ToTable("tbltrans_BoostCampaigns");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.PostId).HasMaxLength(100).IsRequired();
            entity.Property(x => x.BudgetUsd).HasPrecision(18, 2);
            entity.Property(x => x.SpentUsd).HasPrecision(18, 2);
            entity.Property(x => x.TargetLocation).HasMaxLength(200).IsRequired();
            entity.Property(x => x.TargetGender).HasMaxLength(20).IsRequired();
            entity.Property(x => x.TargetLanguages).HasMaxLength(300).IsRequired();
            entity.Property(x => x.PaymentMethod).HasMaxLength(60).IsRequired();
            entity.Property(x => x.PaymentStatus).HasMaxLength(30).IsRequired();
            entity.Property(x => x.CampaignStatus).HasMaxLength(30).IsRequired();
            entity.HasIndex(x => new { x.UserId, x.CreatedAt });
            entity.HasIndex(x => x.PostId);
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<BoostWallet>(entity =>
        {
            entity.ToTable("tbltrans_BoostWallets");
            entity.HasKey(x => x.UserId);
            entity.Property(x => x.BalanceUsd).HasPrecision(18, 2);
            entity.Property(x => x.TotalDepositedUsd).HasPrecision(18, 2);
            entity.Property(x => x.TotalSpentUsd).HasPrecision(18, 2);
            entity.Property(x => x.Currency).HasMaxLength(10).IsRequired();
            entity.HasOne(x => x.User).WithOne().HasForeignKey<BoostWallet>(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<BoostWalletTransaction>(entity =>
        {
            entity.ToTable("tbltrans_BoostWalletTransactions");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.TransactionType).HasMaxLength(32).IsRequired();
            entity.Property(x => x.AmountUsd).HasPrecision(18, 2);
            entity.Property(x => x.PaymentMethod).HasMaxLength(60).IsRequired();
            entity.Property(x => x.ReferenceId).HasMaxLength(120);
            entity.Property(x => x.Status).HasMaxLength(30).IsRequired();
            entity.Property(x => x.Description).HasMaxLength(500);
            entity.HasIndex(x => new { x.UserId, x.CreatedAt });
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<KycVerification>(entity =>
        {
            entity.ToTable("tbltrans_KycVerifications");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.FullName).HasMaxLength(150).IsRequired();
            entity.Property(x => x.Gender).HasMaxLength(20).IsRequired();
            entity.Property(x => x.Nationality).HasMaxLength(100).IsRequired();
            entity.Property(x => x.DocumentType).HasMaxLength(50).IsRequired();
            entity.Property(x => x.DocumentNumber).HasMaxLength(100);
            entity.Property(x => x.DocumentFrontUrl).HasMaxLength(500);
            entity.Property(x => x.DocumentBackUrl).HasMaxLength(500);
            entity.Property(x => x.FaceSelfieUrl).HasMaxLength(500);
            entity.Property(x => x.VerificationStatus).HasMaxLength(40).IsRequired();
            entity.Property(x => x.VerificationLevel).HasMaxLength(40).IsRequired();
            entity.Property(x => x.RejectionReason).HasMaxLength(500);
            entity.HasIndex(x => new { x.UserId, x.VerificationStatus });
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
            entity.HasMany(x => x.Logs).WithOne(x => x.Kyc).HasForeignKey(x => x.KycId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<KycVerificationLog>(entity =>
        {
            entity.ToTable("tbltrans_KycVerificationLogs");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.StepName).HasMaxLength(100).IsRequired();
            entity.Property(x => x.Status).HasMaxLength(40).IsRequired();
            entity.Property(x => x.Details).HasMaxLength(500);
            entity.HasIndex(x => new { x.KycId, x.CompletedAt });
        });

        modelBuilder.Entity<UserStory>(entity =>
        {
            entity.ToTable("tbltrans_UserStories");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.AuthorName).HasMaxLength(120).IsRequired();
            entity.Property(x => x.AuthorAvatar).HasMaxLength(500);
            entity.Property(x => x.MediaUrl).HasMaxLength(1000).IsRequired();
            entity.Property(x => x.MediaType).HasMaxLength(20).IsRequired();
            entity.Property(x => x.MusicTitle).HasMaxLength(200);
            entity.Property(x => x.MusicArtist).HasMaxLength(200);
            entity.Property(x => x.Caption).HasMaxLength(500);
            entity.HasIndex(x => new { x.AuthorId, x.ExpiresAt });
            entity.HasOne(x => x.Author).WithMany().HasForeignKey(x => x.AuthorId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<UserNote>(entity =>
        {
            entity.ToTable("tbltrans_UserNotes");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.UserName).HasMaxLength(120).IsRequired();
            entity.Property(x => x.UserAvatar).HasMaxLength(500);
            entity.Property(x => x.NoteText).HasMaxLength(120).IsRequired();
            entity.Property(x => x.EmojiTag).HasMaxLength(30);
            entity.HasIndex(x => new { x.UserId, x.ExpiresAt });
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<CreatorUsageSession>(entity =>
        {
            entity.ToTable("tbltrans_CreatorUsageSessions");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.UserId, x.Date }).IsUnique();
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<CreatorStarGiftTransaction>(entity =>
        {
            entity.ToTable("tbltrans_CreatorStarGiftTransactions");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.SenderName).HasMaxLength(150).IsRequired();
            entity.Property(x => x.SourceType).HasMaxLength(32).IsRequired();
            entity.Property(x => x.GiftName).HasMaxLength(100);
            entity.Property(x => x.GiftIcon).HasMaxLength(32);
            entity.Property(x => x.EstimatedUsd).HasPrecision(18, 2);
            entity.HasIndex(x => new { x.CreatorUserId, x.CreatedAt });
            entity.HasOne(x => x.CreatorUser).WithMany().HasForeignKey(x => x.CreatorUserId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<MarketListing>(entity =>
        {
            entity.ToTable("tbltrans_MarketListings");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.SellerName).HasMaxLength(150).IsRequired();
            entity.Property(x => x.SellerAvatar).HasMaxLength(500);
            entity.Property(x => x.Title).HasMaxLength(200).IsRequired();
            entity.Property(x => x.Price).HasPrecision(18, 2);
            entity.Property(x => x.Category).HasMaxLength(100).IsRequired();
            entity.Property(x => x.ListingType).HasMaxLength(32).IsRequired();
            entity.Property(x => x.Condition).HasMaxLength(32).IsRequired();
            entity.Property(x => x.Location).HasMaxLength(120).IsRequired();
            entity.Property(x => x.Description).HasMaxLength(4000).IsRequired();
            entity.Property(x => x.Status).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.Category, x.CreatedAt });
            entity.HasIndex(x => new { x.SellerId, x.CreatedAt });
            entity.HasOne(x => x.Seller).WithMany().HasForeignKey(x => x.SellerId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<LiveStreamChatMessage>(entity =>
        {
            entity.ToTable("tbltrans_LiveStreamChats");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.SenderName).HasMaxLength(150).IsRequired();
            entity.Property(x => x.SenderAvatar).HasMaxLength(500);
            entity.Property(x => x.Message).HasMaxLength(2000).IsRequired();
            entity.HasIndex(x => new { x.LiveStreamId, x.SentAt });
            entity.HasOne(x => x.LiveStream).WithMany().HasForeignKey(x => x.LiveStreamId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.SenderUser).WithMany().HasForeignKey(x => x.SenderUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<LiveStreamGuest>(entity =>
        {
            entity.ToTable("tbltrans_LiveStreamGuests");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.GuestName).HasMaxLength(150).IsRequired();
            entity.Property(x => x.GuestAvatar).HasMaxLength(500);
            entity.Property(x => x.Role).HasMaxLength(32).IsRequired();
            entity.Property(x => x.Status).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.LiveStreamId, x.GuestUserId }).IsUnique();
            entity.HasOne(x => x.LiveStream).WithMany().HasForeignKey(x => x.LiveStreamId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.GuestUser).WithMany().HasForeignKey(x => x.GuestUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<SecureDeal>(entity =>
        {
            entity.ToTable("tbltrans_SecureDeals");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.DealCode).HasMaxLength(32).IsRequired();
            entity.Property(x => x.Title).HasMaxLength(200).IsRequired();
            entity.Property(x => x.Description).HasMaxLength(4000).IsRequired();
            entity.Property(x => x.Category).HasMaxLength(100).IsRequired();
            entity.Property(x => x.UserRole).HasMaxLength(20).IsRequired();
            entity.Property(x => x.CounterpartyName).HasMaxLength(150).IsRequired();
            entity.Property(x => x.CounterpartyAvatar).HasMaxLength(500);
            entity.Property(x => x.Amount).HasPrecision(18, 2);
            entity.Property(x => x.Currency).HasMaxLength(10).IsRequired();
            entity.Property(x => x.Status).HasMaxLength(32).IsRequired();
            entity.Property(x => x.DeliveryProofUrl).HasMaxLength(1000);
            entity.Property(x => x.DeliveryNotes).HasMaxLength(2000);
            entity.Property(x => x.DisputeReason).HasMaxLength(1000);
            entity.HasIndex(x => x.DealCode).IsUnique();
            entity.HasIndex(x => new { x.CreatorUserId, x.CreatedAt });
            entity.HasOne(x => x.CreatorUser).WithMany().HasForeignKey(x => x.CreatorUserId).OnDelete(DeleteBehavior.Restrict);
            entity.HasMany(x => x.Transactions).WithOne(x => x.Deal).HasForeignKey(x => x.DealId).OnDelete(DeleteBehavior.Cascade);
            entity.HasMany(x => x.Proposals).WithOne(x => x.Deal).HasForeignKey(x => x.DealId).OnDelete(DeleteBehavior.SetNull);
        });

        modelBuilder.Entity<DealTransaction>(entity =>
        {
            entity.ToTable("tbltrans_DealTransactions");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Title).HasMaxLength(250).IsRequired();
            entity.Property(x => x.Amount).HasPrecision(18, 2);
            entity.Property(x => x.Currency).HasMaxLength(10).IsRequired();
            entity.Property(x => x.Type).HasMaxLength(32).IsRequired();
            entity.Property(x => x.Status).HasMaxLength(32).IsRequired();
            entity.Property(x => x.ReferenceId).HasMaxLength(120);
            entity.HasIndex(x => new { x.DealId, x.CreatedAt });
            entity.HasIndex(x => new { x.UserId, x.CreatedAt });
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<DealProposal>(entity =>
        {
            entity.ToTable("tbltrans_DealProposals");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.AuthorName).HasMaxLength(150).IsRequired();
            entity.Property(x => x.AuthorAvatar).HasMaxLength(500);
            entity.Property(x => x.Title).HasMaxLength(200).IsRequired();
            entity.Property(x => x.Category).HasMaxLength(100).IsRequired();
            entity.Property(x => x.Budget).HasPrecision(18, 2);
            entity.Property(x => x.Currency).HasMaxLength(10).IsRequired();
            entity.Property(x => x.Description).HasMaxLength(4000).IsRequired();
            entity.Property(x => x.Status).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.Status, x.CreatedAt });
            entity.HasIndex(x => new { x.AuthorUserId, x.CreatedAt });
            entity.HasOne(x => x.AuthorUser).WithMany().HasForeignKey(x => x.AuthorUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<SocialPage>(entity =>
        {
            entity.ToTable("tbltrans_SocialPages");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Name).HasMaxLength(150).IsRequired();
            entity.Property(x => x.Handle).HasMaxLength(100).IsRequired();
            entity.Property(x => x.Category).HasMaxLength(80).IsRequired();
            entity.Property(x => x.Bio).HasMaxLength(1000);
            entity.Property(x => x.AvatarUrl).HasMaxLength(1000);
            entity.Property(x => x.CoverPhotoUrl).HasMaxLength(1000);
            entity.Property(x => x.WebsiteUrl).HasMaxLength(500);
            entity.Property(x => x.Location).HasMaxLength(200);
            entity.HasIndex(x => x.Handle).IsUnique();
            entity.HasIndex(x => new { x.OwnerUserId, x.CreatedAt });
            entity.HasOne(x => x.OwnerUser).WithMany().HasForeignKey(x => x.OwnerUserId).OnDelete(DeleteBehavior.Restrict);
            entity.HasMany(x => x.Posts).WithOne(x => x.Page).HasForeignKey(x => x.PageId).OnDelete(DeleteBehavior.Cascade);
            entity.HasMany(x => x.Admins).WithOne(x => x.Page).HasForeignKey(x => x.PageId).OnDelete(DeleteBehavior.Cascade);
            entity.HasMany(x => x.Followers).WithOne(x => x.Page).HasForeignKey(x => x.PageId).OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<SocialPagePost>(entity =>
        {
            entity.ToTable("tbltrans_SocialPagePosts");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Content).HasMaxLength(4000).IsRequired();
            entity.Property(x => x.PostType).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.PageId, x.CreatedAt });
            entity.HasOne(x => x.AuthorUser).WithMany().HasForeignKey(x => x.AuthorUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<SocialPageAdmin>(entity =>
        {
            entity.ToTable("tbltrans_SocialPageAdmins");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Role).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.PageId, x.UserId }).IsUnique();
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<SocialPageFollower>(entity =>
        {
            entity.ToTable("tbltrans_SocialPageFollowers");
            entity.HasKey(x => x.Id);
            entity.HasIndex(x => new { x.PageId, x.UserId }).IsUnique();
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<MarketOrder>(entity =>
        {
            entity.ToTable("tbltrans_MarketOrders");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.OrderNumber).HasMaxLength(40).IsRequired();
            entity.Property(x => x.UnitPrice).HasPrecision(18, 2);
            entity.Property(x => x.TotalAmount).HasPrecision(18, 2);
            entity.Property(x => x.Currency).HasMaxLength(10).IsRequired();
            entity.Property(x => x.PaymentMethod).HasMaxLength(60).IsRequired();
            entity.Property(x => x.PaymentStatus).HasMaxLength(32).IsRequired();
            entity.Property(x => x.OrderStatus).HasMaxLength(32).IsRequired();
            entity.Property(x => x.ShippingAddress).HasMaxLength(500).IsRequired();
            entity.Property(x => x.ContactPhone).HasMaxLength(32);
            entity.Property(x => x.Notes).HasMaxLength(1000);
            entity.HasIndex(x => x.OrderNumber).IsUnique();
            entity.HasIndex(x => new { x.BuyerId, x.CreatedAt });
            entity.HasIndex(x => new { x.SellerId, x.CreatedAt });
            entity.HasOne(x => x.Listing).WithMany().HasForeignKey(x => x.ListingId).OnDelete(DeleteBehavior.Restrict);
            entity.HasOne(x => x.Buyer).WithMany().HasForeignKey(x => x.BuyerId).OnDelete(DeleteBehavior.Restrict);
            entity.HasOne(x => x.Seller).WithMany().HasForeignKey(x => x.SellerId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<GroupPost>(entity =>
        {
            entity.ToTable("tbltrans_GroupPosts");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Content).HasMaxLength(4000).IsRequired();
            entity.Property(x => x.PostType).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.GroupId, x.CreatedAt });
            entity.HasOne(x => x.Group).WithMany().HasForeignKey(x => x.GroupId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.AuthorUser).WithMany().HasForeignKey(x => x.AuthorUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<StoryReaction>(entity =>
        {
            entity.ToTable("tbltrans_StoryReactions");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.ReactionType).HasMaxLength(32).IsRequired();
            entity.HasIndex(x => new { x.StoryId, x.UserId }).IsUnique();
            entity.HasOne(x => x.Story).WithMany().HasForeignKey(x => x.StoryId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.User).WithMany().HasForeignKey(x => x.UserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<StoryReply>(entity =>
        {
            entity.ToTable("tbltrans_StoryReplies");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Message).HasMaxLength(1000).IsRequired();
            entity.HasIndex(x => new { x.StoryId, x.CreatedAt });
            entity.HasOne(x => x.Story).WithMany().HasForeignKey(x => x.StoryId).OnDelete(DeleteBehavior.Cascade);
            entity.HasOne(x => x.SenderUser).WithMany().HasForeignKey(x => x.SenderUserId).OnDelete(DeleteBehavior.Restrict);
        });

        modelBuilder.Entity<KycOtpRecord>(entity =>
        {
            entity.ToTable("tbltrans_KycOtps");
            entity.HasKey(x => x.Id);
            entity.Property(x => x.Target).HasMaxLength(150).IsRequired();
            entity.Property(x => x.TargetType).HasMaxLength(30).IsRequired();
            entity.Property(x => x.OtpCode).HasMaxLength(10).IsRequired();
            entity.HasIndex(x => new { x.Target, x.TargetType, x.IsVerified });
        });
    }
}
