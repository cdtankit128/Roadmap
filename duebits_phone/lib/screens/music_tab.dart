import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:just_audio/just_audio.dart';
import '../models/song_model.dart';
import '../services/music_service.dart';
import 'now_playing_screen.dart';

class MusicTab extends StatefulWidget {
  const MusicTab({super.key});

  @override
  State<MusicTab> createState() => _MusicTabState();
}

class _MusicTabState extends State<MusicTab> {
  final MusicService _musicService = MusicService();
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;
  List<SongModel> _searchResults = [];
  bool _hasSearched = false;
  List<String> _suggestions = [];
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _musicService.init();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      if (query.trim().isEmpty) {
        setState(() {
          _suggestions = [];
        });
        return;
      }
      final suggestions = await _musicService.getSearchSuggestions(query);
      if (mounted) {
        setState(() {
          _suggestions = suggestions;
        });
      }
    });
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) return;
    setState(() {
      _searching = true;
      _hasSearched = true;
      _suggestions = [];
    });

    _musicService.addRecentSearch(query);
    final results = await _musicService.searchSongs(query);

    if (mounted) {
      setState(() {
        _searchResults = results;
        _searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF141414),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildGreetingHeader(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: _buildSearchBar(),
            ),
            Expanded(
              child: _searching
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF38BDF8)))
                  : (_searchController.text.isNotEmpty && _suggestions.isNotEmpty && !_hasSearched)
                      ? _buildSuggestionsList()
                      : _hasSearched
                          ? _buildSearchResults()
                          : SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              child: Column(
                                children: [
                                  _buildHorizontalRecentlyPlayed(),
                                  _buildRecommendationsSection(),
                                  _buildRecentSearchesSection(),
                                  const SizedBox(height: 100), // Padding for PersistentMiniPlayer
                                ],
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGreetingHeader() {
    final hour = DateTime.now().hour;
    String greeting = 'Good Evening';
    if (hour < 12) {
      greeting = 'Good Morning';
    } else if (hour < 17) {
      greeting = 'Good Afternoon';
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              greeting,
              style: GoogleFonts.outfit(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: const Color(0xFFEDF1FB),
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Ready to immerse yourself in high-fidelity sound?',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: const Color(0xFF8C97BD),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D2D2D), width: 1),
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          const Icon(Icons.search_rounded, color: Color(0xFF8C97BD), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              onSubmitted: _performSearch,
              textInputAction: TextInputAction.search,
              style: GoogleFonts.inter(color: const Color(0xFFEDF1FB), fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Search the atmosphere...',
                hintStyle: GoogleFonts.inter(color: const Color(0xFF8C97BD), fontWeight: FontWeight.w500),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (_searchController.text.isNotEmpty || _hasSearched)
            IconButton(
              icon: const Icon(Icons.close_rounded, color: Color(0xFF8C97BD), size: 20),
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _searchResults.clear();
                  _suggestions = [];
                  _hasSearched = false;
                });
              },
            ),
        ],
      ),
    );
  }

  Widget _buildHorizontalRecentlyPlayed() {
    return StreamBuilder<List<SongModel>>(
      stream: _musicService.recentlyPlayedStream,
      initialData: _musicService.recentlyPlayed,
      builder: (context, snapshot) {
        final played = snapshot.data ?? [];
        if (played.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recently Played',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFEDF1FB),
                    ),
                  ),
                  TextButton(
                    onPressed: _musicService.clearRecentlyPlayed,
                    child: Text(
                      'Clear All',
                      style: GoogleFonts.spaceGrotesk(
                        color: const Color(0xFF5B93FF),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 330,
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: played.length,
                itemBuilder: (context, index) {
                  final song = played[index];
                  return StreamBuilder<SongModel?>(
                    stream: _musicService.currentSongStream,
                    initialData: _musicService.currentSong,
                    builder: (context, songSnapshot) {
                      final currentSong = songSnapshot.data;
                      final isCurrent = currentSong?.id == song.id;

                      return Container(
                        width: 210,
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(24),
                                  child: Image.network(
                                    song.thumbnailUrl,
                                    width: 210,
                                    height: 210,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                if (isCurrent) ...[
                                  Positioned(
                                    top: 12,
                                    right: 12,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(0.4),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'LOSSLESS',
                                        style: GoogleFonts.jetBrainsMono(
                                          fontSize: 9,
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned.fill(
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.black.withOpacity(0.35),
                                        borderRadius: BorderRadius.circular(24),
                                      ),
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                            children: [
                                              IconButton(
                                                icon: const Icon(Icons.shuffle_rounded, color: Colors.white70, size: 18),
                                                onPressed: _musicService.toggleShuffle,
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 24),
                                                onPressed: () {},
                                              ),
                                              StreamBuilder<PlayerState>(
                                                stream: _musicService.playerStateStream,
                                                builder: (context, stateSnapshot) {
                                                  final state = stateSnapshot.data;
                                                  final isPlaying = state?.playing ?? false;

                                                  return CircleAvatar(
                                                    radius: 22,
                                                    backgroundColor: Colors.white,
                                                    child: IconButton(
                                                      icon: Icon(
                                                        isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                                        color: Colors.black,
                                                        size: 24,
                                                      ),
                                                      onPressed: () {
                                                        if (isPlaying) {
                                                          _musicService.pause();
                                                        } else {
                                                          _musicService.play();
                                                        }
                                                      },
                                                    ),
                                                  );
                                                },
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 24),
                                                onPressed: _musicService.next,
                                              ),
                                              IconButton(
                                                icon: const Icon(Icons.repeat_rounded, color: Colors.white70, size: 18),
                                                onPressed: _musicService.toggleRepeat,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 30),
                                          ClipRRect(
                                            borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                                            child: SizedBox(
                                              height: 4,
                                              child: StreamBuilder<Duration>(
                                                stream: _musicService.positionStream,
                                                builder: (context, posSnapshot) {
                                                  final pos = posSnapshot.data ?? Duration.zero;
                                                  return StreamBuilder<Duration?>(
                                                    stream: _musicService.durationStream,
                                                    builder: (context, durSnapshot) {
                                                      final dur = durSnapshot.data ?? Duration.zero;
                                                      double progress = 0.0;
                                                      if (dur.inMilliseconds > 0) {
                                                        progress = pos.inMilliseconds / dur.inMilliseconds;
                                                      }
                                                      return LinearProgressIndicator(
                                                        value: progress.clamp(0.0, 1.0),
                                                        backgroundColor: Colors.white24,
                                                        valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF2F7CF6)),
                                                      );
                                                    },
                                                  );
                                                },
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ] else ...[
                                  Positioned.fill(
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(24),
                                        onTap: () {
                                          _musicService.playSong(song);
                                        },
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              song.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.spaceGrotesk(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFEDF1FB),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              song.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: const Color(0xFF7C88AD),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSuggestionsList() {
    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      itemCount: _suggestions.length,
      padding: const EdgeInsets.only(bottom: 90),
      itemBuilder: (context, index) {
        final suggestion = _suggestions[index];
        return ListTile(
          horizontalTitleGap: 8,
          leading: const Icon(Icons.search_rounded, color: Color(0xFF8C97BD), size: 20),
          title: Text(
            suggestion,
            style: GoogleFonts.inter(color: const Color(0xFFEDF1FB), fontSize: 14),
          ),
          trailing: const Icon(Icons.north_west_rounded, color: Color(0xFF8C97BD), size: 16),
          onTap: () {
            _searchController.text = suggestion;
            _performSearch(suggestion);
          },
        );
      },
    );
  }

  Widget _buildSearchResults() {
    if (_searchResults.isEmpty) {
      return Center(
        child: Text(
          'No songs found. Try another search!',
          style: GoogleFonts.inter(color: const Color(0xFF7C88AD), fontSize: 15),
        ),
      );
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 90),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final song = _searchResults[index];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
          leading: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              image: DecorationImage(
                image: NetworkImage(song.thumbnailUrl),
                fit: BoxFit.cover,
              ),
            ),
          ),
          title: Text(
            song.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(color: const Color(0xFFEDF1FB), fontWeight: FontWeight.w600, fontSize: 14),
          ),
          subtitle: Row(
            children: [
              Expanded(
                child: Text(
                  song.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(color: const Color(0xFF7C88AD), fontSize: 12),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _formatDuration(song.duration),
                style: GoogleFonts.inter(color: const Color(0xFF8C97BD), fontSize: 11),
              ),
            ],
          ),
          trailing: IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF8C97BD)),
            onPressed: () => _showSongOptions(context, song),
          ),
          onTap: () {
            _musicService.playSong(song);
          },
        );
      },
    );
  }

  Widget _buildRecentSearchesSection() {
    return StreamBuilder<List<String>>(
      stream: _musicService.recentSearchesStream,
      initialData: _musicService.recentSearches,
      builder: (context, snapshot) {
        final recent = snapshot.data ?? [];
        if (recent.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Searches',
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFFEDF1FB),
                    ),
                  ),
                  TextButton(
                    onPressed: _musicService.clearRecentSearches,
                    child: Text(
                      'Clear',
                      style: GoogleFonts.inter(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recent.length,
              itemBuilder: (context, index) {
                final search = recent[index];
                return ListTile(
                  horizontalTitleGap: 8,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: const Icon(Icons.history_rounded, color: Color(0xFF8C97BD), size: 20),
                  title: Text(
                    search,
                    style: GoogleFonts.inter(color: const Color(0xFFEDF1FB), fontSize: 14),
                  ),
                  trailing: const Icon(Icons.arrow_outward_rounded, color: Color(0xFF8C97BD), size: 16),
                  onTap: () {
                    _searchController.text = search;
                    _performSearch(search);
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildRecommendationsSection() {
    return StreamBuilder<List<SongModel>>(
      stream: _musicService.recommendationsStream,
      initialData: _musicService.recommendations,
      builder: (context, snapshot) {
        final recs = snapshot.data ?? [];
        if (recs.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Text(
                'Recommended for You',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFEDF1FB),
                ),
              ),
            ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: min(5, recs.length),
              padding: EdgeInsets.zero,
              itemBuilder: (context, index) {
                final song = recs[index];
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      song.thumbnailUrl,
                      width: 48,
                      height: 48,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 48,
                        height: 48,
                        color: Colors.white10,
                        child: const Icon(Icons.music_note_rounded, color: Color(0xFF5B93FF)),
                      ),
                    ),
                  ),
                  title: Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: const Color(0xFFEDF1FB),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF7C88AD),
                      fontSize: 12,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.more_vert_rounded, color: Color(0xFF8C97BD)),
                    onPressed: () => _showSongOptions(context, song),
                  ),
                  onTap: () {
                    _musicService.playSong(song);
                  },
                );
              },
            ),
          ],
        );
      },
    );
  }

  void _showSongOptions(BuildContext context, SongModel song) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF1E1E1E),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            border: Border(top: BorderSide(color: Color(0xFF2D2D2D), width: 1)),
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.network(song.thumbnailUrl, width: 44, height: 44, fit: BoxFit.cover),
                  ),
                  title: Text(song.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: const Color(0xFFEDF1FB))),
                  subtitle: Text(song.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.inter(color: const Color(0xFF7C88AD))),
                ),
                const Divider(color: Color(0x265B93FF), height: 1),
                ListTile(
                  leading: const Icon(Icons.play_arrow_rounded, color: Color(0xFF8FB2FF)),
                  title: Text('Play Now', style: GoogleFonts.inter(color: const Color(0xFFEDF1FB))),
                  onTap: () {
                    _musicService.playSong(song);
                    Navigator.pop(context);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.playlist_add_rounded, color: Color(0xFF8FB2FF)),
                  title: Text('Play Next', style: GoogleFonts.inter(color: const Color(0xFFEDF1FB))),
                  onTap: () {
                    _musicService.playNext(song);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Added to play next'),
                        backgroundColor: const Color(0xFF2F5CF6).withOpacity(0.8),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.queue_music_rounded, color: Color(0xFF8FB2FF)),
                  title: Text('Add to Queue', style: GoogleFonts.inter(color: const Color(0xFFEDF1FB))),
                  onTap: () {
                    _musicService.addToQueue(song);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Added to queue'),
                        backgroundColor: const Color(0xFF2F5CF6).withOpacity(0.8),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

class GrainPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF4A7CF6).withOpacity(0.04)
      ..style = PaintingStyle.fill;

    const double spacing = 9.0;
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 0.5, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PersistentMiniPlayer extends StatelessWidget {
  const PersistentMiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final musicService = MusicService();

    return StreamBuilder<SongModel?>(
      stream: musicService.currentSongStream,
      initialData: musicService.currentSong,
      builder: (context, snapshot) {
        final song = snapshot.data;
        if (song == null) return const SizedBox.shrink();

        return Dismissible(
          key: const Key('mini_player_dismiss'),
          direction: DismissDirection.down,
          onDismissed: (_) {
            musicService.clearQueue();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Material(
              color: Colors.transparent,
              child: Container(
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF2D2D2D), width: 1),
                ),
                child: Stack(
                      children: [
                        Positioned(
                          top: 0,
                          left: 16,
                          right: 16,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: SizedBox(
                              height: 3,
                              child: StreamBuilder<Duration>(
                                stream: musicService.positionStream,
                                builder: (context, posSnapshot) {
                                  final pos = posSnapshot.data ?? Duration.zero;
                                  return StreamBuilder<Duration?>(
                                    stream: musicService.durationStream,
                                    builder: (context, durSnapshot) {
                                      final dur = durSnapshot.data ?? Duration.zero;
                                      
                                      double progress = 0.0;
                                      if (dur.inMilliseconds > 0) {
                                        progress = pos.inMilliseconds / dur.inMilliseconds;
                                        progress = progress.clamp(0.0, 1.0);
                                      }

                                      return FractionallySizedBox(
                                        alignment: Alignment.centerLeft,
                                        widthFactor: progress,
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [Color(0xFF2F5CF6), Color(0xFF6E3FF6)],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14.0),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  song.thumbnailUrl,
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 44,
                                    height: 44,
                                    color: Colors.white10,
                                    child: const Icon(Icons.music_note_rounded, color: Color(0xFF5B93FF)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      PageRouteBuilder(
                                        pageBuilder: (context, anim, secAnim) => const NowPlayingScreen(),
                                        transitionsBuilder: (context, anim, secAnim, child) {
                                          return SlideTransition(
                                            position: anim.drive(
                                              Tween<Offset>(
                                                begin: const Offset(0.0, 1.0),
                                                end: Offset.zero,
                                              ).chain(CurveTween(curve: Curves.easeOutCubic)),
                                            ),
                                            child: child,
                                          );
                                        },
                                      ),
                                    );
                                  },
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        song.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          color: const Color(0xFFEDF1FB),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'NOW PLAYING',
                                        style: GoogleFonts.spaceGrotesk(
                                          color: const Color(0xFF5B93FF),
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              IconButton(
                                icon: const Icon(
                                  Icons.skip_previous_rounded,
                                  color: Color(0xFFEDF1FB),
                                  size: 24,
                                ),
                                onPressed: () {},
                              ),

                              StreamBuilder<bool>(
                                stream: musicService.loadingStream,
                                initialData: false,
                                builder: (context, loadSnapshot) {
                                  final isLoading = loadSnapshot.data ?? false;
                                  if (isLoading) {
                                    return const SizedBox(
                                      width: 36,
                                      height: 36,
                                      child: Padding(
                                        padding: EdgeInsets.all(8.0),
                                        child: CircularProgressIndicator(color: Color(0xFF5B93FF), strokeWidth: 2),
                                      ),
                                    );
                                  }

                                  return StreamBuilder<PlayerState>(
                                    stream: musicService.playerStateStream,
                                    builder: (context, stateSnapshot) {
                                      final state = stateSnapshot.data;
                                      final isPlaying = state?.playing ?? false;
                                      
                                      return Container(
                                        width: 36,
                                        height: 36,
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Color(0xFF5B93FF),
                                        ),
                                        child: IconButton(
                                          padding: EdgeInsets.zero,
                                          icon: Icon(
                                            isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                            color: const Color(0xFF0F1426),
                                            size: 22,
                                          ),
                                          onPressed: () {
                                            if (isPlaying) {
                                              musicService.pause();
                                            } else {
                                              musicService.play();
                                            }
                                          },
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),

                              IconButton(
                                icon: const Icon(
                                  Icons.skip_next_rounded,
                                  color: Color(0xFFEDF1FB),
                                  size: 24,
                                ),
                                onPressed: musicService.next,
                              ),
                            ],
                          ),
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
