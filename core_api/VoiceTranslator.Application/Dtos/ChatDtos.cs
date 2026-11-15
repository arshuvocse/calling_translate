namespace VoiceTranslator.Application.Dtos;

public sealed record SendMessageExtendedRequest(
    Guid? RecipientUserId,
    string? Message,
    string? MessageType = "Text",
    string? MediaUrl = null,
    string? ClientMessageId = null,
    Guid? ReplyToMessageId = null,
    Guid? GroupId = null,
    int? VoiceDurationSeconds = null,
    string? FileName = null,
    long? FileSize = null);

public sealed record ChatMessageExtendedResponse(
    Guid Id,
    Guid SenderUserId,
    Guid? RecipientUserId,
    Guid? GroupId,
    string Message,
    string MessageType,
    string? MediaUrl,
    string? ClientMessageId,
    string DeliveryStatus,
    DateTimeOffset? DeliveredAt,
    DateTimeOffset? ReadAt,
    Guid? ReplyToMessageId,
    bool IsEdited,
    DateTimeOffset? EditedAt,
    bool IsDeleted,
    int? VoiceDurationSeconds,
    string? FileName,
    long? FileSize,
    string? SourceLanguage,
    string? TargetLanguage,
    string? TranslatedMessage,
    DateTimeOffset CreatedAt);

public sealed record BatchSyncMessageItem(
    string ClientMessageId,
    Guid? RecipientUserId,
    Guid? GroupId,
    string Message,
    string MessageType,
    string? MediaUrl,
    Guid? ReplyToMessageId,
    int? VoiceDurationSeconds,
    DateTimeOffset ClientTimestamp);

public sealed record BatchSyncRequest(List<BatchSyncMessageItem> Messages);

public sealed record BatchSyncResultItem(
    string ClientMessageId,
    Guid ServerMessageId,
    string Status,
    DateTimeOffset CreatedAt);

public sealed record BatchSyncResponse(
    List<BatchSyncResultItem> SyncedMessages,
    DateTimeOffset SyncedAt);

public sealed record UpdateDeliveryStatusRequest(
    List<Guid> MessageIds,
    string Status); // Delivered, Read

public sealed record EditMessageRequest(
    Guid MessageId,
    string NewMessage);

// Group Chat DTOs
public sealed record GroupDto(
    Guid Id,
    string Name,
    string? Description,
    string? AvatarUrl,
    string InviteCode,
    Guid CreatedByUserId,
    bool IsPublic,
    int MembersCount,
    DateTimeOffset CreatedAt);

public sealed record CreateGroupRequest(
    string Name,
    string? Description = null,
    string? AvatarUrl = null,
    bool IsPublic = false,
    List<Guid>? InitialMemberIds = null);

public sealed record JoinGroupByCodeRequest(string InviteCode);

public sealed record GroupMemberDto(
    Guid UserId,
    string DisplayName,
    string? AvatarUrl,
    string Role,
    bool IsMuted,
    DateTimeOffset JoinedAt);

public sealed record AddGroupMemberRequest(Guid UserId, string Role = "Member");

// Meeting Room Host Action DTO
public sealed record RoomActionRequest(
    string Action, // mute, unmute, kick, raise-hand, lower-hand, toggle-screen-share
    Guid? TargetUserId = null);
