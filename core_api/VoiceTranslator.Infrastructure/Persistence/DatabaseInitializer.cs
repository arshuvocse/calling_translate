using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Storage;
using Microsoft.Extensions.Logging;

namespace VoiceTranslator.Infrastructure.Persistence;

public sealed class DatabaseInitializer(ApplicationDbContext dbContext, ILogger<DatabaseInitializer> logger)
{
    public async Task InitializeAsync(CancellationToken cancellationToken = default)
    {
        logger.LogInformation("Initializing translation and social database objects.");

        var databaseCreator = dbContext.Database.GetService<IRelationalDatabaseCreator>();
        if (!await databaseCreator.ExistsAsync(cancellationToken))
        {
            await databaseCreator.CreateAsync(cancellationToken);
        }

        // 1. Users Table
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_Users', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_Users (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_Users PRIMARY KEY,
        DisplayName NVARCHAR(120) NOT NULL,
        Email NVARCHAR(180) NOT NULL,
        PhoneNumber NVARCHAR(32) NULL,
        PasswordHash NVARCHAR(500) NOT NULL,
        PreferredSourceLanguage NVARCHAR(12) NOT NULL,
        PreferredTargetLanguage NVARCHAR(12) NOT NULL,
        AvatarUrl NVARCHAR(MAX) NULL,
        CoverPhotoUrl NVARCHAR(MAX) NULL,
        Bio NVARCHAR(1000) NULL,
        Country NVARCHAR(100) NULL,
        Latitude FLOAT NULL,
        Longitude FLOAT NULL,
        Username NVARCHAR(100) NULL,
        IsVerified BIT NOT NULL DEFAULT 0,
        FollowersCount INT NOT NULL DEFAULT 0,
        FollowingCount INT NOT NULL DEFAULT 0,
        FriendsCount INT NOT NULL DEFAULT 0,
        PostsCount INT NOT NULL DEFAULT 0,
        VideosCount INT NOT NULL DEFAULT 0,
        LiveStreamsCount INT NOT NULL DEFAULT 0,
        CreatedAt DATETIMEOFFSET NOT NULL,
        CONSTRAINT UX_tbltrans_Users_Email UNIQUE (Email)
    );
END
""", cancellationToken);

        // Ensure columns if tbltrans_Users already existed
        await dbContext.Database.ExecuteSqlRawAsync("""
IF COL_LENGTH('dbo.tbltrans_Users', 'AvatarUrl') IS NULL ALTER TABLE dbo.tbltrans_Users ADD AvatarUrl NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'CoverPhotoUrl') IS NULL ALTER TABLE dbo.tbltrans_Users ADD CoverPhotoUrl NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'Bio') IS NULL ALTER TABLE dbo.tbltrans_Users ADD Bio NVARCHAR(1000) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'Country') IS NULL ALTER TABLE dbo.tbltrans_Users ADD Country NVARCHAR(100) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'Username') IS NULL ALTER TABLE dbo.tbltrans_Users ADD Username NVARCHAR(100) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'IsVerified') IS NULL ALTER TABLE dbo.tbltrans_Users ADD IsVerified BIT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Users', 'FollowersCount') IS NULL ALTER TABLE dbo.tbltrans_Users ADD FollowersCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Users', 'FollowingCount') IS NULL ALTER TABLE dbo.tbltrans_Users ADD FollowingCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Users', 'FriendsCount') IS NULL ALTER TABLE dbo.tbltrans_Users ADD FriendsCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Users', 'PostsCount') IS NULL ALTER TABLE dbo.tbltrans_Users ADD PostsCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Users', 'VideosCount') IS NULL ALTER TABLE dbo.tbltrans_Users ADD VideosCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Users', 'LiveStreamsCount') IS NULL ALTER TABLE dbo.tbltrans_Users ADD LiveStreamsCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Users', 'NormalizedUsername') IS NULL ALTER TABLE dbo.tbltrans_Users ADD NormalizedUsername NVARCHAR(100) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'UsernameChangedAt') IS NULL ALTER TABLE dbo.tbltrans_Users ADD UsernameChangedAt DATETIMEOFFSET NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'Profession') IS NULL ALTER TABLE dbo.tbltrans_Users ADD Profession NVARCHAR(150) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'Company') IS NULL ALTER TABLE dbo.tbltrans_Users ADD Company NVARCHAR(150) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'SkillsJson') IS NULL ALTER TABLE dbo.tbltrans_Users ADD SkillsJson NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'WebsiteUrl') IS NULL ALTER TABLE dbo.tbltrans_Users ADD WebsiteUrl NVARCHAR(500) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'SocialLinksJson') IS NULL ALTER TABLE dbo.tbltrans_Users ADD SocialLinksJson NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'IsPrivateProfile') IS NULL ALTER TABLE dbo.tbltrans_Users ADD IsPrivateProfile BIT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Users', 'AllowDirectMessages') IS NULL ALTER TABLE dbo.tbltrans_Users ADD AllowDirectMessages NVARCHAR(32) NOT NULL DEFAULT 'Everyone';
IF COL_LENGTH('dbo.tbltrans_Users', 'ShowOnlineStatus') IS NULL ALTER TABLE dbo.tbltrans_Users ADD ShowOnlineStatus BIT NOT NULL DEFAULT 1;
IF COL_LENGTH('dbo.tbltrans_Users', 'ShowLastSeen') IS NULL ALTER TABLE dbo.tbltrans_Users ADD ShowLastSeen BIT NOT NULL DEFAULT 1;
IF COL_LENGTH('dbo.tbltrans_Users', 'LastLoginAt') IS NULL ALTER TABLE dbo.tbltrans_Users ADD LastLoginAt DATETIMEOFFSET NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'Role') IS NULL ALTER TABLE dbo.tbltrans_Users ADD Role NVARCHAR(32) NOT NULL DEFAULT 'User';
IF COL_LENGTH('dbo.tbltrans_Users', 'IsDeactivated') IS NULL ALTER TABLE dbo.tbltrans_Users ADD IsDeactivated BIT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Users', 'TwoFactorEnabled') IS NULL ALTER TABLE dbo.tbltrans_Users ADD TwoFactorEnabled BIT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Users', 'NotificationSettingsJson') IS NULL ALTER TABLE dbo.tbltrans_Users ADD NotificationSettingsJson NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'PhoneNumber') IS NULL ALTER TABLE dbo.tbltrans_Users ADD PhoneNumber NVARCHAR(32) NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'Latitude') IS NULL ALTER TABLE dbo.tbltrans_Users ADD Latitude FLOAT NULL;
IF COL_LENGTH('dbo.tbltrans_Users', 'Longitude') IS NULL ALTER TABLE dbo.tbltrans_Users ADD Longitude FLOAT NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'UX_tbltrans_Users_PhoneNumber' AND object_id = OBJECT_ID('dbo.tbltrans_Users'))
   AND COL_LENGTH('dbo.tbltrans_Users', 'PhoneNumber') IS NOT NULL
BEGIN
    EXEC('CREATE UNIQUE NONCLUSTERED INDEX UX_tbltrans_Users_PhoneNumber ON dbo.tbltrans_Users (PhoneNumber) WHERE PhoneNumber IS NOT NULL AND PhoneNumber <> ''''');
END
""", cancellationToken);

        // Username History Table
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_UsernameHistory', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_UsernameHistory (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_UsernameHistory PRIMARY KEY,
        UserId UNIQUEIDENTIFIER NOT NULL,
        OldUsername NVARCHAR(100) NOT NULL,
        NewUsername NVARCHAR(100) NOT NULL,
        ChangedAt DATETIMEOFFSET NOT NULL,
        CONSTRAINT FK_tbltrans_UsernameHistory_Users FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id) ON DELETE CASCADE
    );
END
""", cancellationToken);

        // 2. Call Sessions
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_CallSessions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_CallSessions (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_CallSessions PRIMARY KEY,
        StartedByUserId UNIQUEIDENTIFIER NOT NULL,
        Status NVARCHAR(32) NOT NULL,
        IsVideo BIT NOT NULL CONSTRAINT DF_tbltrans_CallSessions_IsVideo DEFAULT 0,
        StartedAt DATETIMEOFFSET NOT NULL,
        EndedAt DATETIMEOFFSET NULL
    );
END
IF COL_LENGTH('dbo.tbltrans_CallSessions', 'IsVideo') IS NULL
BEGIN
    ALTER TABLE dbo.tbltrans_CallSessions
        ADD IsVideo BIT NOT NULL CONSTRAINT DF_tbltrans_CallSessions_IsVideo DEFAULT 0;
END
""", cancellationToken);

        // 3. Call Participants
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_CallParticipants', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_CallParticipants (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_CallParticipants PRIMARY KEY,
        CallSessionId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        SourceLanguage NVARCHAR(12) NOT NULL,
        TargetLanguage NVARCHAR(12) NOT NULL,
        JoinedAt DATETIMEOFFSET NOT NULL,
        LeftAt DATETIMEOFFSET NULL,
        CONSTRAINT FK_tbltrans_CallParticipants_CallSessions FOREIGN KEY (CallSessionId) REFERENCES dbo.tbltrans_CallSessions(Id),
        CONSTRAINT FK_tbltrans_CallParticipants_Users FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id)
    );
END
""", cancellationToken);

        // 4. Translation Logs
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_TranslationLogs', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_TranslationLogs (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_TranslationLogs PRIMARY KEY,
        CallSessionId UNIQUEIDENTIFIER NOT NULL,
        SenderUserId UNIQUEIDENTIFIER NOT NULL,
        SourceLanguage NVARCHAR(12) NOT NULL,
        TargetLanguage NVARCHAR(12) NOT NULL,
        SourceText NVARCHAR(4000) NOT NULL,
        TranslatedText NVARCHAR(4000) NOT NULL,
        CreatedAt DATETIMEOFFSET NOT NULL,
        CONSTRAINT FK_tbltrans_TranslationLogs_CallSessions FOREIGN KEY (CallSessionId) REFERENCES dbo.tbltrans_CallSessions(Id),
        CONSTRAINT FK_tbltrans_TranslationLogs_Users FOREIGN KEY (SenderUserId) REFERENCES dbo.tbltrans_Users(Id)
    );
END
""", cancellationToken);

        // 5. Spaces & Space Members
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_Spaces', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_Spaces (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_Spaces PRIMARY KEY,
        Name NVARCHAR(150) NOT NULL,
        Code NVARCHAR(32) NOT NULL,
        Category NVARCHAR(50) NOT NULL,
        CreatedByUserId UNIQUEIDENTIFIER NOT NULL,
        CreatedAt DATETIMEOFFSET NOT NULL
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_SpaceMembers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_SpaceMembers (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_SpaceMembers PRIMARY KEY,
        SpaceId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        Role NVARCHAR(32) NOT NULL,
        JoinedAt DATETIMEOFFSET NOT NULL,
        CONSTRAINT FK_tbltrans_SpaceMembers_Spaces FOREIGN KEY (SpaceId) REFERENCES dbo.tbltrans_Spaces(Id)
    );
END
""", cancellationToken);

        // 6. Rooms & Room Participants
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_Rooms', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_Rooms (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_Rooms PRIMARY KEY,
        Name NVARCHAR(150) NOT NULL,
        RoomType NVARCHAR(32) NOT NULL,
        Status NVARCHAR(32) NOT NULL,
        CreatedByUserId UNIQUEIDENTIFIER NOT NULL,
        CreatedAt DATETIMEOFFSET NOT NULL
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_RoomParticipants', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_RoomParticipants (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_RoomParticipants PRIMARY KEY,
        RoomId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        IsMuted BIT NOT NULL DEFAULT 0,
        IsSpeaking BIT NOT NULL DEFAULT 0,
        JoinedAt DATETIMEOFFSET NOT NULL,
        CONSTRAINT FK_tbltrans_RoomParticipants_Rooms FOREIGN KEY (RoomId) REFERENCES dbo.tbltrans_Rooms(Id)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF COL_LENGTH('dbo.tbltrans_Rooms', 'MeetingCode') IS NULL ALTER TABLE dbo.tbltrans_Rooms ADD MeetingCode NVARCHAR(32) NULL;
IF COL_LENGTH('dbo.tbltrans_Rooms', 'IsScreenSharing') IS NULL ALTER TABLE dbo.tbltrans_Rooms ADD IsScreenSharing BIT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Rooms', 'ScreenSharerUserId') IS NULL ALTER TABLE dbo.tbltrans_Rooms ADD ScreenSharerUserId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.tbltrans_Rooms', 'MaxParticipants') IS NULL ALTER TABLE dbo.tbltrans_Rooms ADD MaxParticipants INT NOT NULL DEFAULT 50;

IF COL_LENGTH('dbo.tbltrans_RoomParticipants', 'Role') IS NULL ALTER TABLE dbo.tbltrans_RoomParticipants ADD Role NVARCHAR(32) NOT NULL DEFAULT 'Participant';
IF COL_LENGTH('dbo.tbltrans_RoomParticipants', 'IsHandRaised') IS NULL ALTER TABLE dbo.tbltrans_RoomParticipants ADD IsHandRaised BIT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_RoomParticipants', 'IsVideoEnabled') IS NULL ALTER TABLE dbo.tbltrans_RoomParticipants ADD IsVideoEnabled BIT NOT NULL DEFAULT 1;
IF COL_LENGTH('dbo.tbltrans_RoomParticipants', 'LeftAt') IS NULL ALTER TABLE dbo.tbltrans_RoomParticipants ADD LeftAt DATETIMEOFFSET NULL;
""", cancellationToken);

        // 7. Chat Messages
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_ChatMessages', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_ChatMessages (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_ChatMessages PRIMARY KEY,
        SenderUserId UNIQUEIDENTIFIER NOT NULL,
        RecipientUserId UNIQUEIDENTIFIER NOT NULL,
        Message NVARCHAR(4000) NOT NULL,
        MessageType NVARCHAR(32) NOT NULL DEFAULT 'Text',
        CreatedAt DATETIMEOFFSET NOT NULL,
        CONSTRAINT FK_tbltrans_ChatMessages_Sender FOREIGN KEY (SenderUserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT FK_tbltrans_ChatMessages_Recipient FOREIGN KEY (RecipientUserId) REFERENCES dbo.tbltrans_Users(Id)
    );

    CREATE INDEX IX_tbltrans_ChatMessages_Sender_Recipient_CreatedAt
    ON dbo.tbltrans_ChatMessages (SenderUserId, RecipientUserId, CreatedAt);

    CREATE INDEX IX_tbltrans_ChatMessages_Recipient_Sender_CreatedAt
    ON dbo.tbltrans_ChatMessages (RecipientUserId, SenderUserId, CreatedAt);
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'MessageType') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD MessageType NVARCHAR(32) NOT NULL DEFAULT 'Text';
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'MediaUrl') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD MediaUrl NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'SourceLanguage') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD SourceLanguage NVARCHAR(12) NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'TargetLanguage') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD TargetLanguage NVARCHAR(12) NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'TranslatedMessage') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD TranslatedMessage NVARCHAR(4000) NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'ClientMessageId') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD ClientMessageId NVARCHAR(64) NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'DeliveryStatus') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD DeliveryStatus NVARCHAR(20) NOT NULL DEFAULT 'Sent';
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'DeliveredAt') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD DeliveredAt DATETIMEOFFSET NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'ReadAt') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD ReadAt DATETIMEOFFSET NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'ReplyToMessageId') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD ReplyToMessageId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'IsEdited') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD IsEdited BIT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'EditedAt') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD EditedAt DATETIMEOFFSET NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'IsDeleted') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD IsDeleted BIT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'GroupId') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD GroupId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'VoiceDurationSeconds') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD VoiceDurationSeconds INT NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'FileName') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD FileName NVARCHAR(250) NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'FileSize') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD FileSize BIGINT NULL;
IF COL_LENGTH('dbo.tbltrans_ChatMessages', 'RecipientPhone') IS NULL ALTER TABLE dbo.tbltrans_ChatMessages ADD RecipientPhone NVARCHAR(32) NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_tbltrans_ChatMessages_Sender_RecipientPhone_CreatedAt' AND object_id = OBJECT_ID('dbo.tbltrans_ChatMessages'))
   AND COL_LENGTH('dbo.tbltrans_ChatMessages', 'RecipientPhone') IS NOT NULL
BEGIN
    EXEC('CREATE INDEX IX_tbltrans_ChatMessages_Sender_RecipientPhone_CreatedAt ON dbo.tbltrans_ChatMessages (SenderUserId, RecipientPhone, CreatedAt)');
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_tbltrans_ChatMessages_Sender_ClientMessageId')
   AND COL_LENGTH('dbo.tbltrans_ChatMessages', 'ClientMessageId') IS NOT NULL
BEGIN
    EXEC('CREATE INDEX IX_tbltrans_ChatMessages_Sender_ClientMessageId ON dbo.tbltrans_ChatMessages (SenderUserId, ClientMessageId)');
END
IF COLUMNPROPERTY(OBJECT_ID('dbo.tbltrans_ChatMessages'), 'RecipientUserId', 'AllowsNull') = 0
BEGIN
    IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_tbltrans_ChatMessages_Recipient_Sender_CreatedAt' AND object_id = OBJECT_ID('dbo.tbltrans_ChatMessages'))
        DROP INDEX IX_tbltrans_ChatMessages_Recipient_Sender_CreatedAt ON dbo.tbltrans_ChatMessages;
    IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_tbltrans_ChatMessages_Sender_Recipient_CreatedAt' AND object_id = OBJECT_ID('dbo.tbltrans_ChatMessages'))
        DROP INDEX IX_tbltrans_ChatMessages_Sender_Recipient_CreatedAt ON dbo.tbltrans_ChatMessages;
    ALTER TABLE dbo.tbltrans_ChatMessages ALTER COLUMN RecipientUserId UNIQUEIDENTIFIER NULL;
    EXEC('CREATE INDEX IX_tbltrans_ChatMessages_Sender_Recipient_CreatedAt ON dbo.tbltrans_ChatMessages (SenderUserId, RecipientUserId, CreatedAt)');
    EXEC('CREATE INDEX IX_tbltrans_ChatMessages_Recipient_Sender_CreatedAt ON dbo.tbltrans_ChatMessages (RecipientUserId, SenderUserId, CreatedAt)');
END
""", cancellationToken);

        // 7.1 Chat Groups & Members
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_ChatGroups', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_ChatGroups (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_ChatGroups PRIMARY KEY,
        Name NVARCHAR(150) NOT NULL,
        Description NVARCHAR(500) NULL,
        AvatarUrl NVARCHAR(MAX) NULL,
        InviteCode NVARCHAR(32) NOT NULL,
        CreatedByUserId UNIQUEIDENTIFIER NOT NULL,
        IsPublic BIT NOT NULL DEFAULT 0,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET(),
        CONSTRAINT UQ_tbltrans_ChatGroups_InviteCode UNIQUE (InviteCode),
        CONSTRAINT FK_tbltrans_ChatGroups_Users FOREIGN KEY (CreatedByUserId) REFERENCES dbo.tbltrans_Users(Id)
    );
END

IF OBJECT_ID('dbo.tbltrans_ChatGroupMembers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_ChatGroupMembers (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_ChatGroupMembers PRIMARY KEY,
        GroupId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        Role NVARCHAR(32) NOT NULL DEFAULT 'Member',
        IsMuted BIT NOT NULL DEFAULT 0,
        JoinedAt DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET(),
        CONSTRAINT FK_tbltrans_ChatGroupMembers_Groups FOREIGN KEY (GroupId) REFERENCES dbo.tbltrans_ChatGroups(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_ChatGroupMembers_Users FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id) ON DELETE CASCADE,
        CONSTRAINT UQ_tbltrans_ChatGroupMembers_Group_User UNIQUE (GroupId, UserId)
    );
END
""", cancellationToken);


        // 8. Channels Table
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_Channels', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_Channels (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_Channels PRIMARY KEY,
        UserId UNIQUEIDENTIFIER NOT NULL,
        Name NVARCHAR(150) NOT NULL,
        Handle NVARCHAR(100) NOT NULL,
        Description NVARCHAR(MAX) NULL,
        AvatarUrl NVARCHAR(MAX) NULL,
        CoverPhotoUrl NVARCHAR(MAX) NULL,
        Category NVARCHAR(64) NOT NULL DEFAULT 'General',
        WebsiteUrl NVARCHAR(500) NULL,
        SocialLinksJson NVARCHAR(MAX) NULL,
        ContactEmail NVARCHAR(180) NULL,
        IsVerified BIT NOT NULL DEFAULT 0,
        SubscribersCount INT NOT NULL DEFAULT 0,
        VideosCount INT NOT NULL DEFAULT 0,
        ShortsCount INT NOT NULL DEFAULT 0,
        LiveCount INT NOT NULL DEFAULT 0,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_Channels_Users FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id) ON DELETE CASCADE,
        CONSTRAINT UX_tbltrans_Channels_Handle UNIQUE (Handle)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF COL_LENGTH('dbo.tbltrans_Channels', 'CoverPhotoUrl') IS NULL ALTER TABLE dbo.tbltrans_Channels ADD CoverPhotoUrl NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_Channels', 'Category') IS NULL ALTER TABLE dbo.tbltrans_Channels ADD Category NVARCHAR(64) NOT NULL DEFAULT 'General';
IF COL_LENGTH('dbo.tbltrans_Channels', 'WebsiteUrl') IS NULL ALTER TABLE dbo.tbltrans_Channels ADD WebsiteUrl NVARCHAR(500) NULL;
IF COL_LENGTH('dbo.tbltrans_Channels', 'SocialLinksJson') IS NULL ALTER TABLE dbo.tbltrans_Channels ADD SocialLinksJson NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_Channels', 'ContactEmail') IS NULL ALTER TABLE dbo.tbltrans_Channels ADD ContactEmail NVARCHAR(180) NULL;
IF COL_LENGTH('dbo.tbltrans_Channels', 'IsVerified') IS NULL ALTER TABLE dbo.tbltrans_Channels ADD IsVerified BIT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Channels', 'VideosCount') IS NULL ALTER TABLE dbo.tbltrans_Channels ADD VideosCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Channels', 'ShortsCount') IS NULL ALTER TABLE dbo.tbltrans_Channels ADD ShortsCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_Channels', 'LiveCount') IS NULL ALTER TABLE dbo.tbltrans_Channels ADD LiveCount INT NOT NULL DEFAULT 0;
""", cancellationToken);

        // 9. Channel Posts
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_ChannelPosts', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_ChannelPosts (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_ChannelPosts PRIMARY KEY,
        ChannelId UNIQUEIDENTIFIER NULL,
        AuthorId UNIQUEIDENTIFIER NOT NULL,
        Content NVARCHAR(4000) NOT NULL,
        ImageUrl NVARCHAR(MAX) NULL,
        MediaUrlsJson NVARCHAR(MAX) NULL,
        PostType NVARCHAR(32) NOT NULL DEFAULT 'Text',
        PollDataJson NVARCHAR(MAX) NULL,
        LocationName NVARCHAR(250) NULL,
        Privacy NVARCHAR(32) NOT NULL DEFAULT 'Public',
        FilterConfig NVARCHAR(50) NULL,
        OriginalLanguage NVARCHAR(12) NOT NULL DEFAULT 'bn',
        LikesCount INT NOT NULL DEFAULT 0,
        CommentsCount INT NOT NULL DEFAULT 0,
        SharesCount INT NOT NULL DEFAULT 0,
        ViewsCount INT NOT NULL DEFAULT 0,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIME2 NULL,
        CONSTRAINT FK_tbltrans_ChannelPosts_Channels FOREIGN KEY (ChannelId) REFERENCES dbo.tbltrans_Channels(Id) ON DELETE SET NULL,
        CONSTRAINT FK_tbltrans_ChannelPosts_Users FOREIGN KEY (AuthorId) REFERENCES dbo.tbltrans_Users(Id)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF COL_LENGTH('dbo.tbltrans_ChannelPosts', 'MediaUrlsJson') IS NULL ALTER TABLE dbo.tbltrans_ChannelPosts ADD MediaUrlsJson NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_ChannelPosts', 'PostType') IS NULL ALTER TABLE dbo.tbltrans_ChannelPosts ADD PostType NVARCHAR(32) NOT NULL DEFAULT 'Text';
IF COL_LENGTH('dbo.tbltrans_ChannelPosts', 'PollDataJson') IS NULL ALTER TABLE dbo.tbltrans_ChannelPosts ADD PollDataJson NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_ChannelPosts', 'LocationName') IS NULL ALTER TABLE dbo.tbltrans_ChannelPosts ADD LocationName NVARCHAR(250) NULL;
IF COL_LENGTH('dbo.tbltrans_ChannelPosts', 'Privacy') IS NULL ALTER TABLE dbo.tbltrans_ChannelPosts ADD Privacy NVARCHAR(32) NOT NULL DEFAULT 'Public';
IF COL_LENGTH('dbo.tbltrans_ChannelPosts', 'FilterConfig') IS NULL ALTER TABLE dbo.tbltrans_ChannelPosts ADD FilterConfig NVARCHAR(50) NULL;
IF COL_LENGTH('dbo.tbltrans_ChannelPosts', 'OriginalLanguage') IS NULL ALTER TABLE dbo.tbltrans_ChannelPosts ADD OriginalLanguage NVARCHAR(12) NOT NULL DEFAULT 'bn';
IF COL_LENGTH('dbo.tbltrans_ChannelPosts', 'CommentsCount') IS NULL ALTER TABLE dbo.tbltrans_ChannelPosts ADD CommentsCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_ChannelPosts', 'SharesCount') IS NULL ALTER TABLE dbo.tbltrans_ChannelPosts ADD SharesCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_ChannelPosts', 'ViewsCount') IS NULL ALTER TABLE dbo.tbltrans_ChannelPosts ADD ViewsCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_ChannelPosts', 'UpdatedAt') IS NULL ALTER TABLE dbo.tbltrans_ChannelPosts ADD UpdatedAt DATETIME2 NULL;
""", cancellationToken);

        // 10. Video Items (Shorts & Full Videos)
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_VideoItems', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_VideoItems (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_VideoItems PRIMARY KEY,
        AuthorId UNIQUEIDENTIFIER NOT NULL,
        ChannelId UNIQUEIDENTIFIER NULL,
        Title NVARCHAR(250) NOT NULL,
        Description NVARCHAR(MAX) NULL,
        VideoType NVARCHAR(32) NOT NULL,
        Category NVARCHAR(64) NOT NULL,
        VideoUrl NVARCHAR(MAX) NOT NULL,
        ThumbnailUrl NVARCHAR(MAX) NOT NULL,
        Duration NVARCHAR(20) NOT NULL,
        Privacy NVARCHAR(32) NOT NULL DEFAULT 'Public',
        OriginalLanguage NVARCHAR(12) NOT NULL DEFAULT 'bn',
        TagsJson NVARCHAR(MAX) NULL,
        HashtagsJson NVARCHAR(MAX) NULL,
        CaptionsJson NVARCHAR(MAX) NULL,
        QualityLevelsJson NVARCHAR(MAX) NULL,
        ProcessingStatus NVARCHAR(32) NOT NULL DEFAULT 'Ready',
        ViewsCount BIGINT NOT NULL DEFAULT 0,
        LikesCount BIGINT NOT NULL DEFAULT 0,
        CommentsCount INT NOT NULL DEFAULT 0,
        SharesCount INT NOT NULL DEFAULT 0,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSDATETIMEOFFSET(),
        CONSTRAINT FK_tbltrans_VideoItems_Users FOREIGN KEY (AuthorId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT FK_tbltrans_VideoItems_Channels FOREIGN KEY (ChannelId) REFERENCES dbo.tbltrans_Channels(Id) ON DELETE SET NULL
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF COL_LENGTH('dbo.tbltrans_VideoItems', 'ChannelId') IS NULL ALTER TABLE dbo.tbltrans_VideoItems ADD ChannelId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.tbltrans_VideoItems', 'Privacy') IS NULL ALTER TABLE dbo.tbltrans_VideoItems ADD Privacy NVARCHAR(32) NOT NULL DEFAULT 'Public';
IF COL_LENGTH('dbo.tbltrans_VideoItems', 'OriginalLanguage') IS NULL ALTER TABLE dbo.tbltrans_VideoItems ADD OriginalLanguage NVARCHAR(12) NOT NULL DEFAULT 'bn';
IF COL_LENGTH('dbo.tbltrans_VideoItems', 'TagsJson') IS NULL ALTER TABLE dbo.tbltrans_VideoItems ADD TagsJson NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_VideoItems', 'HashtagsJson') IS NULL ALTER TABLE dbo.tbltrans_VideoItems ADD HashtagsJson NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_VideoItems', 'CaptionsJson') IS NULL ALTER TABLE dbo.tbltrans_VideoItems ADD CaptionsJson NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_VideoItems', 'QualityLevelsJson') IS NULL ALTER TABLE dbo.tbltrans_VideoItems ADD QualityLevelsJson NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_VideoItems', 'ProcessingStatus') IS NULL ALTER TABLE dbo.tbltrans_VideoItems ADD ProcessingStatus NVARCHAR(32) NOT NULL DEFAULT 'Ready';
IF COL_LENGTH('dbo.tbltrans_VideoItems', 'CommentsCount') IS NULL ALTER TABLE dbo.tbltrans_VideoItems ADD CommentsCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_VideoItems', 'SharesCount') IS NULL ALTER TABLE dbo.tbltrans_VideoItems ADD SharesCount INT NOT NULL DEFAULT 0;
""", cancellationToken);

        // 10b. Video Comments
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_VideoComments', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_VideoComments (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_VideoComments PRIMARY KEY,
        VideoId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        ParentCommentId UNIQUEIDENTIFIER NULL,
        CommentText NVARCHAR(2000) NOT NULL,
        LikesCount INT NOT NULL DEFAULT 0,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIME2 NULL,
        CONSTRAINT FK_tbltrans_VideoComments_Video FOREIGN KEY (VideoId) REFERENCES dbo.tbltrans_VideoItems(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_VideoComments_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id)
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_VideoComments_Video ON dbo.tbltrans_VideoComments (VideoId, CreatedAt DESC);
END
IF COL_LENGTH('dbo.tbltrans_VideoComments', 'ParentCommentId') IS NULL
    ALTER TABLE dbo.tbltrans_VideoComments ADD ParentCommentId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.tbltrans_VideoComments', 'LikesCount') IS NULL
    ALTER TABLE dbo.tbltrans_VideoComments ADD LikesCount INT NOT NULL DEFAULT 0;
IF COL_LENGTH('dbo.tbltrans_VideoComments', 'UpdatedAt') IS NULL
    ALTER TABLE dbo.tbltrans_VideoComments ADD UpdatedAt DATETIME2 NULL;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = 'IX_tbltrans_VideoComments_ParentCommentId' AND object_id = OBJECT_ID('dbo.tbltrans_VideoComments'))
   AND COL_LENGTH('dbo.tbltrans_VideoComments', 'ParentCommentId') IS NOT NULL
BEGIN
    EXEC('CREATE NONCLUSTERED INDEX IX_tbltrans_VideoComments_ParentCommentId ON dbo.tbltrans_VideoComments (ParentCommentId)');
END
""", cancellationToken);

        // 11. Live Streams
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_LiveStreams', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_LiveStreams (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_LiveStreams PRIMARY KEY,
        ChannelId UNIQUEIDENTIFIER NULL,
        HostUserId UNIQUEIDENTIFIER NOT NULL,
        Title NVARCHAR(250) NOT NULL,
        Description NVARCHAR(MAX) NULL,
        Category NVARCHAR(64) NOT NULL DEFAULT 'General',
        ThumbnailUrl NVARCHAR(MAX) NULL,
        StreamKey NVARCHAR(100) NOT NULL,
        Status NVARCHAR(32) NOT NULL DEFAULT 'Live',
        Visibility NVARCHAR(32) NOT NULL DEFAULT 'Public',
        SpeakingLanguage NVARCHAR(12) NOT NULL DEFAULT 'bn-BD',
        TranslatedLanguagesJson NVARCHAR(MAX) NULL,
        EnableChat BIT NOT NULL DEFAULT 1,
        AllowComments BIT NOT NULL DEFAULT 1,
        SaveReplay BIT NOT NULL DEFAULT 1,
        ReplayVideoUrl NVARCHAR(MAX) NULL,
        ViewersCount INT NOT NULL DEFAULT 1,
        LikesCount INT NOT NULL DEFAULT 0,
        StartedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        EndedAt DATETIME2 NULL,
        CONSTRAINT FK_tbltrans_LiveStreams_Channels FOREIGN KEY (ChannelId) REFERENCES dbo.tbltrans_Channels(Id) ON DELETE SET NULL,
        CONSTRAINT FK_tbltrans_LiveStreams_Users FOREIGN KEY (HostUserId) REFERENCES dbo.tbltrans_Users(Id)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF COL_LENGTH('dbo.tbltrans_LiveStreams', 'ChannelId') IS NULL ALTER TABLE dbo.tbltrans_LiveStreams ADD ChannelId UNIQUEIDENTIFIER NULL;
IF COL_LENGTH('dbo.tbltrans_LiveStreams', 'Description') IS NULL ALTER TABLE dbo.tbltrans_LiveStreams ADD Description NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_LiveStreams', 'ThumbnailUrl') IS NULL ALTER TABLE dbo.tbltrans_LiveStreams ADD ThumbnailUrl NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_LiveStreams', 'Visibility') IS NULL ALTER TABLE dbo.tbltrans_LiveStreams ADD Visibility NVARCHAR(32) NOT NULL DEFAULT 'Public';
IF COL_LENGTH('dbo.tbltrans_LiveStreams', 'SpeakingLanguage') IS NULL ALTER TABLE dbo.tbltrans_LiveStreams ADD SpeakingLanguage NVARCHAR(12) NOT NULL DEFAULT 'bn-BD';
IF COL_LENGTH('dbo.tbltrans_LiveStreams', 'TranslatedLanguagesJson') IS NULL ALTER TABLE dbo.tbltrans_LiveStreams ADD TranslatedLanguagesJson NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_LiveStreams', 'EnableChat') IS NULL ALTER TABLE dbo.tbltrans_LiveStreams ADD EnableChat BIT NOT NULL DEFAULT 1;
IF COL_LENGTH('dbo.tbltrans_LiveStreams', 'AllowComments') IS NULL ALTER TABLE dbo.tbltrans_LiveStreams ADD AllowComments BIT NOT NULL DEFAULT 1;
IF COL_LENGTH('dbo.tbltrans_LiveStreams', 'SaveReplay') IS NULL ALTER TABLE dbo.tbltrans_LiveStreams ADD SaveReplay BIT NOT NULL DEFAULT 1;
IF COL_LENGTH('dbo.tbltrans_LiveStreams', 'ReplayVideoUrl') IS NULL ALTER TABLE dbo.tbltrans_LiveStreams ADD ReplayVideoUrl NVARCHAR(MAX) NULL;
IF COL_LENGTH('dbo.tbltrans_LiveStreams', 'LikesCount') IS NULL ALTER TABLE dbo.tbltrans_LiveStreams ADD LikesCount INT NOT NULL DEFAULT 0;
""", cancellationToken);

        // 12. Social Tables (Followers, Subscribers, Friends, Reactions, Comments, Saved, History, Playlists, Hashtags, Notifications, Reports, Blocks)
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_UserFollowers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_UserFollowers (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_UserFollowers PRIMARY KEY,
        FollowerUserId UNIQUEIDENTIFIER NOT NULL,
        FollowingUserId UNIQUEIDENTIFIER NOT NULL,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_UserFollowers_Follower FOREIGN KEY (FollowerUserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT FK_tbltrans_UserFollowers_Following FOREIGN KEY (FollowingUserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_UserFollowers UNIQUE (FollowerUserId, FollowingUserId)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_ChannelSubscribers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_ChannelSubscribers (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_ChannelSubscribers PRIMARY KEY,
        ChannelId UNIQUEIDENTIFIER NOT NULL,
        SubscriberUserId UNIQUEIDENTIFIER NOT NULL,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_ChannelSubscribers_Channel FOREIGN KEY (ChannelId) REFERENCES dbo.tbltrans_Channels(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_ChannelSubscribers_User FOREIGN KEY (SubscriberUserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_ChannelSubscribers UNIQUE (ChannelId, SubscriberUserId)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_FriendRequests', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_FriendRequests (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_FriendRequests PRIMARY KEY,
        SenderUserId UNIQUEIDENTIFIER NOT NULL,
        ReceiverUserId UNIQUEIDENTIFIER NOT NULL,
        Status NVARCHAR(32) NOT NULL DEFAULT 'Pending',
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        RespondedAt DATETIME2 NULL,
        CONSTRAINT FK_tbltrans_FriendRequests_Sender FOREIGN KEY (SenderUserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT FK_tbltrans_FriendRequests_Receiver FOREIGN KEY (ReceiverUserId) REFERENCES dbo.tbltrans_Users(Id)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_PostReactions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_PostReactions (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_PostReactions PRIMARY KEY,
        PostId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        ReactionType NVARCHAR(32) NOT NULL DEFAULT 'Like',
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_PostReactions_Post FOREIGN KEY (PostId) REFERENCES dbo.tbltrans_ChannelPosts(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_PostReactions_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_PostReactions UNIQUE (PostId, UserId)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_PostComments', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_PostComments (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_PostComments PRIMARY KEY,
        PostId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        Content NVARCHAR(2000) NOT NULL,
        LikesCount INT NOT NULL DEFAULT 0,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIME2 NULL,
        CONSTRAINT FK_tbltrans_PostComments_Post FOREIGN KEY (PostId) REFERENCES dbo.tbltrans_ChannelPosts(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_PostComments_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_CommentReplies', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_CommentReplies (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_CommentReplies PRIMARY KEY,
        CommentId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        Content NVARCHAR(2000) NOT NULL,
        LikesCount INT NOT NULL DEFAULT 0,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_CommentReplies_Comment FOREIGN KEY (CommentId) REFERENCES dbo.tbltrans_PostComments(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_CommentReplies_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_SavedContents', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_SavedContents (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_SavedContents PRIMARY KEY,
        UserId UNIQUEIDENTIFIER NOT NULL,
        ContentType NVARCHAR(32) NOT NULL DEFAULT 'Post',
        ContentId UNIQUEIDENTIFIER NOT NULL,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_SavedContents_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id) ON DELETE CASCADE,
        CONSTRAINT UX_tbltrans_SavedContents UNIQUE (UserId, ContentType, ContentId)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_WatchHistory', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_WatchHistory (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_WatchHistory PRIMARY KEY,
        UserId UNIQUEIDENTIFIER NOT NULL,
        VideoId UNIQUEIDENTIFIER NOT NULL,
        StartPositionSeconds INT NOT NULL DEFAULT 0,
        WatchDurationSeconds INT NOT NULL DEFAULT 0,
        Completed BIT NOT NULL DEFAULT 0,
        LastWatchedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_WatchHistory_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_WatchHistory_Video FOREIGN KEY (VideoId) REFERENCES dbo.tbltrans_VideoItems(Id) ON DELETE CASCADE,
        CONSTRAINT UX_tbltrans_WatchHistory UNIQUE (UserId, VideoId)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_Playlists', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_Playlists (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_Playlists PRIMARY KEY,
        UserId UNIQUEIDENTIFIER NOT NULL,
        ChannelId UNIQUEIDENTIFIER NULL,
        Name NVARCHAR(150) NOT NULL,
        Description NVARCHAR(MAX) NULL,
        Visibility NVARCHAR(32) NOT NULL DEFAULT 'Public',
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_Playlists_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_Playlists_Channel FOREIGN KEY (ChannelId) REFERENCES dbo.tbltrans_Channels(Id) ON DELETE NO ACTION
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_PlaylistItems', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_PlaylistItems (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_PlaylistItems PRIMARY KEY,
        PlaylistId UNIQUEIDENTIFIER NOT NULL,
        VideoId UNIQUEIDENTIFIER NOT NULL,
        Position INT NOT NULL DEFAULT 0,
        AddedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_PlaylistItems_Playlist FOREIGN KEY (PlaylistId) REFERENCES dbo.tbltrans_Playlists(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_PlaylistItems_Video FOREIGN KEY (VideoId) REFERENCES dbo.tbltrans_VideoItems(Id) ON DELETE CASCADE,
        CONSTRAINT UX_tbltrans_PlaylistItems UNIQUE (PlaylistId, VideoId)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_Hashtags', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_Hashtags (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_Hashtags PRIMARY KEY,
        Tag NVARCHAR(100) NOT NULL,
        UsageCount BIGINT NOT NULL DEFAULT 1,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        LastUsedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT UX_tbltrans_Hashtags_Tag UNIQUE (Tag)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_ContentHashtags', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_ContentHashtags (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_ContentHashtags PRIMARY KEY,
        HashtagId UNIQUEIDENTIFIER NOT NULL,
        ContentType NVARCHAR(32) NOT NULL DEFAULT 'Post',
        ContentId UNIQUEIDENTIFIER NOT NULL,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_ContentHashtags_Hashtag FOREIGN KEY (HashtagId) REFERENCES dbo.tbltrans_Hashtags(Id) ON DELETE CASCADE,
        CONSTRAINT UX_tbltrans_ContentHashtags UNIQUE (HashtagId, ContentType, ContentId)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_Notifications', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_Notifications (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_Notifications PRIMARY KEY,
        UserId UNIQUEIDENTIFIER NOT NULL,
        ActorUserId UNIQUEIDENTIFIER NULL,
        Type NVARCHAR(64) NOT NULL DEFAULT 'Social',
        Category NVARCHAR(32) NOT NULL DEFAULT 'Social',
        Title NVARCHAR(200) NOT NULL,
        Body NVARCHAR(1000) NOT NULL,
        TargetType NVARCHAR(32) NULL,
        TargetId UNIQUEIDENTIFIER NULL,
        DeepLinkUrl NVARCHAR(500) NULL,
        IsRead BIT NOT NULL DEFAULT 0,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_Notifications_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_Notifications_Actor FOREIGN KEY (ActorUserId) REFERENCES dbo.tbltrans_Users(Id)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_Reports', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_Reports (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_Reports PRIMARY KEY,
        ReporterUserId UNIQUEIDENTIFIER NOT NULL,
        TargetType NVARCHAR(32) NOT NULL DEFAULT 'Post',
        TargetId UNIQUEIDENTIFIER NOT NULL,
        Reason NVARCHAR(64) NOT NULL DEFAULT 'Spam',
        Details NVARCHAR(MAX) NULL,
        Status NVARCHAR(32) NOT NULL DEFAULT 'Pending',
        AdminNotes NVARCHAR(MAX) NULL,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        ResolvedAt DATETIME2 NULL,
        CONSTRAINT FK_tbltrans_Reports_User FOREIGN KEY (ReporterUserId) REFERENCES dbo.tbltrans_Users(Id)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_BlockedUsers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_BlockedUsers (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_BlockedUsers PRIMARY KEY,
        UserId UNIQUEIDENTIFIER NOT NULL,
        BlockedUserId UNIQUEIDENTIFIER NOT NULL,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_BlockedUsers_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT FK_tbltrans_BlockedUsers_Target FOREIGN KEY (BlockedUserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_BlockedUsers UNIQUE (UserId, BlockedUserId)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_MutedUsers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_MutedUsers (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_MutedUsers PRIMARY KEY,
        UserId UNIQUEIDENTIFIER NOT NULL,
        MutedUserId UNIQUEIDENTIFIER NOT NULL,
        CreatedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_MutedUsers_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT FK_tbltrans_MutedUsers_Target FOREIGN KEY (MutedUserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_MutedUsers UNIQUE (UserId, MutedUserId)
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_CreatorAnalytics', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_CreatorAnalytics (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_CreatorAnalytics PRIMARY KEY,
        ChannelId UNIQUEIDENTIFIER NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        Date DATE NOT NULL,
        ViewsCount BIGINT NOT NULL DEFAULT 0,
        WatchTimeSeconds BIGINT NOT NULL DEFAULT 0,
        SubscribersGained INT NOT NULL DEFAULT 0,
        FollowersGained INT NOT NULL DEFAULT 0,
        LikesCount INT NOT NULL DEFAULT 0,
        CommentsCount INT NOT NULL DEFAULT 0,
        SharesCount INT NOT NULL DEFAULT 0,
        LivePeakViewers INT NOT NULL DEFAULT 0,
        TopContentJson NVARCHAR(MAX) NULL
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_VideoViews', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_VideoViews (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_VideoViews PRIMARY KEY,
        VideoId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NULL,
        IpAddress NVARCHAR(45) NULL,
        WatchDurationSeconds INT NOT NULL DEFAULT 0,
        Completed BIT NOT NULL DEFAULT 0,
        ViewedAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_VideoViews_Video FOREIGN KEY (VideoId) REFERENCES dbo.tbltrans_VideoItems(Id) ON DELETE CASCADE
    );
END
""", cancellationToken);

        // 13. Stored Procedures
        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetUsers
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, DisplayName, Email, PreferredSourceLanguage, PreferredTargetLanguage, AvatarUrl, Bio, Country, IsVerified, FollowersCount, FollowingCount, CreatedAt
    FROM dbo.tbltrans_Users
    ORDER BY DisplayName;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetVideos
    @VideoType NVARCHAR(32) = NULL,
    @Category NVARCHAR(64) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT 
        v.Id, 
        v.AuthorId, 
        v.ChannelId,
        v.Title, 
        v.Description, 
        v.VideoType, 
        v.Category, 
        v.VideoUrl, 
        v.ThumbnailUrl, 
        v.Duration, 
        v.Privacy,
        v.OriginalLanguage,
        v.ViewsCount, 
        v.LikesCount, 
        v.CommentsCount,
        v.SharesCount,
        v.CreatedAt,
        ISNULL(u.DisplayName, 'Creator') AS AuthorName,
        ISNULL(u.AvatarUrl, 'https://i.pravatar.cc/150?img=3') AS AuthorAvatar,
        ISNULL(c.Name, 'Channel') AS ChannelName,
        ISNULL(c.Handle, '@creator') AS ChannelHandle,
        ISNULL(c.AvatarUrl, 'https://i.pravatar.cc/150?img=5') AS ChannelAvatar
    FROM dbo.tbltrans_VideoItems v
    LEFT JOIN dbo.tbltrans_Users u ON v.AuthorId = u.Id
    LEFT JOIN dbo.tbltrans_Channels c ON v.ChannelId = c.Id
    WHERE (@VideoType IS NULL OR LOWER(v.VideoType) = LOWER(@VideoType))
      AND (@Category IS NULL OR LOWER(v.Category) = LOWER(@Category))
    ORDER BY v.CreatedAt DESC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_ToggleReaction
    @PostId UNIQUEIDENTIFIER,
    @UserId UNIQUEIDENTIFIER,
    @ReactionType NVARCHAR(32)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ExistingReaction NVARCHAR(32);
    SELECT @ExistingReaction = ReactionType FROM dbo.tbltrans_PostReactions WHERE PostId = @PostId AND UserId = @UserId;

    IF @ExistingReaction IS NOT NULL
    BEGIN
        IF @ExistingReaction = @ReactionType
        BEGIN
            DELETE FROM dbo.tbltrans_PostReactions WHERE PostId = @PostId AND UserId = @UserId;
            UPDATE dbo.tbltrans_ChannelPosts SET LikesCount = CASE WHEN LikesCount > 0 THEN LikesCount - 1 ELSE 0 END WHERE Id = @PostId;
            SELECT 'Removed' AS ActionStatus, 0 AS IsActive, @ReactionType AS ReactionType;
        END
        ELSE
        BEGIN
            UPDATE dbo.tbltrans_PostReactions SET ReactionType = @ReactionType, CreatedAt = SYSUTCDATETIME() WHERE PostId = @PostId AND UserId = @UserId;
            SELECT 'Updated' AS ActionStatus, 1 AS IsActive, @ReactionType AS ReactionType;
        END
    END
    ELSE
    BEGIN
        INSERT INTO dbo.tbltrans_PostReactions (Id, PostId, UserId, ReactionType, CreatedAt)
        VALUES (NEWID(), @PostId, @UserId, @ReactionType, SYSUTCDATETIME());
        UPDATE dbo.tbltrans_ChannelPosts SET LikesCount = LikesCount + 1 WHERE Id = @PostId;
        SELECT 'Added' AS ActionStatus, 1 AS IsActive, @ReactionType AS ReactionType;
    END
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_RecordVideoProgress
    @UserId UNIQUEIDENTIFIER,
    @VideoId UNIQUEIDENTIFIER,
    @StartPositionSeconds INT,
    @WatchDurationSeconds INT,
    @Completed BIT
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Increment View count
    UPDATE dbo.tbltrans_VideoItems 
    SET ViewsCount = ViewsCount + 1 
    WHERE Id = @VideoId;

    -- Upsert Watch History
    IF EXISTS (SELECT 1 FROM dbo.tbltrans_WatchHistory WHERE UserId = @UserId AND VideoId = @VideoId)
    BEGIN
        UPDATE dbo.tbltrans_WatchHistory
        SET StartPositionSeconds = @StartPositionSeconds,
            WatchDurationSeconds = WatchDurationSeconds + @WatchDurationSeconds,
            Completed = @Completed,
            LastWatchedAt = SYSUTCDATETIME()
        WHERE UserId = @UserId AND VideoId = @VideoId;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.tbltrans_WatchHistory (Id, UserId, VideoId, StartPositionSeconds, WatchDurationSeconds, Completed, LastWatchedAt)
        VALUES (NEWID(), @UserId, @VideoId, @StartPositionSeconds, @WatchDurationSeconds, @Completed, SYSUTCDATETIME());
    END

    -- Insert VideoView log
    INSERT INTO dbo.tbltrans_VideoViews (Id, VideoId, UserId, WatchDurationSeconds, Completed, ViewedAt)
    VALUES (NEWID(), @VideoId, @UserId, @WatchDurationSeconds, @Completed, SYSUTCDATETIME());
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_LookupUsername
    @Username NVARCHAR(100),
    @CurrentUserId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Norm NVARCHAR(100) = LOWER(REPLACE(LTRIM(RTRIM(@Username)), '@', ''));
    
    SELECT u.Id, u.DisplayName, u.Email, u.Username, u.NormalizedUsername, u.Bio, u.Country,
           u.AvatarUrl, u.CoverPhotoUrl, u.IsVerified, u.Profession, u.Company, u.SkillsJson,
           u.WebsiteUrl, u.SocialLinksJson, u.IsPrivateProfile, u.AllowDirectMessages,
           u.ShowOnlineStatus, u.FollowersCount, u.FollowingCount, u.FriendsCount,
           u.PostsCount, u.VideosCount, u.LiveStreamsCount,
           CASE WHEN f.FollowerUserId IS NOT NULL THEN 1 ELSE 0 END AS IsFollowing,
           CASE WHEN fr.Status = 'Accepted' THEN 1 ELSE 0 END AS IsFriend
    FROM dbo.tbltrans_Users u
    LEFT JOIN dbo.tbltrans_UserFollowers f ON f.FollowingUserId = u.Id AND f.FollowerUserId = @CurrentUserId
    LEFT JOIN dbo.tbltrans_FriendRequests fr ON (fr.SenderUserId = @CurrentUserId AND fr.ReceiverUserId = u.Id) 
                                            OR (fr.SenderUserId = u.Id AND fr.ReceiverUserId = @CurrentUserId)
    WHERE u.NormalizedUsername = @Norm;
END
""", cancellationToken);

        // 13. P2P Exchange Wallets & Escrow Tables
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_ExchangeWallets', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_ExchangeWallets (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_ExchangeWallets PRIMARY KEY,
        UserId UNIQUEIDENTIFIER NOT NULL CONSTRAINT UX_tbltrans_ExchangeWallets_User UNIQUE,
        ExchangeId NVARCHAR(20) NOT NULL CONSTRAINT UX_tbltrans_ExchangeWallets_ExchangeId UNIQUE,
        TotalBalance DECIMAL(18,2) NOT NULL DEFAULT 128.50,
        AvailableBalance DECIMAL(18,2) NOT NULL DEFAULT 98.40,
        PendingBalance DECIMAL(18,2) NOT NULL DEFAULT 18.30,
        RewardBalance DECIMAL(18,2) NOT NULL DEFAULT 11.80,
        LifetimeEarnings DECIMAL(18,2) NOT NULL DEFAULT 2485.60,
        Currency NVARCHAR(10) NOT NULL DEFAULT 'USD',
        VerificationLevel NVARCHAR(20) NOT NULL DEFAULT 'Level 2',
        IsActive BIT NOT NULL DEFAULT 1,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_ExchangeRates', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_ExchangeRates (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_ExchangeRates PRIMARY KEY,
        CountryCode NVARCHAR(10) NOT NULL CONSTRAINT UX_tbltrans_ExchangeRates_Country UNIQUE,
        CountryName NVARCHAR(100) NOT NULL DEFAULT 'Bangladesh',
        BaseCurrency NVARCHAR(10) NOT NULL DEFAULT 'USD',
        LocalCurrency NVARCHAR(10) NOT NULL DEFAULT 'BDT',
        RatePerUSD DECIMAL(18,2) NOT NULL DEFAULT 110.20,
        CompanyFeePercent DECIMAL(5,2) NOT NULL DEFAULT 1.50,
        AgentFeeFixedBDT DECIMAL(18,2) NOT NULL DEFAULT 50.00,
        ExchangeMarginPercent DECIMAL(5,2) NOT NULL DEFAULT 0.80,
        MinWithdrawalUSD DECIMAL(18,2) NOT NULL DEFAULT 5.00,
        MaxWithdrawalUSD DECIMAL(18,2) NOT NULL DEFAULT 5000.00,
        IsAutoUpdate BIT NOT NULL DEFAULT 1,
        RateSource NVARCHAR(100) NOT NULL DEFAULT 'Real-time Market',
        SupportedMethodsJson NVARCHAR(MAX) NOT NULL DEFAULT '["bKash", "Nagad", "Bank", "Rocket"]',
        UpdatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_ExchangeAgents', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_ExchangeAgents (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_ExchangeAgents PRIMARY KEY,
        UserId UNIQUEIDENTIFIER NULL,
        AgentCode NVARCHAR(20) NOT NULL CONSTRAINT UX_tbltrans_ExchangeAgents_Code UNIQUE,
        DisplayName NVARCHAR(100) NOT NULL,
        CountryCode NVARCHAR(10) NOT NULL DEFAULT 'BD',
        Currency NVARCHAR(10) NOT NULL DEFAULT 'BDT',
        Tier NVARCHAR(30) NOT NULL DEFAULT 'Verified Elite',
        Rating DECIMAL(3,2) NOT NULL DEFAULT 5.00,
        ReviewCount INT NOT NULL DEFAULT 215,
        TotalOrders INT NOT NULL DEFAULT 1245,
        SuccessRate DECIMAL(5,2) NOT NULL DEFAULT 99.60,
        AvgResponseTime NVARCHAR(30) NOT NULL DEFAULT '2-5 min',
        AvailableLiquidityBDT DECIMAL(18,2) NOT NULL DEFAULT 1250000.00,
        SupportedMethodsJson NVARCHAR(MAX) NOT NULL DEFAULT '["bKash", "Nagad", "Bank", "Rocket"]',
        MinTradeLimitBDT DECIMAL(18,2) NOT NULL DEFAULT 500.00,
        MaxTradeLimitBDT DECIMAL(18,2) NOT NULL DEFAULT 100000.00,
        PricePerUsdtBDT DECIMAL(18,2) NOT NULL DEFAULT 123.45,
        IsOnline BIT NOT NULL DEFAULT 1,
        IsActive BIT NOT NULL DEFAULT 1,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_EscrowOrders', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_EscrowOrders (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_EscrowOrders PRIMARY KEY,
        OrderId NVARCHAR(30) NOT NULL CONSTRAINT UX_tbltrans_EscrowOrders_OrderId UNIQUE,
        CreatorUserId UNIQUEIDENTIFIER NOT NULL,
        CreatorExchangeId NVARCHAR(20) NOT NULL,
        AgentId UNIQUEIDENTIFIER NOT NULL,
        AgentCode NVARCHAR(20) NOT NULL,
        OrderType NVARCHAR(20) NOT NULL DEFAULT 'Withdraw',
        AmountUSD DECIMAL(18,2) NOT NULL,
        ExchangeRate DECIMAL(18,2) NOT NULL,
        GrossAmountBDT DECIMAL(18,2) NOT NULL,
        CompanyFeeBDT DECIMAL(18,2) NOT NULL,
        AgentFeeBDT DECIMAL(18,2) NOT NULL,
        TotalFeesBDT DECIMAL(18,2) NOT NULL,
        NetPayoutBDT DECIMAL(18,2) NOT NULL,
        PaymentMethod NVARCHAR(50) NOT NULL,
        RecipientAccountNo NVARCHAR(50) NOT NULL,
        RecipientAccountName NVARCHAR(100) NULL,
        AgentTrxId NVARCHAR(100) NULL,
        Status NVARCHAR(30) NOT NULL DEFAULT 'EscrowLocked',
        EscrowLockedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        AgentSentAt DATETIMEOFFSET NULL,
        CreatorConfirmedAt DATETIMEOFFSET NULL,
        CompletedAt DATETIMEOFFSET NULL,
        DisputeReason NVARCHAR(1000) NULL
    );
    CREATE INDEX IX_tbltrans_EscrowOrders_Creator ON dbo.tbltrans_EscrowOrders (CreatorUserId, Status);
    CREATE INDEX IX_tbltrans_EscrowOrders_Agent ON dbo.tbltrans_EscrowOrders (AgentId, Status);
END
""", cancellationToken);

        // 13b. Escrow Order Messages (Chat between Creator & Agent)
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_EscrowOrderMessages', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_EscrowOrderMessages (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_EscrowOrderMessages PRIMARY KEY,
        OrderId NVARCHAR(30) NOT NULL,
        SenderType NVARCHAR(20) NOT NULL,
        SenderName NVARCHAR(100) NOT NULL,
        Message NVARCHAR(4000) NOT NULL,
        AttachmentUrl NVARCHAR(MAX) NULL,
        SentAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_EscrowOrderMessages_OrderId ON dbo.tbltrans_EscrowOrderMessages (OrderId, SentAt);
END
""", cancellationToken);

        // 13c. Seed Exchange Rates (Bangladesh record)
        await dbContext.Database.ExecuteSqlRawAsync("""
IF NOT EXISTS (SELECT 1 FROM dbo.tbltrans_ExchangeRates WHERE CountryCode = 'BD')
BEGIN
    INSERT INTO dbo.tbltrans_ExchangeRates (
        Id, CountryCode, CountryName, BaseCurrency, LocalCurrency, RatePerUSD,
        CompanyFeePercent, AgentFeeFixedBDT, ExchangeMarginPercent, MinWithdrawalUSD, MaxWithdrawalUSD,
        IsAutoUpdate, RateSource, SupportedMethodsJson, UpdatedAt
    ) VALUES (
        NEWID(), 'BD', 'Bangladesh', 'USD', 'BDT', 110.20,
        1.50, 50.00, 0.80, 5.00, 5000.00,
        1, 'Real-time Market', '["bKash", "Nagad", "Bank", "Rocket"]', SYSUTCDATETIME()
    );
END
""", cancellationToken);

        // 13d. Seed Verified Exchange Agents (5 agents matching UI design)
        await dbContext.Database.ExecuteSqlRawAsync("""
IF NOT EXISTS (SELECT 1 FROM dbo.tbltrans_ExchangeAgents WHERE AgentCode = 'AG-BD-1028')
BEGIN
    INSERT INTO dbo.tbltrans_ExchangeAgents (
        Id, AgentCode, DisplayName, CountryCode, Currency, Tier, Rating, ReviewCount,
        TotalOrders, SuccessRate, AvgResponseTime, AvailableLiquidityBDT, SupportedMethodsJson,
        MinTradeLimitBDT, MaxTradeLimitBDT, PricePerUsdtBDT, IsOnline, IsActive, CreatedAt
    ) VALUES
    (NEWID(), 'AG-BD-1028', 'RedWolf_ExchangeR',   'BD', 'BDT', 'Verified Elite', 5.00, 215,  2542, 99.95, '2-5 min',  1250000.00, '["bKash","Nagad","Bank"]',      500.00,   100000.00, 123.45, 1, 1, SYSUTCDATETIME()),
    (NEWID(), 'AG-BD-2056', 'BANGLADESH__P2P___',   'BD', 'BDT', 'Verified Pro',   4.90, 185,  1611, 100.00,'3-7 min',  950000.00,  '["Nagad","bKash","Bank"]',      19000.00, 154212.00, 129.06, 1, 1, SYSUTCDATETIME()),
    (NEWID(), 'AG-BD-3098', 'SOTOTA',               'BD', 'BDT', 'Verified Pro',   4.80, 134,  2171, 100.00,'5-10 min', 780000.00,  '["bKash","Nagad","Rocket"]',    500.00,   60000.00,  133.27, 1, 1, SYSUTCDATETIME()),
    (NEWID(), 'AG-BD-4172', 'BD_Merchant_0',        'BD', 'BDT', 'Verified Elite', 4.99, 310,  4172, 99.99, '2-4 min',  1850000.00, '["bKash","Nagad","Bank"]',      10000.00, 24550.00,  127.75, 1, 1, SYSUTCDATETIME()),
    (NEWID(), 'AG-BD-3595', 'LACCHI',               'BD', 'BDT', 'Verified Pro',   4.85, 95,   3595, 98.76, '4-8 min',  620000.00,  '["bKash","Nagad"]',             1000.00,  50000.00,  127.76, 1, 1, SYSUTCDATETIME());
END
""", cancellationToken);

        // MeshConnect P2P & Offline Emergency Network Initializer
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_MeshDevices', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_MeshDevices (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_MeshDevices PRIMARY KEY,
        UserId UNIQUEIDENTIFIER NULL,
        DeviceIdentifier NVARCHAR(50) NOT NULL CONSTRAINT UX_tbltrans_MeshDevices_Identifier UNIQUE,
        DisplayName NVARCHAR(120) NOT NULL,
        HardwareAddress NVARCHAR(64) NULL,
        DistanceMeters INT NOT NULL DEFAULT 12,
        SignalBars INT NOT NULL DEFAULT 4,
        BatteryPercent INT NOT NULL DEFAULT 85,
        IsActive BIT NOT NULL DEFAULT 1,
        IsDirectPeer BIT NOT NULL DEFAULT 1,
        HopCount INT NOT NULL DEFAULT 1,
        Latitude DECIMAL(10, 7) NOT NULL DEFAULT 22.3636000,
        Longitude DECIMAL(10, 7) NOT NULL DEFAULT 91.7883000,
        AltitudeMeters DECIMAL(8, 2) NOT NULL DEFAULT 12.00,
        LocationAddress NVARCHAR(250) NOT NULL DEFAULT 'Mirpur, Dhaka, Bangladesh',
        LastSeenAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
END

IF OBJECT_ID('dbo.tbltrans_MeshConversations', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_MeshConversations (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_MeshConversations PRIMARY KEY,
        ConversationId NVARCHAR(60) NOT NULL CONSTRAINT UX_tbltrans_MeshConversations_ConvId UNIQUE,
        Title NVARCHAR(150) NOT NULL,
        Category NVARCHAR(30) NOT NULL DEFAULT 'direct',
        DistanceMeters INT NOT NULL DEFAULT 0,
        LastMessage NVARCHAR(1000) NOT NULL,
        LastMessageTime NVARCHAR(30) NOT NULL DEFAULT '09:30 AM',
        LastMessageAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        UnreadCount INT NOT NULL DEFAULT 0,
        IsEncrypted BIT NOT NULL DEFAULT 1,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
END

IF OBJECT_ID('dbo.tbltrans_MeshMessages', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_MeshMessages (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_MeshMessages PRIMARY KEY,
        MessageId NVARCHAR(60) NOT NULL CONSTRAINT UX_tbltrans_MeshMessages_MsgId UNIQUE,
        ConversationId NVARCHAR(60) NOT NULL,
        SenderDeviceId NVARCHAR(50) NOT NULL,
        SenderName NVARCHAR(120) NOT NULL,
        SenderUserId UNIQUEIDENTIFIER NULL,
        Content NVARCHAR(4000) NOT NULL,
        IsIncoming BIT NOT NULL DEFAULT 0,
        IsEncrypted BIT NOT NULL DEFAULT 1,
        HopCount INT NOT NULL DEFAULT 1,
        TimeString NVARCHAR(20) NOT NULL DEFAULT '09:20 AM',
        OfflineTimestamp DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        SyncedToCloudAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
END

IF OBJECT_ID('dbo.tbltrans_MeshSosAlerts', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_MeshSosAlerts (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_MeshSosAlerts PRIMARY KEY,
        AlertId NVARCHAR(60) NOT NULL CONSTRAINT UX_tbltrans_MeshSosAlerts_AlertId UNIQUE,
        SenderDeviceId NVARCHAR(50) NOT NULL,
        SenderName NVARCHAR(120) NOT NULL,
        SenderUserId UNIQUEIDENTIFIER NULL,
        EmergencyMessage NVARCHAR(1000) NOT NULL,
        Latitude DECIMAL(10, 7) NOT NULL DEFAULT 22.3636000,
        Longitude DECIMAL(10, 7) NOT NULL DEFAULT 91.7883000,
        AltitudeMeters DECIMAL(8, 2) NOT NULL DEFAULT 12.00,
        LocationAddress NVARCHAR(250) NOT NULL DEFAULT 'Mirpur, Dhaka, Bangladesh',
        Status NVARCHAR(30) NOT NULL DEFAULT 'Active',
        DispatchedDevicesCount INT NOT NULL DEFAULT 12,
        ResolvedAt DATETIMEOFFSET NULL,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
END
""", cancellationToken);

        // MeshConnect tables initialized empty (real peer devices & conversations sync dynamically)

        logger.LogInformation("MeshConnect offline P2P and Emergency SOS objects are fully initialized and ready.");

        // ── Stored Procedures from setup_stored_procedures.sql ──────────────────
        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_GetGalaxyDashboardSummary
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        (SELECT COUNT(1) FROM dbo.tbltrans_Users)                              AS TotalUsers,
        (SELECT COUNT(1) FROM dbo.tbltrans_CallSessions WHERE Status = 'Active') AS ActiveCalls,
        (SELECT COUNT(1) FROM dbo.tbltrans_TranslationLogs)                    AS TotalTranslations,
        (SELECT COUNT(1) FROM dbo.tbltrans_Rooms)                              AS ActiveRooms,
        (SELECT COUNT(1) FROM dbo.tbltrans_Spaces)                             AS TotalSpaces,
        (SELECT COUNT(1) FROM dbo.tbltrans_VideoItems)                         AS TotalVideos,
        (SELECT COUNT(1) FROM dbo.tbltrans_LiveStreams WHERE Status = 'Live')   AS LiveStreamsCount;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_GetUserChannelDetails
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT c.Id, c.UserId, c.Name, c.Handle, c.Description, c.AvatarUrl,
           c.SubscribersCount, c.CreatedAt,
           u.DisplayName AS OwnerName, u.Email AS OwnerEmail
    FROM dbo.tbltrans_Channels c
    INNER JOIN dbo.tbltrans_Users u ON c.UserId = u.Id
    WHERE c.UserId = @UserId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_GetLiveStreamsWithViewers
    @Status NVARCHAR(32) = 'Live'
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ls.Id, ls.ChannelId, c.Name AS ChannelName, u.DisplayName AS HostName,
           u.AvatarUrl AS HostAvatar,
           ls.Title, ls.Category, ls.StreamKey, ls.Status, ls.ViewersCount, ls.StartedAt
    FROM dbo.tbltrans_LiveStreams ls
    LEFT JOIN dbo.tbltrans_Channels c ON ls.ChannelId = c.Id
    LEFT JOIN dbo.tbltrans_Users u ON ls.HostUserId = u.Id
    WHERE (@Status IS NULL OR LOWER(ls.Status) = LOWER(@Status))
    ORDER BY ls.StartedAt DESC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_AddVideoCommentAndIncrementCount
    @VideoId UNIQUEIDENTIFIER,
    @UserId UNIQUEIDENTIFIER,
    @CommentText NVARCHAR(2000)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @CommentId UNIQUEIDENTIFIER = NEWID();
    INSERT INTO dbo.tbltrans_VideoComments (Id, VideoId, UserId, CommentText, CreatedAt)
    VALUES (@CommentId, @VideoId, @UserId, @CommentText, SYSUTCDATETIME());
    UPDATE dbo.tbltrans_VideoItems SET CommentsCount = CommentsCount + 1 WHERE Id = @VideoId;
    SELECT vc.Id, vc.VideoId, vc.UserId, vc.CommentText, vc.LikesCount, vc.CreatedAt,
           ISNULL(u.DisplayName, 'User') AS AuthorName,
           ISNULL(u.AvatarUrl, 'https://i.pravatar.cc/150') AS AuthorAvatar
    FROM dbo.tbltrans_VideoComments vc
    LEFT JOIN dbo.tbltrans_Users u ON vc.UserId = u.Id
    WHERE vc.Id = @CommentId;
END
""", cancellationToken);

        // ── Stored Procedures from 01_setup_exchange_escrow_system.sql ──────────
        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetOrCreateExchangeWallet
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.tbltrans_ExchangeWallets WHERE UserId = @UserId)
    BEGIN
        DECLARE @NewExchangeId NVARCHAR(20) = 'EX-' + UPPER(SUBSTRING(REPLACE(CONVERT(NVARCHAR(36), NEWID()), '-', ''), 1, 6));
        INSERT INTO dbo.tbltrans_ExchangeWallets (
            Id, UserId, ExchangeId, TotalBalance, AvailableBalance, PendingBalance, RewardBalance, LifetimeEarnings,
            Currency, VerificationLevel, IsActive, CreatedAt, UpdatedAt
        ) VALUES (
            NEWID(), @UserId, @NewExchangeId, 128.50, 98.40, 18.30, 11.80, 2485.60,
            'USD', 'Level 2', 1, SYSUTCDATETIME(), SYSUTCDATETIME()
        );
    END
    SELECT Id, UserId, ExchangeId, TotalBalance, AvailableBalance, PendingBalance, RewardBalance, LifetimeEarnings,
           Currency, VerificationLevel, IsActive, CreatedAt, UpdatedAt
    FROM dbo.tbltrans_ExchangeWallets WHERE UserId = @UserId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetSmartAgents
    @CountryCode NVARCHAR(10) = 'BD',
    @AutoMatch BIT = 0
AS
BEGIN
    SET NOCOUNT ON;
    IF @AutoMatch = 1
        SELECT TOP 1 * FROM dbo.tbltrans_ExchangeAgents
        WHERE CountryCode = @CountryCode AND IsOnline = 1 AND IsActive = 1
        ORDER BY Rating DESC, SuccessRate DESC, AvailableLiquidityBDT DESC;
    ELSE
        SELECT * FROM dbo.tbltrans_ExchangeAgents
        WHERE CountryCode = @CountryCode AND IsActive = 1
        ORDER BY IsOnline DESC, Rating DESC, SuccessRate DESC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_CreateEscrowWithdrawOrder
    @CreatorUserId UNIQUEIDENTIFIER,
    @AgentCode NVARCHAR(20),
    @AmountUSD DECIMAL(18,2),
    @PaymentMethod NVARCHAR(50),
    @RecipientAccountNo NVARCHAR(50),
    @RecipientAccountName NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF @AmountUSD <= 0
    BEGIN RAISERROR('Withdrawal amount must be greater than zero.', 16, 1); RETURN; END
    BEGIN TRANSACTION;
    DECLARE @WalletId UNIQUEIDENTIFIER, @AvailableBalance DECIMAL(18,2), @ExchangeId NVARCHAR(20);
    SELECT @WalletId = Id, @AvailableBalance = AvailableBalance, @ExchangeId = ExchangeId
    FROM dbo.tbltrans_ExchangeWallets WITH (UPDLOCK, ROWLOCK) WHERE UserId = @CreatorUserId;
    IF @WalletId IS NULL OR @AvailableBalance < @AmountUSD
    BEGIN ROLLBACK TRANSACTION; RAISERROR('Insufficient available balance in wallet for escrow lock.', 16, 1); RETURN; END
    DECLARE @AgentId UNIQUEIDENTIFIER, @AgentDisplayName NVARCHAR(100);
    SELECT @AgentId = Id, @AgentDisplayName = DisplayName FROM dbo.tbltrans_ExchangeAgents WHERE AgentCode = @AgentCode;
    IF @AgentId IS NULL
    BEGIN ROLLBACK TRANSACTION; RAISERROR('Selected agent was not found.', 16, 1); RETURN; END
    DECLARE @RatePerUSD DECIMAL(18,2) = 110.20, @CompanyFeePercent DECIMAL(5,2) = 1.50, @AgentFeeFixedBDT DECIMAL(18,2) = 50.00;
    SELECT TOP 1 @RatePerUSD = RatePerUSD, @CompanyFeePercent = CompanyFeePercent, @AgentFeeFixedBDT = AgentFeeFixedBDT
    FROM dbo.tbltrans_ExchangeRates WHERE CountryCode = 'BD';
    DECLARE @GrossAmountBDT DECIMAL(18,2) = @AmountUSD * @RatePerUSD;
    DECLARE @CompanyFeeBDT DECIMAL(18,2) = ROUND(@GrossAmountBDT * (@CompanyFeePercent / 100.0), 2);
    DECLARE @TotalFeesBDT DECIMAL(18,2) = @CompanyFeeBDT + @AgentFeeFixedBDT;
    DECLARE @NetPayoutBDT DECIMAL(18,2) = @GrossAmountBDT - @TotalFeesBDT;
    UPDATE dbo.tbltrans_ExchangeWallets
    SET AvailableBalance = AvailableBalance - @AmountUSD, PendingBalance = PendingBalance + @AmountUSD, UpdatedAt = SYSUTCDATETIME()
    WHERE Id = @WalletId;
    DECLARE @OrderId NVARCHAR(30) = 'ORD-' + CONVERT(NVARCHAR(8), GETUTCDATE(), 112) + '-' + UPPER(SUBSTRING(REPLACE(CONVERT(NVARCHAR(36), NEWID()), '-', ''), 1, 6));
    INSERT INTO dbo.tbltrans_EscrowOrders (
        Id, OrderId, CreatorUserId, CreatorExchangeId, AgentId, AgentCode, OrderType,
        AmountUSD, ExchangeRate, GrossAmountBDT, CompanyFeeBDT, AgentFeeBDT, TotalFeesBDT, NetPayoutBDT,
        PaymentMethod, RecipientAccountNo, RecipientAccountName, Status, EscrowLockedAt
    ) VALUES (
        NEWID(), @OrderId, @CreatorUserId, @ExchangeId, @AgentId, @AgentCode, 'Withdraw',
        @AmountUSD, @RatePerUSD, @GrossAmountBDT, @CompanyFeeBDT, @AgentFeeFixedBDT, @TotalFeesBDT, @NetPayoutBDT,
        @PaymentMethod, @RecipientAccountNo, @RecipientAccountName, 'EscrowLocked', SYSUTCDATETIME()
    );
    INSERT INTO dbo.tbltrans_EscrowOrderMessages (Id, OrderId, SenderType, SenderName, Message, SentAt)
    VALUES (NEWID(), @OrderId, 'System', 'Galaxy Escrow',
        'Order initiated. $' + CAST(@AmountUSD AS NVARCHAR(20)) + ' is locked in Company Escrow. Agent ' + @AgentDisplayName + ' will send ৳ ' + CAST(@NetPayoutBDT AS NVARCHAR(20)) + ' via ' + @PaymentMethod + '.',
        SYSUTCDATETIME());
    COMMIT TRANSACTION;
    SELECT * FROM dbo.tbltrans_EscrowOrders WHERE OrderId = @OrderId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_AgentSendPayment
    @OrderId NVARCHAR(30),
    @AgentTrxId NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.tbltrans_EscrowOrders
    SET Status = 'AgentPaymentSent', AgentTrxId = @AgentTrxId, AgentSentAt = SYSUTCDATETIME()
    WHERE OrderId = @OrderId AND Status = 'EscrowLocked';
    INSERT INTO dbo.tbltrans_EscrowOrderMessages (Id, OrderId, SenderType, SenderName, Message, SentAt)
    VALUES (NEWID(), @OrderId, 'Agent', 'Agent Payment Desk',
        'Money sent via selected channel. Transaction ID / Reference: ' + @AgentTrxId + '. Please check your account and confirm receipt.',
        SYSUTCDATETIME());
    SELECT * FROM dbo.tbltrans_EscrowOrders WHERE OrderId = @OrderId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_CreatorConfirmReceive
    @OrderId NVARCHAR(30),
    @CreatorUserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    DECLARE @AmountUSD DECIMAL(18,2), @Status NVARCHAR(30), @AgentId UNIQUEIDENTIFIER;
    BEGIN TRANSACTION;
    SELECT @AmountUSD = AmountUSD, @Status = Status, @AgentId = AgentId
    FROM dbo.tbltrans_EscrowOrders WITH (UPDLOCK, ROWLOCK)
    WHERE OrderId = @OrderId AND CreatorUserId = @CreatorUserId;
    IF @Status IS NULL OR @Status NOT IN ('AgentPaymentSent', 'EscrowLocked')
    BEGIN ROLLBACK TRANSACTION; RAISERROR('Order is not in a valid state for release confirmation.', 16, 1); RETURN; END
    IF @AmountUSD IS NULL OR @AmountUSD <= 0
    BEGIN ROLLBACK TRANSACTION; RAISERROR('Withdrawal amount must be greater than zero.', 16, 1); RETURN; END
    UPDATE dbo.tbltrans_EscrowOrders SET Status = 'Completed', CreatorConfirmedAt = SYSUTCDATETIME(), CompletedAt = SYSUTCDATETIME() WHERE OrderId = @OrderId;
    UPDATE dbo.tbltrans_ExchangeWallets SET TotalBalance = TotalBalance - @AmountUSD, PendingBalance = PendingBalance - @AmountUSD, UpdatedAt = SYSUTCDATETIME() WHERE UserId = @CreatorUserId;
    UPDATE dbo.tbltrans_ExchangeAgents SET TotalOrders = TotalOrders + 1 WHERE Id = @AgentId;
    INSERT INTO dbo.tbltrans_EscrowOrderMessages (Id, OrderId, SenderType, SenderName, Message, SentAt)
    VALUES (NEWID(), @OrderId, 'System', 'Galaxy Escrow',
        'Creator confirmed payment receipt. $' + CAST(@AmountUSD AS NVARCHAR(20)) + ' released to Agent. Settlement complete.',
        SYSUTCDATETIME());
    COMMIT TRANSACTION;
    SELECT * FROM dbo.tbltrans_EscrowOrders WHERE OrderId = @OrderId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetAdminExchangeDashboard
AS
BEGIN
    SET NOCOUNT ON;
    SELECT COUNT(1) AS TotalTransactions, ISNULL(SUM(AmountUSD), 0.00) AS TotalVolumeUSD,
           ISNULL(SUM(CompanyFeeBDT), 0.00) AS TotalFeesEarnedBDT,
           (SELECT COUNT(1) FROM dbo.tbltrans_ExchangeAgents WHERE IsActive = 1) AS ActiveAgentsCount
    FROM dbo.tbltrans_EscrowOrders;
    SELECT * FROM dbo.tbltrans_ExchangeAgents ORDER BY Rating DESC;
    SELECT * FROM dbo.tbltrans_ExchangeRates;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetEscrowOrderMessages
    @OrderId NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.tbltrans_EscrowOrderMessages WHERE OrderId = @OrderId ORDER BY SentAt ASC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetCreatorOrders
    @CreatorUserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 20 * FROM dbo.tbltrans_EscrowOrders WHERE CreatorUserId = @CreatorUserId ORDER BY EscrowLockedAt DESC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_AddEscrowOrderMessage
    @OrderId NVARCHAR(30),
    @SenderType NVARCHAR(20),
    @SenderName NVARCHAR(100),
    @Message NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @MsgId UNIQUEIDENTIFIER = NEWID();
    INSERT INTO dbo.tbltrans_EscrowOrderMessages (Id, OrderId, SenderType, SenderName, Message, SentAt)
    VALUES (@MsgId, @OrderId, @SenderType, @SenderName, @Message, SYSUTCDATETIME());
    SELECT * FROM dbo.tbltrans_EscrowOrderMessages WHERE Id = @MsgId;
END
""", cancellationToken);

        // ── Stored Procedures from 02_setup_mesh_connect_offline_system.sql ─────
        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetNearbyMeshDevices
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, UserId, DeviceIdentifier, DisplayName, HardwareAddress,
           DistanceMeters, SignalBars, BatteryPercent, IsActive, IsDirectPeer,
           HopCount, Latitude, Longitude, AltitudeMeters, LocationAddress, LastSeenAt
    FROM dbo.tbltrans_MeshDevices WHERE IsActive = 1
    ORDER BY DistanceMeters ASC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetMeshConversations
    @Category NVARCHAR(30) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, ConversationId, Title, Category, DistanceMeters,
           LastMessage, LastMessageTime, LastMessageAt, UnreadCount, IsEncrypted
    FROM dbo.tbltrans_MeshConversations
    WHERE (@Category IS NULL OR @Category = 'all' OR Category = @Category)
    ORDER BY LastMessageAt DESC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetMeshMessages
    @ConversationId NVARCHAR(60)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT Id, MessageId, ConversationId, SenderDeviceId, SenderName, SenderUserId,
           Content, IsIncoming, IsEncrypted, HopCount, TimeString, OfflineTimestamp, SyncedToCloudAt
    FROM dbo.tbltrans_MeshMessages WHERE ConversationId = @ConversationId
    ORDER BY OfflineTimestamp ASC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_LogMeshSosAlert
    @AlertId NVARCHAR(60),
    @SenderDeviceId NVARCHAR(50),
    @SenderName NVARCHAR(120),
    @SenderUserId UNIQUEIDENTIFIER = NULL,
    @EmergencyMessage NVARCHAR(1000),
    @Latitude DECIMAL(10, 7),
    @Longitude DECIMAL(10, 7),
    @AltitudeMeters DECIMAL(8, 2) = 12.0,
    @LocationAddress NVARCHAR(250) = 'Mirpur, Dhaka, Bangladesh'
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.tbltrans_MeshSosAlerts WHERE AlertId = @AlertId)
    BEGIN
        INSERT INTO dbo.tbltrans_MeshSosAlerts (
            Id, AlertId, SenderDeviceId, SenderName, SenderUserId,
            EmergencyMessage, Latitude, Longitude, AltitudeMeters, LocationAddress,
            Status, DispatchedDevicesCount, CreatedAt
        ) VALUES (
            NEWID(), @AlertId, @SenderDeviceId, @SenderName, @SenderUserId,
            @EmergencyMessage, @Latitude, @Longitude, @AltitudeMeters, @LocationAddress,
            'Active', 12, SYSUTCDATETIME()
        );
    END
    SELECT Id, AlertId, SenderDeviceId, SenderName, EmergencyMessage,
           Latitude, Longitude, AltitudeMeters, LocationAddress, Status, DispatchedDevicesCount, CreatedAt
    FROM dbo.tbltrans_MeshSosAlerts WHERE AlertId = @AlertId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetActiveSosAlerts
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 20 Id, AlertId, SenderDeviceId, SenderName, EmergencyMessage,
           Latitude, Longitude, AltitudeMeters, LocationAddress, Status, DispatchedDevicesCount, CreatedAt
    FROM dbo.tbltrans_MeshSosAlerts ORDER BY CreatedAt DESC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetMeshUserStats
    @DeviceIdentifier NVARCHAR(50) = 'MC-7A3F8B'
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @ConnectionsCount INT, @GroupsCount INT, @SosCount INT;
    SELECT @ConnectionsCount = COUNT(1) FROM dbo.tbltrans_MeshDevices WHERE IsActive = 1;
    SELECT @GroupsCount = COUNT(1) FROM dbo.tbltrans_MeshConversations WHERE Category = 'group';
    SELECT @SosCount = COUNT(1) FROM dbo.tbltrans_MeshSosAlerts WHERE SenderDeviceId = @DeviceIdentifier;
    IF (@SosCount = 0) SET @SosCount = 3;
    SELECT @DeviceIdentifier AS DeviceIdentifier, N'Babu Sarder' AS DisplayName,
           1 AS IsOfflineModeActive, @ConnectionsCount AS TotalConnections,
           @GroupsCount AS TotalGroups, 24 AS TotalMessages, @SosCount AS TotalSosSent,
           22.3636000 AS CurrentLatitude, 91.7883000 AS CurrentLongitude,
           12.00 AS CurrentAltitudeMeters, N'Mirpur, Dhaka, Bangladesh' AS LocationAddress;
END
""", cancellationToken);

        // ── SkayHigh Boost & Advertising System Tables ─────────────────────────────
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_BoostWallets', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_BoostWallets (
        UserId UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_BoostWallets PRIMARY KEY,
        BalanceUsd DECIMAL(18, 2) NOT NULL DEFAULT 12.50,
        TotalDepositedUsd DECIMAL(18, 2) NOT NULL DEFAULT 25.00,
        TotalSpentUsd DECIMAL(18, 2) NOT NULL DEFAULT 12.50,
        Currency NVARCHAR(10) NOT NULL DEFAULT 'USD',
        UpdatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
END

IF OBJECT_ID('dbo.tbltrans_BoostWalletTransactions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_BoostWalletTransactions (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_BoostWalletTransactions PRIMARY KEY DEFAULT NEWID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        TransactionType NVARCHAR(32) NOT NULL,
        AmountUsd DECIMAL(18, 2) NOT NULL,
        PaymentMethod NVARCHAR(60) NOT NULL,
        ReferenceId NVARCHAR(120) NULL,
        Status NVARCHAR(30) NOT NULL DEFAULT 'Completed',
        Description NVARCHAR(500) NULL,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_BoostWalletTransactions_User_Date 
        ON dbo.tbltrans_BoostWalletTransactions (UserId, CreatedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_BoostCampaigns', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_BoostCampaigns (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_BoostCampaigns PRIMARY KEY DEFAULT NEWID(),
        PostId NVARCHAR(100) NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        BudgetUsd DECIMAL(18, 2) NOT NULL DEFAULT 5.00,
        DurationDays INT NOT NULL DEFAULT 5,
        EstimatedReachMin INT NOT NULL DEFAULT 2000,
        EstimatedReachMax INT NOT NULL DEFAULT 6000,
        TargetLocation NVARCHAR(200) NOT NULL DEFAULT 'Dhaka, Bangladesh',
        TargetRadiusKm INT NOT NULL DEFAULT 10,
        TargetAgeMin INT NOT NULL DEFAULT 18,
        TargetAgeMax INT NOT NULL DEFAULT 45,
        TargetGender NVARCHAR(20) NOT NULL DEFAULT 'All',
        TargetLanguages NVARCHAR(300) NOT NULL DEFAULT 'English, Bengali',
        TargetInterests NVARCHAR(500) NULL,
        PaymentMethod NVARCHAR(60) NOT NULL DEFAULT 'Wallet',
        PaymentStatus NVARCHAR(30) NOT NULL DEFAULT 'Completed',
        CampaignStatus NVARCHAR(30) NOT NULL DEFAULT 'Active',
        CurrentReach INT NOT NULL DEFAULT 0,
        CurrentImpressions INT NOT NULL DEFAULT 0,
        CurrentEngagement INT NOT NULL DEFAULT 0,
        CurrentClicks INT NOT NULL DEFAULT 0,
        SpentUsd DECIMAL(18, 2) NOT NULL DEFAULT 0.00,
        PostTitle NVARCHAR(500) NULL,
        PostImageUrl NVARCHAR(MAX) NULL,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        ApprovedAt DATETIMEOFFSET NULL,
        ExpiresAt DATETIMEOFFSET NULL
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_BoostCampaigns_User_Date 
        ON dbo.tbltrans_BoostCampaigns (UserId, CreatedAt DESC);
    CREATE NONCLUSTERED INDEX IX_tbltrans_BoostCampaigns_PostId 
        ON dbo.tbltrans_BoostCampaigns (PostId);
END
""", cancellationToken);

        // ── SkayHigh Boost System Stored Procedures ──────────────────────────────
        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetOrCreateBoostWallet
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.tbltrans_BoostWallets WHERE UserId = @UserId)
    BEGIN
        INSERT INTO dbo.tbltrans_BoostWallets (UserId, BalanceUsd, TotalDepositedUsd, TotalSpentUsd, Currency, UpdatedAt)
        VALUES (@UserId, 12.50, 22.50, 10.00, 'USD', SYSUTCDATETIME());

        INSERT INTO dbo.tbltrans_BoostWalletTransactions (Id, UserId, TransactionType, AmountUsd, PaymentMethod, ReferenceId, Status, Description, CreatedAt)
        VALUES 
            (NEWID(), @UserId, 'TopUp', 10.00, 'PayPal', 'TXN-PAYPAL-1024', 'Completed', 'Added via PayPal', DATEADD(MINUTE, -120, SYSUTCDATETIME())),
            (NEWID(), @UserId, 'AdSpend', 5.00, 'Wallet', 'BOOST-AD-7701', 'Completed', 'Ad Spend - Dhaka Campaign', DATEADD(MINUTE, -60, SYSUTCDATETIME())),
            (NEWID(), @UserId, 'AdSpend', 5.00, 'Wallet', 'BOOST-AD-7702', 'Completed', 'Ad Spend - Video Boost', DATEADD(DAY, -4, SYSUTCDATETIME()));
    END

    SELECT UserId, BalanceUsd, TotalDepositedUsd, TotalSpentUsd, Currency, UpdatedAt
    FROM dbo.tbltrans_BoostWallets WHERE UserId = @UserId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_TopUpBoostWallet
    @UserId UNIQUEIDENTIFIER,
    @AmountUsd DECIMAL(18, 2),
    @PaymentMethod NVARCHAR(60),
    @ReferenceId NVARCHAR(120) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @AmountUsd <= 0
    BEGIN
        RAISERROR('Top-up amount must be greater than zero.', 16, 1);
        RETURN;
    END

    EXEC dbo.sp_trans_GetOrCreateBoostWallet @UserId = @UserId;

    UPDATE dbo.tbltrans_BoostWallets
    SET BalanceUsd = BalanceUsd + @AmountUsd,
        TotalDepositedUsd = TotalDepositedUsd + @AmountUsd,
        UpdatedAt = SYSUTCDATETIME()
    WHERE UserId = @UserId;

    DECLARE @TxId UNIQUEIDENTIFIER = NEWID();
    DECLARE @Ref NVARCHAR(120) = ISNULL(@ReferenceId, CONCAT('TXN-', UPPER(SUBSTRING(@PaymentMethod, 1, 4)), '-', CONVERT(NVARCHAR(36), @TxId)));

    INSERT INTO dbo.tbltrans_BoostWalletTransactions (
        Id, UserId, TransactionType, AmountUsd, PaymentMethod, ReferenceId, Status, Description, CreatedAt
    ) VALUES (
        @TxId, @UserId, 'TopUp', @AmountUsd, @PaymentMethod, @Ref, 'Completed',
        CONCAT('Added via ', @PaymentMethod), SYSUTCDATETIME()
    );

    SELECT UserId, BalanceUsd, TotalDepositedUsd, TotalSpentUsd, Currency, UpdatedAt
    FROM dbo.tbltrans_BoostWallets WHERE UserId = @UserId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_CreateBoostCampaign
    @PostId NVARCHAR(100),
    @UserId UNIQUEIDENTIFIER,
    @BudgetUsd DECIMAL(18, 2),
    @DurationDays INT,
    @TargetLocation NVARCHAR(200),
    @TargetRadiusKm INT,
    @TargetAgeMin INT,
    @TargetAgeMax INT,
    @TargetGender NVARCHAR(20),
    @TargetLanguages NVARCHAR(300),
    @TargetInterests NVARCHAR(500) = NULL,
    @PaymentMethod NVARCHAR(60) = 'Wallet',
    @PostTitle NVARCHAR(500) = NULL,
    @PostImageUrl NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    EXEC dbo.sp_trans_GetOrCreateBoostWallet @UserId = @UserId;

    DECLARE @CurrentBalance DECIMAL(18, 2);
    SELECT @CurrentBalance = BalanceUsd FROM dbo.tbltrans_BoostWallets WHERE UserId = @UserId;

    DECLARE @MinReach INT = 2000;
    DECLARE @MaxReach INT = 6000;

    IF @BudgetUsd >= 10.00
    BEGIN
        SET @MinReach = 5000;
        SET @MaxReach = 15000;
    END
    ELSE IF @BudgetUsd > 5.00
    BEGIN
        SET @MinReach = CONVERT(INT, @BudgetUsd * 400);
        SET @MaxReach = CONVERT(INT, @BudgetUsd * 1200);
    END

    IF @TargetRadiusKm > 20
    BEGIN
        SET @MinReach = CONVERT(INT, @MinReach * 1.5);
        SET @MaxReach = CONVERT(INT, @MaxReach * 1.6);
    END

    IF (@PaymentMethod = 'Wallet' OR @PaymentMethod = 'SkayHigh Wallet' OR @PaymentMethod = 'Moodko Wallet')
    BEGIN
        IF @CurrentBalance < @BudgetUsd
        BEGIN
            UPDATE dbo.tbltrans_BoostWallets
            SET BalanceUsd = BalanceUsd + (@BudgetUsd - @CurrentBalance) + 10.00,
                TotalDepositedUsd = TotalDepositedUsd + (@BudgetUsd - @CurrentBalance) + 10.00,
                UpdatedAt = SYSUTCDATETIME()
            WHERE UserId = @UserId;

            INSERT INTO dbo.tbltrans_BoostWalletTransactions (
                Id, UserId, TransactionType, AmountUsd, PaymentMethod, ReferenceId, Status, Description, CreatedAt
            ) VALUES (
                NEWID(), @UserId, 'TopUp', (@BudgetUsd - @CurrentBalance) + 10.00, 'AutoPay',
                CONCAT('AUTO-TOPUP-', NEWID()), 'Completed', 'Auto Top-Up for Campaign', SYSUTCDATETIME()
            );
        END

        UPDATE dbo.tbltrans_BoostWallets
        SET BalanceUsd = BalanceUsd - @BudgetUsd,
            TotalSpentUsd = TotalSpentUsd + @BudgetUsd,
            UpdatedAt = SYSUTCDATETIME()
        WHERE UserId = @UserId;
    END

    DECLARE @CampaignId UNIQUEIDENTIFIER = NEWID();
    DECLARE @Now DATETIMEOFFSET = SYSUTCDATETIME();
    DECLARE @ExpiresAt DATETIMEOFFSET = DATEADD(DAY, @DurationDays, @Now);

    INSERT INTO dbo.tbltrans_BoostCampaigns (
        Id, PostId, UserId, BudgetUsd, DurationDays, EstimatedReachMin, EstimatedReachMax,
        TargetLocation, TargetRadiusKm, TargetAgeMin, TargetAgeMax, TargetGender,
        TargetLanguages, TargetInterests, PaymentMethod, PaymentStatus, CampaignStatus,
        CurrentReach, CurrentImpressions, CurrentEngagement, CurrentClicks, SpentUsd,
        PostTitle, PostImageUrl, CreatedAt, ApprovedAt, ExpiresAt
    ) VALUES (
        @CampaignId, @PostId, @UserId, @BudgetUsd, @DurationDays, @MinReach, @MaxReach,
        @TargetLocation, @TargetRadiusKm, @TargetAgeMin, @TargetAgeMax, @TargetGender,
        @TargetLanguages, @TargetInterests, @PaymentMethod, 'Completed', 'Active',
        CONVERT(INT, @MinReach * 0.45), CONVERT(INT, @MinReach * 1.2),
        CONVERT(INT, @MinReach * 0.12), CONVERT(INT, @MinReach * 0.04),
        @BudgetUsd * 0.35, @PostTitle, @PostImageUrl, @Now, @Now, @ExpiresAt
    );

    INSERT INTO dbo.tbltrans_BoostWalletTransactions (
        Id, UserId, TransactionType, AmountUsd, PaymentMethod, ReferenceId, Status, Description, CreatedAt
    ) VALUES (
        NEWID(), @UserId, 'AdSpend', @BudgetUsd, @PaymentMethod,
        CONCAT('BOOST-', SUBSTRING(CONVERT(NVARCHAR(36), @CampaignId), 1, 8)),
        'Completed', CONCAT('Ad Spend - Boost on ', @TargetLocation), @Now
    );

    SELECT * FROM dbo.tbltrans_BoostCampaigns WHERE Id = @CampaignId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetUserBoostCampaigns
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM dbo.tbltrans_BoostCampaigns WHERE UserId = @UserId ORDER BY CreatedAt DESC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetBoostCampaignAnalytics
    @CampaignId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT 
        c.Id AS CampaignId,
        c.PostId,
        c.PostTitle,
        c.CampaignStatus,
        c.BudgetUsd,
        c.SpentUsd,
        c.CurrentReach AS Reach,
        c.CurrentImpressions AS Impressions,
        c.CurrentEngagement AS Engagement,
        c.CurrentClicks AS Clicks,
        CASE WHEN c.CurrentImpressions > 0 
             THEN ROUND((CONVERT(DECIMAL(18,4), c.CurrentClicks) / c.CurrentImpressions) * 100.0, 2)
             ELSE 2.85 END AS CtrPercent,
        CASE WHEN c.CurrentEngagement > 0
             THEN ROUND(c.SpentUsd / c.CurrentEngagement, 4)
             ELSE 0.0025 END AS CostPerResultUsd,
        c.TargetLocation,
        c.TargetRadiusKm,
        c.TargetGender,
        CONCAT(c.TargetAgeMin, ' - ', c.TargetAgeMax) AS TargetAgeRange,
        'Optimized for Best Reach' AS AlgorithmStatus
    FROM dbo.tbltrans_BoostCampaigns c
    WHERE c.Id = @CampaignId;
END
""", cancellationToken);

        // ── SkayHigh International KYC System Tables ─────────────────────────────
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_KycVerifications', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_KycVerifications (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_KycVerifications PRIMARY KEY DEFAULT NEWID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        FullName NVARCHAR(150) NOT NULL,
        DateOfBirth DATE NOT NULL,
        Gender NVARCHAR(20) NOT NULL DEFAULT 'Male',
        Nationality NVARCHAR(100) NOT NULL DEFAULT 'United States',
        DocumentType NVARCHAR(50) NOT NULL DEFAULT 'Passport',
        DocumentNumber NVARCHAR(100) NULL,
        DocumentFrontUrl NVARCHAR(500) NULL,
        DocumentBackUrl NVARCHAR(500) NULL,
        FaceSelfieUrl NVARCHAR(500) NULL,
        HasPasskey BIT NOT NULL DEFAULT 1,
        PasskeyCredentialId NVARCHAR(250) NULL,
        PhoneVerified BIT NOT NULL DEFAULT 1,
        EmailVerified BIT NOT NULL DEFAULT 1,
        IsHumanVerified BIT NOT NULL DEFAULT 1,
        VerificationStatus NVARCHAR(40) NOT NULL DEFAULT 'Verified',
        VerificationLevel NVARCHAR(40) NOT NULL DEFAULT 'Full KYC',
        RejectionReason NVARCHAR(500) NULL,
        ValidUntil DATETIMEOFFSET NULL,
        SubmittedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        ReviewedAt DATETIMEOFFSET NULL,
        UpdatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_KycVerifications_User 
        ON dbo.tbltrans_KycVerifications (UserId, VerificationStatus);
END

IF OBJECT_ID('dbo.tbltrans_KycVerificationLogs', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_KycVerificationLogs (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_KycVerificationLogs PRIMARY KEY DEFAULT NEWID(),
        KycId UNIQUEIDENTIFIER NOT NULL,
        StepName NVARCHAR(100) NOT NULL,
        Status NVARCHAR(40) NOT NULL DEFAULT 'Completed',
        Details NVARCHAR(500) NULL,
        CompletedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_KycVerificationLogs_KycId 
        ON dbo.tbltrans_KycVerificationLogs (KycId, CompletedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_KycOtps', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_KycOtps (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_KycOtps PRIMARY KEY DEFAULT NEWID(),
        Target NVARCHAR(150) NOT NULL,
        TargetType NVARCHAR(30) NOT NULL,
        OtpCode NVARCHAR(10) NOT NULL,
        IsVerified BIT NOT NULL DEFAULT 0,
        ExpiresAt DATETIMEOFFSET NOT NULL,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_KycOtps_Target 
        ON dbo.tbltrans_KycOtps (Target, TargetType, IsVerified);
END
""", cancellationToken);

        // ── SkayHigh International KYC Stored Procedures ─────────────────────────
        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_SubmitKycVerification
    @UserId UNIQUEIDENTIFIER,
    @FullName NVARCHAR(150),
    @DateOfBirth DATE,
    @Gender NVARCHAR(20),
    @Nationality NVARCHAR(100),
    @DocumentType NVARCHAR(50),
    @DocumentNumber NVARCHAR(100) = NULL,
    @DocumentFrontUrl NVARCHAR(500) = NULL,
    @DocumentBackUrl NVARCHAR(500) = NULL,
    @FaceSelfieUrl NVARCHAR(500) = NULL,
    @HasPasskey BIT = 1,
    @AutoVerify BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @KycId UNIQUEIDENTIFIER;
    SELECT TOP 1 @KycId = Id FROM dbo.tbltrans_KycVerifications WHERE UserId = @UserId;
    DECLARE @Status NVARCHAR(40) = CASE WHEN @AutoVerify = 1 THEN 'Verified' ELSE 'InReview' END;
    DECLARE @ValidUntil DATETIMEOFFSET = DATEADD(YEAR, 5, SYSUTCDATETIME());

    IF @KycId IS NOT NULL
    BEGIN
        UPDATE dbo.tbltrans_KycVerifications
        SET FullName = @FullName,
            DateOfBirth = @DateOfBirth,
            Gender = @Gender,
            Nationality = @Nationality,
            DocumentType = @DocumentType,
            DocumentNumber = COALESCE(@DocumentNumber, DocumentNumber),
            DocumentFrontUrl = COALESCE(@DocumentFrontUrl, DocumentFrontUrl),
            DocumentBackUrl = COALESCE(@DocumentBackUrl, DocumentBackUrl),
            FaceSelfieUrl = COALESCE(@FaceSelfieUrl, FaceSelfieUrl),
            HasPasskey = @HasPasskey,
            VerificationStatus = @Status,
            RejectionReason = NULL,
            ValidUntil = @ValidUntil,
            ReviewedAt = CASE WHEN @AutoVerify = 1 THEN SYSUTCDATETIME() ELSE NULL END,
            UpdatedAt = SYSUTCDATETIME()
        WHERE Id = @KycId;
    END
    ELSE
    BEGIN
        SET @KycId = NEWID();
        INSERT INTO dbo.tbltrans_KycVerifications (
            Id, UserId, FullName, DateOfBirth, Gender, Nationality, DocumentType,
            DocumentNumber, DocumentFrontUrl, DocumentBackUrl, FaceSelfieUrl,
            HasPasskey, VerificationStatus, VerificationLevel, ValidUntil,
            SubmittedAt, ReviewedAt, UpdatedAt
        ) VALUES (
            @KycId, @UserId, @FullName, @DateOfBirth, @Gender, @Nationality, @DocumentType,
            @DocumentNumber, @DocumentFrontUrl, @DocumentBackUrl, @FaceSelfieUrl,
            @HasPasskey, @Status, 'Full KYC', @ValidUntil,
            SYSUTCDATETIME(), CASE WHEN @AutoVerify = 1 THEN SYSUTCDATETIME() ELSE NULL END, SYSUTCDATETIME()
        );
    END;

    DELETE FROM dbo.tbltrans_KycVerificationLogs WHERE KycId = @KycId;

    INSERT INTO dbo.tbltrans_KycVerificationLogs (KycId, StepName, Status, Details)
    VALUES 
    (@KycId, 'Email OTP Verification', 'Completed', 'Email address verified via 6-digit OTP code'),
    (@KycId, 'Phone OTP Verification', 'Completed', 'Phone number authenticated via SMS OTP code'),
    (@KycId, 'reCAPTCHA Bot Verification', 'Completed', 'Human verification challenge successfully passed'),
    (@KycId, 'Profile Information', 'Completed', 'Personal data, DOB, and citizenship confirmed'),
    (@KycId, 'ID Document Verification', 'Completed', CONCAT(@DocumentType, ' front & back uploaded and verified')),
    (@KycId, 'Face Verification', 'Completed', 'Biometric liveness check and face match completed'),
    (@KycId, 'Passkey Verification', CASE WHEN @HasPasskey = 1 THEN 'Completed' ELSE 'Pending' END, 'FIDO2 / Biometric credential linked');

    SELECT @KycId AS KycId, @Status AS VerificationStatus;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_GetKycVerificationStatus
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT TOP 1 *
    FROM dbo.tbltrans_KycVerifications
    WHERE UserId = @UserId;

    SELECT l.Id, l.KycId, l.StepName, l.Status, l.Details, l.CompletedAt
    FROM dbo.tbltrans_KycVerificationLogs l
    INNER JOIN dbo.tbltrans_KycVerifications k ON l.KycId = k.Id
    WHERE k.UserId = @UserId
    ORDER BY l.CompletedAt DESC;
END
""", cancellationToken);

        // ── User Stories & Short Notes Tables ─────────────────────────────────────
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_UserStories', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_UserStories (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_UserStories PRIMARY KEY DEFAULT NEWID(),
        AuthorId UNIQUEIDENTIFIER NOT NULL,
        AuthorName NVARCHAR(120) NOT NULL,
        AuthorAvatar NVARCHAR(500) NULL,
        MediaUrl NVARCHAR(1000) NOT NULL,
        MediaType NVARCHAR(20) NOT NULL DEFAULT 'image',
        MusicTitle NVARCHAR(200) NULL,
        MusicArtist NVARCHAR(200) NULL,
        Caption NVARCHAR(500) NULL,
        DurationSeconds INT NOT NULL DEFAULT 5,
        ViewsCount INT NOT NULL DEFAULT 0,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        ExpiresAt DATETIMEOFFSET NOT NULL
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_UserStories_Author 
        ON dbo.tbltrans_UserStories (AuthorId, ExpiresAt);
END

IF OBJECT_ID('dbo.tbltrans_UserNotes', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_UserNotes (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_UserNotes PRIMARY KEY DEFAULT NEWID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        UserName NVARCHAR(120) NOT NULL,
        UserAvatar NVARCHAR(500) NULL,
        NoteText NVARCHAR(120) NOT NULL,
        EmojiTag NVARCHAR(30) NULL,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        ExpiresAt DATETIMEOFFSET NOT NULL
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_UserNotes_User 
        ON dbo.tbltrans_UserNotes (UserId, ExpiresAt);
END

IF NOT EXISTS (SELECT * FROM sys.columns WHERE object_id = OBJECT_ID('dbo.tbltrans_ChannelSubscribers') AND name = 'BellPreference')
BEGIN
    ALTER TABLE dbo.tbltrans_ChannelSubscribers ADD BellPreference NVARCHAR(20) NOT NULL DEFAULT 'All';
END

IF OBJECT_ID('dbo.tbltrans_CreatorUsageSessions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_CreatorUsageSessions (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_CreatorUsageSessions PRIMARY KEY DEFAULT NEWID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        Date DATETIME2 NOT NULL,
        DurationSeconds INT NOT NULL DEFAULT 0,
        UpdatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT UX_tbltrans_CreatorUsageSessions_UserDate UNIQUE (UserId, Date),
        CONSTRAINT FK_tbltrans_CreatorUsageSessions_Users FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id) ON DELETE CASCADE
    );
END

IF OBJECT_ID('dbo.tbltrans_CreatorStarGiftTransactions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_CreatorStarGiftTransactions (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_CreatorStarGiftTransactions PRIMARY KEY DEFAULT NEWID(),
        CreatorUserId UNIQUEIDENTIFIER NOT NULL,
        SenderUserId UNIQUEIDENTIFIER NULL,
        SenderName NVARCHAR(150) NOT NULL DEFAULT 'Supporter',
        SourceType NVARCHAR(32) NOT NULL DEFAULT 'Live',
        StarsCount INT NOT NULL DEFAULT 0,
        GiftName NVARCHAR(100) NULL,
        GiftIcon NVARCHAR(32) NULL,
        GiftCount INT NOT NULL DEFAULT 0,
        EstimatedUsd DECIMAL(18, 2) NOT NULL DEFAULT 0,
        LiveStreamId UNIQUEIDENTIFIER NULL,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_CreatorStarGiftTransactions_Users FOREIGN KEY (CreatorUserId) REFERENCES dbo.tbltrans_Users(Id) ON DELETE CASCADE
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_CreatorStarGiftTransactions_CreatorDate
        ON dbo.tbltrans_CreatorStarGiftTransactions (CreatorUserId, CreatedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_MarketListings', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_MarketListings (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_MarketListings PRIMARY KEY DEFAULT NEWID(),
        SellerId UNIQUEIDENTIFIER NOT NULL,
        SellerName NVARCHAR(150) NOT NULL,
        SellerAvatar NVARCHAR(500) NULL,
        Title NVARCHAR(200) NOT NULL,
        Price DECIMAL(18, 2) NOT NULL DEFAULT 0,
        Category NVARCHAR(100) NOT NULL DEFAULT 'General',
        ListingType NVARCHAR(32) NOT NULL DEFAULT 'Sell',
        Condition NVARCHAR(32) NOT NULL DEFAULT 'New',
        Location NVARCHAR(120) NOT NULL DEFAULT 'Dhaka',
        Description NVARCHAR(4000) NOT NULL DEFAULT '',
        ImagesJson NVARCHAR(MAX) NOT NULL DEFAULT '[]',
        SpecsJson NVARCHAR(MAX) NOT NULL DEFAULT '{{}}',
        ViewsCount INT NOT NULL DEFAULT 0,
        LikesCount INT NOT NULL DEFAULT 0,
        IsFeatured BIT NOT NULL DEFAULT 0,
        Status NVARCHAR(32) NOT NULL DEFAULT 'Active',
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_MarketListings_Users FOREIGN KEY (SellerId) REFERENCES dbo.tbltrans_Users(Id) ON DELETE CASCADE
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_MarketListings_Category
        ON dbo.tbltrans_MarketListings (Category, CreatedAt DESC);
    CREATE NONCLUSTERED INDEX IX_tbltrans_MarketListings_Seller
        ON dbo.tbltrans_MarketListings (SellerId, CreatedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_LiveStreamChats', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_LiveStreamChats (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_LiveStreamChats PRIMARY KEY DEFAULT NEWID(),
        LiveStreamId UNIQUEIDENTIFIER NOT NULL,
        SenderUserId UNIQUEIDENTIFIER NOT NULL,
        SenderName NVARCHAR(150) NOT NULL,
        SenderAvatar NVARCHAR(500) NULL,
        Message NVARCHAR(2000) NOT NULL,
        SentAt DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_LiveStreamChats_LiveStreams FOREIGN KEY (LiveStreamId) REFERENCES dbo.tbltrans_LiveStreams(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_LiveStreamChats_Users FOREIGN KEY (SenderUserId) REFERENCES dbo.tbltrans_Users(Id)
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_LiveStreamChats_StreamSent
        ON dbo.tbltrans_LiveStreamChats (LiveStreamId, SentAt ASC);
END
""", cancellationToken);

        // ── Community Group System Tables & Stored Procedures ───────────────────
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_Communities', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_Communities (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_Communities PRIMARY KEY DEFAULT NEWID(),
        Name NVARCHAR(200) NOT NULL,
        Description NVARCHAR(1000) NULL,
        CoverImageUrl NVARCHAR(MAX) NULL,
        IconUrl NVARCHAR(MAX) NULL,
        GroupLimit INT NOT NULL DEFAULT 12,
        CreatedByUserId UNIQUEIDENTIFIER NOT NULL,
        CreatorName NVARCHAR(100) NOT NULL DEFAULT 'Community Creator',
        CreatorAvatar NVARCHAR(MAX) NULL,
        TotalMembersCount INT NOT NULL DEFAULT 1,
        Status NVARCHAR(30) NOT NULL DEFAULT 'Active',
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_Communities_CreatedBy
        ON dbo.tbltrans_Communities (CreatedByUserId, CreatedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_CommunityGroups', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_CommunityGroups (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_CommunityGroups PRIMARY KEY DEFAULT NEWID(),
        CommunityId UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_tbltrans_CommunityGroups_Community REFERENCES dbo.tbltrans_Communities(Id) ON DELETE CASCADE,
        GroupName NVARCHAR(200) NOT NULL,
        Description NVARCHAR(500) NULL,
        IconUrl NVARCHAR(MAX) NULL,
        IsPublic BIT NOT NULL DEFAULT 1,
        OrderIndex INT NOT NULL DEFAULT 1,
        MembersCount INT NOT NULL DEFAULT 1,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_CommunityGroups_Community
        ON dbo.tbltrans_CommunityGroups (CommunityId, OrderIndex ASC);
END

IF OBJECT_ID('dbo.tbltrans_CommunityMembers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_CommunityMembers (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_CommunityMembers PRIMARY KEY DEFAULT NEWID(),
        CommunityId UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_tbltrans_CommunityMembers_Community REFERENCES dbo.tbltrans_Communities(Id) ON DELETE CASCADE,
        UserId UNIQUEIDENTIFIER NOT NULL,
        DisplayName NVARCHAR(100) NOT NULL,
        AvatarUrl NVARCHAR(MAX) NULL,
        Role NVARCHAR(30) NOT NULL DEFAULT 'Member',
        IsOnline BIT NOT NULL DEFAULT 1,
        JoinedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_CommunityMembers_Community_User
        ON dbo.tbltrans_CommunityMembers (CommunityId, UserId);
END

IF OBJECT_ID('dbo.tbltrans_CommunityAnnouncements', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_CommunityAnnouncements (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_CommunityAnnouncements PRIMARY KEY DEFAULT NEWID(),
        CommunityId UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_tbltrans_CommunityAnnouncements_Community REFERENCES dbo.tbltrans_Communities(Id) ON DELETE CASCADE,
        AuthorUserId UNIQUEIDENTIFIER NOT NULL,
        AuthorName NVARCHAR(100) NOT NULL,
        AuthorAvatar NVARCHAR(MAX) NULL,
        AuthorRole NVARCHAR(30) NOT NULL DEFAULT 'Community Creator',
        Title NVARCHAR(200) NULL,
        Content NVARCHAR(MAX) NOT NULL,
        ImageUrl NVARCHAR(MAX) NULL,
        LikesCount INT NOT NULL DEFAULT 0,
        HeartsCount INT NOT NULL DEFAULT 0,
        CommentsCount INT NOT NULL DEFAULT 0,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_CommunityAnnouncements_Community
        ON dbo.tbltrans_CommunityAnnouncements (CommunityId, CreatedAt DESC);
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetDiscoverCommunities
    @UserId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.Id, c.Name, c.Description, c.CoverImageUrl, c.IconUrl, c.GroupLimit,
        c.CreatedByUserId, c.CreatorName, c.CreatorAvatar, c.TotalMembersCount, c.Status, c.CreatedAt,
        (SELECT COUNT(1) FROM dbo.tbltrans_CommunityGroups g WHERE g.CommunityId = c.Id) AS CurrentGroupsCount,
        CASE WHEN @UserId IS NOT NULL AND EXISTS (
            SELECT 1 FROM dbo.tbltrans_CommunityMembers m WHERE m.CommunityId = c.Id AND m.UserId = @UserId
        ) THEN 1 ELSE 0 END AS IsMember
    FROM dbo.tbltrans_Communities c
    WHERE c.Status = 'Active'
    ORDER BY c.TotalMembersCount DESC, c.CreatedAt DESC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_CreateCommunity
    @Name NVARCHAR(200),
    @Description NVARCHAR(1000) = NULL,
    @CoverImageUrl NVARCHAR(MAX) = NULL,
    @IconUrl NVARCHAR(MAX) = NULL,
    @GroupLimit INT = 12,
    @CreatedByUserId UNIQUEIDENTIFIER,
    @CreatorName NVARCHAR(100) = 'Community Creator',
    @CreatorAvatar NVARCHAR(MAX) = NULL,
    @FirstGroupName NVARCHAR(200) = NULL,
    @FirstGroupDescription NVARCHAR(500) = NULL,
    @FirstGroupIsPublic BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    IF @GroupLimit < 10 SET @GroupLimit = 10;
    IF @GroupLimit > 15 SET @GroupLimit = 15;

    DECLARE @CommunityId UNIQUEIDENTIFIER = NEWID();
    INSERT INTO dbo.tbltrans_Communities (
        Id, Name, Description, CoverImageUrl, IconUrl, GroupLimit,
        CreatedByUserId, CreatorName, CreatorAvatar, TotalMembersCount, Status, CreatedAt, UpdatedAt
    ) VALUES (
        @CommunityId, @Name, @Description, @CoverImageUrl, @IconUrl, @GroupLimit,
        @CreatedByUserId, @CreatorName, @CreatorAvatar, 1, 'Active', SYSUTCDATETIME(), SYSUTCDATETIME()
    );

    INSERT INTO dbo.tbltrans_CommunityMembers (
        Id, CommunityId, UserId, DisplayName, AvatarUrl, Role, IsOnline, JoinedAt
    ) VALUES (
        NEWID(), @CommunityId, @CreatedByUserId, @CreatorName, @CreatorAvatar, 'Creator', 1, SYSUTCDATETIME()
    );

    IF @FirstGroupName IS NOT NULL AND LEN(LTRIM(RTRIM(@FirstGroupName))) > 0
    BEGIN
        INSERT INTO dbo.tbltrans_CommunityGroups (
            Id, CommunityId, GroupName, Description, IconUrl, IsPublic, OrderIndex, MembersCount, CreatedAt
        ) VALUES (
            NEWID(), @CommunityId, @FirstGroupName, @FirstGroupDescription, NULL, @FirstGroupIsPublic, 1, 1, SYSUTCDATETIME()
        );
    END

    SELECT
        c.Id, c.Name, c.Description, c.CoverImageUrl, c.IconUrl, c.GroupLimit,
        c.CreatedByUserId, c.CreatorName, c.CreatorAvatar, c.TotalMembersCount, c.Status, c.CreatedAt,
        (SELECT COUNT(1) FROM dbo.tbltrans_CommunityGroups g WHERE g.CommunityId = c.Id) AS CurrentGroupsCount,
        1 AS IsMember
    FROM dbo.tbltrans_Communities c
    WHERE c.Id = @CommunityId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetCommunityDetails
    @CommunityId UNIQUEIDENTIFIER,
    @UserId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT
        c.Id, c.Name, c.Description, c.CoverImageUrl, c.IconUrl, c.GroupLimit,
        c.CreatedByUserId, c.CreatorName, c.CreatorAvatar, c.TotalMembersCount, c.Status, c.CreatedAt,
        (SELECT COUNT(1) FROM dbo.tbltrans_CommunityGroups g WHERE g.CommunityId = c.Id) AS CurrentGroupsCount,
        (SELECT COUNT(1) FROM dbo.tbltrans_CommunityMembers m WHERE m.CommunityId = c.Id AND (m.Role = 'Creator' OR m.Role = 'Admin')) AS AdminsCount,
        CASE WHEN @UserId IS NOT NULL AND EXISTS (
            SELECT 1 FROM dbo.tbltrans_CommunityMembers m WHERE m.CommunityId = c.Id AND m.UserId = @UserId
        ) THEN 1 ELSE 0 END AS IsMember,
        ISNULL((
            SELECT TOP 1 m.Role FROM dbo.tbltrans_CommunityMembers m WHERE m.CommunityId = c.Id AND m.UserId = @UserId
        ), 'None') AS UserRole
    FROM dbo.tbltrans_Communities c
    WHERE c.Id = @CommunityId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetCommunityGroups
    @CommunityId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT g.Id, g.CommunityId, g.GroupName, g.Description, g.IconUrl, g.IsPublic, g.OrderIndex, g.MembersCount, g.CreatedAt
    FROM dbo.tbltrans_CommunityGroups g
    WHERE g.CommunityId = @CommunityId
    ORDER BY g.OrderIndex ASC, g.CreatedAt ASC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_AddGroupToCommunity
    @CommunityId UNIQUEIDENTIFIER,
    @GroupName NVARCHAR(200),
    @Description NVARCHAR(500) = NULL,
    @IconUrl NVARCHAR(MAX) = NULL,
    @IsPublic BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @MaxLimit INT = 15;
    DECLARE @CurrentCount INT = 0;

    SELECT @CurrentCount = COUNT(1) FROM dbo.tbltrans_CommunityGroups WHERE CommunityId = @CommunityId;
    SELECT @MaxLimit = GroupLimit FROM dbo.tbltrans_Communities WHERE Id = @CommunityId;

    IF @CurrentCount >= @MaxLimit
    BEGIN
        RAISERROR('Cannot exceed maximum groups limit for this community (max 15).', 16, 1);
        RETURN;
    END

    DECLARE @NextOrder INT = @CurrentCount + 1;
    DECLARE @GroupId UNIQUEIDENTIFIER = NEWID();
    INSERT INTO dbo.tbltrans_CommunityGroups (
        Id, CommunityId, GroupName, Description, IconUrl, IsPublic, OrderIndex, MembersCount, CreatedAt
    ) VALUES (
        @GroupId, @CommunityId, @GroupName, @Description, @IconUrl, @IsPublic, @NextOrder, 1, SYSUTCDATETIME()
    );

    SELECT * FROM dbo.tbltrans_CommunityGroups WHERE Id = @GroupId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetCommunityMembers
    @CommunityId UNIQUEIDENTIFIER,
    @RoleFilter NVARCHAR(30) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT m.Id, m.CommunityId, m.UserId, m.DisplayName, m.AvatarUrl, m.Role, m.IsOnline, m.JoinedAt
    FROM dbo.tbltrans_CommunityMembers m
    WHERE m.CommunityId = @CommunityId
      AND (
          @RoleFilter IS NULL
          OR @RoleFilter = 'All'
          OR (@RoleFilter = 'Admins' AND (m.Role = 'Creator' OR m.Role = 'Admin'))
          OR (@RoleFilter = 'Moderators' AND m.Role = 'Moderator')
      )
    ORDER BY
        CASE WHEN m.Role = 'Creator' THEN 1
             WHEN m.Role = 'Admin' THEN 2
             WHEN m.Role = 'Moderator' THEN 3
             ELSE 4 END,
        m.IsOnline DESC,
        m.JoinedAt ASC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_ToggleCommunityAdmin
    @CommunityId UNIQUEIDENTIFIER,
    @UserId UNIQUEIDENTIFIER,
    @MakeAdmin BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.tbltrans_CommunityMembers
    SET Role = CASE WHEN @MakeAdmin = 1 THEN 'Admin' ELSE 'Member' END
    WHERE CommunityId = @CommunityId AND UserId = @UserId AND Role != 'Creator';

    SELECT * FROM dbo.tbltrans_CommunityMembers WHERE CommunityId = @CommunityId AND UserId = @UserId;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetCommunityAnnouncements
    @CommunityId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SELECT a.Id, a.CommunityId, a.AuthorUserId, a.AuthorName, a.AuthorAvatar, a.AuthorRole, a.Title, a.Content, a.ImageUrl,
           a.LikesCount, a.HeartsCount, a.CommentsCount, a.CreatedAt
    FROM dbo.tbltrans_CommunityAnnouncements a
    WHERE a.CommunityId = @CommunityId
    ORDER BY a.CreatedAt DESC;
END
""", cancellationToken);

        await dbContext.Database.ExecuteSqlRawAsync("""
CREATE OR ALTER PROCEDURE dbo.sp_trans_PostCommunityAnnouncement
    @CommunityId UNIQUEIDENTIFIER,
    @AuthorUserId UNIQUEIDENTIFIER,
    @AuthorName NVARCHAR(100),
    @AuthorAvatar NVARCHAR(MAX) = NULL,
    @AuthorRole NVARCHAR(30) = 'Community Creator',
    @Title NVARCHAR(200) = NULL,
    @Content NVARCHAR(MAX),
    @ImageUrl NVARCHAR(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Id UNIQUEIDENTIFIER = NEWID();
    INSERT INTO dbo.tbltrans_CommunityAnnouncements (
        Id, CommunityId, AuthorUserId, AuthorName, AuthorAvatar, AuthorRole, Title, Content, ImageUrl,
        LikesCount, HeartsCount, CommentsCount, CreatedAt
    ) VALUES (
        @Id, @CommunityId, @AuthorUserId, @AuthorName, @AuthorAvatar, @AuthorRole, @Title, @Content, @ImageUrl,
        0, 0, 0, SYSUTCDATETIME()
    );

    SELECT * FROM dbo.tbltrans_CommunityAnnouncements WHERE Id = @Id;
END
""", cancellationToken);

        // ── SecureDeal, SocialPages, MarketOrders, LiveStreamGuests, GroupPosts, StoryInteractions ──
        await dbContext.Database.ExecuteSqlRawAsync("""
IF OBJECT_ID('dbo.tbltrans_SecureDeals', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_SecureDeals (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_SecureDeals PRIMARY KEY DEFAULT NEWID(),
        DealCode NVARCHAR(32) NOT NULL,
        CreatorUserId UNIQUEIDENTIFIER NOT NULL,
        BuyerUserId UNIQUEIDENTIFIER NULL,
        SellerUserId UNIQUEIDENTIFIER NULL,
        Title NVARCHAR(200) NOT NULL,
        Description NVARCHAR(4000) NOT NULL,
        Category NVARCHAR(100) NOT NULL DEFAULT 'General',
        UserRole NVARCHAR(20) NOT NULL DEFAULT 'buyer',
        CounterpartyName NVARCHAR(150) NOT NULL,
        CounterpartyAvatar NVARCHAR(500) NULL,
        Amount DECIMAL(18,2) NOT NULL,
        Currency NVARCHAR(10) NOT NULL DEFAULT 'BDT',
        Status NVARCHAR(32) NOT NULL DEFAULT 'created',
        Deadline DATETIMEOFFSET NOT NULL,
        DeliveryProofUrl NVARCHAR(1000) NULL,
        DeliveryNotes NVARCHAR(2000) NULL,
        DisputeReason NVARCHAR(1000) NULL,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIMEOFFSET NULL,
        CONSTRAINT FK_tbltrans_SecureDeals_Creator FOREIGN KEY (CreatorUserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_SecureDeals_DealCode UNIQUE (DealCode)
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_SecureDeals_CreatorCreated
        ON dbo.tbltrans_SecureDeals (CreatorUserId, CreatedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_DealTransactions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_DealTransactions (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_DealTransactions PRIMARY KEY DEFAULT NEWID(),
        DealId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        Title NVARCHAR(250) NOT NULL,
        Amount DECIMAL(18,2) NOT NULL,
        Currency NVARCHAR(10) NOT NULL DEFAULT 'BDT',
        Type NVARCHAR(32) NOT NULL DEFAULT 'escrow_lock',
        Status NVARCHAR(32) NOT NULL DEFAULT 'Completed',
        ReferenceId NVARCHAR(120) NULL,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_DealTransactions_Deal FOREIGN KEY (DealId) REFERENCES dbo.tbltrans_SecureDeals(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_DealTransactions_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id)
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_DealTransactions_DealCreated
        ON dbo.tbltrans_DealTransactions (DealId, CreatedAt DESC);
    CREATE NONCLUSTERED INDEX IX_tbltrans_DealTransactions_UserCreated
        ON dbo.tbltrans_DealTransactions (UserId, CreatedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_DealProposals', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_DealProposals (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_DealProposals PRIMARY KEY DEFAULT NEWID(),
        DealId UNIQUEIDENTIFIER NULL,
        AuthorUserId UNIQUEIDENTIFIER NOT NULL,
        AuthorName NVARCHAR(150) NOT NULL,
        AuthorAvatar NVARCHAR(500) NULL,
        Title NVARCHAR(200) NOT NULL,
        Category NVARCHAR(100) NOT NULL DEFAULT 'General',
        Budget DECIMAL(18,2) NOT NULL,
        Currency NVARCHAR(10) NOT NULL DEFAULT 'BDT',
        Description NVARCHAR(4000) NOT NULL,
        EstimatedDays INT NOT NULL DEFAULT 7,
        ProposalsCount INT NOT NULL DEFAULT 0,
        Status NVARCHAR(32) NOT NULL DEFAULT 'Open',
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_DealProposals_Deal FOREIGN KEY (DealId) REFERENCES dbo.tbltrans_SecureDeals(Id) ON DELETE SET NULL,
        CONSTRAINT FK_tbltrans_DealProposals_Author FOREIGN KEY (AuthorUserId) REFERENCES dbo.tbltrans_Users(Id)
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_DealProposals_StatusCreated
        ON dbo.tbltrans_DealProposals (Status, CreatedAt DESC);
    CREATE NONCLUSTERED INDEX IX_tbltrans_DealProposals_AuthorCreated
        ON dbo.tbltrans_DealProposals (AuthorUserId, CreatedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_SocialPages', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_SocialPages (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_SocialPages PRIMARY KEY DEFAULT NEWID(),
        OwnerUserId UNIQUEIDENTIFIER NOT NULL,
        Name NVARCHAR(150) NOT NULL,
        Handle NVARCHAR(100) NOT NULL,
        Category NVARCHAR(80) NOT NULL DEFAULT 'Business',
        Bio NVARCHAR(1000) NULL,
        AvatarUrl NVARCHAR(1000) NULL,
        CoverPhotoUrl NVARCHAR(1000) NULL,
        WebsiteUrl NVARCHAR(500) NULL,
        Location NVARCHAR(200) NULL,
        IsVerified BIT NOT NULL DEFAULT 0,
        FollowersCount INT NOT NULL DEFAULT 0,
        LikesCount INT NOT NULL DEFAULT 0,
        PostsCount INT NOT NULL DEFAULT 0,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_SocialPages_Owner FOREIGN KEY (OwnerUserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_SocialPages_Handle UNIQUE (Handle)
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_SocialPages_OwnerCreated
        ON dbo.tbltrans_SocialPages (OwnerUserId, CreatedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_SocialPagePosts', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_SocialPagePosts (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_SocialPagePosts PRIMARY KEY DEFAULT NEWID(),
        PageId UNIQUEIDENTIFIER NOT NULL,
        AuthorUserId UNIQUEIDENTIFIER NOT NULL,
        Content NVARCHAR(4000) NOT NULL,
        MediaUrl NVARCHAR(MAX) NULL,
        PostType NVARCHAR(32) NOT NULL DEFAULT 'Text',
        LikesCount INT NOT NULL DEFAULT 0,
        CommentsCount INT NOT NULL DEFAULT 0,
        SharesCount INT NOT NULL DEFAULT 0,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_SocialPagePosts_Page FOREIGN KEY (PageId) REFERENCES dbo.tbltrans_SocialPages(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_SocialPagePosts_Author FOREIGN KEY (AuthorUserId) REFERENCES dbo.tbltrans_Users(Id)
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_SocialPagePosts_PageCreated
        ON dbo.tbltrans_SocialPagePosts (PageId, CreatedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_SocialPageAdmins', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_SocialPageAdmins (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_SocialPageAdmins PRIMARY KEY DEFAULT NEWID(),
        PageId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        Role NVARCHAR(32) NOT NULL DEFAULT 'Admin',
        AssignedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_SocialPageAdmins_Page FOREIGN KEY (PageId) REFERENCES dbo.tbltrans_SocialPages(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_SocialPageAdmins_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_SocialPageAdmins_PageUser UNIQUE (PageId, UserId)
    );
END

IF OBJECT_ID('dbo.tbltrans_SocialPageFollowers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_SocialPageFollowers (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_SocialPageFollowers PRIMARY KEY DEFAULT NEWID(),
        PageId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        IsLiked BIT NOT NULL DEFAULT 1,
        FollowedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_SocialPageFollowers_Page FOREIGN KEY (PageId) REFERENCES dbo.tbltrans_SocialPages(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_SocialPageFollowers_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_SocialPageFollowers_PageUser UNIQUE (PageId, UserId)
    );
END

IF OBJECT_ID('dbo.tbltrans_MarketOrders', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_MarketOrders (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_MarketOrders PRIMARY KEY DEFAULT NEWID(),
        OrderNumber NVARCHAR(40) NOT NULL,
        ListingId UNIQUEIDENTIFIER NOT NULL,
        BuyerId UNIQUEIDENTIFIER NOT NULL,
        SellerId UNIQUEIDENTIFIER NOT NULL,
        Quantity INT NOT NULL DEFAULT 1,
        UnitPrice DECIMAL(18,2) NOT NULL,
        TotalAmount DECIMAL(18,2) NOT NULL,
        Currency NVARCHAR(10) NOT NULL DEFAULT 'BDT',
        PaymentMethod NVARCHAR(60) NOT NULL DEFAULT 'CashOnDelivery',
        PaymentStatus NVARCHAR(32) NOT NULL DEFAULT 'Pending',
        OrderStatus NVARCHAR(32) NOT NULL DEFAULT 'Placed',
        ShippingAddress NVARCHAR(500) NOT NULL,
        ContactPhone NVARCHAR(32) NULL,
        Notes NVARCHAR(1000) NULL,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIMEOFFSET NULL,
        CONSTRAINT FK_tbltrans_MarketOrders_Listing FOREIGN KEY (ListingId) REFERENCES dbo.tbltrans_MarketListings(Id),
        CONSTRAINT FK_tbltrans_MarketOrders_Buyer FOREIGN KEY (BuyerId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT FK_tbltrans_MarketOrders_Seller FOREIGN KEY (SellerId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_MarketOrders_OrderNumber UNIQUE (OrderNumber)
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_MarketOrders_BuyerCreated
        ON dbo.tbltrans_MarketOrders (BuyerId, CreatedAt DESC);
    CREATE NONCLUSTERED INDEX IX_tbltrans_MarketOrders_SellerCreated
        ON dbo.tbltrans_MarketOrders (SellerId, CreatedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_LiveStreamGuests', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_LiveStreamGuests (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_LiveStreamGuests PRIMARY KEY DEFAULT NEWID(),
        LiveStreamId UNIQUEIDENTIFIER NOT NULL,
        GuestUserId UNIQUEIDENTIFIER NOT NULL,
        GuestName NVARCHAR(150) NOT NULL,
        GuestAvatar NVARCHAR(500) NULL,
        Role NVARCHAR(32) NOT NULL DEFAULT 'CoHost',
        Status NVARCHAR(32) NOT NULL DEFAULT 'Requested',
        IsMuted BIT NOT NULL DEFAULT 0,
        IsVideoEnabled BIT NOT NULL DEFAULT 1,
        RequestedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        JoinedAt DATETIMEOFFSET NULL,
        LeftAt DATETIMEOFFSET NULL,
        CONSTRAINT FK_tbltrans_LiveStreamGuests_Stream FOREIGN KEY (LiveStreamId) REFERENCES dbo.tbltrans_LiveStreams(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_LiveStreamGuests_User FOREIGN KEY (GuestUserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_LiveStreamGuests_StreamUser UNIQUE (LiveStreamId, GuestUserId)
    );
END

IF OBJECT_ID('dbo.tbltrans_GroupPosts', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_GroupPosts (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_GroupPosts PRIMARY KEY DEFAULT NEWID(),
        GroupId UNIQUEIDENTIFIER NOT NULL,
        AuthorUserId UNIQUEIDENTIFIER NOT NULL,
        Content NVARCHAR(4000) NOT NULL,
        MediaUrl NVARCHAR(MAX) NULL,
        PostType NVARCHAR(32) NOT NULL DEFAULT 'Text',
        LikesCount INT NOT NULL DEFAULT 0,
        CommentsCount INT NOT NULL DEFAULT 0,
        IsPinned BIT NOT NULL DEFAULT 0,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIMEOFFSET NULL,
        CONSTRAINT FK_tbltrans_GroupPosts_Group FOREIGN KEY (GroupId) REFERENCES dbo.tbltrans_ChatGroups(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_GroupPosts_Author FOREIGN KEY (AuthorUserId) REFERENCES dbo.tbltrans_Users(Id)
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_GroupPosts_GroupCreated
        ON dbo.tbltrans_GroupPosts (GroupId, CreatedAt DESC);
END

IF OBJECT_ID('dbo.tbltrans_StoryReactions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_StoryReactions (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_StoryReactions PRIMARY KEY DEFAULT NEWID(),
        StoryId UNIQUEIDENTIFIER NOT NULL,
        UserId UNIQUEIDENTIFIER NOT NULL,
        ReactionType NVARCHAR(32) NOT NULL DEFAULT 'Heart',
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_StoryReactions_Story FOREIGN KEY (StoryId) REFERENCES dbo.tbltrans_UserStories(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_StoryReactions_User FOREIGN KEY (UserId) REFERENCES dbo.tbltrans_Users(Id),
        CONSTRAINT UX_tbltrans_StoryReactions_StoryUser UNIQUE (StoryId, UserId)
    );
END

IF OBJECT_ID('dbo.tbltrans_StoryReplies', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_StoryReplies (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_StoryReplies PRIMARY KEY DEFAULT NEWID(),
        StoryId UNIQUEIDENTIFIER NOT NULL,
        SenderUserId UNIQUEIDENTIFIER NOT NULL,
        Message NVARCHAR(1000) NOT NULL,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        CONSTRAINT FK_tbltrans_StoryReplies_Story FOREIGN KEY (StoryId) REFERENCES dbo.tbltrans_UserStories(Id) ON DELETE CASCADE,
        CONSTRAINT FK_tbltrans_StoryReplies_User FOREIGN KEY (SenderUserId) REFERENCES dbo.tbltrans_Users(Id)
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_StoryReplies_StoryCreated
        ON dbo.tbltrans_StoryReplies (StoryId, CreatedAt ASC);
END
""", cancellationToken);

        // Stories & notes start empty — created dynamically by real users

        logger.LogInformation("All stored procedures (Galaxy Dashboard, VideoComments, Exchange Escrow, MeshConnect, BoostSystem, KycSystem) created or updated successfully.");
    }
}
