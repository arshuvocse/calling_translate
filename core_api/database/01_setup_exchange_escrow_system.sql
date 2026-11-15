-- ===============================================================================
-- P2P Smart Agent & Secure Escrow Payment System Database Schema & Procedures
-- ===============================================================================

USE [SmartBazarDbmssql];
GO

-- 1. Exchange Wallets Table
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
GO

-- 2. Exchange Rates & Country Configuration Table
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

    -- Seed Bangladesh configuration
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
GO

-- 3. Verified Exchange Agents Table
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

    -- Seed default agents matching diagram and screenshots
    INSERT INTO dbo.tbltrans_ExchangeAgents (
        Id, AgentCode, DisplayName, CountryCode, Currency, Tier, Rating, ReviewCount,
        TotalOrders, SuccessRate, AvgResponseTime, AvailableLiquidityBDT, SupportedMethodsJson,
        MinTradeLimitBDT, MaxTradeLimitBDT, PricePerUsdtBDT, IsOnline, IsActive, CreatedAt
    ) VALUES 
    (NEWID(), 'AG-BD-1028', 'RedWolf_ExchangeR', 'BD', 'BDT', 'Verified Elite', 5.00, 215, 2542, 99.95, '2-5 min', 1250000.00, '["bKash", "Nagad", "Bank"]', 500.00, 100000.00, 123.45, 1, 1, SYSUTCDATETIME()),
    (NEWID(), 'AG-BD-2056', 'BANGLADESH__P2P___', 'BD', 'BDT', 'Verified Pro', 4.90, 185, 1611, 100.00, '3-7 min', 950000.00, '["Nagad", "bKash", "Bank"]', 19000.00, 154212.00, 129.06, 1, 1, SYSUTCDATETIME()),
    (NEWID(), 'AG-BD-3098', 'SOTOTA', 'BD', 'BDT', 'Verified Pro', 4.80, 134, 2171, 100.00, '5-10 min', 780000.00, '["bKash", "Nagad", "Rocket"]', 500.00, 60000.00, 133.27, 1, 1, SYSUTCDATETIME()),
    (NEWID(), 'AG-BD-4172', 'BD_Merchant_0', 'BD', 'BDT', 'Verified Elite', 4.99, 310, 4172, 99.99, '2-4 min', 1850000.00, '["bKash", "Nagad", "Bank"]', 10000.00, 24550.00, 127.75, 1, 1, SYSUTCDATETIME()),
    (NEWID(), 'AG-BD-3595', 'LACCHI', 'BD', 'BDT', 'Verified Pro', 4.85, 95, 3595, 98.76, '4-8 min', 620000.00, '["bKash", "Nagad"]', 1000.00, 50000.00, 127.76, 1, 1, SYSUTCDATETIME());
END
GO

-- 4. Escrow Orders Table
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
        Status NVARCHAR(30) NOT NULL DEFAULT 'EscrowLocked', -- Initiated, EscrowLocked, AgentPaymentSent, CreatorConfirmed, Completed, Disputed, Cancelled
        EscrowLockedAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME(),
        AgentSentAt DATETIMEOFFSET NULL,
        CreatorConfirmedAt DATETIMEOFFSET NULL,
        CompletedAt DATETIMEOFFSET NULL,
        DisputeReason NVARCHAR(1000) NULL
    );

    CREATE INDEX IX_tbltrans_EscrowOrders_Creator ON dbo.tbltrans_EscrowOrders (CreatorUserId, Status);
    CREATE INDEX IX_tbltrans_EscrowOrders_Agent ON dbo.tbltrans_EscrowOrders (AgentId, Status);
END
GO

-- 5. Escrow Order Messages (Chat between Creator & Agent) Table
IF OBJECT_ID('dbo.tbltrans_EscrowOrderMessages', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.tbltrans_EscrowOrderMessages (
        Id UNIQUEIDENTIFIER NOT NULL CONSTRAINT PK_tbltrans_EscrowOrderMessages PRIMARY KEY,
        OrderId NVARCHAR(30) NOT NULL,
        SenderType NVARCHAR(20) NOT NULL, -- 'Creator', 'Agent', 'System'
        SenderName NVARCHAR(100) NOT NULL,
        Message NVARCHAR(4000) NOT NULL,
        AttachmentUrl NVARCHAR(MAX) NULL,
        SentAt DATETIMEOFFSET NOT NULL DEFAULT SYSUTCDATETIME()
    );

    CREATE INDEX IX_tbltrans_EscrowOrderMessages_OrderId ON dbo.tbltrans_EscrowOrderMessages (OrderId, SentAt);
END
GO

-- 6. Stored Procedure: sp_trans_GetOrCreateExchangeWallet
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

    SELECT 
        Id, UserId, ExchangeId, TotalBalance, AvailableBalance, PendingBalance, RewardBalance, LifetimeEarnings,
        Currency, VerificationLevel, IsActive, CreatedAt, UpdatedAt
    FROM dbo.tbltrans_ExchangeWallets
    WHERE UserId = @UserId;
END
GO

-- 7. Stored Procedure: sp_trans_GetSmartAgents
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetSmartAgents
    @CountryCode NVARCHAR(10) = 'BD',
    @AutoMatch BIT = 0
AS
BEGIN
    SET NOCOUNT ON;

    IF @AutoMatch = 1
    BEGIN
        -- Pick the single highest rated, lowest response time online agent
        SELECT TOP 1 *
        FROM dbo.tbltrans_ExchangeAgents
        WHERE CountryCode = @CountryCode AND IsOnline = 1 AND IsActive = 1
        ORDER BY Rating DESC, SuccessRate DESC, AvailableLiquidityBDT DESC;
    END
    ELSE
    BEGIN
        -- Return all verified online agents
        SELECT *
        FROM dbo.tbltrans_ExchangeAgents
        WHERE CountryCode = @CountryCode AND IsActive = 1
        ORDER BY IsOnline DESC, Rating DESC, SuccessRate DESC;
    END
END
GO

-- 8. Stored Procedure: sp_trans_CreateEscrowWithdrawOrder
CREATE OR ALTER PROCEDURE dbo.sp_trans_CreateEscrowWithdrawOrder
    @CreatorUserId UNIQUEIDENTIFIER,
    @AgentCode NVARCHAR(20),
    @AmountUSD DECIMAL(18,2),
    @PaymentMethod NVARCHAR(50),
    @RecipientAccountNo NVARCHAR(50),
    @RecipientAccountName NVARCHAR(100) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRANSACTION;

    -- 1. Check wallet
    DECLARE @WalletId UNIQUEIDENTIFIER, @AvailableBalance DECIMAL(18,2), @ExchangeId NVARCHAR(20);
    SELECT 
        @WalletId = Id, 
        @AvailableBalance = AvailableBalance, 
        @ExchangeId = ExchangeId
    FROM dbo.tbltrans_ExchangeWallets WITH (UPDLOCK, ROWLOCK)
    WHERE UserId = @CreatorUserId;

    IF @WalletId IS NULL OR @AvailableBalance < @AmountUSD
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR('Insufficient available balance in wallet for escrow lock.', 16, 1);
        RETURN;
    END

    -- 2. Lookup Agent
    DECLARE @AgentId UNIQUEIDENTIFIER, @AgentDisplayName NVARCHAR(100);
    SELECT @AgentId = Id, @AgentDisplayName = DisplayName
    FROM dbo.tbltrans_ExchangeAgents
    WHERE AgentCode = @AgentCode;

    IF @AgentId IS NULL
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR('Selected agent was not found.', 16, 1);
        RETURN;
    END

    -- 3. Lookup Rates
    DECLARE @RatePerUSD DECIMAL(18,2) = 110.20, @CompanyFeePercent DECIMAL(5,2) = 1.50, @AgentFeeFixedBDT DECIMAL(18,2) = 50.00;
    SELECT TOP 1
        @RatePerUSD = RatePerUSD,
        @CompanyFeePercent = CompanyFeePercent,
        @AgentFeeFixedBDT = AgentFeeFixedBDT
    FROM dbo.tbltrans_ExchangeRates
    WHERE CountryCode = 'BD';

    DECLARE @GrossAmountBDT DECIMAL(18,2) = @AmountUSD * @RatePerUSD;
    DECLARE @CompanyFeeBDT DECIMAL(18,2) = ROUND(@GrossAmountBDT * (@CompanyFeePercent / 100.0), 2);
    DECLARE @TotalFeesBDT DECIMAL(18,2) = @CompanyFeeBDT + @AgentFeeFixedBDT;
    DECLARE @NetPayoutBDT DECIMAL(18,2) = @GrossAmountBDT - @TotalFeesBDT;

    -- 4. Lock USD from Available Balance into Escrow
    UPDATE dbo.tbltrans_ExchangeWallets
    SET AvailableBalance = AvailableBalance - @AmountUSD,
        PendingBalance = PendingBalance + @AmountUSD,
        UpdatedAt = SYSUTCDATETIME()
    WHERE Id = @WalletId;

    -- 5. Generate Order ID
    DECLARE @OrderId NVARCHAR(30) = 'ORD-' + CONVERT(NVARCHAR(8), GETUTCDATE(), 112) + '-' + UPPER(SUBSTRING(REPLACE(CONVERT(NVARCHAR(36), NEWID()), '-', ''), 1, 6));

    -- 6. Insert Escrow Order
    INSERT INTO dbo.tbltrans_EscrowOrders (
        Id, OrderId, CreatorUserId, CreatorExchangeId, AgentId, AgentCode, OrderType,
        AmountUSD, ExchangeRate, GrossAmountBDT, CompanyFeeBDT, AgentFeeBDT, TotalFeesBDT, NetPayoutBDT,
        PaymentMethod, RecipientAccountNo, RecipientAccountName, Status, EscrowLockedAt
    ) VALUES (
        NEWID(), @OrderId, @CreatorUserId, @ExchangeId, @AgentId, @AgentCode, 'Withdraw',
        @AmountUSD, @RatePerUSD, @GrossAmountBDT, @CompanyFeeBDT, @AgentFeeFixedBDT, @TotalFeesBDT, @NetPayoutBDT,
        @PaymentMethod, @RecipientAccountNo, @RecipientAccountName, 'EscrowLocked', SYSUTCDATETIME()
    );

    -- 7. Add System Audit Chat
    INSERT INTO dbo.tbltrans_EscrowOrderMessages (
        Id, OrderId, SenderType, SenderName, Message, SentAt
    ) VALUES (
        NEWID(), @OrderId, 'System', 'Galaxy Escrow',
        'Order initiated. $' + CAST(@AmountUSD AS NVARCHAR(20)) + ' is locked in Company Escrow. Agent ' + @AgentDisplayName + ' will send ৳ ' + CAST(@NetPayoutBDT AS NVARCHAR(20)) + ' via ' + @PaymentMethod + '.',
        SYSUTCDATETIME()
    );

    COMMIT TRANSACTION;

    -- Return created order
    SELECT * FROM dbo.tbltrans_EscrowOrders WHERE OrderId = @OrderId;
END
GO

-- 9. Stored Procedure: sp_trans_AgentSendPayment
CREATE OR ALTER PROCEDURE dbo.sp_trans_AgentSendPayment
    @OrderId NVARCHAR(30),
    @AgentTrxId NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.tbltrans_EscrowOrders
    SET Status = 'AgentPaymentSent',
        AgentTrxId = @AgentTrxId,
        AgentSentAt = SYSUTCDATETIME()
    WHERE OrderId = @OrderId AND Status = 'EscrowLocked';

    INSERT INTO dbo.tbltrans_EscrowOrderMessages (
        Id, OrderId, SenderType, SenderName, Message, SentAt
    ) VALUES (
        NEWID(), @OrderId, 'Agent', 'Agent Payment Desk',
        'Money sent via selected channel. Transaction ID / Reference: ' + @AgentTrxId + '. Please check your account and confirm receipt.',
        SYSUTCDATETIME()
    );

    SELECT * FROM dbo.tbltrans_EscrowOrders WHERE OrderId = @OrderId;
END
GO

-- 10. Stored Procedure: sp_trans_CreatorConfirmReceive
CREATE OR ALTER PROCEDURE dbo.sp_trans_CreatorConfirmReceive
    @OrderId NVARCHAR(30),
    @CreatorUserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRANSACTION;

    DECLARE @AmountUSD DECIMAL(18,2), @Status NVARCHAR(30), @AgentId UNIQUEIDENTIFIER;
    SELECT 
        @AmountUSD = AmountUSD, 
        @Status = Status,
        @AgentId = AgentId
    FROM dbo.tbltrans_EscrowOrders WITH (UPDLOCK, ROWLOCK)
    WHERE OrderId = @OrderId AND CreatorUserId = @CreatorUserId;

    IF @Status NOT IN ('AgentPaymentSent', 'EscrowLocked')
    BEGIN
        ROLLBACK TRANSACTION;
        RAISERROR('Order is not in a valid state for release confirmation.', 16, 1);
        RETURN;
    END

    -- Finalize order
    UPDATE dbo.tbltrans_EscrowOrders
    SET Status = 'Completed',
        CreatorConfirmedAt = SYSUTCDATETIME(),
        CompletedAt = SYSUTCDATETIME()
    WHERE OrderId = @OrderId;

    -- Deduct from Creator Pending & Total Balance
    UPDATE dbo.tbltrans_ExchangeWallets
    SET TotalBalance = TotalBalance - @AmountUSD,
        PendingBalance = PendingBalance - @AmountUSD,
        UpdatedAt = SYSUTCDATETIME()
    WHERE UserId = @CreatorUserId;

    -- Update Agent stats
    UPDATE dbo.tbltrans_ExchangeAgents
    SET TotalOrders = TotalOrders + 1
    WHERE Id = @AgentId;

    -- Audit Chat
    INSERT INTO dbo.tbltrans_EscrowOrderMessages (
        Id, OrderId, SenderType, SenderName, Message, SentAt
    ) VALUES (
        NEWID(), @OrderId, 'System', 'Galaxy Escrow',
        'Creator confirmed payment receipt. $' + CAST(@AmountUSD AS NVARCHAR(20)) + ' released to Agent. Settlement complete.',
        SYSUTCDATETIME()
    );

    COMMIT TRANSACTION;

    SELECT * FROM dbo.tbltrans_EscrowOrders WHERE OrderId = @OrderId;
END
GO

-- 11. Stored Procedure: sp_trans_GetAdminExchangeDashboard
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetAdminExchangeDashboard
AS
BEGIN
    SET NOCOUNT ON;

    SELECT 
        COUNT(1) AS TotalTransactions,
        ISNULL(SUM(AmountUSD), 0.00) AS TotalVolumeUSD,
        ISNULL(SUM(CompanyFeeBDT), 0.00) AS TotalFeesEarnedBDT,
        (SELECT COUNT(1) FROM dbo.tbltrans_ExchangeAgents WHERE IsActive = 1) AS ActiveAgentsCount
    FROM dbo.tbltrans_EscrowOrders;

    -- Return Agents
    SELECT * FROM dbo.tbltrans_ExchangeAgents ORDER BY Rating DESC;

    -- Return Active Rates
    SELECT * FROM dbo.tbltrans_ExchangeRates;
END
GO

-- 12. Stored Procedure: sp_trans_GetEscrowOrderMessages
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetEscrowOrderMessages
    @OrderId NVARCHAR(30)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT * FROM dbo.tbltrans_EscrowOrderMessages
    WHERE OrderId = @OrderId
    ORDER BY SentAt ASC;
END
GO

-- 13. Stored Procedure: sp_trans_GetCreatorOrders
CREATE OR ALTER PROCEDURE dbo.sp_trans_GetCreatorOrders
    @CreatorUserId UNIQUEIDENTIFIER
AS
BEGIN
    SET NOCOUNT ON;

    SELECT TOP 20 * FROM dbo.tbltrans_EscrowOrders
    WHERE CreatorUserId = @CreatorUserId
    ORDER BY EscrowLockedAt DESC;
END
GO

-- 14. Stored Procedure: sp_trans_AddEscrowOrderMessage
CREATE OR ALTER PROCEDURE dbo.sp_trans_AddEscrowOrderMessage
    @OrderId NVARCHAR(30),
    @SenderType NVARCHAR(20),
    @SenderName NVARCHAR(100),
    @Message NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @MsgId UNIQUEIDENTIFIER = NEWID();
    DECLARE @Now DATETIMEOFFSET = SYSUTCDATETIME();

    INSERT INTO dbo.tbltrans_EscrowOrderMessages (
        Id, OrderId, SenderType, SenderName, Message, SentAt
    ) VALUES (
        @MsgId, @OrderId, @SenderType, @SenderName, @Message, @Now
    );

    SELECT * FROM dbo.tbltrans_EscrowOrderMessages WHERE Id = @MsgId;
END
GO


