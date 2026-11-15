-- ============================================================================
-- SkayHigh Community Group System
-- Migration Script: 05_setup_community_group_system.sql
-- ============================================================================

-- 1. Communities Table
IF OBJECT_ID('dbo.tbltrans_Communities', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_Communities (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_Communities PRIMARY KEY DEFAULT NEWID(),
        Name NVARCHAR(200) NOT NULL,
        Description NVARCHAR(1000) NULL,
        CoverImageUrl NVARCHAR(MAX) NULL,
        IconUrl NVARCHAR(MAX) NULL,
        GroupLimit INT NOT NULL DEFAULT 12, -- Enforced between 10 and 15
        CreatedByUserId UNIQUEIDENTIFIER NOT NULL,
        CreatorName NVARCHAR(100) NOT NULL DEFAULT 'Rafiqul Hasan',
        CreatorAvatar NVARCHAR(MAX) NULL,
        TotalMembersCount INT NOT NULL DEFAULT 1,
        Status NVARCHAR(30) NOT NULL DEFAULT 'Active',
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        UpdatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_Communities_CreatedBy 
        ON dbo.tbltrans_Communities (CreatedByUserId, CreatedAt DESC);
END;
GO

-- 2. Community Groups Table (10 to 15 groups per Community)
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
        MembersCount INT NOT NULL DEFAULT 100,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_CommunityGroups_Community 
        ON dbo.tbltrans_CommunityGroups (CommunityId, OrderIndex ASC);
END;
GO

-- 3. Community Members Table
IF OBJECT_ID('dbo.tbltrans_CommunityMembers', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_CommunityMembers (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_CommunityMembers PRIMARY KEY DEFAULT NEWID(),
        CommunityId UNIQUEIDENTIFIER NOT NULL CONSTRAINT FK_tbltrans_CommunityMembers_Community REFERENCES dbo.tbltrans_Communities(Id) ON DELETE CASCADE,
        UserId UNIQUEIDENTIFIER NOT NULL,
        DisplayName NVARCHAR(100) NOT NULL,
        AvatarUrl NVARCHAR(MAX) NULL,
        Role NVARCHAR(30) NOT NULL DEFAULT 'Member', -- Creator, Admin, Moderator, Member
        IsOnline BIT NOT NULL DEFAULT 1,
        JoinedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_CommunityMembers_Community_User 
        ON dbo.tbltrans_CommunityMembers (CommunityId, UserId);
END;
GO

-- 4. Community Announcements Table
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
END;
GO

-- ============================================================================
-- STORED PROCEDURES
-- ============================================================================

-- 1. Get Discover & My Communities
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetDiscoverCommunities
    @UserId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        c.Id,
        c.Name,
        c.Description,
        c.CoverImageUrl,
        c.IconUrl,
        c.GroupLimit,
        c.CreatedByUserId,
        c.CreatorName,
        c.CreatorAvatar,
        c.TotalMembersCount,
        c.Status,
        c.CreatedAt,
        (SELECT COUNT(1) FROM dbo.tbltrans_CommunityGroups g WHERE g.CommunityId = c.Id) AS CurrentGroupsCount,
        CASE WHEN @UserId IS NOT NULL AND EXISTS (
            SELECT 1 FROM dbo.tbltrans_CommunityMembers m WHERE m.CommunityId = c.Id AND m.UserId = @UserId
        ) THEN 1 ELSE 0 END AS IsMember
    FROM dbo.tbltrans_Communities c
    WHERE c.Status = 'Active'
    ORDER BY c.TotalMembersCount DESC, c.CreatedAt DESC;
END;
GO

-- 2. Create Community (Enforcing 10 to 15 group limit)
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

    -- Enforce rule: 10 to 15 groups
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

    -- Add Creator as member with 'Creator' role
    INSERT INTO dbo.tbltrans_CommunityMembers (
        Id, CommunityId, UserId, DisplayName, AvatarUrl, Role, IsOnline, JoinedAt
    ) VALUES (
        NEWID(), @CommunityId, @CreatedByUserId, @CreatorName, @CreatorAvatar, 'Creator', 1, SYSUTCDATETIME()
    );

    -- Add first group if specified
    IF @FirstGroupName IS NOT NULL AND LEN(LTRIM(RTRIM(@FirstGroupName))) > 0
    BEGIN
        INSERT INTO dbo.tbltrans_CommunityGroups (
            Id, CommunityId, GroupName, Description, IconUrl, IsPublic, OrderIndex, MembersCount, CreatedAt
        ) VALUES (
            NEWID(), @CommunityId, @FirstGroupName, @FirstGroupDescription, NULL, @FirstGroupIsPublic, 1, 1, SYSUTCDATETIME()
        );
    END

    -- Return created community
    SELECT 
        c.Id, c.Name, c.Description, c.CoverImageUrl, c.IconUrl, c.GroupLimit,
        c.CreatedByUserId, c.CreatorName, c.CreatorAvatar, c.TotalMembersCount,
        c.Status, c.CreatedAt,
        (SELECT COUNT(1) FROM dbo.tbltrans_CommunityGroups g WHERE g.CommunityId = c.Id) AS CurrentGroupsCount,
        1 AS IsMember
    FROM dbo.tbltrans_Communities c
    WHERE c.Id = @CommunityId;
END;
GO

-- 3. Get Community Details
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetCommunityDetails
    @CommunityId UNIQUEIDENTIFIER,
    @UserId UNIQUEIDENTIFIER = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        c.Id, c.Name, c.Description, c.CoverImageUrl, c.IconUrl, c.GroupLimit,
        c.CreatedByUserId, c.CreatorName, c.CreatorAvatar, c.TotalMembersCount,
        c.Status, c.CreatedAt,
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
END;
GO

-- 4. Get Community Groups (Ordered 1 to 15)
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetCommunityGroups
    @CommunityId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        g.Id,
        g.CommunityId,
        g.GroupName,
        g.Description,
        g.IconUrl,
        g.IsPublic,
        g.OrderIndex,
        g.MembersCount,
        g.CreatedAt
    FROM dbo.tbltrans_CommunityGroups g
    WHERE g.CommunityId = @CommunityId
    ORDER BY g.OrderIndex ASC, g.CreatedAt ASC;
END;
GO

-- 5. Add or Link Group to Community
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
        @GroupId, @CommunityId, @GroupName, @Description, @IconUrl, @IsPublic, @NextOrder, 150, SYSUTCDATETIME()
    );

    SELECT * FROM dbo.tbltrans_CommunityGroups WHERE Id = @GroupId;
END;
GO

-- 6. Get Community Members
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetCommunityMembers
    @CommunityId UNIQUEIDENTIFIER,
    @RoleFilter NVARCHAR(30) = NULL -- 'All', 'Admins', 'Moderators'
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        m.Id,
        m.CommunityId,
        m.UserId,
        m.DisplayName,
        m.AvatarUrl,
        m.Role,
        m.IsOnline,
        m.JoinedAt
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
END;
GO

-- 7. Add / Toggle Admin Role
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
END;
GO

-- 8. Get Community Announcements
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetCommunityAnnouncements
    @CommunityId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        a.Id,
        a.CommunityId,
        a.AuthorUserId,
        a.AuthorName,
        a.AuthorAvatar,
        a.AuthorRole,
        a.Title,
        a.Content,
        a.ImageUrl,
        a.LikesCount,
        a.HeartsCount,
        a.CommentsCount,
        a.CreatedAt
    FROM dbo.tbltrans_CommunityAnnouncements a
    WHERE a.CommunityId = @CommunityId
    ORDER BY a.CreatedAt DESC;
END;
GO

-- 9. Post Community Announcement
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
        12, 245, 8, SYSUTCDATETIME()
    );

    SELECT * FROM dbo.tbltrans_CommunityAnnouncements WHERE Id = @Id;
END;
GO

-- ============================================================================
-- SEED DEFAULT COMMUNITY FROM INFOGRAPHIC: "Travelers United" (12 Groups • 8.4K members)
-- ============================================================================
DECLARE @SeedCommId UNIQUEIDENTIFIER = 'AAAAAAAA-1111-2222-3333-444444444444';
DECLARE @CreatorId UNIQUEIDENTIFIER = 'BBBBBBBB-1111-2222-3333-444444444444';

IF NOT EXISTS (SELECT 1 FROM dbo.tbltrans_Communities WHERE Id = @SeedCommId)
BEGIN
    -- 1. Insert Community
    INSERT INTO dbo.tbltrans_Communities (
        Id, Name, Description, CoverImageUrl, IconUrl, GroupLimit, CreatedByUserId,
        CreatorName, CreatorAvatar, TotalMembersCount, Status, CreatedAt, UpdatedAt
    ) VALUES (
        @SeedCommId,
        'Travelers United',
        'Explore the world together. Share your travel stories, photos and tips.',
        'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?auto=format&fit=crop&w=1200&q=80',
        'https://images.unsplash.com/photo-1488646953014-85cb44e25828?auto=format&fit=crop&w=300&q=80',
        12,
        @CreatorId,
        'Rafiqul Hasan',
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=300&q=80',
        8420,
        'Active',
        SYSUTCDATETIME(),
        SYSUTCDATETIME()
    );

    -- 2. Insert 12 Groups (Matching Infographic Screens 8 & 10)
    INSERT INTO dbo.tbltrans_CommunityGroups (Id, CommunityId, GroupName, Description, IconUrl, IsPublic, OrderIndex, MembersCount)
    VALUES
        (NEWID(), @SeedCommId, 'General Chat', 'General community conversations and introductions', 'https://images.unsplash.com/photo-1517486808906-6ca8b3f04846?w=200', 1, 1, 2300),
        (NEWID(), @SeedCommId, 'Travel Photos', 'Share amazing travel photos, editing tips and locations', 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=200', 1, 2, 1800),
        (NEWID(), @SeedCommId, 'Trip Planning', 'Get itinerary suggestions and travel route advice', 'https://images.unsplash.com/photo-1488646953014-85cb44e25828?w=200', 1, 3, 1200),
        (NEWID(), @SeedCommId, 'Bangladesh Travel', 'Explore Sajek, Cox Bazar, Sylhet and hidden gems in BD', 'https://images.unsplash.com/photo-1608958435020-e8a7109ba809?w=200', 1, 4, 980),
        (NEWID(), @SeedCommId, 'International Travel', 'Visa advice, flight hacks and foreign travel discussion', 'https://images.unsplash.com/photo-1502602898657-3e91760cbb34?w=200', 1, 5, 1400),
        (NEWID(), @SeedCommId, 'Solo Travelers', 'Safety tips and stories for independent solo wanderers', 'https://images.unsplash.com/photo-1501555088652-021faa106b9b?w=200', 1, 6, 760),
        (NEWID(), @SeedCommId, 'Travel Tips & Guide', 'Packing checklists, budgeting and budget hotel advice', 'https://images.unsplash.com/photo-1476514525535-07fb3b4ae5f1?w=200', 1, 7, 1100),
        (NEWID(), @SeedCommId, 'Hotel & Stay', 'Resort reviews, Airbnb experiences and discount codes', 'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=200', 1, 8, 640),
        (NEWID(), @SeedCommId, 'Food & Culture', 'Local delicacies, night markets and cultural etiquette', 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?w=200', 1, 9, 920),
        (NEWID(), @SeedCommId, 'Backpacking', 'Trekking, camping, ultralight gear and wilderness', 'https://images.unsplash.com/photo-1551632811-561732d1e306?w=200', 1, 10, 530),
        (NEWID(), @SeedCommId, 'Travel Photography', 'DSLR, Drone and Mobile photography techniques', 'https://images.unsplash.com/photo-1512453979798-5ea266f8880c?w=200', 1, 11, 890),
        (NEWID(), @SeedCommId, 'Adventure Gear', 'Rucksacks, hiking boots, powerbanks and jackets', 'https://images.unsplash.com/photo-1522199755839-a2bacb67c546?w=200', 1, 12, 610);

    -- 3. Insert Members & Admins (Matching Infographic Screens 12 & 13)
    INSERT INTO dbo.tbltrans_CommunityMembers (Id, CommunityId, UserId, DisplayName, AvatarUrl, Role, IsOnline)
    VALUES
        (NEWID(), @SeedCommId, @CreatorId, 'Rafiqul Hasan', 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200', 'Creator', 1),
        (NEWID(), @SeedCommId, NEWID(), 'Sadia Rahman', 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=200', 'Admin', 1),
        (NEWID(), @SeedCommId, NEWID(), 'Tanvir Ahmed', 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=200', 'Admin', 1),
        (NEWID(), @SeedCommId, NEWID(), 'Nusrat Jahan', 'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=200', 'Admin', 0),
        (NEWID(), @SeedCommId, NEWID(), 'Arif Khan', 'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=200', 'Admin', 1),
        (NEWID(), @SeedCommId, NEWID(), 'Mim Akter', 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=200', 'Member', 0);

    -- 4. Insert Community Announcement (Matching Infographic Screen 14)
    INSERT INTO dbo.tbltrans_CommunityAnnouncements (
        Id, CommunityId, AuthorUserId, AuthorName, AuthorAvatar, AuthorRole, Title, Content, ImageUrl,
        LikesCount, HeartsCount, CommentsCount
    ) VALUES (
        NEWID(),
        @SeedCommId,
        @CreatorId,
        'Rafiqul Hasan',
        'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200',
        'Community Creator',
        'Welcome to Travelers United!',
        'Welcome to Travelers United! Please follow the group rules and be respectful with everyone. Happy travels!',
        'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&w=1200&q=80',
        12,
        245,
        8
    );
END;
GO

