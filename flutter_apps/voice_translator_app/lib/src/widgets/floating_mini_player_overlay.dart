import 'package:flutter/material.dart';

import '../services/floating_video_manager.dart';
import '../theme/app_theme.dart';

class FloatingMiniPlayerOverlay extends StatelessWidget {
  const FloatingMiniPlayerOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: FloatingVideoManager.instance,
      builder: (context, _) {
        final manager = FloatingVideoManager.instance;
        if (!manager.isMinimized || manager.activeVideo == null) {
          return const SizedBox.shrink();
        }

        final video = manager.activeVideo!;

        return Positioned(
          left: 12,
          right: 12,
          bottom: 74, // Sits right above bottom navigation bar
          child: Material(
            elevation: 12,
            borderRadius: BorderRadius.circular(16),
            color: Colors.transparent,
            child: InkWell(
              onTap: () => manager.maximize(context),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 64,
                decoration: BoxDecoration(
                  color: AppTheme.cosmicCardBg.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.cosmicAccentPurple.withValues(alpha: 0.4), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.6),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    // Video Thumbnail or Audio-Only Soundwave Indicator
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 80,
                        height: 52,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (!manager.isAudioOnly)
                              Image.network(
                                video.thumbnailUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(color: Colors.black54),
                              )
                            else
                              Container(
                                color: Colors.deepPurple.shade900,
                                child: const Center(
                                  child: Icon(Icons.graphic_eq, color: AppTheme.cosmicAccentCyan, size: 28),
                                ),
                              ),
                            Container(
                              color: Colors.black26,
                            ),
                            if (manager.isAudioOnly)
                              Positioned(
                                bottom: 2,
                                left: 2,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: Colors.black87,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'AUDIO ONLY',
                                    style: TextStyle(color: AppTheme.cosmicAccentCyan, fontSize: 7, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Title & Creator Information
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            video.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            video.channelName ?? video.authorName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Audio-Only Toggle
                    IconButton(
                      iconSize: 20,
                      icon: Icon(
                        manager.isAudioOnly ? Icons.headphones : Icons.headphones_outlined,
                        color: manager.isAudioOnly ? AppTheme.cosmicAccentCyan : Colors.white60,
                      ),
                      tooltip: manager.isAudioOnly ? 'Switch to Video' : 'Audio-Only Mode',
                      onPressed: manager.toggleAudioOnly,
                    ),

                    // Play / Pause Toggle
                    IconButton(
                      iconSize: 26,
                      icon: Icon(
                        manager.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                        color: AppTheme.cosmicAccentPurple,
                      ),
                      tooltip: manager.isPlaying ? 'Pause' : 'Play',
                      onPressed: manager.togglePlayPause,
                    ),

                    // Close Button
                    IconButton(
                      iconSize: 18,
                      icon: const Icon(Icons.close, color: Colors.white54),
                      tooltip: 'Close PiP',
                      onPressed: manager.close,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
