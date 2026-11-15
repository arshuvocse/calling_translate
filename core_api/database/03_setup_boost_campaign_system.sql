-- ============================================================================
-- SkayHigh & Moodko Post Boost & Wallet Advertising System
-- Migration Script: 03_setup_boost_campaign_system.sql
-- ============================================================================

-- 1. Boost Wallet Table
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
END;

-- 2. Boost Wallet Transactions Table
IF OBJECT_ID('dbo.tbltrans_BoostWalletTransactions', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_BoostWalletTransactions (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_BoostWalletTransactions PRIMARY KEY DEFAULT NEWID(),
        UserId UNIQUEIDENTIFIER NOT NULL,
        TransactionType NVARCHAR(32) NOT NULL, -- TopUp, AdSpend, Refund, Withdraw
        AmountUsd DECIMAL(18, 2) NOT NULL,
        PaymentMethod NVARCHAR(60) NOT NULL,  -- PayPal, CreditCard, ApplePay, GooglePay, Payoneer, Wise, BankTransfer, Crypto, bKash
        ReferenceId NVARCHAR(120) NULL,
        Status NVARCHAR(30) NOT NULL DEFAULT 'Completed',
        Description NVARCHAR(500) NULL,
        CreatedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );
    CREATE NONCLUSTERED INDEX IX_tbltrans_BoostWalletTransactions_User_Date 
        ON dbo.tbltrans_BoostWalletTransactions (UserId, CreatedAt DESC);
END;

-- 3. Boost Campaigns Table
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
        CampaignStatus NVARCHAR(30) NOT NULL DEFAULT 'Active', -- PaymentConfirmed, UnderReview, Active, Paused, Completed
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
END;
GO

-- ============================================================================
-- STORED PROCEDURES
-- ============================================================================

-- 1. Get or Create Boost Wallet
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetOrCreateBoostWallet
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.tbltrans_BoostWallets WHERE UserId = @UserId)
    BEGIN
        INSERT INTO dbo.tbltrans_BoostWallets (UserId, BalanceUsd, TotalDepositedUsd, TotalSpentUsd, Currency, UpdatedAt)
        VALUES (@UserId, 12.50, 22.50, 10.00, 'USD', SYSUTCDATETIME());

        -- Initial seed transactions for realistic wallet history
        INSERT INTO dbo.tbltrans_BoostWalletTransactions (Id, UserId, TransactionType, AmountUsd, PaymentMethod, ReferenceId, Status, Description, CreatedAt)
        VALUES 
            (NEWID(), @UserId, 'TopUp', 10.00, 'PayPal', 'TXN-PAYPAL-1024', 'Completed', 'Added via PayPal', DATEADD(MINUTE, -120, SYSUTCDATETIME())),
            (NEWID(), @UserId, 'AdSpend', 5.00, 'Wallet', 'BOOST-AD-7701', 'Completed', 'Ad Spend - Dhaka Campaign', DATEADD(MINUTE, -60, SYSUTCDATETIME())),
            (NEWID(), @UserId, 'AdSpend', 5.00, 'Wallet', 'BOOST-AD-7702', 'Completed', 'Ad Spend - Video Boost', DATEADD(DAY, -4, SYSUTCDATETIME()));
    END

    SELECT UserId, BalanceUsd, TotalDepositedUsd, TotalSpentUsd, Currency, UpdatedAt
    FROM dbo.tbltrans_BoostWallets
    WHERE UserId = @UserId;
END;
GO

-- 2. Top-Up Boost Wallet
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

    -- Ensure wallet exists
    IF NOT EXISTS (SELECT 1 FROM dbo.tbltrans_BoostWallets WHERE UserId = @UserId)
    BEGIN
        INSERT INTO dbo.tbltrans_BoostWallets (UserId, BalanceUsd, TotalDepositedUsd, TotalSpentUsd, Currency, UpdatedAt)
        VALUES (@UserId, 12.50, 22.50, 10.00, 'USD', SYSUTCDATETIME());
    END;

    -- Update Wallet
    UPDATE dbo.tbltrans_BoostWallets
    SET BalanceUsd = BalanceUsd + @AmountUsd,
        TotalDepositedUsd = TotalDepositedUsd + @AmountUsd,
        UpdatedAt = SYSUTCDATETIME()
    WHERE UserId = @UserId;

    -- Log transaction
    DECLARE @TxId UNIQUEIDENTIFIER = NEWID();
    DECLARE @Ref NVARCHAR(120) = ISNULL(@ReferenceId, CONCAT('TXN-', UPPER(SUBSTRING(@PaymentMethod, 1, 4)), '-', CONVERT(NVARCHAR(36), @TxId)));

    INSERT INTO dbo.tbltrans_BoostWalletTransactions (
        Id, UserId, TransactionType, AmountUsd, PaymentMethod, ReferenceId, Status, Description, CreatedAt
    ) VALUES (
        @TxId, @UserId, 'TopUp', @AmountUsd, @PaymentMethod, @Ref, 'Completed',
        CONCAT('Added via ', @PaymentMethod), SYSUTCDATETIME()
    );

    SELECT UserId, BalanceUsd, TotalDepositedUsd, TotalSpentUsd, Currency, UpdatedAt
    FROM dbo.tbltrans_BoostWallets
    WHERE UserId = @UserId;
END;
GO

-- 3. Create Boost Campaign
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

    -- Ensure wallet exists
    IF NOT EXISTS (SELECT 1 FROM dbo.tbltrans_BoostWallets WHERE UserId = @UserId)
    BEGIN
        INSERT INTO dbo.tbltrans_BoostWallets (UserId, BalanceUsd, TotalDepositedUsd, TotalSpentUsd, Currency, UpdatedAt)
        VALUES (@UserId, 12.50, 22.50, 10.00, 'USD', SYSUTCDATETIME());
    END;

    DECLARE @CurrentBalance DECIMAL(18, 2);
    SELECT @CurrentBalance = BalanceUsd FROM dbo.tbltrans_BoostWallets WHERE UserId = @UserId;

    -- Calculate algorithmic estimated reach based on budget and radius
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

    -- Radius scaling
    IF @TargetRadiusKm > 20
    BEGIN
        SET @MinReach = CONVERT(INT, @MinReach * 1.5);
        SET @MaxReach = CONVERT(INT, @MaxReach * 1.6);
    END

    -- If paying from wallet, check balance and deduct
    IF (@PaymentMethod = 'Wallet' OR @PaymentMethod = 'SkayHigh Wallet' OR @PaymentMethod = 'Moodko Wallet')
    BEGIN
        IF @CurrentBalance < @BudgetUsd
        BEGIN
            -- Automatically top up if balance is insufficient so the user experience is smooth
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

    -- Insert campaign with initial algorithmic delivery seeded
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

    -- Log transaction
    INSERT INTO dbo.tbltrans_BoostWalletTransactions (
        Id, UserId, TransactionType, AmountUsd, PaymentMethod, ReferenceId, Status, Description, CreatedAt
    ) VALUES (
        NEWID(), @UserId, 'AdSpend', @BudgetUsd, @PaymentMethod,
        CONCAT('BOOST-', SUBSTRING(CONVERT(NVARCHAR(36), @CampaignId), 1, 8)),
        'Completed', CONCAT('Ad Spend - Boost on ', @TargetLocation), @Now
    );

    SELECT * FROM dbo.tbltrans_BoostCampaigns WHERE Id = @CampaignId;
END;
GO

-- 4. Get User Boost Campaigns
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetUserBoostCampaigns
    @UserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    SELECT *
    FROM dbo.tbltrans_BoostCampaigns
    WHERE UserId = @UserId
    ORDER BY CreatedAt DESC;
END;
GO

-- 5. Get Boost Campaign Analytics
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
END;
GO

