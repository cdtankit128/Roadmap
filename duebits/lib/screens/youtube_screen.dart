import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/duebits_theme.dart';
import 'video_player_page.dart';
import '../services/app_state_service.dart';

const _youtubeApiKeyPref = 'duebits-youtube-api-key';
const _watchHistoryPref = 'duebits-youtube-watch-history';
const _youtubeAuthenticatedPref = 'duebits-youtube-authenticated-v3'; // Incremented version to reset state
const _youtubeTokenPref = 'duebits-youtube-token-v3';

// ─── YouTube category IDs ────────────────────────────────────────
const _categories = <_Category>[
  _Category(id: 0, name: 'All'),
  _Category(id: 10, name: 'Music'),
  _Category(id: 20, name: 'Gaming'),
  _Category(id: 27, name: 'Education'),
  _Category(id: 28, name: 'Science & Tech'),
  _Category(id: 24, name: 'Entertainment'),
  _Category(id: 17, name: 'Sports'),
  _Category(id: 22, name: 'People & Vlogs'),
  _Category(id: 25, name: 'News'),
  _Category(id: 1, name: 'Film'),
];

// ═════════════════════════════════════════════════════════════════
//  YouTube Screen
// ═════════════════════════════════════════════════════════════════
class YouTubeScreen extends StatefulWidget {
  const YouTubeScreen({super.key});

  @override
  State<YouTubeScreen> createState() => _YouTubeScreenState();
}

class _YouTubeScreenState extends State<YouTubeScreen> {
  final _searchController = TextEditingController();
  final http.Client _client = http.Client();
  String? _apiKey;
  int _selectedCategoryIndex = 0;
  List<_VideoItem> _videos = [];
  List<WatchHistoryEntry> _watchHistory = [];
  bool _loading = true;
  String? _error;
  bool _isSearch = false;
  bool _isAuthenticated = false;
  final bool _isAuthenticating = false;
  String? _accessToken;

  // Active playing video variables
  String? _activeVideoId;
  String? _activeTitle;
  String? _activeChannel;
  int _activeDurationSeconds = 0;
  bool _activeTracked = false;
  int _activeStartSeconds = 0;

  @override
  void initState() {
    super.initState();
    _init();
    AppStateService().playVideoRequest.addListener(_handlePlayVideoRequest);
  }

  void _handlePlayVideoRequest() {
    final request = AppStateService().playVideoRequest.value;
    if (request == null) return;
    // Reset request
    AppStateService().playVideoRequest.value = null;

    final videoId = request['videoId'] as String?;
    final title = request['title'] as String? ?? '';
    final channel = request['channel'] as String? ?? '';
    final durationSeconds = request['durationSeconds'] as int? ?? 0;

    if (videoId != null && videoId.isNotEmpty) {
      final existingIndex = _watchHistory.indexWhere((h) => h.videoId == videoId);
      if (existingIndex >= 0) {
        _showPlayOptionsAndStart(_watchHistory[existingIndex]);
      } else {
        setState(() {
          _activeVideoId = videoId;
          _activeTitle = title;
          _activeChannel = channel;
          _activeDurationSeconds = durationSeconds;
          _activeTracked = true;
          _activeStartSeconds = 0;
        });
      }
    }
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    _apiKey = prefs.getString(_youtubeApiKeyPref);
    _isAuthenticated = prefs.getBool(_youtubeAuthenticatedPref) ?? false;
    _accessToken = prefs.getString(_youtubeTokenPref);
    _loadWatchHistory(prefs);
    if (_isAuthenticated) {
      _fetchVideos();
    }
  }

  void _loadWatchHistory([SharedPreferences? prefs]) async {
    prefs ??= await SharedPreferences.getInstance();
    final raw = prefs.getString(_watchHistoryPref);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List;
        setState(() {
          _watchHistory = list
              .map((e) =>
                  WatchHistoryEntry.fromJson(e as Map<String, dynamic>))
              .toList();
        });
      } catch (_) {}
    }
  }

  // ─── Fetch trending/popular videos ─────────────────────────────
  Future<void> _fetchVideos() async {
    if ((_apiKey == null || _apiKey!.isEmpty) && _accessToken == null) {
      setState(() {
        _loading = false;
        _error = 'No YouTube API key found.\nGo to Settings → YouTube to add your key.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final categoryId = _categories[_selectedCategoryIndex].id;
      var url = 'https://www.googleapis.com/youtube/v3/videos'
          '?part=snippet,contentDetails,statistics'
          '&chart=mostPopular&regionCode=IN&maxResults=24';
      
      url += '&key=$_apiKey';
      
      if (categoryId > 0) {
        url += '&videoCategoryId=$categoryId';
      }

      final resp = await _client.get(
        Uri.parse(url),
      ).timeout(const Duration(seconds: 15));

      if (resp.statusCode != 200) {
        final body = jsonDecode(resp.body);
        final msg = body['error']?['message'] ?? 'Unknown error';
        throw Exception(msg);
      }

      final json = jsonDecode(resp.body);
      final items = json['items'] as List? ?? [];

      setState(() {
        _videos =
            items.map((item) => _VideoItem.fromApiResponse(item)).toList();
        _loading = false;
        _isSearch = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  // ─── Search ────────────────────────────────────────────────────
  Future<void> _searchVideos() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    if (_apiKey == null || _apiKey!.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
      _isSearch = true;
    });

    try {
      var urlStr = 'https://www.googleapis.com/youtube/v3/search'
          '?part=snippet&type=video&maxResults=24'
          '&q=${Uri.encodeComponent(query)}';
      
      urlStr += '&key=$_apiKey';

      final searchUrl = Uri.parse(urlStr);
      final searchResp = await _client.get(
        searchUrl,
      ).timeout(const Duration(seconds: 15));
      if (searchResp.statusCode != 200) throw Exception('Search failed');

      final searchJson = jsonDecode(searchResp.body);
      final searchItems = searchJson['items'] as List? ?? [];
      final videoIds = searchItems
          .map((e) => e['id']?['videoId'])
          .where((id) => id != null)
          .join(',');

      if (videoIds.isEmpty) {
        setState(() {
          _videos = [];
          _loading = false;
        });
        return;
      }

      var detailsUrlStr = 'https://www.googleapis.com/youtube/v3/videos'
          '?part=snippet,contentDetails,statistics'
          '&id=$videoIds';
      
      detailsUrlStr += '&key=$_apiKey';

      final detailsUrl = Uri.parse(detailsUrlStr);
      final detailsResp = await _client.get(
        detailsUrl,
      ).timeout(const Duration(seconds: 15));

      if (detailsResp.statusCode == 200) {
        final detailsJson = jsonDecode(detailsResp.body);
        final detailItems = detailsJson['items'] as List? ?? [];
        setState(() {
          _videos = detailItems
              .map((item) => _VideoItem.fromApiResponse(item))
              .toList();
          _loading = false;
        });
      } else {
        // Fallback: use search snippets without details
        setState(() {
          _videos = searchItems.map((item) {
            final snippet = item['snippet'] ?? {};
            return _VideoItem(
              videoId: item['id']?['videoId'] ?? '',
              title: snippet['title'] ?? '',
              channelTitle: snippet['channelTitle'] ?? '',
              thumbnailUrl: snippet['thumbnails']?['high']?['url'] ??
                  snippet['thumbnails']?['medium']?['url'] ??
                  '',
              publishedAt: snippet['publishedAt'] ?? '',
              durationSeconds: 0,
              viewCount: 0,
            );
          }).toList();
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Search failed: $e';
      });
    }
  }

  // ─── Category change ───────────────────────────────────────────
  void _onCategoryChanged(int index) {
    if (_selectedCategoryIndex == index) return;
    setState(() {
      _selectedCategoryIndex = index;
      _isSearch = false;
      _searchController.clear();
    });
    _fetchVideos();
  }

  // ─── Clear search ──────────────────────────────────────────────
  void _clearSearch() {
    _searchController.clear();
    setState(() => _isSearch = false);
    _fetchVideos();
  }

  // ─── Tap video → ask to track → open player ───────────────────
  void _onVideoTap(_VideoItem video) async {
    final existingIndex = _watchHistory.indexWhere((h) => h.videoId == video.videoId);
    if (existingIndex >= 0) {
      _showPlayOptionsAndStart(_watchHistory[existingIndex]);
    } else {
      final track = await showDialog<bool>(
        context: context,
        barrierColor: Colors.black54,
        builder: (ctx) => _TrackConfirmDialog(videoTitle: video.title),
      );

      if (track == null || !mounted) return;

      setState(() {
        _activeVideoId = video.videoId;
        _activeTitle = video.title;
        _activeChannel = video.channelTitle;
        _activeDurationSeconds = video.durationSeconds;
        _activeTracked = track;
        _activeStartSeconds = 0;
      });
    }
  }

  // ─── Tap history video ─────────────────────────────────────────
  void _onHistoryTap(WatchHistoryEntry entry) async {
    _showPlayOptionsAndStart(entry);
  }

  void _showPlayOptionsAndStart(WatchHistoryEntry entry) async {
    final option = await showDialog<String>(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => _VideoPlayOptionsDialog(
        videoTitle: entry.title,
        watchedSeconds: entry.watchedSeconds,
        durationSeconds: entry.durationSeconds,
      ),
    );

    if (option == null || !mounted) return;

    setState(() {
      _activeVideoId = entry.videoId;
      _activeTitle = entry.title;
      _activeChannel = entry.channel;
      _activeDurationSeconds = entry.durationSeconds;
      
      if (option == 'resume') {
        _activeTracked = true;
        _activeStartSeconds = entry.watchedSeconds;
      } else if (option == 'retrack') {
        _activeTracked = true;
        _activeStartSeconds = 0;
      } else {
        _activeTracked = false;
        _activeStartSeconds = 0;
      }
    });
  }

  // ─── Clear watch history ───────────────────────────────────────
  void _clearWatchHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: DuebitsColors.bgSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Clear watch history?',
            style: TextStyle(color: DuebitsColors.textPrimary, fontSize: 16)),
        content: Text('This will remove all tracked videos.',
            style: TextStyle(color: DuebitsColors.textSecondary, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel',
                style: TextStyle(color: DuebitsColors.textMuted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Clear',
                style: TextStyle(color: DuebitsColors.rose)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_watchHistoryPref);
      setState(() => _watchHistory = []);
    }
  }

  @override
  void dispose() {
    AppStateService().playVideoRequest.removeListener(_handlePlayVideoRequest);
    _client.close();
    _searchController.dispose();
    super.dispose();
  }

  // ═════════════════════════════════════════════════════════════════
  //  BUILD
  // ═════════════════════════════════════════════════════════════════
  
  Widget _buildSignInView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.play_circle_filled_rounded, size: 80, color: Color(0xFFFF0000)),
          const SizedBox(height: 24),
          Text(
            'Connect your YouTube',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: DuebitsColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Sign in to view your personalized YouTube dashboard,\nsubscriptions, and trending videos right here in Duebits.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: DuebitsColors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          MouseRegion(
            cursor: _isAuthenticating ? SystemMouseCursors.basic : SystemMouseCursors.click,
            child: GestureDetector(
              onTap: _isAuthenticating ? null : _simulateSignIn,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF0000),
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFF0000).withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: _isAuthenticating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.login_rounded, color: Colors.white, size: 20),
                          SizedBox(width: 10),
                          Text(
                            'Sign in to your YouTube',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _simulateSignIn() async {
    final controller = TextEditingController();
    final key = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: DuebitsColors.bgSurface,
        title: Text('Enter YouTube API Key', style: TextStyle(color: DuebitsColors.textPrimary)),
        content: TextField(
          controller: controller,
          style: TextStyle(color: DuebitsColors.textPrimary),
          decoration: InputDecoration(hintText: 'Your API Key', hintStyle: TextStyle(color: DuebitsColors.textMuted)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Connect')),
        ],
      ),
    );

    if (key != null && key.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_youtubeApiKeyPref, key);
      setState(() {
        _apiKey = key;
        _isAuthenticated = true;
      });
      _fetchVideos();
    }
  }

  void _signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_youtubeApiKeyPref);
    setState(() {
      _isAuthenticated = false;
      _apiKey = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAuthenticated) {
      return _buildSignInView();
    }

    if (_activeVideoId != null) {
      return VideoPlayerPage(
        videoId: _activeVideoId!,
        title: _activeTitle!,
        channel: _activeChannel!,
        durationSeconds: _activeDurationSeconds,
        tracked: _activeTracked,
        startSeconds: _activeStartSeconds,
        onBack: () {
          setState(() {
            _activeVideoId = null;
            _activeTitle = null;
            _activeChannel = null;
          });
          _loadWatchHistory();
        },
      );
    }

    return Column(
      children: [
        // ── Fixed top: search bar + category chips ──
        Container(
          padding: const EdgeInsets.fromLTRB(32, 20, 32, 0),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: _buildSearchBar()),
                  const SizedBox(width: 12),
                  _buildLogoutButton(),
                ],
              ),
              const SizedBox(height: 14),
              _buildCategoryChips(),
              const SizedBox(height: 12),
            ],
          ),
        ),
        Divider(color: DuebitsColors.border, height: 1),

        // ── Scrollable content ──
        Expanded(
          child: ScrollConfiguration(
            behavior:
                ScrollConfiguration.of(context).copyWith(scrollbars: true),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Continue Watching
                  if (_watchHistory.isNotEmpty) ...[
                    _buildContinueWatching(),
                    const SizedBox(height: 36),
                  ],

                  // Section header
                  Row(
                    children: [
                      Icon(
                        _isSearch
                            ? Icons.search_rounded
                            : Icons.whatshot_rounded,
                        color: const Color(0xFFFF0000),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isSearch
                            ? 'Search Results'
                            : (_selectedCategoryIndex == 0
                                ? 'Trending in India'
                                : 'Popular in ${_categories[_selectedCategoryIndex].name}'),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: DuebitsColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // Content area
                  if (_loading)
                    const _LoadingState()
                  else if (_error != null)
                    _ErrorState(
                      message: _error!,
                      onRetry: _isSearch ? _searchVideos : _fetchVideos,
                    )
                  else if (_videos.isEmpty)
                    const _EmptyState()
                  else
                    _buildVideoGrid(),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Search Bar ────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: DuebitsColors.bgCard,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: DuebitsColors.border),
      ),
      child: Row(
        children: [
          const SizedBox(width: 20),
          Icon(Icons.search_rounded,
              color: DuebitsColors.textMuted, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _searchController,
              onSubmitted: (_) => _searchVideos(),
              style: TextStyle(
                  fontSize: 14, color: DuebitsColors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search',
                hintStyle: TextStyle(color: DuebitsColors.textMuted),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          if (_isSearch)
            IconButton(
              icon: Icon(Icons.close_rounded,
                  color: DuebitsColors.textMuted, size: 18),
              onPressed: _clearSearch,
              splashRadius: 16,
            ),
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: _searchVideos,
              child: Container(
                margin: const EdgeInsets.only(right: 5),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: DuebitsColors.bgElevated,
                  borderRadius: BorderRadius.circular(40),
                ),
                child: Icon(Icons.search_rounded,
                    color: DuebitsColors.textSecondary, size: 20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Category Chips ────────────────────────────────────────────
  Widget _buildCategoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_categories.length, (i) {
          final isActive = _selectedCategoryIndex == i;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => _onCategoryChanged(i),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: isActive
                        ? Colors.white
                        : DuebitsColors.bgCard,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isActive
                          ? Colors.white
                          : DuebitsColors.border,
                    ),
                  ),
                  child: Text(
                    _categories[i].name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isActive
                          ? Colors.black
                          : DuebitsColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ─── Continue Watching ─────────────────────────────────────────
  Widget _buildContinueWatching() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.history_rounded,
                color: DuebitsColors.textSecondary, size: 20),
            const SizedBox(width: 8),
            Text(
              'Continue Watching',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: DuebitsColors.textPrimary,
              ),
            ),
            const Spacer(),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: _clearWatchHistory,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: DuebitsColors.border),
                  ),
                  child: Text(
                    'Clear all',
                    style:
                        TextStyle(fontSize: 12, color: DuebitsColors.textMuted),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 210,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _watchHistory.length,
            itemBuilder: (context, index) {
              final entry = _watchHistory[index];
              return Padding(
                padding: const EdgeInsets.only(right: 16),
                child: RepaintBoundary(
                  child:
                    _WatchHistoryCard(entry: entry, onTap: () => _onHistoryTap(entry)),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ─── Video Grid (responsive) ───────────────────────────────────
  Widget _buildVideoGrid() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width > 1100
            ? 4
            : width > 750
                ? 3
                : width > 450
                    ? 2
                    : 1;
        final gap = 16.0;
        final cardWidth = (width - gap * (cols - 1)) / cols;

        return Wrap(
          spacing: gap,
          runSpacing: 28,
          children: _videos
              .map((v) => SizedBox(
                    width: cardWidth,
                    child: RepaintBoundary(
                      child: _YTVideoCard(
                          video: v, onTap: () => _onVideoTap(v)),
                    ),
                  ))
              .toList(),
        );
      },
    );
  }

  Widget _buildLogoutButton() {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: _signOut,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: DuebitsColors.bgCard,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: DuebitsColors.border),
          ),
          child: Row(
            children: [
              Icon(Icons.logout_rounded, color: DuebitsColors.rose, size: 16),
              SizedBox(width: 8),
              Text(
                'Disconnect',
                style: TextStyle(color: DuebitsColors.textSecondary, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }

}

// ═════════════════════════════════════════════════════════════════
//  Video Card (YouTube style — no card border, clean)
// ═════════════════════════════════════════════════════════════════
class _YTVideoCard extends StatefulWidget {
  final _VideoItem video;
  final VoidCallback onTap;
  const _YTVideoCard({required this.video, required this.onTap});

  @override
  State<_YTVideoCard> createState() => _YTVideoCardState();
}

class _YTVideoCardState extends State<_YTVideoCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.network(
                      v.thumbnailUrl.isNotEmpty
                          ? v.thumbnailUrl
                          : 'https://img.youtube.com/vi/${v.videoId}/hqdefault.jpg',
                      fit: BoxFit.cover,
                      cacheWidth: 480,
                      errorBuilder: (_, e, s) => Container(
                        color: DuebitsColors.bgElevated,
                        child: Center(
                          child: Icon(Icons.play_circle_outline_rounded,
                              color: DuebitsColors.textMuted, size: 40),
                        ),
                      ),
                    ),
                  ),
                  // Duration badge
                  if (v.durationSeconds > 0)
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          _formatDuration(v.durationSeconds),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  // Hover play overlay
                  if (_hovered)
                    Positioned.fill(
                      child: Container(
                        color: Colors.black.withOpacity(0.25),
                        child: const Center(
                          child: Icon(Icons.play_circle_filled_rounded,
                              color: Colors.white, size: 48),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Title
            Text(
              v.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: DuebitsColors.textPrimary,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 4),
            // Channel
            Text(
              v.channelTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: DuebitsColors.textMuted,
              ),
            ),
            const SizedBox(height: 2),
            // Views + time ago
            Text(
              [
                if (v.viewCount > 0) _formatViewCount(v.viewCount),
                if (v.publishedAt.isNotEmpty) _formatTimeAgo(v.publishedAt),
              ].join(' · '),
              style: TextStyle(
                fontSize: 12,
                color: DuebitsColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Watch History Card
// ═════════════════════════════════════════════════════════════════
class _WatchHistoryCard extends StatefulWidget {
  final WatchHistoryEntry entry;
  final VoidCallback onTap;
  const _WatchHistoryCard({required this.entry, required this.onTap});

  @override
  State<_WatchHistoryCard> createState() => _WatchHistoryCardState();
}

class _WatchHistoryCardState extends State<_WatchHistoryCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final progress = e.durationSeconds > 0
        ? (e.watchedSeconds / e.durationSeconds).clamp(0.0, 1.0)
        : 0.0;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: SizedBox(
          width: 240,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Thumbnail with progress bar
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  children: [
                    Image.network(
                      'https://img.youtube.com/vi/${e.videoId}/mqdefault.jpg',
                      width: 240,
                      height: 135,
                      fit: BoxFit.cover,
                      cacheWidth: 320,
                      errorBuilder: (_, er, s) => Container(
                        width: 240,
                        height: 135,
                        color: DuebitsColors.bgElevated,
                        child: Center(
                            child: Icon(Icons.play_circle_outline_rounded,
                                color: DuebitsColors.textMuted, size: 36)),
                      ),
                    ),
                    if (_hovered)
                      Container(
                        width: 240,
                        height: 135,
                        color: Colors.black.withOpacity(0.3),
                        child: const Center(
                          child: Icon(Icons.play_circle_filled_rounded,
                              color: Colors.white, size: 40),
                        ),
                      ),
                    // Progress bar at bottom
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 3,
                        backgroundColor: Colors.black.withOpacity(0.6),
                        valueColor: const AlwaysStoppedAnimation(
                            Color(0xFFFF0000)),
                      ),
                    ),
                    // Duration badge
                    if (e.durationSeconds > 0)
                      Positioned(
                        bottom: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.85),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            _formatDuration(e.durationSeconds),
                            style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Title
              Text(
                e.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: DuebitsColors.textPrimary,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 3),
              // Channel + watched time
              Text(
                '${e.channel} · Watched ${_formatDuration(e.watchedSeconds)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: DuebitsColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  Track Confirmation Dialog
// ═════════════════════════════════════════════════════════════════
class _TrackConfirmDialog extends StatelessWidget {
  final String videoTitle;
  const _TrackConfirmDialog({required this.videoTitle});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: DuebitsColors.bgSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      actionsPadding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: DuebitsColors.greenPriSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Icon(Icons.timer_rounded,
                  color: DuebitsColors.greenPri, size: 20),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            'Track this video?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: DuebitsColors.textPrimary,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            videoTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: DuebitsColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Should I track your watch time for this video? '
            'It helps monitor your learning progress.',
            style: TextStyle(
              fontSize: 13,
              color: DuebitsColors.textSecondary,
              height: 1.55,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(
            'No thanks',
            style: TextStyle(color: DuebitsColors.textMuted),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          style: ElevatedButton.styleFrom(
            backgroundColor: DuebitsColors.greenPri,
            foregroundColor: DuebitsColors.bgVoid,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.timer_rounded, size: 16),
              SizedBox(width: 6),
              Text('Yes, track it',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  State widgets: Loading, Error, Empty
// ═════════════════════════════════════════════════════════════════
class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(80),
        child: CircularProgressIndicator(
          color: Color(0xFFFF0000),
          strokeWidth: 2.5,
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(60),
        child: Column(
          children: [
            Icon(Icons.error_outline_rounded,
                color: DuebitsColors.textMuted, size: 48),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style:
                  TextStyle(color: DuebitsColors.textMuted, fontSize: 14),
            ),
            const SizedBox(height: 20),
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onRetry,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  decoration: BoxDecoration(
                    color: DuebitsColors.bgCard,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: DuebitsColors.border),
                  ),
                  child: Text('Retry',
                      style: TextStyle(color: DuebitsColors.textSecondary)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(80),
        child: Column(
          children: [
            Icon(Icons.search_off_rounded,
                color: DuebitsColors.textMuted, size: 48),
            SizedBox(height: 16),
            Text(
              'No videos found.',
              style: TextStyle(color: DuebitsColors.textMuted, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════
//  DATA MODELS
// ═════════════════════════════════════════════════════════════════
class _Category {
  final int id;
  final String name;
  const _Category({required this.id, required this.name});
}

class _VideoItem {
  final String videoId;
  final String title;
  final String channelTitle;
  final String thumbnailUrl;
  final String publishedAt;
  final int durationSeconds;
  final int viewCount;

  const _VideoItem({
    required this.videoId,
    required this.title,
    required this.channelTitle,
    required this.thumbnailUrl,
    required this.publishedAt,
    required this.durationSeconds,
    required this.viewCount,
  });

  factory _VideoItem.fromApiResponse(Map<String, dynamic> item) {
    final snippet = item['snippet'] ?? {};
    final contentDetails = item['contentDetails'] ?? {};
    final statistics = item['statistics'] ?? {};

    return _VideoItem(
      videoId:
          item['id'] is String ? item['id'] : (item['id']?['videoId'] ?? ''),
      title: snippet['title'] ?? '',
      channelTitle: snippet['channelTitle'] ?? '',
      thumbnailUrl: snippet['thumbnails']?['high']?['url'] ??
          snippet['thumbnails']?['medium']?['url'] ??
          '',
      publishedAt: snippet['publishedAt'] ?? '',
      durationSeconds: _parseIsoDuration(contentDetails['duration'] ?? ''),
      viewCount: int.tryParse(statistics['viewCount']?.toString() ?? '0') ?? 0,
    );
  }
}

class WatchHistoryEntry {
  final String videoId;
  final String title;
  final String channel;
  final int durationSeconds;
  final int watchedSeconds;
  final String date;

  const WatchHistoryEntry({
    required this.videoId,
    required this.title,
    required this.channel,
    required this.durationSeconds,
    required this.watchedSeconds,
    required this.date,
  });

  factory WatchHistoryEntry.fromJson(Map<String, dynamic> json) {
    return WatchHistoryEntry(
      videoId: json['videoId'] ?? '',
      title: json['title'] ?? '',
      channel: json['channel'] ?? '',
      durationSeconds: json['durationSeconds'] ?? 0,
      watchedSeconds: json['watchedSeconds'] ?? 0,
      date: json['date'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'videoId': videoId,
        'title': title,
        'channel': channel,
        'durationSeconds': durationSeconds,
        'watchedSeconds': watchedSeconds,
        'date': date,
      };
}

// ═════════════════════════════════════════════════════════════════
//  HELPER FUNCTIONS
// ═════════════════════════════════════════════════════════════════
int _parseIsoDuration(String iso) {
  final match =
      RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?').firstMatch(iso);
  if (match == null) return 0;
  final h = int.tryParse(match.group(1) ?? '') ?? 0;
  final m = int.tryParse(match.group(2) ?? '') ?? 0;
  final s = int.tryParse(match.group(3) ?? '') ?? 0;
  return h * 3600 + m * 60 + s;
}

String _formatDuration(int seconds) {
  if (seconds <= 0) return '0:00';
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  if (h > 0) {
    return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }
  return '$m:${s.toString().padLeft(2, '0')}';
}

String _formatViewCount(int views) {
  if (views >= 1000000000) {
    return '${(views / 1000000000).toStringAsFixed(1)}B views';
  }
  if (views >= 1000000) {
    return '${(views / 1000000).toStringAsFixed(1)}M views';
  }
  if (views >= 1000) return '${(views / 1000).toStringAsFixed(0)}K views';
  return '$views views';
}

String _formatTimeAgo(String publishedAt) {
  final date = DateTime.tryParse(publishedAt);
  if (date == null) return '';
  final diff = DateTime.now().difference(date);
  if (diff.inDays >= 365) {
    final y = diff.inDays ~/ 365;
    return '$y year${y > 1 ? 's' : ''} ago';
  }
  if (diff.inDays >= 30) {
    final m = diff.inDays ~/ 30;
    return '$m month${m > 1 ? 's' : ''} ago';
  }
  if (diff.inDays >= 7) {
    final w = diff.inDays ~/ 7;
    return '$w week${w > 1 ? 's' : ''} ago';
  }
  if (diff.inDays >= 1) {
    return '${diff.inDays} day${diff.inDays > 1 ? 's' : ''} ago';
  }
  if (diff.inHours >= 1) {
    return '${diff.inHours} hour${diff.inHours > 1 ? 's' : ''} ago';
  }
  return '${diff.inMinutes} min ago';
}

// ═════════════════════════════════════════════════════════════════
//  Video Play Options Dialog
// ═════════════════════════════════════════════════════════════════
class _VideoPlayOptionsDialog extends StatelessWidget {
  final String videoTitle;
  final int watchedSeconds;
  final int durationSeconds;

  const _VideoPlayOptionsDialog({
    required this.videoTitle,
    required this.watchedSeconds,
    required this.durationSeconds,
  });

  String _formatTime(int seconds) {
    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;
    final s = seconds % 60;
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: DuebitsColors.bgSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      actionsPadding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
      title: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: DuebitsColors.greenPriSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Icon(Icons.play_circle_filled_rounded,
                  color: DuebitsColors.greenPri, size: 20),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            'Playback Options',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: DuebitsColors.textPrimary,
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            videoTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: DuebitsColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'You have existing watch progress for this video. Select how you would like to proceed:',
            style: TextStyle(
              fontSize: 13,
              color: DuebitsColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, 'untracked'),
          child: Text(
            'Play Untracked',
            style: TextStyle(color: DuebitsColors.textMuted),
          ),
        ),
        OutlinedButton(
          onPressed: () => Navigator.pop(context, 'retrack'),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: DuebitsColors.border),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          child: Text(
            'Retrack (New Run)',
            style: TextStyle(color: DuebitsColors.textPrimary, fontWeight: FontWeight.w600),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, 'resume'),
          style: ElevatedButton.styleFrom(
            backgroundColor: DuebitsColors.greenPri,
            foregroundColor: DuebitsColors.bgVoid,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.restore_rounded, size: 16),
              const SizedBox(width: 6),
              Text(
                'Resume at ${_formatTime(watchedSeconds)}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
