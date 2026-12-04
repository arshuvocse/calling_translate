using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;
using VoiceTranslator.Application.Abstractions;
using VoiceTranslator.Application.Dtos;
using VoiceTranslator.Application.Services;
using VoiceTranslator.Domain.Entities;

namespace VoiceTranslator.Api.Hubs;

[Authorize]
public sealed class CallHub(
    IApplicationDbContext dbContext,
    LiveTranslationProcessor translationProcessor,
    IGeminiLiveTranslationService geminiLiveService) : Hub
{
    public override async Task OnConnectedAsync()
    {
        var userId = CurrentUserId();
        await Groups.AddToGroupAsync(Context.ConnectionId, UserGroup(userId));
        await base.OnConnectedAsync();
    }

    public async Task<StartCallResponse> StartCall(StartCallRequest request)
    {
        var callerUserId = CurrentUserId();
        if (request.CalleeUserId == Guid.Empty || callerUserId == request.CalleeUserId)
            throw new HubException("A different callee user is required.");

        var calleeUser = await dbContext.Users
            .AsNoTracking()
            .FirstOrDefaultAsync(x => x.Id == request.CalleeUserId, Context.ConnectionAborted);
        if (calleeUser is null)
            throw new HubException("Callee user was not found.");

        static string ClampLang(string? raw, string fallback)
        {
            var value = string.IsNullOrWhiteSpace(raw) ? fallback : raw.Trim();
            return value.Length > 12 ? value[..12] : value;
        }

        var callerSrc = ClampLang(request.SourceLanguage, "en-US");
        var calleeSrc = ClampLang(
            !string.IsNullOrWhiteSpace(calleeUser.PreferredSourceLanguage)
                ? calleeUser.PreferredSourceLanguage
                : request.CalleeSourceLanguage,
            "en-US");

        string callerTgt;
        string calleeTgt;

        if (!string.Equals(callerSrc, calleeSrc, StringComparison.OrdinalIgnoreCase))
        {
            calleeTgt = callerSrc;
            if (string.IsNullOrWhiteSpace(request.TargetLanguage) ||
                (string.Equals(request.TargetLanguage.Trim(), "en-US", StringComparison.OrdinalIgnoreCase) && !string.Equals(calleeSrc, "en-US", StringComparison.OrdinalIgnoreCase)))
            {
                callerTgt = calleeSrc;
            }
            else
            {
                callerTgt = ClampLang(request.TargetLanguage, calleeSrc);
            }
        }
        else
        {
            callerTgt = ClampLang(request.TargetLanguage, calleeSrc);
            calleeTgt = ClampLang(calleeUser.PreferredTargetLanguage, callerSrc);
        }

        var session = new CallSession
        {
            StartedByUserId = callerUserId,
            Status = "ringing",
            IsVideo = request.IsVideo,
            Participants =
            [
                new CallParticipant
                {
                    UserId = callerUserId,
                    SourceLanguage = callerSrc,
                    TargetLanguage = callerTgt
                },
                new CallParticipant
                {
                    UserId = request.CalleeUserId,
                    SourceLanguage = calleeSrc,
                    TargetLanguage = calleeTgt
                }
            ]
        };

        dbContext.CallSessions.Add(session);
        await dbContext.SaveChangesAsync(Context.ConnectionAborted);

        var incoming = new IncomingCallMessage(
            session.Id,
            callerUserId,
            request.CallerDisplayName,
            calleeSrc,
            calleeTgt,
            request.IsVideo);

        await Clients.Group(UserGroup(request.CalleeUserId)).SendAsync("IncomingCall", incoming, Context.ConnectionAborted);
        return new StartCallResponse(session.Id, "ringing");
    }

    public async Task AcceptCall(Guid callSessionId)
    {
        var userId = CurrentUserId();
        var session = await LoadSession(callSessionId);
        EnsureParticipant(session, userId);
        session.Status = "live";
        await dbContext.SaveChangesAsync(Context.ConnectionAborted);

        await Clients.Groups(UserGroups(session)).SendAsync("CallAccepted", new CallStatusMessage(callSessionId, "live"), Context.ConnectionAborted);
    }

    public async Task RejectCall(Guid callSessionId)
    {
        var userId = CurrentUserId();
        var session = await LoadSession(callSessionId);
        EnsureParticipant(session, userId);
        session.Status = "rejected";
        session.EndedAt = DateTimeOffset.UtcNow;
        await dbContext.SaveChangesAsync(Context.ConnectionAborted);

        await Clients.Groups(UserGroups(session)).SendAsync("CallRejected", new CallStatusMessage(callSessionId, "rejected"), Context.ConnectionAborted);
    }

    public async Task SendOffer(WebRtcSignalMessage message) => await RelaySignal("ReceiveOffer", message);

    public async Task SendAnswer(WebRtcSignalMessage message) => await RelaySignal("ReceiveAnswer", message);

    public async Task SendIceCandidate(IceCandidateSignalMessage message) => await RelaySignal("ReceiveIceCandidate", message);

    public async Task SendAudioChunk(LiveAudioRequest request)
    {
        var senderUserId = CurrentUserId();
        if (request.SenderUserId != senderUserId)
            throw new HubException("Audio sender does not match the authenticated user.");

        var session = await LoadSession(request.CallSessionId);
        var senderParticipant = EnsureParticipant(session, senderUserId);
        var remoteParticipants = session.Participants
            .Where(x => x.UserId != senderUserId && x.LeftAt is null)
            .ToList();
        var recipient = remoteParticipants.FirstOrDefault() ?? OtherParticipant(session, senderUserId);
        var utteranceId = request.UtteranceId ?? Guid.NewGuid();

        // Broadcast "translating" state to all remote participants
        foreach (var remote in remoteParticipants)
        {
            await Clients.Group(UserGroup(remote.UserId)).SendAsync("TranslationStatusChanged",
                new TranslationStatusDto(request.CallSessionId, senderUserId, "translating", UtteranceId: utteranceId), Context.ConnectionAborted);
        }

        var effectiveSource = !string.IsNullOrWhiteSpace(request.SourceLanguage)
            ? request.SourceLanguage.Trim()
            : (!string.IsNullOrWhiteSpace(senderParticipant.SourceLanguage) ? senderParticipant.SourceLanguage : "en-US");
        var effectiveTarget = !string.IsNullOrWhiteSpace(request.TargetLanguage)
            ? request.TargetLanguage.Trim()
            : (!string.IsNullOrWhiteSpace(senderParticipant.TargetLanguage) ? senderParticipant.TargetLanguage : "en-US");

        if (string.Equals(effectiveTarget, "en-US", StringComparison.OrdinalIgnoreCase) &&
            !string.Equals(effectiveSource, "en-US", StringComparison.OrdinalIgnoreCase) &&
            !string.IsNullOrWhiteSpace(recipient.SourceLanguage) &&
            !string.Equals(recipient.SourceLanguage, "en-US", StringComparison.OrdinalIgnoreCase) &&
            !string.Equals(recipient.SourceLanguage, effectiveSource, StringComparison.OrdinalIgnoreCase))
        {
            effectiveTarget = recipient.SourceLanguage;
        }

        if (!string.Equals(senderParticipant.SourceLanguage, effectiveSource, StringComparison.OrdinalIgnoreCase) ||
            !string.Equals(senderParticipant.TargetLanguage, effectiveTarget, StringComparison.OrdinalIgnoreCase))
        {
            senderParticipant.SourceLanguage = effectiveSource;
            senderParticipant.TargetLanguage = effectiveTarget;
            await dbContext.SaveChangesAsync(Context.ConnectionAborted);
            await geminiLiveService.UpdateSessionLanguagesAsync(
                request.CallSessionId,
                senderUserId,
                effectiveSource,
                effectiveTarget,
                Context.ConnectionAborted);
        }

        var normalizedRequest = request with
        {
            SourceLanguage = effectiveSource,
            TargetLanguage = effectiveTarget,
        };

        try
        {
            var response = await translationProcessor.ProcessAsync(normalizedRequest, Context.ConnectionAborted);

            var hasSource = response.IsSpeaking && !string.IsNullOrWhiteSpace(response.SourceText);
            var hasTranslated = response.IsSpeaking && !string.IsNullOrWhiteSpace(response.TranslatedText);

            if (hasSource || hasTranslated)
            {
                var timestamp = DateTimeOffset.UtcNow.ToUnixTimeMilliseconds();

                // 1. Broadcast original speech recognition event and translated text to sender
                var speechEvent = new SpeechRecognitionEventDto(
                    request.CallSessionId,
                    senderUserId,
                    effectiveSource,
                    response.SourceText,
                    true,
                    timestamp,
                    utteranceId,
                    response.TranslatedText,
                    effectiveTarget);

                await Clients.Group(UserGroup(senderUserId)).SendAsync("SpeechRecognized", speechEvent, Context.ConnectionAborted);

                if (hasTranslated)
                {
                    // 2. Broadcast translated voice and subtitles to all remote participants (1-on-1 and Group Calls)
                    var chunkDto = new TranslatedAudioChunkDto(
                        CallId: request.CallSessionId,
                        SpeakerId: senderUserId,
                        UtteranceId: utteranceId,
                        Sequence: response.Sequence,
                        SourceLanguage: effectiveSource,
                        TargetLanguage: effectiveTarget,
                        AudioFormat: response.AudioFormat,
                        Subtitle: response.TranslatedText,
                        AudioData: response.TranslatedAudioBase64,
                        CallSessionId: request.CallSessionId,
                        SenderUserId: senderUserId,
                        OriginalSubtitle: response.SourceText,
                        TranslatedSubtitle: response.TranslatedText,
                        AudioBase64: response.TranslatedAudioBase64,
                        Timestamp: timestamp,
                        DurationMs: response.DurationMs,
                        IsFinal: true,
                        VoicePreset: request.VoicePreset);

                    var legacyMessage = new TranslatedAudioMessage(
                        request.CallSessionId,
                        senderUserId,
                        response.TranslatedText,
                        response.TranslatedAudioBase64,
                        response.SourceText,
                        response.Sequence,
                        effectiveSource,
                        effectiveTarget);

                    foreach (var remote in remoteParticipants)
                    {
                        await Clients.Group(UserGroup(remote.UserId)).SendAsync("TranslatedAudioChunk", chunkDto, Context.ConnectionAborted);
                        await Clients.Group(UserGroup(remote.UserId)).SendAsync("TranslationReceived", legacyMessage, Context.ConnectionAborted);
                        await Clients.Group(UserGroup(remote.UserId)).SendAsync("TranslationStatusChanged",
                            new TranslationStatusDto(request.CallSessionId, senderUserId, "speaking", UtteranceId: utteranceId), Context.ConnectionAborted);
                    }
                }
                else
                {
                    foreach (var remote in remoteParticipants)
                    {
                        await Clients.Group(UserGroup(remote.UserId)).SendAsync("TranslationStatusChanged",
                            new TranslationStatusDto(request.CallSessionId, senderUserId, "idle", UtteranceId: utteranceId), Context.ConnectionAborted);
                    }
                }
            }
            else
            {
                foreach (var remote in remoteParticipants)
                {
                    await Clients.Group(UserGroup(remote.UserId)).SendAsync("TranslationStatusChanged",
                        new TranslationStatusDto(request.CallSessionId, senderUserId, "idle", UtteranceId: utteranceId), Context.ConnectionAborted);
                }
            }
        }
        catch (Exception ex)
        {
            foreach (var remote in remoteParticipants)
            {
                await Clients.Group(UserGroup(remote.UserId)).SendAsync("TranslationStatusChanged",
                    new TranslationStatusDto(request.CallSessionId, senderUserId, "error", ex.Message, utteranceId), Context.ConnectionAborted);
            }
        }
    }

    public async Task SpeechStarted(Guid callSessionId)
    {
        var senderUserId = CurrentUserId();
        var session = await LoadSession(callSessionId);
        var remoteParticipants = session.Participants.Where(x => x.UserId != senderUserId && x.LeftAt is null).ToList();

        // Notify remote participants about speech start and clear any previous playing audio if interrupted
        foreach (var remote in remoteParticipants)
        {
            await Clients.Group(UserGroup(remote.UserId)).SendAsync("SpeechStarted", new { callSessionId, senderUserId }, Context.ConnectionAborted);
            await Clients.Group(UserGroup(remote.UserId)).SendAsync("ClearAudioPlayback", new { callSessionId, senderUserId }, Context.ConnectionAborted);
        }
    }

    public async Task SpeechEnded(Guid callSessionId)
    {
        var senderUserId = CurrentUserId();
        var session = await LoadSession(callSessionId);
        var remoteParticipants = session.Participants.Where(x => x.UserId != senderUserId && x.LeftAt is null).ToList();

        foreach (var remote in remoteParticipants)
        {
            await Clients.Group(UserGroup(remote.UserId)).SendAsync("SpeechEnded", new { callSessionId, senderUserId }, Context.ConnectionAborted);
        }
    }

    public async Task MuteMicrophone(Guid callSessionId, bool isMuted)
    {
        var senderUserId = CurrentUserId();
        var session = await LoadSession(callSessionId);
        var remoteParticipants = session.Participants.Where(x => x.UserId != senderUserId && x.LeftAt is null).ToList();

        foreach (var remote in remoteParticipants)
        {
            await Clients.Group(UserGroup(remote.UserId)).SendAsync("RemoteMuteChanged", new { callSessionId, senderUserId, isMuted }, Context.ConnectionAborted);
        }
    }

    public async Task UpdateCallLanguages(Guid callSessionId, string sourceLanguage, string targetLanguage)
    {
        var userId = CurrentUserId();
        var session = await LoadSession(callSessionId);
        var participant = EnsureParticipant(session, userId);

        static string ClampCode(string? raw, string fallback)
        {
            var v = string.IsNullOrWhiteSpace(raw) ? fallback : raw.Trim();
            return v.Length > 12 ? v[..12] : v;
        }

        var safeSrc = ClampCode(sourceLanguage, "en-US");
        var safeTgt = ClampCode(targetLanguage, "en-US");
        participant.SourceLanguage = safeSrc;
        participant.TargetLanguage = safeTgt;
        await dbContext.SaveChangesAsync(Context.ConnectionAborted);

        // Update Gemini Live session configuration
        await geminiLiveService.UpdateSessionLanguagesAsync(callSessionId, userId, safeSrc, safeTgt, Context.ConnectionAborted);

        var remoteParticipants = session.Participants.Where(x => x.UserId != userId && x.LeftAt is null).ToList();
        foreach (var remote in remoteParticipants)
        {
            await Clients.Group(UserGroup(remote.UserId)).SendAsync("RemoteLanguageUpdated", new
            {
                callSessionId,
                userId,
                sourceLanguage = safeSrc,
                targetLanguage = safeTgt
            }, Context.ConnectionAborted);
        }
    }

    public async Task UpdateVoicePreset(Guid callSessionId, string voicePreset)
    {
        var userId = CurrentUserId();
        var session = await LoadSession(callSessionId);
        var remoteParticipants = session.Participants.Where(x => x.UserId != userId && x.LeftAt is null).ToList();
        var safePreset = string.IsNullOrWhiteSpace(voicePreset) ? "normal" : voicePreset;

        foreach (var remote in remoteParticipants)
        {
            await Clients.Group(UserGroup(remote.UserId)).SendAsync("VoicePresetUpdated", new
            {
                callSessionId,
                userId,
                voicePreset = safePreset
            }, Context.ConnectionAborted);
        }
    }

    public async Task<IReadOnlyList<ChatMessageDto>> GetChatHistory(Guid otherUserId)
    {
        var userId = CurrentUserId();
        if (otherUserId == Guid.Empty || userId == otherUserId)
            throw new HubException("A different chat user is required.");

        var messages = await dbContext.ChatMessages
            .Where(x => !x.IsDeleted &&
                ((x.SenderUserId == userId && x.RecipientUserId == otherUserId)
                || (x.SenderUserId == otherUserId && x.RecipientUserId == userId)))
            .OrderByDescending(x => x.CreatedAt)
            .Take(100)
            .OrderBy(x => x.CreatedAt)
            .ToListAsync(Context.ConnectionAborted);

        return messages.Select(x => new ChatMessageDto(
            x.Id,
            x.SenderUserId,
            x.RecipientUserId,
            x.Message,
            x.CreatedAt,
            x.MessageType,
            x.MediaUrl,
            x.ClientMessageId,
            x.DeliveryStatus,
            x.GroupId,
            x.ReplyToMessageId,
            x.VoiceDurationSeconds
        )).ToList();
    }


    public async Task<ChatMessageDto> SendChatMessage(SendChatMessageRequest request)
    {
        if (request is null)
            throw new HubException("Invalid chat message payload.");

        var senderUserId = CurrentUserId();

        // 1. Idempotency deduplication check
        if (!string.IsNullOrWhiteSpace(request.ClientMessageId))
        {
            var existing = await dbContext.ChatMessages
                .AsNoTracking()
                .FirstOrDefaultAsync(x => x.SenderUserId == senderUserId && x.ClientMessageId == request.ClientMessageId, Context.ConnectionAborted);

            if (existing is not null)
            {
                return new ChatMessageDto(
                    existing.Id,
                    existing.SenderUserId,
                    existing.RecipientUserId,
                    existing.Message,
                    existing.CreatedAt,
                    existing.MessageType,
                    existing.MediaUrl,
                    existing.ClientMessageId,
                    existing.DeliveryStatus,
                    existing.GroupId,
                    existing.ReplyToMessageId,
                    existing.VoiceDurationSeconds
                );
            }
        }

        var text = request.Message?.Trim() ?? string.Empty;
        if (string.IsNullOrWhiteSpace(text) && string.IsNullOrWhiteSpace(request.MediaUrl))
            throw new HubException("Message or media URL is required.");

        if (text.Length > 4000)
            throw new HubException("Message is too long.");

        var message = new ChatMessage
        {
            SenderUserId = senderUserId,
            RecipientUserId = request.RecipientUserId ?? Guid.Empty,
            GroupId = request.GroupId,
            Message = text,
            MessageType = request.MessageType ?? "Text",
            MediaUrl = request.MediaUrl,
            ClientMessageId = request.ClientMessageId ?? Guid.NewGuid().ToString("N"),
            DeliveryStatus = "Sent",
            ReplyToMessageId = request.ReplyToMessageId,
            VoiceDurationSeconds = request.VoiceDurationSeconds,
            FileName = request.FileName,
            FileSize = request.FileSize,
            CreatedAt = DateTimeOffset.UtcNow
        };

        dbContext.ChatMessages.Add(message);
        await dbContext.SaveChangesAsync(Context.ConnectionAborted);

        var dto = new ChatMessageDto(
            message.Id,
            message.SenderUserId,
            message.RecipientUserId,
            message.Message,
            message.CreatedAt,
            message.MessageType,
            message.MediaUrl,
            message.ClientMessageId,
            message.DeliveryStatus,
            message.GroupId,
            message.ReplyToMessageId,
            message.VoiceDurationSeconds
        );

        if (request.GroupId.HasValue && request.GroupId.Value != Guid.Empty)
        {
            await Clients.Group($"group:{request.GroupId.Value:N}").SendAsync("GroupChatMessageReceived", dto, Context.ConnectionAborted);
            await Clients.Group(UserGroup(senderUserId)).SendAsync("ChatMessageReceived", dto, Context.ConnectionAborted);
        }
        else if (request.RecipientUserId.HasValue && request.RecipientUserId.Value != Guid.Empty)
        {
            await Clients.Group(UserGroup(request.RecipientUserId.Value)).SendAsync("ChatMessageReceived", dto, Context.ConnectionAborted);
            await Clients.Group(UserGroup(senderUserId)).SendAsync("ChatMessageReceived", dto, Context.ConnectionAborted);
        }

        return dto;
    }

    public async Task SendTypingIndicator(Guid targetUserId, bool isTyping)
    {
        var senderUserId = CurrentUserId();
        await Clients.Group(UserGroup(targetUserId)).SendAsync("UserTyping", new { senderUserId, isTyping }, Context.ConnectionAborted);
    }

    public async Task AcknowledgeDelivery(Guid messageId)
    {
        var msg = await dbContext.ChatMessages.FirstOrDefaultAsync(x => x.Id == messageId, Context.ConnectionAborted);
        if (msg is not null && msg.DeliveryStatus == "Sent")
        {
            msg.DeliveryStatus = "Delivered";
            msg.DeliveredAt = DateTimeOffset.UtcNow;
            await dbContext.SaveChangesAsync(Context.ConnectionAborted);
            await Clients.Group(UserGroup(msg.SenderUserId)).SendAsync("MessageDelivered", new { messageId, deliveredAt = msg.DeliveredAt }, Context.ConnectionAborted);
        }
    }

    public async Task MarkMessageRead(Guid messageId)
    {
        var msg = await dbContext.ChatMessages.FirstOrDefaultAsync(x => x.Id == messageId, Context.ConnectionAborted);
        if (msg is not null)
        {
            msg.DeliveryStatus = "Read";
            msg.ReadAt = DateTimeOffset.UtcNow;
            msg.DeliveredAt ??= DateTimeOffset.UtcNow;
            await dbContext.SaveChangesAsync(Context.ConnectionAborted);
            await Clients.Group(UserGroup(msg.SenderUserId)).SendAsync("MessageRead", new { messageId, readAt = msg.ReadAt }, Context.ConnectionAborted);
        }
    }

    public async Task JoinGroupChat(Guid groupId)
    {
        await Groups.AddToGroupAsync(Context.ConnectionId, $"group:{groupId:N}");
    }

    public async Task LeaveGroupChat(Guid groupId)
    {
        await Groups.RemoveFromGroupAsync(Context.ConnectionId, $"group:{groupId:N}");
    }

    public async Task JoinMeeting(Guid roomId)
    {
        await Groups.AddToGroupAsync(Context.ConnectionId, $"room:{roomId:N}");
        var userId = CurrentUserId();
        await Clients.Group($"room:{roomId:N}").SendAsync("ParticipantJoined", new { roomId, userId }, Context.ConnectionAborted);
    }

    public async Task LeaveMeeting(Guid roomId)
    {
        var userId = CurrentUserId();
        await Groups.RemoveFromGroupAsync(Context.ConnectionId, $"room:{roomId:N}");
        await Clients.Group($"room:{roomId:N}").SendAsync("ParticipantLeft", new { roomId, userId }, Context.ConnectionAborted);
    }

    public async Task MeetingAction(Guid roomId, string action, Guid? targetUserId)
    {
        var callerUserId = CurrentUserId();
        var payload = new { roomId, callerUserId, action, targetUserId };
        if (targetUserId.HasValue && targetUserId.Value != Guid.Empty)
        {
            await Clients.Group(UserGroup(targetUserId.Value)).SendAsync("MeetingActionReceived", payload, Context.ConnectionAborted);
        }
        else
        {
            await Clients.Group($"room:{roomId:N}").SendAsync("MeetingActionReceived", payload, Context.ConnectionAborted);
        }
    }

    public async Task UpdateMeetingLanguage(Guid roomId, string language)
    {
        var userId = CurrentUserId();
        static string ClampCode(string? raw, string fallback)
        {
            var v = string.IsNullOrWhiteSpace(raw) ? fallback : raw.Trim();
            return v.Length > 12 ? v[..12] : v;
        }
        var safeLang = ClampCode(language, "en-US");
        var payload = new { roomId, userId, language = safeLang };
        await Clients.Group($"room:{roomId:N}").SendAsync("MeetingLanguageUpdated", payload, Context.ConnectionAborted);
    }

    public async Task EndCall(Guid callSessionId)
    {
        var userId = CurrentUserId();
        var session = await LoadSession(callSessionId);
        EnsureParticipant(session, userId);

        session.Status = "ended";
        session.EndedAt = DateTimeOffset.UtcNow;
        foreach (var participant in session.Participants.Where(x => x.LeftAt is null))
            participant.LeftAt = DateTimeOffset.UtcNow;

        await dbContext.SaveChangesAsync(Context.ConnectionAborted);

        // Close Gemini Live translation sessions
        await geminiLiveService.CloseSessionAsync(callSessionId, userId, Context.ConnectionAborted);

        await Clients.Groups(UserGroups(session)).SendAsync("CallEnded", new CallStatusMessage(callSessionId, "ended"), Context.ConnectionAborted);
    }

    public async Task ToggleCallHold(Guid callSessionId, bool isOnHold)
    {
        var userId = CurrentUserId();
        var session = await LoadSession(callSessionId);
        EnsureParticipant(session, userId);

        session.Status = isOnHold ? "on_hold" : "live";
        await dbContext.SaveChangesAsync(Context.ConnectionAborted);

        await Clients.Groups(UserGroups(session)).SendAsync("CallHoldChanged", new
        {
            callSessionId,
            userId,
            isOnHold,
            status = session.Status
        }, Context.ConnectionAborted);
    }

    public async Task UpgradeCallToVideo(Guid callSessionId, bool isVideo)
    {
        var userId = CurrentUserId();
        var session = await LoadSession(callSessionId);
        EnsureParticipant(session, userId);

        session.IsVideo = isVideo;
        await dbContext.SaveChangesAsync(Context.ConnectionAborted);

        await Clients.Groups(UserGroups(session)).SendAsync("CallVideoModeChanged", new
        {
            callSessionId,
            userId,
            isVideo
        }, Context.ConnectionAborted);
    }

    public async Task JoinLiveStream(Guid liveStreamId)
    {
        var groupName = $"livestream:{liveStreamId:N}";
        await Groups.AddToGroupAsync(Context.ConnectionId, groupName);

        var stream = await dbContext.LiveStreams.FirstOrDefaultAsync(l => l.Id == liveStreamId, Context.ConnectionAborted);
        if (stream != null)
        {
            stream.ViewersCount++;
            await dbContext.SaveChangesAsync(Context.ConnectionAborted);
            await Clients.Group(groupName).SendAsync("LiveViewerCountUpdated", new { liveStreamId, stream.ViewersCount }, Context.ConnectionAborted);
        }
    }

    public async Task LeaveLiveStream(Guid liveStreamId)
    {
        var groupName = $"livestream:{liveStreamId:N}";
        await Groups.RemoveFromGroupAsync(Context.ConnectionId, groupName);

        var stream = await dbContext.LiveStreams.FirstOrDefaultAsync(l => l.Id == liveStreamId, Context.ConnectionAborted);
        if (stream != null && stream.ViewersCount > 0)
        {
            stream.ViewersCount = Math.Max(0, stream.ViewersCount - 1);
            await dbContext.SaveChangesAsync(Context.ConnectionAborted);
            await Clients.Group(groupName).SendAsync("LiveViewerCountUpdated", new { liveStreamId, stream.ViewersCount }, Context.ConnectionAborted);
        }
    }

    public async Task SendLiveComment(Guid liveStreamId, string message, int starsCount = 0)
    {
        var userId = CurrentUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, Context.ConnectionAborted);
        var dto = new
        {
            id = Guid.NewGuid(),
            liveStreamId,
            senderId = userId,
            senderName = user?.DisplayName ?? "Viewer",
            senderAvatar = user?.AvatarUrl ?? "https://i.pravatar.cc/150?img=8",
            message = message.Trim(),
            starsCount = Math.Max(0, starsCount),
            isStarTip = starsCount > 0,
            sentAt = DateTime.UtcNow
        };

        var groupName = $"livestream:{liveStreamId:N}";
        await Clients.Group(groupName).SendAsync("LiveCommentReceived", dto, Context.ConnectionAborted);
    }

    public async Task RequestJoinLiveStream(Guid liveStreamId)
    {
        var userId = CurrentUserId();
        var user = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == userId, Context.ConnectionAborted);
        var stream = await dbContext.LiveStreams.FirstOrDefaultAsync(l => l.Id == liveStreamId, Context.ConnectionAborted);
        if (stream == null) return;

        var requestDto = new
        {
            liveStreamId,
            viewerId = userId,
            viewerName = user?.DisplayName ?? "Viewer",
            viewerAvatar = user?.AvatarUrl ?? "https://i.pravatar.cc/150?img=12",
            requestedAt = DateTime.UtcNow
        };

        // Notify host of incoming join request
        await Clients.Group(UserGroup(stream.HostUserId)).SendAsync("LiveJoinRequested", requestDto, Context.ConnectionAborted);
    }

    public async Task InviteLiveGuest(Guid liveStreamId, Guid guestUserId)
    {
        var hostUserId = CurrentUserId();
        var host = await dbContext.Users.FirstOrDefaultAsync(u => u.Id == hostUserId, Context.ConnectionAborted);
        var stream = await dbContext.LiveStreams.FirstOrDefaultAsync(l => l.Id == liveStreamId, Context.ConnectionAborted);
        if (stream == null) return;

        var inviteDto = new
        {
            liveStreamId,
            hostUserId,
            hostName = host?.DisplayName ?? "Host",
            hostAvatar = host?.AvatarUrl ?? "https://i.pravatar.cc/150?img=5",
            title = stream.Title,
            invitedAt = DateTime.UtcNow
        };

        await Clients.Group(UserGroup(guestUserId)).SendAsync("LiveGuestInvited", inviteDto, Context.ConnectionAborted);
    }

    public async Task AcceptLiveGuest(Guid liveStreamId, Guid guestUserId)
    {
        var callerId = CurrentUserId();
        var stream = await dbContext.LiveStreams.FirstOrDefaultAsync(l => l.Id == liveStreamId, Context.ConnectionAborted);
        if (stream == null)
            throw new HubException("Live stream not found.");

        if (stream.HostUserId != callerId && guestUserId != callerId)
            throw new HubException("Only the host or invited guest can accept a live guest slot.");

        var guestUser = await dbContext.Users.AsNoTracking().FirstOrDefaultAsync(u => u.Id == guestUserId, Context.ConnectionAborted);
        if (guestUser == null)
            throw new HubException("Guest user not found.");

        var existingGuest = await dbContext.LiveStreamGuests
            .FirstOrDefaultAsync(g => g.LiveStreamId == liveStreamId && g.GuestUserId == guestUserId, Context.ConnectionAborted);

        if (existingGuest == null || existingGuest.Status != "Active")
        {
            // Enforce max 4 live speakers: 1 Host + up to 3 active guests
            var activeGuestsCount = await dbContext.LiveStreamGuests
                .CountAsync(g => g.LiveStreamId == liveStreamId && g.Status == "Active", Context.ConnectionAborted);

            if (activeGuestsCount >= 3)
                throw new HubException("Maximum 4 live speakers reached (host + 3 active guests).");
        }

        if (existingGuest == null)
        {
            existingGuest = new LiveStreamGuest
            {
                Id = Guid.NewGuid(),
                LiveStreamId = liveStreamId,
                GuestUserId = guestUserId,
                GuestName = guestUser.DisplayName,
                GuestAvatar = guestUser.AvatarUrl,
                Role = "CoHost",
                Status = "Active",
                IsMuted = false,
                IsVideoEnabled = true,
                RequestedAt = DateTimeOffset.UtcNow,
                JoinedAt = DateTimeOffset.UtcNow
            };
            dbContext.LiveStreamGuests.Add(existingGuest);
        }
        else
        {
            existingGuest.GuestName = guestUser.DisplayName;
            existingGuest.GuestAvatar = guestUser.AvatarUrl;
            existingGuest.Status = "Active";
            existingGuest.JoinedAt = DateTimeOffset.UtcNow;
            existingGuest.LeftAt = null;
        }

        await dbContext.SaveChangesAsync(Context.ConnectionAborted);

        var joinedDto = new
        {
            liveStreamId,
            guestUserId,
            guestName = existingGuest.GuestName,
            guestAvatar = existingGuest.GuestAvatar ?? "https://i.pravatar.cc/150?img=12",
            role = existingGuest.Role,
            isMuted = existingGuest.IsMuted,
            isVideoEnabled = existingGuest.IsVideoEnabled,
            joinedAt = existingGuest.JoinedAt
        };

        // Broadcast to all viewers and broadcast room peers that co-host has joined the live stream
        await Clients.Group($"livestream:{liveStreamId:N}").SendAsync("LiveGuestJoined", joinedDto, Context.ConnectionAborted);
        await Clients.Group($"livebroadcast:{liveStreamId:N}").SendAsync("LiveGuestJoined", joinedDto, Context.ConnectionAborted);
    }

    public async Task RemoveLiveGuest(Guid liveStreamId, Guid guestUserId)
    {
        var guest = await dbContext.LiveStreamGuests
            .FirstOrDefaultAsync(g => g.LiveStreamId == liveStreamId && g.GuestUserId == guestUserId, Context.ConnectionAborted);
        if (guest != null)
        {
            guest.Status = "Left";
            guest.LeftAt = DateTimeOffset.UtcNow;
            await dbContext.SaveChangesAsync(Context.ConnectionAborted);
        }

        await Clients.Group($"livestream:{liveStreamId:N}").SendAsync("LiveGuestLeft", new { liveStreamId, guestUserId }, Context.ConnectionAborted);
        await Clients.Group($"livebroadcast:{liveStreamId:N}").SendAsync("LiveGuestLeft", new { liveStreamId, guestUserId }, Context.ConnectionAborted);
    }

    public async Task JoinLiveBroadcastRoom(Guid liveStreamId)
    {
        var userId = CurrentUserId();
        var broadcastGroup = $"livebroadcast:{liveStreamId:N}";
        await Groups.AddToGroupAsync(Context.ConnectionId, broadcastGroup);
        await Clients.OthersInGroup(broadcastGroup).SendAsync("LiveBroadcastPeerJoined", new { liveStreamId, userId }, Context.ConnectionAborted);
    }

    public async Task LeaveLiveBroadcastRoom(Guid liveStreamId)
    {
        var userId = CurrentUserId();
        var broadcastGroup = $"livebroadcast:{liveStreamId:N}";
        await Groups.RemoveFromGroupAsync(Context.ConnectionId, broadcastGroup);
        await Clients.OthersInGroup(broadcastGroup).SendAsync("LiveBroadcastPeerLeft", new { liveStreamId, userId }, Context.ConnectionAborted);
    }

    public async Task SendLiveOffer(Guid liveStreamId, Guid targetUserId, string sdp)
    {
        var senderUserId = CurrentUserId();
        await Clients.Group(UserGroup(targetUserId)).SendAsync("ReceiveLiveOffer", new
        {
            liveStreamId,
            senderUserId,
            targetUserId,
            sdp
        }, Context.ConnectionAborted);
    }

    public async Task SendLiveAnswer(Guid liveStreamId, Guid targetUserId, string sdp)
    {
        var senderUserId = CurrentUserId();
        await Clients.Group(UserGroup(targetUserId)).SendAsync("ReceiveLiveAnswer", new
        {
            liveStreamId,
            senderUserId,
            targetUserId,
            sdp
        }, Context.ConnectionAborted);
    }

    public async Task SendLiveIceCandidate(Guid liveStreamId, Guid targetUserId, string candidateJson)
    {
        var senderUserId = CurrentUserId();
        await Clients.Group(UserGroup(targetUserId)).SendAsync("ReceiveLiveIceCandidate", new
        {
            liveStreamId,
            senderUserId,
            targetUserId,
            candidateJson
        }, Context.ConnectionAborted);
    }

    public async Task UpdateLiveGuestMedia(Guid liveStreamId, bool isMuted, bool isCameraOff)
    {
        var userId = CurrentUserId();
        var guest = await dbContext.LiveStreamGuests
            .FirstOrDefaultAsync(g => g.LiveStreamId == liveStreamId && g.GuestUserId == userId && g.Status == "Active", Context.ConnectionAborted);
        if (guest != null)
        {
            guest.IsMuted = isMuted;
            guest.IsVideoEnabled = !isCameraOff;
            await dbContext.SaveChangesAsync(Context.ConnectionAborted);
        }

        var payload = new { liveStreamId, userId, isMuted, isCameraOff };
        await Clients.Group($"livebroadcast:{liveStreamId:N}").SendAsync("LiveGuestMediaUpdated", payload, Context.ConnectionAborted);
        await Clients.Group($"livestream:{liveStreamId:N}").SendAsync("LiveGuestMediaUpdated", payload, Context.ConnectionAborted);
    }

    public async Task SendLiveReaction(Guid liveStreamId, string reactionType)
    {
        var userId = CurrentUserId();
        var stream = await dbContext.LiveStreams.FirstOrDefaultAsync(l => l.Id == liveStreamId, Context.ConnectionAborted);
        if (stream != null)
        {
            stream.LikesCount++;
            await dbContext.SaveChangesAsync(Context.ConnectionAborted);
        }

        var groupName = $"livestream:{liveStreamId:N}";
        await Clients.Group(groupName).SendAsync("LiveReactionReceived", new { liveStreamId, userId, reactionType, likesCount = stream?.LikesCount ?? 1 }, Context.ConnectionAborted);
    }

    public async Task PinLiveComment(Guid liveStreamId, Guid commentId, string message, string authorName)
    {
        var groupName = $"livestream:{liveStreamId:N}";
        await Clients.Group(groupName).SendAsync("LiveCommentPinned", new { liveStreamId, commentId, message, authorName }, Context.ConnectionAborted);
    }

    public async Task DeleteLiveComment(Guid liveStreamId, Guid commentId)
    {
        var groupName = $"livestream:{liveStreamId:N}";
        await Clients.Group(groupName).SendAsync("LiveCommentDeleted", new { liveStreamId, commentId }, Context.ConnectionAborted);
    }

    public async Task BroadcastPostReaction(Guid postId, string reactionType, int likesCount)
    {
        await Clients.All.SendAsync("PostReactionUpdated", new { postId, reactionType, likesCount }, Context.ConnectionAborted);
    }

    private async Task RelaySignal<T>(string methodName, T message) where T : ICallSignal
    {
        var senderUserId = CurrentUserId();
        var session = await LoadSession(message.CallSessionId);
        var recipient = OtherParticipant(session, senderUserId);
        await Clients.Group(UserGroup(recipient.UserId)).SendAsync(methodName, message, Context.ConnectionAborted);
    }

    private async Task<CallSession> LoadSession(Guid callSessionId)
    {
        var session = await dbContext.CallSessions
            .Include(x => x.Participants)
            .FirstOrDefaultAsync(x => x.Id == callSessionId, Context.ConnectionAborted);

        return session ?? throw new HubException("Call session was not found.");
    }

    private static CallParticipant EnsureParticipant(CallSession session, Guid userId) =>
        session.Participants.FirstOrDefault(x => x.UserId == userId)
        ?? throw new HubException("User is not a participant in this call.");

    private static CallParticipant OtherParticipant(CallSession session, Guid senderUserId)
    {
        EnsureParticipant(session, senderUserId);
        return session.Participants.FirstOrDefault(x => x.UserId != senderUserId)
            ?? throw new HubException("No remote participant is available.");
    }

    private Guid CurrentUserId()
    {
        var value = Context.User?.FindFirstValue(JwtRegisteredClaimNames.Sub)
            ?? Context.User?.FindFirstValue(ClaimTypes.NameIdentifier);
        return Guid.TryParse(value, out var userId) ? userId : throw new HubException("Authenticated user id is missing.");
    }

    private static IReadOnlyList<string> UserGroups(CallSession session) =>
        session.Participants.Select(x => UserGroup(x.UserId)).Distinct().ToArray();

    private static string UserGroup(Guid userId) => $"user:{userId:N}";
}


public sealed record StartCallRequest(
    Guid CalleeUserId,
    string CallerDisplayName,
    string SourceLanguage,
    string TargetLanguage,
    string CalleeSourceLanguage,
    string CalleeTargetLanguage,
    bool IsVideo = false);

public sealed record StartCallResponse(Guid CallSessionId, string Status);

public sealed record IncomingCallMessage(
    Guid CallSessionId,
    Guid CallerUserId,
    string CallerDisplayName,
    string SourceLanguage,
    string TargetLanguage,
    bool IsVideo = false);

public sealed record CallStatusMessage(Guid CallSessionId, string Status);

public interface ICallSignal
{
    Guid CallSessionId { get; }
}

public sealed record WebRtcSignalMessage(Guid CallSessionId, string Type, string Sdp) : ICallSignal;

public sealed record IceCandidateSignalMessage(
    Guid CallSessionId,
    string Candidate,
    string? SdpMid,
    int? SdpMLineIndex) : ICallSignal;

public sealed record TranslatedAudioMessage(
    Guid CallSessionId,
    Guid SenderUserId,
    string TranslatedText,
    string TranslatedAudioBase64,
    string SourceText = "",
    long Sequence = 0,
    string SourceLanguage = "",
    string TargetLanguage = "");

public sealed record SendChatMessageRequest(
    Guid? RecipientUserId = null,
    string? Message = null,
    string? MessageType = "Text",
    string? MediaUrl = null,
    string? ClientMessageId = null,
    Guid? ReplyToMessageId = null,
    Guid? GroupId = null,
    int? VoiceDurationSeconds = null,
    string? FileName = null,
    long? FileSize = null);

public sealed record ChatMessageDto(
    Guid Id,
    Guid SenderUserId,
    Guid? RecipientUserId,
    string Message,
    DateTimeOffset CreatedAt,
    string MessageType = "Text",
    string? MediaUrl = null,
    string? ClientMessageId = null,
    string DeliveryStatus = "Sent",
    Guid? GroupId = null,
    Guid? ReplyToMessageId = null,
    int? VoiceDurationSeconds = null);

