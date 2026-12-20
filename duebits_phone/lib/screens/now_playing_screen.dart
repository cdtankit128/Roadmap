import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../models/song_model.dart';
import '../services/music_service.dart';
import '../main.dart'; // To access C colors

class NowPlayingScreen extends StatelessWidget {
  const NowPlayingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final musicService = MusicService();

    return StreamBuilder<SongModel?>(
      stream: musicService.currentSongStream,
      initialData: musicService.currentSong,
      builder: (context, snapshot) {
        final song = snapshot.data;
        if (song == null) {
          return Scaffold(
            backgroundColor: C.bgVoid,
            appBar: AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            body: const Center(
              child: Text(
                'No Song Playing',
                style: TextStyle(color: C.textSec, fontSize: 18),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: C.bgVoid,
          body: Stack(
            children: [
              // Content Layout
              SafeArea(
                child: Column(
                  children: [
                    // Top header bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32, color: C.textPri),
                            onPressed: () => Navigator.pop(context),
                          ),
                          Column(
                            children: [
                              Text(
                                'PLAYING FROM QUEUE',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.5,
                                  color: C.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Duebits Ad-Free Player',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: C.textPri.withOpacity(0.8),
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(Icons.playlist_play_rounded, size: 28, color: C.textPri),
                            onPressed: () => _showQueueBottomSheet(context, musicService),
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // Rotating Vinyl Artwork
                    StreamBuilder<PlayerState>(
                      stream: musicService.playerStateStream,
                      builder: (context, stateSnapshot) {
                        final isPlaying = stateSnapshot.data?.playing ?? false;
                        return RotatingArt(
                          url: song.thumbnailUrl,
                          isPlaying: isPlaying,
                        );
                      },
                    ),

                    const Spacer(),

                    // Song Info
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: C.textPri,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            song.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              color: C.textSec,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Progress Seeker Slider
                    SmoothSeekBar(musicService: musicService),

                    const SizedBox(height: 24),

                    // Control Buttons Bar
                    _buildControlsBar(musicService),

                    const SizedBox(height: 32),

                    // Extra options: queue helper hint & Autoplay
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        GestureDetector(
                          onTap: () => _showQueueBottomSheet(context, musicService),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            decoration: BoxDecoration(
                              color: C.glassFill.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: C.glassBorder.withOpacity(0.2)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.arrow_upward_rounded, size: 14, color: C.teal),
                                const SizedBox(width: 8),
                                Text(
                                  'Up Next',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: C.teal.withOpacity(0.9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        StreamBuilder<bool>(
                          stream: musicService.autoplayStream,
                          initialData: musicService.isAutoplay,
                          builder: (context, snapshot) {
                            final isAutoplay = snapshot.data ?? true;
                            return GestureDetector(
                              onTap: musicService.toggleAutoplay,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                                decoration: BoxDecoration(
                                  color: isAutoplay
                                      ? C.teal.withOpacity(0.12)
                                      : C.glassFill.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isAutoplay
                                        ? C.teal.withOpacity(0.4)
                                        : C.glassBorder.withOpacity(0.2),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.all_inclusive_rounded,
                                      size: 14,
                                      color: isAutoplay ? C.teal : C.textMuted,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Autoplay',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isAutoplay ? C.teal : C.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }



  // Playback Controls panel
  Widget _buildControlsBar(MusicService musicService) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Shuffle
          StreamBuilder<bool>(
            stream: musicService.shuffleStream,
            initialData: musicService.isShuffle,
            builder: (context, snapshot) {
              final isShuffle = snapshot.data ?? false;
              return IconButton(
                icon: Icon(
                  Icons.shuffle_rounded,
                  color: isShuffle ? C.teal : C.textMuted,
                  size: 24,
                ),
                onPressed: musicService.toggleShuffle,
              );
            },
          ),

          // Previous
          IconButton(
            icon: const Icon(Icons.skip_previous_rounded, color: C.textPri, size: 36),
            onPressed: musicService.previous,
          ),

          // Play / Pause
          StreamBuilder<bool>(
            stream: musicService.loadingStream,
            initialData: false,
            builder: (context, loadingSnapshot) {
              final isLoading = loadingSnapshot.data ?? false;

              if (isLoading) {
                return Container(
                  width: 68,
                  height: 68,
                  padding: const EdgeInsets.all(18),
                  decoration: const BoxDecoration(
                    color: C.teal,
                    shape: BoxShape.circle,
                  ),
                  child: const CircularProgressIndicator(
                    color: C.bgDeep,
                    strokeWidth: 3,
                  ),
                );
              }

              return StreamBuilder<PlayerState>(
                stream: musicService.playerStateStream,
                builder: (context, stateSnapshot) {
                  final state = stateSnapshot.data;
                  final isPlaying = state?.playing ?? false;

                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () {
                        if (isPlaying) {
                          musicService.pause();
                        } else {
                          musicService.play();
                        }
                      },
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: C.teal,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: C.teal.withOpacity(0.4),
                              blurRadius: 16,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: Icon(
                          isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                          color: C.bgDeep,
                          size: 40,
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),

          // Next
          IconButton(
            icon: const Icon(Icons.skip_next_rounded, color: C.textPri, size: 36),
            onPressed: musicService.next,
          ),

          // Repeat Mode
          StreamBuilder<CustomRepeatMode>(
            stream: musicService.repeatModeStream,
            initialData: musicService.repeatMode,
            builder: (context, snapshot) {
              final repeatMode = snapshot.data ?? CustomRepeatMode.off;
              IconData icon = Icons.repeat_rounded;
              Color color = C.textMuted;
              
              if (repeatMode == CustomRepeatMode.all) {
                icon = Icons.repeat_rounded;
                color = C.teal;
              } else if (repeatMode == CustomRepeatMode.one) {
                icon = Icons.repeat_one_rounded;
                color = C.teal;
              }

              return IconButton(
                icon: Icon(icon, color: color, size: 24),
                onPressed: musicService.toggleRepeat,
              );
            },
          ),
        ],
      ),
    );
  }

  // Bottom sheet to display and manage the playlist queue
  void _showQueueBottomSheet(BuildContext context, MusicService musicService) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: const BoxDecoration(
            color: C.bgSurface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            border: Border(top: BorderSide(color: C.glassBorder, width: 1.5)),
          ),
          child: Column(
            children: [
              // Top drag indicator and header
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Play Queue',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: C.textPri,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        musicService.clearQueue();
                        Navigator.pop(context);
                      },
                      child: const Text('Clear All', style: TextStyle(color: C.rose, fontSize: 13)),
                    ),
                  ],
                ),
              ),
              const Divider(color: C.glassBorder, height: 1),

              // Queue List
              Expanded(
                child: StreamBuilder<List<SongModel>>(
                  stream: musicService.queueStream,
                  initialData: musicService.queue,
                  builder: (context, queueSnapshot) {
                    final queue = queueSnapshot.data ?? [];
                    if (queue.isEmpty) {
                      return const Center(
                        child: Text(
                          'Queue is empty',
                          style: TextStyle(color: C.textMuted),
                        ),
                      );
                    }

                    return StreamBuilder<SongModel?>(
                      stream: musicService.currentSongStream,
                      initialData: musicService.currentSong,
                      builder: (context, songSnapshot) {
                        final current = songSnapshot.data;
                        
                        return ReorderableListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: queue.length,
                          onReorder: (oldIndex, newIndex) {
                            musicService.reorderQueue(oldIndex, newIndex);
                          },
                          itemBuilder: (context, index) {
                            final qSong = queue[index];
                            final isCurrent = current?.id == qSong.id;

                            return Dismissible(
                              key: ValueKey('dismiss_${qSong.id}_$index'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                color: C.rose,
                                child: const Icon(Icons.delete_rounded, color: Colors.white),
                              ),
                              onDismissed: (_) {
                                musicService.removeFromQueue(index);
                              },
                              child: ListTile(
                                key: ValueKey('tile_${qSong.id}_$index'),
                                leading: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(6),
                                    image: DecorationImage(
                                      image: NetworkImage(qSong.thumbnailUrl),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  qSong.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                                    color: isCurrent ? C.teal : C.textPri,
                                  ),
                                ),
                                subtitle: Text(
                                  qSong.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: isCurrent ? C.teal.withOpacity(0.7) : C.textSec,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isCurrent)
                                      const Icon(Icons.volume_up_rounded, color: C.teal, size: 18)
                                    else
                                      ReorderableDragStartListener(
                                        index: index,
                                        child: const Icon(Icons.drag_handle_rounded, color: C.textMuted),
                                      ),
                                  ],
                                ),
                                onTap: () {
                                  if (!isCurrent) {
                                    musicService.playSong(qSong);
                                  }
                                },
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Custom Rotating Artwork Widget for premium aesthetic
class RotatingArt extends StatefulWidget {
  final String url;
  final bool isPlaying;
  const RotatingArt({super.key, required this.url, required this.isPlaying});

  @override
  State<RotatingArt> createState() => _RotatingArtState();
}

class _RotatingArtState extends State<RotatingArt> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 25),
    );
    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(RotatingArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Rotating Outer Vinyl
          RotationTransition(
            turns: _controller,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF181818),
                border: Border.all(color: const Color(0xFF2D2D2D), width: 4),
              ),
              child: Padding(
                padding: const EdgeInsets.all(46.0), // Center track label
                child: ClipOval(
                  child: Image.network(
                    widget.url,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: C.bgSurface,
                      child: const Icon(Icons.music_note_rounded, size: 60, color: C.teal),
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          // Vinyl Center spindle pin hole
          Container(
            width: 14,
            height: 14,
            decoration: const BoxDecoration(
              color: C.bgVoid,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Buttery smooth seeker that avoids fighting user drags
class SmoothSeekBar extends StatefulWidget {
  final MusicService musicService;
  const SmoothSeekBar({super.key, required this.musicService});

  @override
  State<SmoothSeekBar> createState() => _SmoothSeekBarState();
}

class _SmoothSeekBarState extends State<SmoothSeekBar> {
  double? _dragValue;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: widget.musicService.positionStream,
      builder: (context, positionSnapshot) {
        final position = positionSnapshot.data ?? Duration.zero;
        return StreamBuilder<Duration?>(
          stream: widget.musicService.durationStream,
          builder: (context, durationSnapshot) {
            final duration = durationSnapshot.data ?? Duration.zero;
            
            double value = 0.0;
            if (duration.inMilliseconds > 0) {
              value = (_dragValue ?? (position.inMilliseconds / duration.inMilliseconds));
              value = value.clamp(0.0, 1.0);
            }

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      activeTrackColor: C.teal,
                      inactiveTrackColor: Colors.white24,
                      thumbColor: C.teal,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                      overlayColor: C.teal.withOpacity(0.2),
                    ),
                    child: Slider(
                      value: value,
                      onChanged: (val) {
                        setState(() {
                          _dragValue = val;
                        });
                      },
                      onChangeEnd: (val) {
                        final seekTo = Duration(
                          milliseconds: (val * duration.inMilliseconds).round(),
                        );
                        widget.musicService.seek(seekTo);
                        setState(() {
                          _dragValue = null;
                        });
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _formatDuration(_dragValue != null 
                              ? Duration(milliseconds: (_dragValue! * duration.inMilliseconds).round())
                              : position),
                          style: const TextStyle(color: C.textMuted, fontSize: 11),
                        ),
                        Text(
                          _formatDuration(duration),
                          style: const TextStyle(color: C.textMuted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString();
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
