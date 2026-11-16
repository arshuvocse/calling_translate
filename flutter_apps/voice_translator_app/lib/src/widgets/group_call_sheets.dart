import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../app_state.dart';
import '../services/group_conference_service.dart';
import '../services/language_config.dart';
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
        return DraggableScrollableSheet(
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
        );
      },
    ),
  );

  if (selected != null && context.mounted) {
    await conf.setMyLanguage(selected);
    if (context.mounted) {
      final appState = context.read<AppState>();
      unawaited(appState.updateLanguagesAndRegion(
        selected.code,
        appState.currentUser?.preferredTargetLanguage ?? 'en-US',
      ));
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
  final allUsers = appState.users.where((u) => u.id != conf.myUserId).toList();
  String query = '';
  final invitedIds = <String>{};

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0xFF1E1B4B),
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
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
              const SizedBox(height: 12),
              const Text(
                'Add People to Group Call',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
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
                child: filtered.isEmpty
                    ? const Center(
                        child: Text(
                          'No contacts found. Share the Room Invite above!',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      )
                    : ListView.builder(
                        controller: scrollCtrl,
                        itemCount: filtered.length,
                        itemBuilder: (_, idx) {
                          final user = filtered[idx];
                          final isInvited = invitedIds.contains(user.id);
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
                              onPressed: isInvited
                                  ? null
                                  : () async {
                                      final ok = await conf.inviteUserToRoom(user);
                                      if (ctx.mounted) {
                                        setSheetState(() => invitedIds.add(user.id));
                                      }
                                      messenger.showSnackBar(
                                        SnackBar(
                                          backgroundColor: ok ? const Color(0xFF10B981) : Colors.orange,
                                          content: Text(
                                            ok
                                                ? 'Invited ${user.displayName} to the call!'
                                                : 'Invite sent locally (connection offline).',
                                          ),
                                        ),
                                      );
                                    },
                              child: Text(isInvited ? 'Invited' : 'Add'),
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
