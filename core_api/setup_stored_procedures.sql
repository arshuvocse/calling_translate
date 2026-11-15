-- ===============================================================================
-- Voice Translator Database Setup - Stored Procedures & Tables
-- ===============================================================================

USE [SmartBazarDbmssql];
GO

-- 1. Stored Procedure: sp_GetGalaxyDashboardSummary
IF OBJECT_ID('sp_GetGalaxyDashboardSummary', 'P') IS NOT NULL
    DROP PROCEDURE sp_GetGalaxyDashboardSummary;
GO

CREATE PROCEDURE sp_GetGalaxyDashboardSummary
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        (SELECT COUNT(1) FROM tbltrans_Users) AS TotalUsers,
        (SELECT COUNT(1) FROM tbltrans_CallSessions WHERE Status = 'Active') AS ActiveCalls,
        (SELECT COUNT(1) FROM tbltrans_TranslationLogs) AS TotalTranslations,
        (SELECT COUNT(1) FROM tbltrans_Rooms) AS ActiveRooms,
        (SELECT COUNT(1) FROM tbltrans_Spaces) AS TotalSpaces,
        (SELECT COUNT(1) FROM tbltrans_VideoItems) AS TotalVideos,
        (SELECT COUNT(1) FROM tbltrans_LiveStreams WHERE Status = 'Live') AS LiveStreamsCount;
END;
GO

-- 2. Stored Procedure: sp_GetUserChannelDetails
IF OBJECT_ID('sp_GetUserChannelDetails', 'P') IS NOT NULL
    DROP PROCEDURE sp_GetUserChannelDetails;
GO

CREATE PROCEDURE sp_GetUserChannelDetails
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        c.Id,
        c.UserId,
        c.Name,
        c.Handle,
        c.Description,
        c.AvatarUrl,
        c.SubscribersCount,
        c.CreatedAt,
        u.DisplayName AS OwnerName,
        u.Email AS OwnerEmail
    FROM tbltrans_Channels c
    INNER JOIN tbltrans_Users u ON c.UserId = u.Id
    WHERE c.UserId = @UserId;
END;
GO

-- 3. Stored Procedure: sp_GetLiveStreamsWithViewers
IF OBJECT_ID('sp_GetLiveStreamsWithViewers', 'P') IS NOT NULL
    DROP PROCEDURE sp_GetLiveStreamsWithViewers;
GO

CREATE PROCEDURE sp_GetLiveStreamsWithViewers
    @Status NVARCHAR(32) = 'Live'
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        ls.Id,
        ls.ChannelId,
        c.Name AS ChannelName,
        u.DisplayName AS HostName,
        'https://i.pravatar.cc/150?img=8' AS HostAvatar,
        ls.Title,
        ls.Category,
        ls.StreamKey,
        ls.Status,
        ls.ViewersCount,
        ls.StartedAt
    FROM tbltrans_LiveStreams ls
    LEFT JOIN tbltrans_Channels c ON ls.ChannelId = c.Id
    LEFT JOIN tbltrans_Users u ON ls.HostUserId = u.Id
    WHERE (@Status IS NULL OR LOWER(ls.Status) = LOWER(@Status))
    ORDER BY ls.StartedAt DESC;
END;
GO

-- 4. Stored Procedure: sp_AddVideoCommentAndIncrementCount
IF OBJECT_ID('sp_AddVideoCommentAndIncrementCount', 'P') IS NOT NULL
    DROP PROCEDURE sp_AddVideoCommentAndIncrementCount;
GO

CREATE PROCEDURE sp_AddVideoCommentAndIncrementCount
    @VideoId UNIQUEIDENTIFIER,
    @UserId UNIQUEIDENTIFIER,
    @CommentText NVARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @CommentId UNIQUEIDENTIFIER = NEWID();
    DECLARE @CreatedAt DATETIME = GETUTCDATE();

    INSERT INTO tbltrans_VideoComments (Id, VideoId, UserId, CommentText, CreatedAt)
    VALUES (@CommentId, @VideoId, @UserId, @CommentText, @CreatedAt);

    UPDATE tbltrans_VideoItems SET CommentsCount = CommentsCount + 1 WHERE Id = @VideoId;

    SELECT 
        @CommentId AS Id,
        @VideoId AS VideoId,
        @UserId AS UserId,
        @CommentText AS CommentText,
        @CreatedAt AS CreatedAt;
END;
GO

-- 5. Stored Procedure: sp_trans_GetUsers
IF OBJECT_ID('dbo.sp_trans_GetUsers', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_trans_GetUsers;
GO

CREATE PROCEDURE dbo.sp_trans_GetUsers
    @CurrentUserId UNIQUEIDENTIFIER = NULL,
    @Page INT = 1,
    @PageSize INT = 20
AS
BEGIN
    SET NOCOUNT ON;
    SELECT u.Id, u.DisplayName, u.Email, u.PreferredSourceLanguage, u.PreferredTargetLanguage,
           u.AvatarUrl, u.CoverPhotoUrl, u.Bio, u.Country, u.Username, u.IsVerified,
           u.FollowersCount, u.FollowingCount, u.FriendsCount, u.PostsCount, u.VideosCount, u.LiveStreamsCount,
           CASE WHEN f.FollowerUserId IS NOT NULL THEN 1 ELSE 0 END AS IsFollowing,
           CASE WHEN fr.Status = 'Accepted' THEN 1 ELSE 0 END AS IsFriend,
           ISNULL(fr.Status, 'None') AS FriendRequestStatus,
           u.CreatedAt
    FROM dbo.tbltrans_Users u
    LEFT JOIN dbo.tbltrans_UserFollowers f ON f.FollowingUserId = u.Id AND f.FollowerUserId = @CurrentUserId
    LEFT JOIN dbo.tbltrans_FriendRequests fr ON (fr.SenderUserId = @CurrentUserId AND fr.ReceiverUserId = u.Id) OR (fr.SenderUserId = u.Id AND fr.ReceiverUserId = @CurrentUserId)
    ORDER BY u.DisplayName
    OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO

-- 6. Stored Procedure: sp_trans_GetVideos
IF OBJECT_ID('dbo.sp_trans_GetVideos', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_trans_GetVideos;
GO

CREATE PROCEDURE dbo.sp_trans_GetVideos
    @VideoType NVARCHAR(50) = NULL,
    @Category NVARCHAR(100) = NULL,
    @CurrentUserId UNIQUEIDENTIFIER = NULL,
    @Page INT = 1,
    @PageSize INT = 20
AS
BEGIN
    SET NOCOUNT ON;
    SELECT v.Id, v.AuthorId, v.ChannelId, u.DisplayName AS AuthorName, u.AvatarUrl AS AuthorAvatar,
           c.Name AS ChannelName, c.Handle AS ChannelHandle, v.Title, v.Description, v.Category,
           v.VideoUrl, v.ThumbnailUrl, v.Duration, v.Privacy, v.OriginalLanguage,
           v.ViewsCount, v.LikesCount, v.CommentsCount, v.SharesCount,
           CASE WHEN s.UserId IS NOT NULL THEN 1 ELSE 0 END AS IsSaved,
           v.CreatedAt
    FROM dbo.tbltrans_VideoItems v
    INNER JOIN dbo.tbltrans_Users u ON v.AuthorId = u.Id
    LEFT JOIN dbo.tbltrans_Channels c ON v.ChannelId = c.Id
    LEFT JOIN dbo.tbltrans_SavedContents s ON s.ContentId = v.Id AND s.UserId = @CurrentUserId
    WHERE (@VideoType IS NULL OR LOWER(v.VideoType) = LOWER(@VideoType))
      AND (@Category IS NULL OR LOWER(v.Category) = LOWER(@Category))
    ORDER BY v.CreatedAt DESC
    OFFSET (@Page - 1) * @PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO

-- 7. Stored Procedure: sp_trans_ToggleReaction
IF OBJECT_ID('dbo.sp_trans_ToggleReaction', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_trans_ToggleReaction;
GO

CREATE PROCEDURE dbo.sp_trans_ToggleReaction
    @PostId UNIQUEIDENTIFIER,
    @UserId UNIQUEIDENTIFIER,
    @ReactionType NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.tbltrans_PostReactions WHERE PostId = @PostId AND UserId = @UserId)
    BEGIN
        DECLARE @Existing NVARCHAR(50);
        SELECT @Existing = ReactionType FROM dbo.tbltrans_PostReactions WHERE PostId = @PostId AND UserId = @UserId;
        IF LOWER(@Existing) = LOWER(@ReactionType)
        BEGIN
            DELETE FROM dbo.tbltrans_PostReactions WHERE PostId = @PostId AND UserId = @UserId;
            UPDATE dbo.tbltrans_ChannelPosts SET LikesCount = CASE WHEN LikesCount > 0 THEN LikesCount - 1 ELSE 0 END WHERE Id = @PostId;
        END
        ELSE
        BEGIN
            UPDATE dbo.tbltrans_PostReactions SET ReactionType = @ReactionType WHERE PostId = @PostId AND UserId = @UserId;
        END
    END
    ELSE
    BEGIN
        INSERT INTO dbo.tbltrans_PostReactions (Id, PostId, UserId, ReactionType, CreatedAt)
        VALUES (NEWID(), @PostId, @UserId, @ReactionType, SYSUTCDATETIME());
        UPDATE dbo.tbltrans_ChannelPosts SET LikesCount = LikesCount + 1 WHERE Id = @PostId;
    END
END;
GO

-- 8. Stored Procedure: sp_trans_RecordVideoProgress
IF OBJECT_ID('dbo.sp_trans_RecordVideoProgress', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_trans_RecordVideoProgress;
GO

CREATE PROCEDURE dbo.sp_trans_RecordVideoProgress
    @UserId UNIQUEIDENTIFIER,
    @VideoId UNIQUEIDENTIFIER,
    @StartPositionSeconds INT,
    @WatchDurationSeconds INT,
    @Completed BIT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.tbltrans_VideoItems SET ViewsCount = ViewsCount + 1 WHERE Id = @VideoId;

    IF EXISTS (SELECT 1 FROM dbo.tbltrans_WatchHistories WHERE UserId = @UserId AND VideoId = @VideoId)
    BEGIN
        UPDATE dbo.tbltrans_WatchHistories
        SET StartPositionSeconds = @StartPositionSeconds,
            WatchDurationSeconds = WatchDurationSeconds + @WatchDurationSeconds,
            Completed = @Completed,
            LastWatchedAt = SYSUTCDATETIME()
        WHERE UserId = @UserId AND VideoId = @VideoId;
    END
    ELSE
    BEGIN
        INSERT INTO dbo.tbltrans_WatchHistories (Id, UserId, VideoId, StartPositionSeconds, WatchDurationSeconds, Completed, LastWatchedAt)
        VALUES (NEWID(), @UserId, @VideoId, @StartPositionSeconds, @WatchDurationSeconds, @Completed, SYSUTCDATETIME());
    END
END;
GO

