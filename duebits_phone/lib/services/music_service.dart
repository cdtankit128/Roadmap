import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/song_model.dart';

enum CustomRepeatMode { off, all, one }

class CachedStream {
  final String url;
  final DateTime expiry;
  CachedStream(this.url, this.expiry);
}

class MusicService {
  // Singleton Pattern
  static final MusicService _instance = MusicService._internal();
  factory MusicService() => _instance;
  MusicService._internal();

  final AudioPlayer _player = AudioPlayer();
  final YoutubeExplode _yt = YoutubeExplode();

  // Internal State
  final List<SongModel> _queue = [];
  int _currentIndex = -1;
  bool _isShuffle = false;
  CustomRepeatMode _repeatMode = CustomRepeatMode.off;
  bool _isAutoplay = true;
  bool _isInitialized = false;
  int _loadingSessionId = 0;
  int _consecutiveFailures = 0;
  final Map<String, CachedStream> _streamCache = {};
  String? _preResolvedSongId;
  List<SongModel> _recommendations = [];
  final Map<String, List<SongModel>> _searchCache = {};

  // Stream Controllers
  final StreamController<List<SongModel>> _queueController = StreamController<List<SongModel>>.broadcast();
  final StreamController<SongModel?> _currentSongController = StreamController<SongModel?>.broadcast();
  final StreamController<bool> _shuffleController = StreamController<bool>.broadcast();
  final StreamController<CustomRepeatMode> _repeatModeController = StreamController<CustomRepeatMode>.broadcast();
  final StreamController<bool> _autoplayController = StreamController<bool>.broadcast();
  final StreamController<bool> _loadingController = StreamController<bool>.broadcast();
  final StreamController<String> _errorController = StreamController<String>.broadcast();
  final StreamController<List<SongModel>> _recommendationsController = StreamController<List<SongModel>>.broadcast();

  // Getters for Streams
  Stream<List<SongModel>> get queueStream => _queueController.stream;
  Stream<SongModel?> get currentSongStream => _currentSongController.stream;
  Stream<bool> get shuffleStream => _shuffleController.stream;
  Stream<CustomRepeatMode> get repeatModeStream => _repeatModeController.stream;
  Stream<bool> get autoplayStream => _autoplayController.stream;
  Stream<bool> get loadingStream => _loadingController.stream;
  Stream<String> get errorStream => _errorController.stream;
  Stream<List<SongModel>> get recommendationsStream => _recommendationsController.stream;
  
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  Stream<Duration> get bufferedPositionStream => _player.bufferedPositionStream;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;

  // Getters for Current Values
  List<SongModel> get queue => List.unmodifiable(_queue);
  int get currentIndex => _currentIndex;
  SongModel? get currentSong => _currentIndex >= 0 && _currentIndex < _queue.length ? _queue[_currentIndex] : null;
  bool get isShuffle => _isShuffle;
  CustomRepeatMode get repeatMode => _repeatMode;
  bool get isAutoplay => _isAutoplay;
  bool getisPlaying() => _player.playing;
  List<SongModel> get recommendations => List.unmodifiable(_recommendations);

  // Search history
  List<String> _recentSearches = [];
  final StreamController<List<String>> _recentSearchesController = StreamController<List<String>>.broadcast();
  Stream<List<String>> get recentSearchesStream => _recentSearchesController.stream;
  List<String> get recentSearches => _recentSearches;

  // Recently Played Songs
  List<SongModel> _recentlyPlayed = [];
  final StreamController<List<SongModel>> _recentlyPlayedController = StreamController<List<SongModel>>.broadcast();
  Stream<List<SongModel>> get recentlyPlayedStream => _recentlyPlayedController.stream;
  List<SongModel> get recentlyPlayed => _recentlyPlayed;

  // Initialize
  Future<void> init() async {
    if (_isInitialized) return;
    
    // Initialize just_audio_background
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.duebits.music.channel.audio',
      androidNotificationChannelName: 'Duebits Music Playback',
      androidNotificationOngoing: true,
      androidShowNotificationBadge: true,
    );

    // Listen to player events for completed & loading states
    _player.playerStateStream.listen((state) {
      final isBufferingOrLoading = state.processingState == ProcessingState.loading ||
                                   state.processingState == ProcessingState.buffering;
      _loadingController.add(isBufferingOrLoading);

      if (state.processingState == ProcessingState.ready && state.playing) {
        _consecutiveFailures = 0;
      }

      if (state.processingState == ProcessingState.completed) {
        _handleSongCompleted();
      }
    });

    _loadRecentSearches();
    _loadRecentlyPlayed();
    _loadSavedQueue();
    
    // Listen to position stream for pre-resolving the next song
    _player.positionStream.listen((pos) {
      _checkAndPreResolve(pos);
    });
    
    // Load autoplay state
    final prefs = await SharedPreferences.getInstance();
    _isAutoplay = prefs.getBool('music_autoplay') ?? true;
    _autoplayController.add(_isAutoplay);
    
    // Refresh live healthy instance nodes in background
    _refreshLiveInstances();

    _isInitialized = true;
  }

  // Load saved state from SharedPreferences
  Future<void> _loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    _recentSearches = prefs.getStringList('music_recent_searches') ?? [];
    _recentSearchesController.add(_recentSearches);
  }

  Future<void> _loadRecentlyPlayed() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('music_recently_played');
    if (raw != null) {
      try {
        final List list = jsonDecode(raw);
        _recentlyPlayed = list.map((item) => SongModel.fromJson(item)).toList();
        _recentlyPlayedController.add(_recentlyPlayed);
      } catch (_) {}
    }
  }

  Future<void> addRecentlyPlayed(SongModel song) async {
    _recentlyPlayed.removeWhere((s) => s.id == song.id);
    _recentlyPlayed.insert(0, song);
    if (_recentlyPlayed.length > 15) {
      _recentlyPlayed.removeLast();
    }
    _recentlyPlayedController.add(_recentlyPlayed);
    
    final prefs = await SharedPreferences.getInstance();
    final json = jsonEncode(_recentlyPlayed.map((s) => s.toJson()).toList());
    await prefs.setString('music_recently_played', json);
  }

  Future<void> clearRecentlyPlayed() async {
    _recentlyPlayed.clear();
    _recentlyPlayedController.add(_recentlyPlayed);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('music_recently_played');
  }

  Future<void> addRecentSearch(String search) async {
    if (search.trim().isEmpty) return;
    _recentSearches.remove(search);
    _recentSearches.insert(0, search);
    if (_recentSearches.length > 10) _recentSearches.removeLast();
    _recentSearchesController.add(_recentSearches);
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('music_recent_searches', _recentSearches);
  }

  Future<void> clearRecentSearches() async {
    _recentSearches.clear();
    _recentSearchesController.add(_recentSearches);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('music_recent_searches');
  }

  Future<void> _loadSavedQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final queueRaw = prefs.getString('music_saved_queue');
    final savedIndex = prefs.getInt('music_saved_index') ?? -1;
    
    if (queueRaw != null) {
      try {
        final List list = jsonDecode(queueRaw);
        _queue.clear();
        for (var item in list) {
          _queue.add(SongModel.fromJson(item));
        }
        _queueController.add(List.from(_queue));
        
        if (savedIndex >= 0 && savedIndex < _queue.length) {
          _currentIndex = savedIndex;
          _currentSongController.add(_queue[_currentIndex]);
        }
      } catch (_) {}
    }
  }

  Future<void> _saveQueueState() async {
    final prefs = await SharedPreferences.getInstance();
    final queueJson = jsonEncode(_queue.map((s) => s.toJson()).toList());
    await prefs.setString('music_saved_queue', queueJson);
    await prefs.setInt('music_saved_index', _currentIndex);
  }

  // Search YouTube
  Future<List<SongModel>> searchSongs(String query) async {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) return [];
    
    // Check in-memory search query cache
    if (_searchCache.containsKey(cleanQuery)) {
      debugPrint("Returning cached search results for query: $query");
      return _searchCache[cleanQuery]!;
    }
    
    try {
      final searchResult = await _yt.search.search(query);
      
      final List<SongModel> results = [];
      for (final item in searchResult) {
        results.add(SongModel(
          id: item.id.value,
          title: item.title,
          artist: item.author,
          thumbnailUrl: item.thumbnails.highResUrl,
          duration: item.duration ?? Duration.zero,
        ));
      }
      
      _searchCache[cleanQuery] = results;
      return results;
    } catch (e) {
      debugPrint("Search error: $e");
      return [];
    }
  }

  // Get search suggestions from YouTube API
  Future<List<String>> getSearchSuggestions(String query) async {
    if (query.trim().isEmpty) return [];
    try {
      final url = Uri.parse(
        'https://suggestqueries.google.com/complete/search?client=youtube&ds=yt&client=firefox&q=${Uri.encodeComponent(query)}'
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List suggestions = data[1] as List;
        return suggestions.map((e) => e.toString()).toList();
      }
      return [];
    } catch (e) {
      debugPrint("Suggestions error: $e");
      return [];
    }
  }

  // Play controls
  Future<void> play() async {
    if (_player.audioSource == null && currentSong != null) {
      await _loadAndPlay(currentSong!);
    } else {
      await _player.play();
    }
  }
  Future<void> pause() async => await _player.pause();
  Future<void> stop() async => await _player.stop();
  Future<void> seek(Duration position) async => await _player.seek(position);

  // Play a specific song, adding to queue if not present
  Future<void> playSong(SongModel song) async {
    // Check if song is already in queue
    int index = _queue.indexWhere((s) => s.id == song.id);
    if (index == -1) {
      _queue.add(song);
      index = _queue.length - 1;
      _queueController.add(List.from(_queue));
    }
    
    _currentIndex = index;
    _currentSongController.add(song);
    _saveQueueState();

    await _loadAndPlay(song);
  }

  // Add song to end of queue
  void addToQueue(SongModel song) {
    if (!_queue.any((s) => s.id == song.id)) {
      _queue.add(song);
      _queueController.add(List.from(_queue));
      _saveQueueState();
      
      // If nothing is playing, play this song
      if (_currentIndex == -1) {
        _currentIndex = 0;
        _currentSongController.add(song);
        _loadAndPlay(song);
      }
    }
  }

  // Play this song next in queue
  void playNext(SongModel song) {
    if (_currentIndex == -1) {
      playSong(song);
      return;
    }

    final oldIndex = _queue.indexWhere((s) => s.id == song.id);
    if (oldIndex == _currentIndex) {
      return;
    }

    if (oldIndex != -1) {
      _queue.removeAt(oldIndex);
      if (oldIndex < _currentIndex) {
        _currentIndex--;
      }
    }

    // Insert right after current song
    _queue.insert(_currentIndex + 1, song);
    _queueController.add(List.from(_queue));
    _saveQueueState();
  }

  // Clear queue
  void clearQueue() {
    _player.stop();
    _queue.clear();
    _currentIndex = -1;
    _queueController.add(List.from(_queue));
    _currentSongController.add(null);
    _saveQueueState();
  }

  // Remove song from queue
  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length) return;
    
    _queue.removeAt(index);
    
    if (_currentIndex == index) {
      // If we removed the active song, play the next one
      if (_queue.isEmpty) {
        clearQueue();
      } else {
        if (_currentIndex >= _queue.length) {
          _currentIndex = _queue.length - 1;
        }
        _currentSongController.add(_queue[_currentIndex]);
        _loadAndPlay(_queue[_currentIndex]);
      }
    } else if (_currentIndex > index) {
      _currentIndex--;
    }
    
    _queueController.add(List.from(_queue));
    _saveQueueState();
  }

  // Reorder queue
  void reorderQueue(int oldIndex, int newIndex) {
    if (oldIndex < 0 || oldIndex >= _queue.length) return;
    if (newIndex < 0 || newIndex > _queue.length) return;

    if (newIndex > oldIndex) {
      newIndex -= 1;
    }

    final SongModel item = _queue.removeAt(oldIndex);
    _queue.insert(newIndex, item);

    // Update current index if it moved
    if (_currentIndex == oldIndex) {
      _currentIndex = newIndex;
    } else if (oldIndex < _currentIndex && newIndex >= _currentIndex) {
      _currentIndex--;
    } else if (oldIndex > _currentIndex && newIndex <= _currentIndex) {
      _currentIndex++;
    }

    _queueController.add(List.from(_queue));
    _saveQueueState();
  }

  // Toggle controls
  void toggleShuffle() {
    _isShuffle = !_isShuffle;
    _shuffleController.add(_isShuffle);
  }

  void toggleRepeat() {
    switch (_repeatMode) {
      case CustomRepeatMode.off:
        _repeatMode = CustomRepeatMode.all;
        break;
      case CustomRepeatMode.all:
        _repeatMode = CustomRepeatMode.one;
        break;
      case CustomRepeatMode.one:
        _repeatMode = CustomRepeatMode.off;
        break;
    }
    _repeatModeController.add(_repeatMode);
  }

  void toggleAutoplay() async {
    _isAutoplay = !_isAutoplay;
    _autoplayController.add(_isAutoplay);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('music_autoplay', _isAutoplay);
  }

  // Next / Previous
  Future<void> next() async {
    if (_queue.isEmpty) return;

    if (_repeatMode == CustomRepeatMode.one) {
      // Replay current
      if (currentSong != null) {
        await _loadAndPlay(currentSong!);
      }
      return;
    }

    int nextIndex = _currentIndex;
    if (_isShuffle) {
      nextIndex = _getRandomIndex();
    } else {
      nextIndex = _currentIndex + 1;
      if (nextIndex >= _queue.length) {
        if (_repeatMode == CustomRepeatMode.all) {
          nextIndex = 0;
        } else if (_isAutoplay) {
          await _triggerAutoplayNext();
          return;
        } else {
          nextIndex = -1;
        }
      }
    }

    if (nextIndex != -1) {
      _currentIndex = nextIndex;
      _currentSongController.add(_queue[_currentIndex]);
      _saveQueueState();
      await _loadAndPlay(_queue[_currentIndex]);
    } else {
      await _player.stop();
    }
  }

  Future<void> _triggerAutoplayNext() async {
    if (currentSong == null) return;
    _loadingController.add(true);
    try {
      SongModel? nextSong;

      if (_recommendations.isNotEmpty) {
        nextSong = _recommendations.firstWhere(
          (s) => !_queue.any((q) => q.id == s.id),
          orElse: () => _recommendations.first,
        );
      } else {
        // Fallback to fetch on-demand if pre-fetch failed or hasn't finished
        final currentId = currentSong!.id;
        final video = await _yt.videos.get(currentId);
        final relatedList = await _yt.videos.getRelatedVideos(video);

        if (relatedList != null && relatedList.isNotEmpty) {
          final nextVideo = relatedList.firstWhere(
            (v) => !_queue.any((s) => s.id == v.id.value),
            orElse: () => relatedList.first,
          );

          nextSong = SongModel(
            id: nextVideo.id.value,
            title: nextVideo.title,
            artist: nextVideo.author,
            thumbnailUrl: nextVideo.thumbnails.highResUrl,
            duration: nextVideo.duration ?? Duration.zero,
          );
        }
      }

      if (nextSong != null) {
        _queue.add(nextSong);
        _queueController.add(_queue);
        _currentIndex = _queue.length - 1;
        _currentSongController.add(nextSong);
        _saveQueueState();

        await _loadAndPlay(nextSong);
      } else {
        _loadingController.add(false);
        await _player.stop();
      }
    } catch (e) {
      debugPrint("Autoplay failed: $e");
      _loadingController.add(false);
      await _player.stop();
    }
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;

    // If current song is > 3 seconds in, restart it
    if (_player.position.inSeconds > 3) {
      await _player.seek(Duration.zero);
      return;
    }

    int prevIndex = _currentIndex;
    if (_isShuffle) {
      prevIndex = _getRandomIndex();
    } else {
      prevIndex = _currentIndex - 1;
      if (prevIndex < 0) {
        prevIndex = _repeatMode == CustomRepeatMode.all ? _queue.length - 1 : -1;
      }
    }

    if (prevIndex != -1) {
      _currentIndex = prevIndex;
      _currentSongController.add(_queue[_currentIndex]);
      _saveQueueState();
      await _loadAndPlay(_queue[_currentIndex]);
    }
  }

  int _getRandomIndex() {
    if (_queue.length <= 1) return 0;
    final random = DateTime.now().millisecondsSinceEpoch;
    int index;
    do {
      index = random % _queue.length;
    } while (index == _currentIndex);
    return index;
  }

  void _checkAndPreResolve(Duration pos) {
    if (_queue.isEmpty || _currentIndex == -1) return;
    
    final current = currentSong;
    if (current == null) return;
    
    final duration = _player.duration;
    if (duration == null || duration == Duration.zero) return;
    
    final remaining = duration - pos;
    if (remaining.inSeconds <= 15) {
      int nextIndex = _currentIndex + 1;
      if (nextIndex >= _queue.length) {
        if (_repeatMode == CustomRepeatMode.all) {
          nextIndex = 0;
        } else {
          return;
        }
      }
      
      final nextSong = _queue[nextIndex];
      if (_preResolvedSongId == nextSong.id) return;
      
      final cached = _streamCache[nextSong.id];
      if (cached != null && cached.expiry.isAfter(DateTime.now())) {
        _preResolvedSongId = nextSong.id;
        return;
      }
      
      _preResolvedSongId = nextSong.id;
      _preResolveNextSong(nextSong);
    }
  }

  Future<void> _preResolveNextSong(SongModel nextSong) async {
    final preResolveSessionId = _loadingSessionId;
    debugPrint("Pre-resolving next song in background: ${nextSong.title}");
    try {
      final streamUrl = await _resolveAudioStream(nextSong.id);
      if (preResolveSessionId != _loadingSessionId) {
        debugPrint("Pre-resolve aborted for ${nextSong.title}: user changed track.");
        return;
      }
      debugPrint("Pre-resolved next song successfully: ${nextSong.title} -> $streamUrl");
    } catch (e) {
      debugPrint("Pre-resolve failed for ${nextSong.title}: $e");
    }
  }

  Future<void> _preFetchRecommendationsFor(SongModel song) async {
    try {
      final video = await _yt.videos.get(song.id);
      final related = await _yt.videos.getRelatedVideos(video) ?? [];
      
      // Clean artist name (remove ' - Topic', etc.)
      String artistName = song.artist.toLowerCase();
      artistName = artistName.replaceAll(' - topic', '').replaceAll('vevo', '').trim();
      
      // Fast background search for other songs by the same artist
      final List<Video> artistSearchResults = [];
      if (artistName.isNotEmpty && artistName != 'unknown') {
        try {
          final searchResult = await _yt.search.search("$artistName songs");
          artistSearchResults.addAll(searchResult.take(10).cast<Video>());
        } catch (_) {}
      }

      // Combine related videos and artist search results
      final List<Video> combined = [];
      combined.addAll(artistSearchResults);
      combined.addAll(related.cast<Video>());

      final List<SongModel> recommendedSongs = [];
      final Set<String> seenIds = {song.id};
      final nonMusicKeywords = ['reaction', 'review', 'tutorial', 'how to', 'vlog', 'unboxing', 'gameplay', 'gaming', 'interview'];

      for (final v in combined) {
        final videoId = v.id.value;
        if (seenIds.contains(videoId)) continue;

        // Filter out non-music videos
        final title = v.title.toLowerCase();
        bool isNonMusic = false;
        for (final kw in nonMusicKeywords) {
          if (title.contains(kw)) {
            isNonMusic = true;
            break;
          }
        }
        if (isNonMusic) continue;

        seenIds.add(videoId);
        recommendedSongs.add(SongModel(
          id: videoId,
          title: v.title,
          artist: v.author,
          thumbnailUrl: v.thumbnails.highResUrl,
          duration: v.duration ?? Duration.zero,
        ));
      }

      _recommendations = recommendedSongs;
      _recommendationsController.add(_recommendations);
      debugPrint("Pre-fetched ${recommendedSongs.length} smart recommendations for ${song.title}");

      // If autoplay is enabled and this is the last song in the queue, pre-resolve the first recommendation!
      if (_isAutoplay && _queue.length == _currentIndex + 1 && _recommendations.isNotEmpty) {
        final nextAutoplaySong = _recommendations.firstWhere(
          (s) => !_queue.any((q) => q.id == s.id),
          orElse: () => _recommendations.first,
        );
        _preResolveNextSong(nextAutoplaySong);
      }
    } catch (e) {
      debugPrint("Failed to pre-fetch recommendations: $e");
    }
  }

  // --- Persistent Caching System ---
  static const int _maxCacheSize = 300 * 1024 * 1024; // 300 MB limit

  Future<File?> _getCachedFile(String songId) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/duebits_cache_$songId.mp4');
      if (await file.exists()) {
        return file;
      }
    } catch (_) {}
    return null;
  }

  Future<void> _downloadAndCache(String songId, String url) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/duebits_cache_$songId.mp4');
      if (await file.exists()) return;

      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        await _pruneCache(response.bodyBytes.length);
        await file.writeAsBytes(response.bodyBytes);
        debugPrint("Cached song $songId successfully (${response.bodyBytes.length} bytes).");
      }
    } catch (e) {
      debugPrint("Caching failed for $songId: $e");
    }
  }

  Future<void> _pruneCache(int newFileSize) async {
    try {
      final tempDir = await getTemporaryDirectory();
      final entities = tempDir.listSync();
      final List<File> cacheFiles = [];
      int totalSize = 0;

      for (final entity in entities) {
        if (entity is File && entity.path.contains('duebits_cache_')) {
          cacheFiles.add(entity);
          totalSize += await entity.length();
        }
      }

      if (totalSize + newFileSize > _maxCacheSize) {
        cacheFiles.sort((a, b) => a.lastModifiedSync().compareTo(b.lastModifiedSync()));
        
        for (final file in cacheFiles) {
          if (totalSize + newFileSize <= _maxCacheSize) break;
          final size = await file.length();
          await file.delete();
          totalSize -= size;
          debugPrint("Pruned cached file: ${file.path}");
        }
      }
    } catch (e) {
      debugPrint("Cache pruning failed: $e");
    }
  }

  // --- Dynamic Invidious & Piped Instance Management ---
  static List<String> _invidiousInstances = [
    'https://inv.nadeko.net',
    'https://invidious.nerdvpn.de',
    'https://invidious.jing.rocks',
    'https://invidious.privacydev.net',
    'https://iv.ggtyler.dev',
    'https://invidious.darklab.sh',
    'https://yewtu.be',
    'https://vid.puffyan.us',
    'https://inv.tux.im',
    'https://invidious.lunar.icu',
    'https://inv.in.projectsegfau.lt',
    'https://invidious.protokoll.zone',
  ];

  static final List<String> _pipedInstances = [
    'https://pipedapi.kavin.rocks',
    'https://pipedapi.adminforge.de',
    'https://api.piped.projectsegfau.lt',
    'https://pipedapi.in.projectsegfau.lt',
    'https://pipedapi.leptons.xyz',
    'https://pipedapi.r4fo.com',
  ];

  /// Background refresh of active Invidious instances to eliminate dead servers
  Future<void> _refreshLiveInstances() async {
    try {
      final res = await http.get(Uri.parse('https://api.invidious.io/instances.json?sort_by=health')).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final List<dynamic> list = jsonDecode(res.body);
        final List<String> freshUrls = [];
        for (final item in list) {
          if (item is List && item.length >= 2) {
            final uri = item[0]?.toString();
            final meta = item[1];
            if (uri != null && meta is Map && (meta['type'] == 'https')) {
              freshUrls.add(uri.startsWith('http') ? uri : 'https://$uri');
            }
          }
        }
        if (freshUrls.isNotEmpty) {
          _invidiousInstances = freshUrls.take(15).toList();
          debugPrint("Updated live Invidious instance list (${_invidiousInstances.length} nodes)");
        }
      }
    } catch (_) {
      // Keep static list if offline or error
    }
  }

  Future<String?> _resolveStreamFromInvidious(String songId) async {
    for (final instance in _invidiousInstances) {
      try {
        final url = Uri.parse('$instance/api/v1/videos/$songId?local=true');
        final response = await http.get(
          url,
          headers: {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'},
        ).timeout(const Duration(seconds: 4));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final adaptiveFormats = data['adaptiveFormats'] as List?;
          if (adaptiveFormats != null && adaptiveFormats.isNotEmpty) {
            // Sort audio streams by bitrate descending to get highest quality
            final audioStreams = adaptiveFormats.where((f) {
              final type = (f['type'] ?? '').toString().toLowerCase();
              return type.contains('audio/');
            }).toList();
            
            // Sort by bitrate (prefer highest quality)
            audioStreams.sort((a, b) {
              final bitrateA = (a['bitrate'] as num?) ?? 0;
              final bitrateB = (b['bitrate'] as num?) ?? 0;
              return bitrateB.compareTo(bitrateA);
            });
            
            if (audioStreams.isNotEmpty) {
              final bestStream = audioStreams.first;
              final streamUrl = bestStream['url'] as String?;
              if (streamUrl != null && streamUrl.isNotEmpty) {
                final resolvedUrl = streamUrl.startsWith('/') ? '$instance$streamUrl' : streamUrl;
                // Validate the URL before returning
                if (await _validateStreamUrl(resolvedUrl)) {
                  return resolvedUrl;
                }
              }
            }
          }
        }
      } catch (e) {
        debugPrint("Invidious fallback failed on $instance: $e");
      }
    }
    return null;
  }

  Future<String?> _resolveStreamFromPiped(String songId) async {
    for (final instance in _pipedInstances) {
      try {
        final url = Uri.parse('$instance/streams/$songId');
        final response = await http.get(
          url,
          headers: {'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36'},
        ).timeout(const Duration(seconds: 5));
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final audioStreams = data['audioStreams'] as List?;
          if (audioStreams != null && audioStreams.isNotEmpty) {
            // Sort by bitrate descending to get highest quality audio
            final sorted = List<Map<String, dynamic>>.from(audioStreams);
            sorted.sort((a, b) {
              final bitrateA = (a['bitrate'] as num?) ?? 0;
              final bitrateB = (b['bitrate'] as num?) ?? 0;
              return bitrateB.compareTo(bitrateA);
            });
            
            // Prefer mp4/m4a audio, fall back to webm/opus
            final mp4Stream = sorted.firstWhere(
              (s) => (s['mimeType'] ?? '').toString().contains('mp4'),
              orElse: () => sorted.first,
            );
            
            final streamUrl = mp4Stream['url'] as String?;
            if (streamUrl != null && streamUrl.isNotEmpty) {
              if (await _validateStreamUrl(streamUrl)) {
                return streamUrl;
              }
            }
          }
        }
      } catch (e) {
        debugPrint("Piped fallback failed on $instance: $e");
      }
    }
    return null;
  }

  /// Validates a stream URL by sending a HEAD request to check it's accessible.
  Future<bool> _validateStreamUrl(String url) async {
    try {
      final response = await http.head(
        Uri.parse(url),
        headers: {
          'User-Agent': 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
        },
      ).timeout(const Duration(seconds: 3));
      return response.statusCode >= 200 && response.statusCode < 400;
    } catch (_) {
      // If HEAD fails, still return true — some servers block HEAD but allow GET
      return true;
    }
  }

  Future<String> _resolveAudioStream(String songId) async {
    // 1. Check in-memory stream cache
    final cached = _streamCache[songId];
    if (cached != null && cached.expiry.isAfter(DateTime.now())) {
      return cached.url;
    }

    // 2. YoutubeExplode multi-client resolution
    try {
      final manifest = await _yt.videos.streams.getManifest(
        songId,
        ytClients: [
          YoutubeApiClient.ios,
          YoutubeApiClient.android,
          YoutubeApiClient.androidVr,
          YoutubeApiClient.safari,
          YoutubeApiClient.tv,
        ],
      ).timeout(const Duration(seconds: 10));

      final audioStreams = manifest.audioOnly;
      if (audioStreams.isNotEmpty) {
        final mp4Streams = audioStreams.where((s) {
          final c = s.container.name.toLowerCase();
          return c.contains('mp4') || c.contains('m4a');
        }).toList();
        final bestStream = mp4Streams.isNotEmpty ? mp4Streams.withHighestBitrate() : audioStreams.withHighestBitrate();
        final url = bestStream.url.toString();
        _streamCache[songId] = CachedStream(url, DateTime.now().add(const Duration(hours: 4)));
        return url;
      }
    } catch (e) {
      debugPrint("Multi-client getManifest failed for $songId: $e. Trying default client...");
    }

    // 3. Fallback to default getManifest without client restrictions
    try {
      final manifest = await _yt.videos.streams.getManifest(songId)
          .timeout(const Duration(seconds: 8));
      final audioStreams = manifest.audioOnly;
      if (audioStreams.isNotEmpty) {
        final bestStream = audioStreams.withHighestBitrate();
        final url = bestStream.url.toString();
        _streamCache[songId] = CachedStream(url, DateTime.now().add(const Duration(hours: 4)));
        return url;
      }
    } catch (e) {
      debugPrint("Default getManifest failed for $songId: $e. Trying fresh YT client...");
    }

    // 4. Re-create YoutubeExplode client and try again (fresh session)
    try {
      final freshYt = YoutubeExplode();
      try {
        final manifest = await freshYt.videos.streams.getManifest(
          songId,
          ytClients: [YoutubeApiClient.ios, YoutubeApiClient.tv],
        ).timeout(const Duration(seconds: 10));
        final audioStreams = manifest.audioOnly;
        if (audioStreams.isNotEmpty) {
          final bestStream = audioStreams.withHighestBitrate();
          final url = bestStream.url.toString();
          _streamCache[songId] = CachedStream(url, DateTime.now().add(const Duration(hours: 2)));
          return url;
        }
      } finally {
        freshYt.close();
      }
    } catch (e) {
      debugPrint("Fresh YT client failed for $songId: $e. Trying Piped fallback...");
    }

    // 5. Fallback to Piped API Network
    final pipedUrl = await _resolveStreamFromPiped(songId);
    if (pipedUrl != null && pipedUrl.isNotEmpty) {
      _streamCache[songId] = CachedStream(pipedUrl, DateTime.now().add(const Duration(hours: 1)));
      return pipedUrl;
    }

    // 6. Fallback to Invidious Network
    final invidiousUrl = await _resolveStreamFromInvidious(songId);
    if (invidiousUrl != null && invidiousUrl.isNotEmpty) {
      _streamCache[songId] = CachedStream(invidiousUrl, DateTime.now().add(const Duration(hours: 1)));
      return invidiousUrl;
    }

    throw Exception("Could not resolve audio stream for track $songId after all fallbacks.");
  }

  Future<void> _loadAndPlay(SongModel song, {int retryCount = 0, int? targetSessionId}) async {
    if (targetSessionId == null) {
      _loadingSessionId++;
      addRecentlyPlayed(song);
    }
    final mySessionId = targetSessionId ?? _loadingSessionId;

    _loadingController.add(true);
    try {
      final cachedFile = await _getCachedFile(song.id);
      
      String streamUrl = '';
      AudioSource audioSource;
      
      final mediaItem = MediaItem(
        id: song.id,
        title: song.title,
        artist: song.artist,
        artUri: Uri.tryParse(song.thumbnailUrl),
        duration: song.duration,
      );

      if (cachedFile != null) {
        debugPrint("Using local cached file for ${song.title}");
        audioSource = AudioSource.file(
          cachedFile.path,
          tag: mediaItem,
        );
      } else if (song.directStreamUrl != null && song.directStreamUrl!.isNotEmpty) {
        streamUrl = song.directStreamUrl!;
        debugPrint("Playing direct stream URL for ${song.title} (${song.source})");
        audioSource = AudioSource.uri(
          Uri.parse(streamUrl),
          headers: {
            'User-Agent': 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
          },
          tag: mediaItem,
        );
      } else {
        streamUrl = await _resolveAudioStream(song.id);
        if (mySessionId != _loadingSessionId) return;

        audioSource = AudioSource.uri(
          Uri.parse(streamUrl),
          headers: {
            'User-Agent': 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
          },
          tag: mediaItem,
        );
      }

      if (mySessionId != _loadingSessionId) return;

      try {
        if (cachedFile == null) {
          await _player.setAudioSource(audioSource).timeout(const Duration(milliseconds: 10000));
        } else {
          await _player.setAudioSource(audioSource);
        }
      } on TimeoutException {
        debugPrint("Playback buffering timed out for ${song.title}. Retrying with fallback stream...");
        if (mySessionId != _loadingSessionId) return;
        
        // Clear cached URL and resolve fresh
        _streamCache.remove(song.id);
        final freshUrl = await _resolveAudioStream(song.id);
        if (mySessionId != _loadingSessionId) return;
        
        final fallbackAudioSource = AudioSource.uri(
          Uri.parse(freshUrl),
          headers: {
            'User-Agent': 'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
          },
          tag: mediaItem,
        );
        await _player.setAudioSource(fallbackAudioSource).timeout(const Duration(seconds: 12));
        streamUrl = freshUrl;
      }

      if (mySessionId != _loadingSessionId) return;

      _player.play();

      // Defer background tasks (recommendations & disk caching) to not steal bandwidth from playback buffer
      if (cachedFile == null && streamUrl.isNotEmpty) {
        Future.delayed(const Duration(seconds: 4), () {
          if (mySessionId == _loadingSessionId && _player.playing) {
            _downloadAndCache(song.id, streamUrl);
          }
        });
      }

      Future.delayed(const Duration(seconds: 3), () {
        if (mySessionId == _loadingSessionId) {
          _preFetchRecommendationsFor(song);
        }
      });
    } catch (e) {
      if (mySessionId != _loadingSessionId) {
        // This load was superseded by a newer one. Ignore the error since the player was redirected.
        return;
      }

      // Clear cached stream URL on failure so retries get a fresh URL
      _streamCache.remove(song.id);
      
      debugPrint("Playback loading failed (attempt ${retryCount + 1}): $e");
      if (retryCount < 3) {
        // Progressive backoff: 1.5s, 2.5s, 4s
        final delay = Duration(milliseconds: 1500 + (retryCount * 1000));
        await Future.delayed(delay);
        if (mySessionId == _loadingSessionId) {
          await _loadAndPlay(song, retryCount: retryCount + 1, targetSessionId: mySessionId);
        }
      } else {
        _loadingController.add(false);
        _consecutiveFailures++;

        String errorMessage = "Unable to load song. All sources failed.";
        final errStr = e.toString();
        if (errStr.contains("RequestLimitExceededException") || errStr.contains("rate limiting")) {
          errorMessage = "YouTube rate limit exceeded. Please try again later.";
        } else if (errStr.contains("403") || errStr.contains("Forbidden")) {
          errorMessage = "Stream blocked by YouTube. Retrying with alternative sources...";
        } else if (errStr.contains("SocketException") || errStr.contains("HandshakeException") || errStr.contains("Network")) {
          errorMessage = "Network error. Please check your internet connection.";
        } else if (errStr.contains("Could not resolve audio stream")) {
          errorMessage = "Could not find a working audio source for this song.";
        }
        
        _errorController.add(errorMessage);

        if (_consecutiveFailures >= 3) {
          _consecutiveFailures = 0;
          await _player.stop();
        } else {
          next();
        }
      }
    }
  }

  void _handleSongCompleted() {
    next();
  }

  void dispose() {
    _player.dispose();
    _yt.close();
    _queueController.close();
    _currentSongController.close();
    _shuffleController.close();
    _repeatModeController.close();
    _loadingController.close();
    _recentSearchesController.close();
    _recommendationsController.close();
  }
}
