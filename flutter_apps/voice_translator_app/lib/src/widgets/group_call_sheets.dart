import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../incoming_ringtone.dart';
import '../screens/video_room_screen.dart';
import '../screens/voice_room_screen.dart';
import '../services/group_conference_service.dart';
import '../services/language_config.dart';
import '../services/platform_audio_bridge.dart';
import '../theme/app_theme.dart';

/// Searchable language picker that updates both the active conference and user profile.
Future<void> showGroupLanguagePickerSheet(
  BuildContext context,
  GroupConferenceService conf,
) async {
  String query = '';
  final selected = await showModalBottomSheet<SupportedLanguage>(
    context: context,
    backgroundColor: const Color(0xFF1E1B4B),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        final filtered = LanguageConfig.languages.where((lang) {
          if (query.trim().isEmpty) return true;
          final q = query.toLowerCase();
          return lang.displayName.toLowerCase().contains(q) ||
              lang.nativeName.toLowerCase().contains(q) ||
              lang.code.toLowerCase().contains(q);
        }).toList();
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: DraggableScrollableSheet(
          initialChildSize: 0.72,
          maxChildSize: 0.92,
          minChildSize: 0.45,
          expand: false,
          builder: (_, scrollCtrl) => Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 12),
              const Text(
                'Select My Country Language',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Text(
                  'Every speaker in this conference is translated live into your selected language.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: TextField(
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  onChanged: (v) => setSheetState(() => query = v),
                  decoration: InputDecoration(
                    hintText: 'Search language (e.g. Bangla, English, Arabic)...',
                    hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                    prefixIcon: const Icon(Icons.search, color: Colors.white54, size: 18),
                    filled: true,
                    fillColor: Colors.white10,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollCtrl,
                  itemCount: filtered.length,
                  itemBuilder: (_, idx) {
                    final lang = filtered[idx];
                    final isCurrent = lang.code == conf.myLanguage.code;
                    return ListTile(
                      leading: Text(lang.flagEmoji, style: const TextStyle(fontSize: 24)),
                      title: Text(lang.displayName, style: const TextStyle(color: Colors.white, fontSize: 14)),
                      subtitle: Text(lang.nativeName, style: const TextStyle(color: Colors.white54, fontSize: 12)),
                      trailing: isCurrent
                          ? const Icon(Icons.check_circle_rounded, color: AppTheme.onlineGreen)
                          : null,
                      onTap: () => Navigator.pop(ctx, lang),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        );
      },
    ),
  );

  if (selected != null && context.mounted) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    await conf.setMyLanguage(selected);
    if (context.mounted) {
      final appState = context.read<AppState>();
      final saved = await appState.updateLanguagesAndRegion(
        selected.code,
        appState.currentUser?.preferredTargetLanguage ?? 'en-US',
      );
      if (messenger != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              saved
                  ? 'Conference language: ${selected.flagEmoji} ${selected.displayName}'
                  : 'Language active in call, but server profile save failed.',
            ),
            backgroundColor: saved ? const Color(0xFF0F766E) : Colors.orange,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }
}

/// Modal sheet to invite users/friends or copy the group call room invite link.
Future<void> showAddParticipantsSheet(
  BuildContext context,
  GroupConferenceService conf,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final appState = context.read<AppState>();
  String query = '';
  final invitedIds = <String>{};
  final invitingIds = <String>{};
  bool initialized = false;
  bool isLoadingUsers = false;

  Future<void> refreshContacts(
    BuildContext ctx,
    StateSetter setSheetState,
  ) async {
    if (isLoadingUsers) return;
    setSheetState(() => isLoadingUsers = true);
    try {
      await appState.loadUsers();
    } catch (e) {
      debugPrint('Failed to refresh group contacts: $e');
    } finally {
      if (ctx.mounted) {
        setSheetState(() => isLoadingUsers = false);
      }
    }
  }

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF1E1B4B),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        if (!initialized) {
          initialized = true;
          final existing = appState.users
              .where((u) => u.id != conf.myUserId)
              .toList();
          if (existing.isEmpty) {
            scheduleMicrotask(() {
              if (ctx.mounted) {
                unawaited(refreshContacts(ctx, setSheetState));
              }
            });
          }
        }

        final allUsers = appState.users
            .where((u) => u.id != conf.myUserId)
            .toList();
        final filtered = allUsers.where((u) {
          if (query.trim().isEmpty) return true;
          final q = query.toLowerCase();
          return u.displayName.toLowerCase().contains(q) ||
              (u.username?.toLowerCase().contains(q) ?? false);
        }).toList();

        return DraggableScrollableSheet(
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          minChildSize: 0.45,
          expand: false,
          builder: (_, scrollCtrl) => Column(
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Add People to Group Call',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Refresh Contacts',
                      onPressed: isLoadingUsers ? null : () => refreshContacts(ctx, setSheetState),
                      icon: isLoadingUsers
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70),
                            )
                          : const Icon(Icons.refresh_rounded, color: Colors.white70, size: 20),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.copy_rounded, color: AppTheme.cosmicAccentCyan, size: 18),
                    label: Text(
                      'Copy Room Invite (${conf.roomGuid})',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.cosmicAccentCyan),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(
                          text: 'Join my ${conf.isVideoRoom ? "Group Video" : "Group Voice"} Call "${conf.roomName}" (Room ID: ${conf.roomGuid})',
                        ),
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      messenger.showSnackBar(
                        const SnackBar(
                          backgroundColor: Color(0xFF10B981),
                          content: Text('Room invite copied to clipboard!'),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  onChanged: (v) => setSheetState(() => query = v),
                  decoration: InputDecoration(
                    hintText: 'Search friends or users to add...',
                    hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
                    prefixIcon: const Icon(Icons.search, color: Colors.white54, size: 18),
                    filled: true,
                    fillColor: Colors.white10,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              Expanded(
                child: isLoadingUsers && filtered.isEmpty
                    ? const Center(
                        child: CircularProgressIndicator(color: AppTheme.cosmicAccentCyan),
                      )
                    : filtered.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'No contacts found. Share the Room Invite above!',
                                  style: TextStyle(color: Colors.white54, fontSize: 13),
                                ),
                                const SizedBox(height: 10),
                                TextButton.icon(
                                  onPressed: () => refreshContacts(ctx, setSheetState),
                                  icon: const Icon(Icons.refresh_rounded, color: AppTheme.cosmicAccentCyan),
                                  label: const Text('Reload Contacts', style: TextStyle(color: AppTheme.cosmicAccentCyan)),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            controller: scrollCtrl,
                            itemCount: filtered.length,
                            itemBuilder: (_, idx) {
                              final user = filtered[idx];
                              final isInvited = invitedIds.contains(user.id);
                              final isInviting = invitingIds.contains(user.id);
                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: AppTheme.cosmicAccentPurple,
                                  child: Text(
                                    user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : 'U',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                title: Text(
                                  user.displayName,
                                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  LanguageConfig.resolve(user.preferredSourceLanguage).menuLabel,
                                  style: const TextStyle(color: Colors.white54, fontSize: 11.5),
                                ),
                                trailing: FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: isInvited ? const Color(0xFF10B981) : AppTheme.cosmicAccentPurple,
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                  ),
                                  onPressed: (isInvited || isInviting)
                                      ? null
                                      : () async {
                                          setSheetState(() => invitingIds.add(user.id));
                                          final ok = await conf.inviteUserToRoom(user);
                                          if (ctx.mounted) {
                                            setSheetState(() {
                                              invitingIds.remove(user.id);
                                              if (ok) {
                                                invitedIds.add(user.id);
                                              }
                                            });
                                          }
                                          messenger.showSnackBar(
                                            SnackBar(
                                              backgroundColor: ok ? const Color(0xFF10B981) : Colors.orange,
                                              content: Text(
                                                ok
                                                    ? 'Invited ${user.displayName} to the call!'
                                                    : 'Could not reach ${user.displayName} live. Tap Add to retry.',
                                              ),
                                            ),
                                          );
                                        },
                                  child: isInviting
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                        )
                                      : Text(isInvited ? 'Invited' : 'Add'),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

class GroupCallInvitePayload {
  final String roomId;
  final String callerUserId;
  final String callerName;
  final String roomName;
  final bool isVideo;

  const GroupCallInvitePayload({
    required this.roomId,
    required this.callerUserId,
    required this.callerName,
    required this.roomName,
    required this.isVideo,
  });
}

String? _inviteMapValue(Map<Object?, Object?> map, String key) {
  if (key.isEmpty) return null;
  final exact = map[key];
  if (exact != null) return exact.toString();
  final pascal = key[0].toUpperCase() + key.substring(1);
  if (map[pascal] != null) return map[pascal].toString();
  final lower = key.toLowerCase();
  for (final entry in map.entries) {
    if (entry.key?.toString().toLowerCase() == lower) {
      return entry.value?.toString();
    }
  }
  return null;
}

/// Parses SignalR `MeetingActionReceived` payloads emitted by CallHub when a user
/// invites someone into a Group Voice or Video conference room.
GroupCallInvitePayload? parseGroupCallInviteAction(
  Map<Object?, Object?> map, {
  String? currentUserId,
}) {
  final roomId = _inviteMapValue(map, 'roomId')?.trim();
  final callerUserId = _inviteMapValue(map, 'callerUserId')?.trim();
  final action = _inviteMapValue(map, 'action')?.trim();
  if (roomId == null ||
      roomId.isEmpty ||
      callerUserId == null ||
      callerUserId.isEmpty ||
      action == null ||
      action.isEmpty) {
    return null;
  }
  if (currentUserId != null && callerUserId == currentUserId) {
    return null;
  }

  if (action == 'invite') {
    return GroupCallInvitePayload(
      roomId: roomId,
      callerUserId: callerUserId,
      callerName: 'Group Call Host',
      roomName: 'Group Call',
      isVideo: false,
    );
  }

  const prefix = 'skayhigh_invite:';
  if (!action.startsWith(prefix)) {
    return null;
  }

  try {
    final decoded = jsonDecode(action.substring(prefix.length));
    if (decoded is! Map) return null;
    final parsedRoomId = decoded['roomId']?.toString().trim();
    final roomName = decoded['roomName']?.toString().trim();
    final callerName = decoded['callerName']?.toString().trim();
    final isVideoRaw = decoded['isVideo'];
    final isVideo = isVideoRaw == true ||
        isVideoRaw?.toString().toLowerCase() == 'true';

    return GroupCallInvitePayload(
      roomId: (parsedRoomId != null && parsedRoomId.isNotEmpty) ? parsedRoomId : roomId,
      callerUserId: callerUserId,
      callerName: (callerName != null && callerName.isNotEmpty) ? callerName : 'Group Call Host',
      roomName: (roomName != null && roomName.isNotEmpty) ? roomName : 'Group Call',
      isVideo: isVideo,
    );
  } catch (_) {
    return null;
  }
}

/// Handles an incoming group call invite globally from MainShellScreen or UserListScreen.
Future<void> handleIncomingGroupCallInvite({
  required BuildContext context,
  required Map<Object?, Object?> map,
  required Set<String> activeInviteRoomIds,
  required bool Function() isMounted,
}) async {
  if (!isMounted()) return;
  final appState = context.read<AppState>();
  final invite = parseGroupCallInviteAction(
    map,
    currentUserId: appState.currentUser?.userId,
  );
  if (invite == null) return;

  final key = '${invite.roomId}:${invite.callerUserId}';
  if (!activeInviteRoomIds.add(key)) return;

  String callerDisplay = invite.callerName;
  if (callerDisplay == 'Group Call Host') {
    final match = appState.users.where((u) => u.id == invite.callerUserId);
    if (match.isNotEmpty) {
      callerDisplay = match.first.displayName;
    }
  }

  await IncomingRingtone.start();
  if (!isMounted() || !context.mounted) {
    await IncomingRingtone.stop();
    activeInviteRoomIds.remove(key);
    return;
  }

  bool? accepted;
  try {
    accepted = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1B4B),
        title: Row(
          children: [
            Icon(
              invite.isVideo ? Icons.videocam_rounded : Icons.call_rounded,
              color: AppTheme.onlineGreen,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                invite.isVideo ? 'Group Video Call Invite' : 'Group Voice Call Invite',
                style: const TextStyle(color: Colors.white, fontSize: 17),
              ),
            ),
          ],
        ),
        content: Text(
          '$callerDisplay invited you to join "${invite.roomName}".',
          style: const TextStyle(color: Colors.white70, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Decline', style: TextStyle(color: Colors.white54)),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.onlineGreen),
            onPressed: () {
              PlatformAudioBridge.resumeWebAudio();
              Navigator.of(dialogCtx).pop(true);
            },
            icon: Icon(invite.isVideo ? Icons.videocam : Icons.call, size: 18),
            label: const Text('Join Call'),
          ),
        ],
      ),
    );
  } finally {
    await IncomingRingtone.stop();
  }

  try {
    if (!isMounted() || !context.mounted || accepted != true) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => invite.isVideo
            ? VideoRoomScreen(roomName: invite.roomName, roomId: invite.roomId)
            : VoiceRoomScreen(roomName: invite.roomName, roomId: invite.roomId),
      ),
    );
  } finally {
    activeInviteRoomIds.remove(key);
  }
}
