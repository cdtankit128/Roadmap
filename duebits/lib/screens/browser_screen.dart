import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:webview_windows/webview_windows.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import '../theme/duebits_theme.dart';
import '../services/app_state_service.dart';

class BrowserTab {
  WebviewController? controller;
  String title;
  String currentUrl;
  bool loading;
  bool isInitialized;
  bool initializationFailed;
  bool isFullscreen = false;
  bool isCacheDisabled = false;
  int _navCount = 0; // Track how many URLs visited for back/forward state
  TextEditingController addressController;
  StreamSubscription<String>? urlSubscription;
  StreamSubscription<String>? titleSubscription;
  StreamSubscription<LoadingState>? loadingSubscription;
  StreamSubscription<bool>? fullscreenSubscription;

  BrowserTab({
    this.controller,
    this.title = 'New Tab',
    this.currentUrl = 'about:newtab',
    this.loading = false,
    this.isInitialized = false,
    this.initializationFailed = false,
  }) : addressController = TextEditingController(text: currentUrl == 'about:newtab' ? '' : currentUrl);

  void dispose() {
    urlSubscription?.cancel();
    titleSubscription?.cancel();
    loadingSubscription?.cancel();
    fullscreenSubscription?.cancel();
    controller?.dispose();
    addressController.dispose();
  }
}

class SpeedDialItem {
  final String title;
  final String url;
  final IconData icon;
  final Color color;

  const SpeedDialItem({
    required this.title,
    required this.url,
    required this.icon,
    required this.color,
  });
}

class BrowserScreen extends StatefulWidget {
  final VoidCallback? onSwap;
  const BrowserScreen({super.key, this.onSwap});

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  final List<BrowserTab> _tabs = [];
  int _activeTabIndex = 0;
  List<Map<String, String>> _bookmarks = [];
  List<Map<String, String>> _history = [];
  bool _showHistoryPanel = false;
  bool _showBookmarksPanel = false;
  final FocusNode _addressBarFocusNode = FocusNode();
  Timer? _debounceTimer;
  List<String> _suggestions = [];
  bool _showSuggestionsDropdown = false;
  int _selectedSuggestionIndex = -1;
  List<String> _adDomains = [
    'doubleclick.net',
    'googleads.g.doubleclick.net',
    '/pagead/',
    'youtube.com/pagead',
    'youtube.com/api/stats/ads'
  ];

  final List<SpeedDialItem> _speedDials = [
    const SpeedDialItem(title: 'Google', url: 'https://www.google.com', icon: Icons.search_rounded, color: Colors.blue),
    const SpeedDialItem(title: 'GitHub', url: 'https://github.com', icon: Icons.code_rounded, color: Colors.white),
    const SpeedDialItem(title: 'YouTube', url: 'https://www.youtube.com', icon: Icons.play_arrow_rounded, color: Colors.red),
    const SpeedDialItem(title: 'Stack Overflow', url: 'https://stackoverflow.com', icon: Icons.question_answer_rounded, color: Colors.orange),
    const SpeedDialItem(title: 'ChatGPT', url: 'https://chat.openai.com', icon: Icons.chat_bubble_outline_rounded, color: Colors.teal),
    SpeedDialItem(title: 'Core Workspace', url: 'action:dashboard', icon: Icons.dashboard_rounded, color: DuebitsColors.greenPri),
  ];

  @override
  void initState() {
    super.initState();
    _loadOpenTabsAndInitialize();
    AppStateService().browserInitialUrl.addListener(_handleInitialUrlRedirect);
    
    _addressBarFocusNode.addListener(() {
      if (!_addressBarFocusNode.hasFocus) {
        Future.delayed(const Duration(milliseconds: 200), () {
          if (mounted) {
            setState(() {
              _showSuggestionsDropdown = false;
              _selectedSuggestionIndex = -1;
            });
          }
        });
      } else {
        if (_suggestions.isNotEmpty) {
          setState(() {
            _showSuggestionsDropdown = true;
          });
        }
      }
    });

    _addressBarFocusNode.onKeyEvent = (node, event) {
      if (event is KeyDownEvent || event is KeyRepeatEvent) {
        if (_showSuggestionsDropdown && _suggestions.isNotEmpty) {
          if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
            setState(() {
              _selectedSuggestionIndex = (_selectedSuggestionIndex + 1) % _suggestions.length;
              final selectedText = _suggestions[_selectedSuggestionIndex];
              final activeTab = _tabs[_activeTabIndex];
              activeTab.addressController.text = selectedText;
              activeTab.addressController.selection = TextSelection.fromPosition(
                TextPosition(offset: selectedText.length),
              );
            });
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
            setState(() {
              if (_selectedSuggestionIndex <= 0) {
                _selectedSuggestionIndex = _suggestions.length - 1;
              } else {
                _selectedSuggestionIndex--;
              }
              final selectedText = _suggestions[_selectedSuggestionIndex];
              final activeTab = _tabs[_activeTabIndex];
              activeTab.addressController.text = selectedText;
              activeTab.addressController.selection = TextSelection.fromPosition(
                TextPosition(offset: selectedText.length),
              );
            });
            return KeyEventResult.handled;
          } else if (event.logicalKey == LogicalKeyboardKey.enter || 
                     event.logicalKey == LogicalKeyboardKey.numpadEnter) {
            if (_selectedSuggestionIndex >= 0 && _selectedSuggestionIndex < _suggestions.length) {
              final selectedText = _suggestions[_selectedSuggestionIndex];
              final activeTab = _tabs[_activeTabIndex];
              _navigateTabTo(activeTab, selectedText);
              setState(() {
                _showSuggestionsDropdown = false;
                _selectedSuggestionIndex = -1;
              });
              _addressBarFocusNode.unfocus();
              return KeyEventResult.handled;
            }
          } else if (event.logicalKey == LogicalKeyboardKey.escape) {
            setState(() {
              _showSuggestionsDropdown = false;
              _selectedSuggestionIndex = -1;
            });
            return KeyEventResult.handled;
          }
        }
      }
      return KeyEventResult.ignored;
    };

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleInitialUrlRedirect();
    });
  }

  @override
  void dispose() {
    AppStateService().activeWebviewController = null;
    AppStateService().browserInitialUrl.removeListener(_handleInitialUrlRedirect);
    _debounceTimer?.cancel();
    for (var tab in _tabs) {
      tab.dispose();
    }
    _addressBarFocusNode.dispose();
    super.dispose();
  }

  void _handleInitialUrlRedirect() {
    if (!mounted) return;
    final url = AppStateService().browserInitialUrl.value;
    if (url != null && url.isNotEmpty) {
      AppStateService().browserInitialUrl.value = null;
      if (_tabs.isNotEmpty) {
        final activeTab = _tabs[_activeTabIndex];
        if (activeTab.currentUrl == 'about:newtab') {
          _navigateTabTo(activeTab, url);
        } else {
          _addNewTab(url: url);
        }
      } else {
        _addNewTab(url: url);
      }
    }
  }

  void _onAddressChanged(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    
    if (query.trim().isEmpty) {
      setState(() {
        _suggestions = [];
        _showSuggestionsDropdown = false;
        _selectedSuggestionIndex = -1;
      });
      return;
    }

    _debounceTimer = Timer(const Duration(milliseconds: 250), () {
      _fetchSuggestions(query);
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    try {
      final url = Uri.parse('https://suggestqueries.google.com/complete/search?client=chrome&q=${Uri.encodeComponent(query)}');
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List decoded = jsonDecode(response.body);
        if (decoded.length > 1 && decoded[1] is List) {
          final List sugList = decoded[1];
          if (mounted) {
            setState(() {
              _suggestions = sugList.cast<String>();
              _showSuggestionsDropdown = _suggestions.isNotEmpty && _addressBarFocusNode.hasFocus;
              _selectedSuggestionIndex = -1;
            });
          }
        }
      }
    } catch (_) {}
  }

  Widget _buildSuggestionsDropdown(BrowserTab activeTab) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 250),
      decoration: BoxDecoration(
        color: DuebitsColors.bgCard,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
        border: Border.all(color: DuebitsColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
        child: ListView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          itemCount: _suggestions.length,
          itemBuilder: (ctx, i) {
            final suggestion = _suggestions[i];
            final isSelected = i == _selectedSuggestionIndex;
            return MouseRegion(
              cursor: SystemMouseCursors.click,
              child: ListTile(
                dense: true,
                tileColor: isSelected ? DuebitsColors.greenPri.withValues(alpha: 0.15) : Colors.transparent,
                leading: Icon(
                  Icons.search_rounded, 
                  size: 14, 
                  color: isSelected ? DuebitsColors.greenPri : DuebitsColors.textMuted,
                ),
                title: Text(
                  suggestion,
                  style: TextStyle(
                    color: isSelected ? DuebitsColors.greenPri : DuebitsColors.textPrimary, 
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
                onTap: () {
                  _navigateTabTo(activeTab, suggestion);
                  setState(() {
                    _showSuggestionsDropdown = false;
                    _selectedSuggestionIndex = -1;
                  });
                  _addressBarFocusNode.unfocus();
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _initAdDomains() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getStringList('duebits_ad_domains');
      if (cached != null && cached.isNotEmpty) {
        setState(() {
          _adDomains = cached;
        });
      }
      final url = Uri.parse('https://raw.githubusercontent.com/duebits/adblock/main/domains.json');
      final response = await http.get(url).timeout(const Duration(seconds: 4));
      if (response.statusCode == 200) {
        final List parsed = jsonDecode(response.body);
        final list = parsed.cast<String>();
        if (list.isNotEmpty) {
          await prefs.setStringList('duebits_ad_domains', list);
          if (mounted) {
            setState(() {
              _adDomains = list;
            });
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _loadBookmarksAndHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Load bookmarks
      final bookmarksRaw = prefs.getString('duebits_browser_bookmarks');
      if (bookmarksRaw != null) {
        final List decoded = jsonDecode(bookmarksRaw);
        setState(() {
          _bookmarks = decoded.map((e) => Map<String, String>.from(e)).toList();
        });
      } else {
        // Initial defaults
        _bookmarks = [
          {'title': 'Google', 'url': 'https://www.google.com'},
          {'title': 'GitHub', 'url': 'https://github.com'},
          {'title': 'Stack Overflow', 'url': 'https://stackoverflow.com'},
          {'title': 'YouTube', 'url': 'https://www.youtube.com'},
        ];
        _saveBookmarks();
      }

      // Load history
      final historyRaw = prefs.getString('duebits_browser_history');
      if (historyRaw != null) {
        final List decoded = jsonDecode(historyRaw);
        setState(() {
          _history = decoded.map((e) => Map<String, String>.from(e)).toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading browser data: $e');
    }
  }

  Future<void> _saveBookmarks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('duebits_browser_bookmarks', jsonEncode(_bookmarks));
    } catch (_) {}
  }

  Future<void> _saveHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('duebits_browser_history', jsonEncode(_history));
    } catch (_) {}
  }

  void _addBookmark(String title, String url) {
    if (url.startsWith('about:') || url.isEmpty) return;
    setState(() {
      if (_isBookmarked(url)) {
        _bookmarks.removeWhere((b) => b['url'] == url);
      } else {
        _bookmarks.add({'title': title.isEmpty ? url : title, 'url': url});
      }
    });
    _saveBookmarks();
  }

  bool _isBookmarked(String url) {
    return _bookmarks.any((b) => b['url'] == url);
  }

  void _addHistoryEntry(String title, String url) {
    if (url.startsWith('about:') || url.isEmpty) return;
    final now = DateTime.now().toLocal().toString().substring(11, 16);
    setState(() {
      _history.removeWhere((h) => h['url'] == url);
      _history.insert(0, {
        'title': title.isEmpty ? url : title,
        'url': url,
        'time': now,
      });
      if (_history.length > 100) {
        _history.removeLast();
      }
    });
    _saveHistory();
  }

  void _clearHistory() {
    setState(() {
      _history.clear();
    });
    _saveHistory();
  }

  Future<void> _loadOpenTabsAndInitialize() async {
    await _initAdDomains();
    await _loadBookmarksAndHistory();
    
    await AppStateService().ensureWebViewEnvironmentInitialized();

    try {
      final prefs = await SharedPreferences.getInstance();
      final urls = prefs.getStringList('duebits_browser_open_tabs');
      if (urls != null && urls.isNotEmpty) {
        for (var url in urls) {
          final tab = BrowserTab(currentUrl: url);
          _tabs.add(tab);
        }
        setState(() {
          _activeTabIndex = 0;
        });
        for (var tab in _tabs) {
          _initTab(tab);
        }
      } else {
        _addNewTab();
      }
    } catch (_) {
      _addNewTab();
    }
  }

  Future<void> _saveOpenTabs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final urls = _tabs.map((t) => t.currentUrl).toList();
      await prefs.setStringList('duebits_browser_open_tabs', urls);
    } catch (_) {}
  }


  void _addNewTab({String url = 'about:newtab'}) {
    final tab = BrowserTab(currentUrl: url);
    setState(() {
      _tabs.add(tab);
      _activeTabIndex = _tabs.length - 1;
    });
    AppStateService().isBrowserFullscreen.value = false;
    _saveOpenTabs();
    _initTab(tab);
  }

  void _closeTab(int index) {
    if (_tabs.length == 1) {
      final oldTab = _tabs[0];
      setState(() {
        _tabs[0] = BrowserTab(currentUrl: 'about:newtab');
        _activeTabIndex = 0;
      });
      AppStateService().isBrowserFullscreen.value = false;
      oldTab.dispose();
      _saveOpenTabs();
      _initTab(_tabs[0]);
      return;
    }

    final closedTab = _tabs[index];
    setState(() {
      _tabs.removeAt(index);
      if (_activeTabIndex >= _tabs.length) {
        _activeTabIndex = _tabs.length - 1;
      }
    });
    AppStateService().isBrowserFullscreen.value = _tabs[_activeTabIndex].isFullscreen;
    closedTab.dispose();
    _saveOpenTabs();
  }

  Future<void> _initTab(BrowserTab tab) async {
    if (tab.currentUrl == 'about:newtab') {
      tab.isInitialized = true;
      if (mounted) setState(() {});
      return;
    }

    tab.controller ??= WebviewController();

    try {
      await tab.controller!.initialize();
      await tab.controller!.setBackgroundColor(DuebitsColors.bgSurface);
      await tab.controller!.setPopupWindowPolicy(WebviewPopupWindowPolicy.deny);
      if (tab.isCacheDisabled) {
        await tab.controller!.setCacheDisabled(true);
      }

      // Inject aggressive YouTube Ad Blocker — 10-layer deep blocking engine
      final adDomainsJson = jsonEncode(_adDomains);
      await tab.controller!.addScriptToExecuteOnDocumentCreated('''
        (function() {
          const adDomains = $adDomainsJson;
      ''' r'''
          try {
            // Pre-calculate isYT to be extremely fast and avoid ReferenceErrors/CORS issues
            let isYouTube = false;
            try {
              const host = (typeof window !== 'undefined' && window.location) ? window.location.hostname : (typeof self !== 'undefined' && self.location ? self.location.hostname : '');
              isYouTube = !!(host && host.includes('youtube.com'));
            } catch (e) {}
            const isYT = () => isYouTube;

            // ═══════════════════════════════════════════════════════════════
            // PROTOTYPE OVERRIDES: Neutralize YouTube Ad Block detection early
            // ═══════════════════════════════════════════════════════════════
            try {
              Object.defineProperty(Object.prototype, 'adBlocksFound', {
                get: function() {
                  return isYT() ? 0 : this.__db_adBlocksFound;
                },
                set: function(val) {
                  this.__db_adBlocksFound = val;
                },
                configurable: true
              });
              
              Object.defineProperty(Object.prototype, 'hasAllowedInstreamAd', {
                get: function() {
                  return isYT() ? true : this.__db_hasAllowedInstreamAd;
                },
                set: function(val) {
                  this.__db_hasAllowedInstreamAd = val;
                },
                configurable: true
              });

              Object.defineProperty(Object.prototype, 'supportedPopups', {
                get: function() {
                  const val = this.__db_supportedPopups;
                  if (isYT() && val && typeof val === 'object') {
                    try {
                      val.adBlockMessageViewModel = false;
                      val.adBlockMessageGroupViewModel = false;
                    } catch (e) {}
                  }
                  return val;
                },
                set: function(val) {
                  this.__db_supportedPopups = val;
                },
                configurable: true
              });

              Object.defineProperty(Object.prototype, 'openPopupConfig', {
                get: function() {
                  const val = this.__db_openPopupConfig;
                  if (isYT() && val && typeof val === 'object') {
                    if (val.supportedPopups) {
                      try {
                        val.supportedPopups.adBlockMessageViewModel = false;
                        val.supportedPopups.adBlockMessageGroupViewModel = false;
                      } catch (e) {}
                    }
                  }
                  return val;
                },
                set: function(val) {
                  this.__db_openPopupConfig = val;
                },
                configurable: true
              });

              Object.defineProperty(Object.prototype, 'OPEN_POPUP_CONFIG', {
                get: function() {
                  const val = this.__db_OPEN_POPUP_CONFIG;
                  if (isYT() && val && typeof val === 'object') {
                    if (val.supportedPopups) {
                      try {
                        val.supportedPopups.adBlockMessageViewModel = false;
                        val.supportedPopups.adBlockMessageGroupViewModel = false;
                      } catch (e) {}
                    }
                  }
                  return val;
                },
                set: function(val) {
                  this.__db_OPEN_POPUP_CONFIG = val;
                },
                configurable: true
              });
            } catch (e) {}

            // ═══════════════════════════════════════════════════════════════
            // PROTOTYPE WRAPPERS: Force 16x speed and muted state during ads
            // ═══════════════════════════════════════════════════════════════
            const isAdActive = () => {
              if (!isYT()) return false;
              const player = document.querySelector('.html5-video-player');
              return player && (
                player.classList.contains('ad-showing') ||
                player.classList.contains('ad-interrupting') ||
                player.classList.contains('ytp-ad-playing') ||
                document.querySelector('.ytp-ad-player-overlay') !== null ||
                document.querySelector('.ytp-ad-player-overlay-layout') !== null ||
                document.querySelector('.ad-showing') !== null
              );
            };

            try {
              const playbackRateDesc = Object.getOwnPropertyDescriptor(HTMLMediaElement.prototype, 'playbackRate');
              if (playbackRateDesc) {
                Object.defineProperty(HTMLMediaElement.prototype, 'playbackRate', {
                  get: function() {
                    if (isAdActive()) return 16;
                    return playbackRateDesc.get.call(this);
                  },
                  set: function(val) {
                    if (isAdActive()) {
                      playbackRateDesc.set.call(this, 16);
                    } else {
                      playbackRateDesc.set.call(this, val);
                    }
                  },
                  configurable: true
                });
              }
            } catch (e) {}

            try {
              const mutedDesc = Object.getOwnPropertyDescriptor(HTMLMediaElement.prototype, 'muted');
              if (mutedDesc) {
                Object.defineProperty(HTMLMediaElement.prototype, 'muted', {
                  get: function() {
                    if (isAdActive()) return true;
                    return mutedDesc.get.call(this);
                  },
                  set: function(val) {
                    if (isAdActive()) {
                      mutedDesc.set.call(this, true);
                    } else {
                      mutedDesc.set.call(this, val);
                    }
                  },
                  configurable: true
                });
              }
            } catch (e) {}

            // Scroll helper for Flutter Webview mouse wheel support
            window.__dbScroll = function(x, y, deltaX, deltaY) {
              try {
                // Find deepest element under the pointer (including Shadow DOM)
                let getElementAt = function(root, px, py) {
                  let el = root.elementFromPoint(px, py);
                  while (el && el.shadowRoot) {
                    let subEl = el.shadowRoot.elementFromPoint(px, py);
                    if (subEl === el || !subEl) break;
                    el = subEl;
                  }
                  return el;
                };

                let target = getElementAt(document, x, y);
                if (!target) return;
                
                while (target) {
                  if (target === document.body || target === document.documentElement) {
                    window.scrollBy({ left: deltaX, top: deltaY, behavior: 'auto' });
                    break;
                  }
                  
                  const style = window.getComputedStyle(target);
                  const overflowY = style.overflowY;
                  const overflowX = style.overflowX;
                  
                  const isScrollableY = (overflowY === 'auto' || overflowY === 'scroll') && target.scrollHeight > target.clientHeight;
                  const isScrollableX = (overflowX === 'auto' || overflowX === 'scroll') && target.scrollWidth > target.clientWidth;
                  
                  if (isScrollableY || isScrollableX) {
                    let scrolled = false;
                    
                    if (isScrollableY && deltaY !== 0) {
                      const maxScrollY = target.scrollHeight - target.clientHeight;
                      if ((deltaY > 0 && target.scrollTop < maxScrollY - 1) || (deltaY < 0 && target.scrollTop > 1)) {
                        target.scrollTop += deltaY;
                        scrolled = true;
                      }
                    }
                    
                    if (isScrollableX && deltaX !== 0) {
                      const maxScrollX = target.scrollWidth - target.clientWidth;
                      if ((deltaX > 0 && target.scrollLeft < maxScrollX - 1) || (deltaX < 0 && target.scrollLeft > 1)) {
                        target.scrollLeft += deltaX;
                        scrolled = true;
                      }
                    }
                    
                    if (scrolled) break;
                  }
                  target = target.parentElement || (target.parentNode && target.parentNode.host);
                }
              } catch (e) {}
            };

            // ═══════════════════════════════════════════════════════════════
            // LAYER 1: Deep recursive ad-field stripper
            // Removes ALL known ad-related keys from any object tree
            // ═══════════════════════════════════════════════════════════════
            const AD_KEYS = new Set([
              'adPlacements', 'adSlots', 'adBreakHeartbeatParams',
              'playerAds', 'adBreakParams', 'adBreakRenderer',
              'linearAdSequenceRenderer', 'instreamVideoAdRenderer',
              'adPlacementRenderer', 'actionCompanionAdRenderer',
              'adLayoutLoggingData', 'adSurveyUrl', 'adInfoRenderer',
              'adHoverTextButtonRenderer', 'adInfoDialogRenderer',
              'adSlotRenderer', 'adSlotAndLayout', 'adLayoutMetadata',
              'adBreakServiceRenderer', 'adDurationRemaining',
              'adVideoId', 'inPlayerAdMetadata', 'inPlayerSlotId',
              'playerLegacyDesktopWatchAdsRenderer',
              'adFeedbackEndpoint', 'adPodInfoRenderer',
              'promotedSparklesWebRenderer', 'promotedSparklesTextSearchRenderer',
              'sparklesPlayerResponse', 'promotedVideoRenderer',
              'searchPyvRenderer', 'playerAdParams',
              'companionSlots', 'adVideoStitcherConfig',
              'adSignalsInfo', 'claimOrigin',
              'adLayoutsInPlayerSlotId', 'adInfoAdLayoutRenderer',
              'instreamAdPlayerOverlayRenderer',
              'playerOverlayImagePresentation',
              'inPlayerOverlayAdRenderer',
              'aboutThisAdRenderer',
              'adPlacementConfig',
              'adDisplayResponsiveness',
              'adHoverTextButtonRenderer',
              'adInfoDialogRenderer',
              'adLayoutRender',
              'adBadgeRenderer',
              'adDurationRemainingRenderer',
              'advertiserName',
              'adUxUpdate',
              'adVideoStitcherConfig',
              'enablingAdBreakAway',
              'adBreakEndMilliseconds',
              'adBreakStartMilliseconds',
              'adInfluencerData'
            ]);

            const hasAdKeywords = (str) => {
              if (!str || typeof str !== 'string') return false;
              return str.includes('adPlacements') || 
                     str.includes('playerAds') || 
                     str.includes('adSlot') || 
                     str.includes('adBreak') ||
                     str.includes('adPlacementRenderer') ||
                     str.includes('promotedSparkles');
            };

            function deepStripAds(obj, depth) {
              if (!obj || typeof obj !== 'object' || depth > 8) return obj;
              if (Array.isArray(obj)) {
                for (let i = 0; i < obj.length; i++) {
                  deepStripAds(obj[i], depth + 1);
                }
                return obj;
              }
              for (const key of Object.keys(obj)) {
                if (AD_KEYS.has(key)) {
                  if (Array.isArray(obj[key])) {
                    obj[key] = [];
                  } else if (typeof obj[key] === 'object' && obj[key] !== null) {
                    obj[key] = {};
                  } else {
                    delete obj[key];
                  }
                } else {
                  deepStripAds(obj[key], depth + 1);
                }
              }
              return obj;
            }

            // ═══════════════════════════════════════════════════════════════
            // UNIFIED SANITIZER LAYER & LAYER 2: JSON.parse global hook
            // ═══════════════════════════════════════════════════════════════
            const _origParse = JSON.parse;

            function sanitizeObject(obj, depth = 0) {
              if (!obj || typeof obj !== 'object' || depth > 8) return obj;

              // Handle stringified raw_player_response or playerResponse if found
              if (typeof obj.raw_player_response === 'string') {
                try {
                  const parsed = _origParse(obj.raw_player_response);
                  sanitizeObject(parsed, depth + 1);
                  obj.raw_player_response = JSON.stringify(parsed);
                } catch(e) {}
              }
              if (typeof obj.playerResponse === 'string') {
                try {
                  const parsed = _origParse(obj.playerResponse);
                  sanitizeObject(parsed, depth + 1);
                  obj.playerResponse = JSON.stringify(parsed);
                } catch(e) {}
              }

              // Strip ads
              deepStripAds(obj, 0);

              // Override playabilityStatus
              if (obj.playabilityStatus) {
                if (obj.playabilityStatus.status && obj.playabilityStatus.status !== 'OK') {
                  obj.playabilityStatus.status = 'OK';
                  delete obj.playabilityStatus.errorScreen;
                  delete obj.playabilityStatus.messages;
                }
              }

              // Recurse into children properties
              for (const key of Object.keys(obj)) {
                if (obj[key] && typeof obj[key] === 'object') {
                  sanitizeObject(obj[key], depth + 1);
                }
              }

              return obj;
            }

            const proxyCache = new WeakMap();
            function makeDeepProxy(obj) {
              if (!obj || typeof obj !== 'object') return obj;
              if (proxyCache.has(obj)) {
                return proxyCache.get(obj);
              }
              const proxy = new Proxy(obj, {
                get: function(target, prop) {
                  const val = target[prop];
                  if (val && typeof val === 'object') {
                    sanitizeObject(val);
                    return makeDeepProxy(val);
                  }
                  return val;
                },
                set: function(target, prop, value) {
                  if (value && typeof value === 'object') {
                    sanitizeObject(value);
                    target[prop] = makeDeepProxy(value);
                  } else {
                    target[prop] = value;
                  }
                  return true;
                }
              });
              proxyCache.set(obj, proxy);
              return proxy;
            }

            const sanitizeExperimentFlags = (exp) => {
              if (exp && typeof exp === 'object') {
                for (const key of Object.keys(exp)) {
                  if (key.startsWith('ad_') || key.startsWith('ab_') || key.includes('ad_block') || key.includes('adblock')) {
                    if (typeof exp[key] === 'boolean') {
                      exp[key] = false;
                    }
                  }
                }
              }
            };

            function sanitizeYtcfg(cfg) {
              if (!cfg || typeof cfg !== 'object') return;
              try {
                if (cfg.EXPERIMENT_FLAGS) {
                  sanitizeExperimentFlags(cfg.EXPERIMENT_FLAGS);
                }
                const popups = cfg.OPEN_POPUP_CONFIG || cfg.openPopupConfig || (cfg.get && (cfg.get('OPEN_POPUP_CONFIG') || cfg.get('openPopupConfig')));
                if (popups && popups.supportedPopups) {
                  popups.supportedPopups.adBlockMessageViewModel = false;
                  popups.supportedPopups.adBlockMessageGroupViewModel = false;
                }
              } catch (e) {}
            }

            try {
              JSON.parse = function(text) {
                let result = _origParse.apply(this, arguments);
                try {
                  if (isYT() && result && typeof result === 'object') {
                    sanitizeObject(result);
                  }
                } catch (e) {}
                return result;
              };
            } catch (e) {}

            // ═══════════════════════════════════════════════════════════════
            // LAYER 3: Service Worker nuking (YouTube-scoped)
            // ═══════════════════════════════════════════════════════════════
            try {
              if (isYT() && navigator.serviceWorker) {
                // Unregister any existing SWs
                navigator.serviceWorker.getRegistrations().then(function(regs) {
                  regs.forEach(function(r) { r.unregister(); });
                }).catch(function() {});

                Object.defineProperty(navigator, 'serviceWorker', {
                  get: function() {
                    return {
                      register: function() { return Promise.reject(new Error('SW blocked')); },
                      getRegistrations: function() { return Promise.resolve([]); },
                      ready: new Promise(function() {}),
                      addEventListener: function() {},
                      removeEventListener: function() {},
                      controller: null
                    };
                  },
                  configurable: true
                });
              }
            } catch (e) {}

            // ═══════════════════════════════════════════════════════════════
            // LAYER 4: ytInitialPlayerResponse, ytInitialData, ytplayer, and ytcfg traps
            // ═══════════════════════════════════════════════════════════════
            try {
              // Player response trap
              let _playerResp = undefined;
              Object.defineProperty(window, 'ytInitialPlayerResponse', {
                get: function() {
                  if (_playerResp && typeof _playerResp === 'object') {
                    sanitizeObject(_playerResp);
                  }
                  return _playerResp;
                },
                set: function(val) {
                  if (val && typeof val === 'object') {
                    sanitizeObject(val);
                    _playerResp = makeDeepProxy(val);
                  } else {
                    _playerResp = val;
                  }
                },
                configurable: true
              });

              // Initial data trap (sidebar ads, companion ads, feed ads)
              let _initData = undefined;
              Object.defineProperty(window, 'ytInitialData', {
                get: function() {
                  if (_initData && typeof _initData === 'object') {
                    sanitizeObject(_initData);
                  }
                  return _initData;
                },
                set: function(val) {
                  if (val && typeof val === 'object') {
                    sanitizeObject(val);
                    _initData = makeDeepProxy(val);
                  } else {
                    _initData = val;
                  }
                },
                configurable: true
              });

              // ytplayer config trap
              let _ytplayer = undefined;
              Object.defineProperty(window, 'ytplayer', {
                get: function() { return _ytplayer; },
                set: function(val) {
                  if (val && typeof val === 'object') {
                    sanitizeObject(val);
                    _ytplayer = makeDeepProxy(val);
                  } else {
                    _ytplayer = val;
                  }
                },
                configurable: true
              });

              // ytcfg config trap
              function hookYtcfg(cfg) {
                if (cfg.set && !cfg.set.__dbHooked) {
                  const origSet = cfg.set;
                  cfg.set = function() {
                    try {
                      for (let i = 0; i < arguments.length; i++) {
                        const arg = arguments[i];
                        if (arg && typeof arg === 'object') {
                          sanitizeObject(arg);
                          sanitizeYtcfg(arg);
                        }
                      }
                    } catch (e) {}
                    return origSet.apply(this, arguments);
                  };
                  cfg.set.__dbHooked = true;
                }
                sanitizeYtcfg(cfg);
              }

              let _ytcfg = undefined;
              Object.defineProperty(window, 'ytcfg', {
                get: function() { return _ytcfg; },
                set: function(val) {
                  if (val && typeof val === 'object') {
                    hookYtcfg(val);
                  }
                  _ytcfg = val;
                },
                configurable: true
              });

              if (window.ytcfg) {
                hookYtcfg(window.ytcfg);
              }

              // Periodic backup cleaner
              setInterval(function() {
                try {
                  if (isYT()) {
                    if (window.ytInitialPlayerResponse && typeof window.ytInitialPlayerResponse === 'object') {
                      sanitizeObject(window.ytInitialPlayerResponse);
                    }
                    if (window.ytInitialData && typeof window.ytInitialData === 'object') {
                      sanitizeObject(window.ytInitialData);
                    }
                    if (window.ytplayer && window.ytplayer.config && typeof window.ytplayer.config === 'object') {
                      sanitizeObject(window.ytplayer.config);
                    }
                    if (window.ytcfg) {
                      sanitizeYtcfg(window.ytcfg);
                    }
                  }
                } catch (e) {}
              }, 50);
            } catch (e) {}

            // ═══════════════════════════════════════════════════════════════
            // LAYER 5: Fetch interception + Response.json hook
            // ═══════════════════════════════════════════════════════════════
            try {
              const _origFetch = window.fetch;

              window.fetch = async function() {
                try {
                  const url = arguments[0]
                    ? (arguments[0] instanceof Request ? arguments[0].url : String(arguments[0]))
                    : '';

                  let shouldBlock = false;

                  // Block known ad domains
                  if (adDomains.some(function(d) { return url.includes(d); })) {
                    shouldBlock = true;
                  }

                  // Block Google ad URLs
                  if (url.includes('googlesyndication.com') ||
                      url.includes('googleadservices.com') ||
                      url.includes('google.com/pagead') ||
                      url.includes('youtube.com/pagead') ||
                      url.includes('adsserver')) {
                    shouldBlock = true;
                  }

                  // Allow telemetry / stats / watchtime / log requests on YouTube to prevent playability blocks
                  if (isYT() && (
                      url.includes('youtube.com/api/stats/ads') ||
                      url.includes('youtube.com/api/stats/qoe') ||
                      url.includes('youtube.com/ptracking') ||
                      url.includes('play.google.com/log') ||
                      url.includes('youtube.com/api/stats/watchtime')
                  )) {
                    shouldBlock = false;
                  }

                  if (shouldBlock) {
                    return new Response('{}', { status: 200, headers: { 'Content-Type': 'application/json' } });
                  }

                  return await _origFetch.apply(this, arguments);
                } catch (e) {
                  return _origFetch.apply(this, arguments);
                }
              };

              // Hook Response.prototype.json
              if (window.Response && Response.prototype.json) {
                const _origJson = Response.prototype.json;
                Response.prototype.json = async function() {
                  const res = await _origJson.apply(this, arguments);
                  try {
                    if (isYT() && res && typeof res === 'object') {
                      sanitizeObject(res);
                    }
                  } catch (e) {}
                  return res;
                };
              }
            } catch (e) {}

            // ═══════════════════════════════════════════════════════════════
            // LAYER 6: XHR interception with deep stripping
            // ═══════════════════════════════════════════════════════════════
            try {
              const xhrDescText = Object.getOwnPropertyDescriptor(XMLHttpRequest.prototype, 'responseText');
              const xhrDescResp = Object.getOwnPropertyDescriptor(XMLHttpRequest.prototype, 'response');

              if (xhrDescText && xhrDescResp) {
                Object.defineProperty(XMLHttpRequest.prototype, 'responseText', {
                  get: function() {
                    const raw = xhrDescText.get.call(this);
                    if (this.__dbUrl && (
                      this.__dbUrl.includes('/youtubei/v1/player') ||
                      this.__dbUrl.includes('/youtubei/v1/browse') ||
                      this.__dbUrl.includes('/youtubei/v1/search') ||
                      this.__dbUrl.includes('/youtubei/v1/reel')
                    )) {
                      try {
                        const data = _origParse(raw);
                        sanitizeObject(data);
                        return JSON.stringify(data);
                      } catch (e) {}
                    }
                    return raw;
                  },
                  configurable: true
                });
                Object.defineProperty(XMLHttpRequest.prototype, 'response', {
                  get: function() {
                    const raw = xhrDescResp.get.call(this);
                    if (this.__dbUrl && (
                      this.__dbUrl.includes('/youtubei/v1/player') ||
                      this.__dbUrl.includes('/youtubei/v1/browse') ||
                      this.__dbUrl.includes('/youtubei/v1/search') ||
                      this.__dbUrl.includes('/youtubei/v1/reel')
                    )) {
                      try {
                        if (typeof raw === 'string') {
                          const data = _origParse(raw);
                          sanitizeObject(data);
                          return JSON.stringify(data);
                        } else if (raw && typeof raw === 'object') {
                          sanitizeObject(raw);
                          return raw;
                        }
                      } catch (e) {}
                    }
                    return raw;
                  },
                  configurable: true
                });
              }

              const _origOpen = XMLHttpRequest.prototype.open;
              const _origSend = XMLHttpRequest.prototype.send;

              XMLHttpRequest.prototype.open = function(method, url) {
                this.__dbUrl = url ? String(url) : '';
                
                let shouldBlock = false;
                if (adDomains.some(function(d) { return this.__dbUrl.includes(d); }.bind(this)) ||
                    this.__dbUrl.includes('/pagead/') ||
                    this.__dbUrl.includes('googlesyndication') ||
                    this.__dbUrl.includes('googleadservices') ||
                    this.__dbUrl.includes('adsserver')) {
                  shouldBlock = true;
                }

                // Allow telemetry / stats / logs on YouTube
                if (isYT() && (
                    this.__dbUrl.includes('/api/stats/ads') ||
                    this.__dbUrl.includes('/api/stats/qoe') ||
                    this.__dbUrl.includes('/ptracking') ||
                    this.__dbUrl.includes('play.google.com/log') ||
                    this.__dbUrl.includes('/api/stats/watchtime')
                )) {
                  shouldBlock = false;
                }

                if (shouldBlock) {
                  this.send = function() {};
                  return _origOpen.call(this, method, 'about:blank');
                }
                return _origOpen.apply(this, arguments);
              };

              XMLHttpRequest.prototype.send = function() {
                return _origSend.apply(this, arguments);
              };
            } catch (e) {}

            // ═══════════════════════════════════════════════════════════════
            // LAYER 13: Config & Experiment Flag Overrides
            // ═══════════════════════════════════════════════════════════════
            try {
              const overrideConfig = () => {
                if (window.ytcfg) {
                  sanitizeYtcfg(window.ytcfg);
                }
                if (window.yt && window.yt.config_) {
                  sanitizeYtcfg(window.yt.config_);
                }
              };
              overrideConfig();
              setInterval(overrideConfig, 100);
            } catch (e) {}

            // ═══════════════════════════════════════════════════════════════
            // LAYER 14: Dedicated Web Worker interception
            // ═══════════════════════════════════════════════════════════════
            try {
              if (window.Worker) {
                const _origWorker = window.Worker;
                window.Worker = function(scriptURL, options) {
                  let targetWorker = null;
                  const messageQueue = [];
                  const eventListeners = {};

                  const mockWorker = {
                    postMessage: function(message, transfer) {
                      if (targetWorker) {
                        targetWorker.postMessage(message, transfer);
                      } else {
                        messageQueue.push({ action: 'post', message, transfer });
                      }
                    },
                    terminate: function() {
                      if (targetWorker) {
                        targetWorker.terminate();
                      } else {
                        messageQueue.push({ action: 'terminate' });
                      }
                    },
                    addEventListener: function(type, listener, useCapture) {
                      if (targetWorker) {
                        targetWorker.addEventListener(type, listener, useCapture);
                      } else {
                        if (!eventListeners[type]) eventListeners[type] = [];
                        eventListeners[type].push({ listener, useCapture });
                      }
                    },
                    removeEventListener: function(type, listener, useCapture) {
                      if (targetWorker) {
                        targetWorker.removeEventListener(type, listener, useCapture);
                      } else {
                        if (eventListeners[type]) {
                          eventListeners[type] = eventListeners[type].filter(item => item.listener !== listener);
                        }
                      }
                    }
                  };

                  Object.defineProperty(mockWorker, 'onmessage', {
                    get: function() { return mockWorker._onmessage; },
                    set: function(val) {
                      mockWorker._onmessage = val;
                      if (targetWorker) {
                        targetWorker.onmessage = val;
                      }
                    }
                  });
                  Object.defineProperty(mockWorker, 'onerror', {
                    get: function() { return mockWorker._onerror; },
                    set: function(val) {
                      mockWorker._onerror = val;
                      if (targetWorker) {
                        targetWorker.onerror = val;
                      }
                    }
                  });

                  fetch(scriptURL)
                    .then(response => response.text())
                    .then(code => {
                      const injection = `
                        (function() {
                          const _origParse = JSON.parse;
                          const AD_KEYS = new Set(${JSON.stringify(Array.from(AD_KEYS))});

                          function deepStripAds(obj, depth) {
                            if (!obj || typeof obj !== 'object' || depth > 8) return obj;
                            if (Array.isArray(obj)) {
                              for (let i = 0; i < obj.length; i++) {
                                deepStripAds(obj[i], depth + 1);
                              }
                              return obj;
                            }
                            for (const key of Object.keys(obj)) {
                              if (AD_KEYS.has(key)) {
                                if (Array.isArray(obj[key])) {
                                  obj[key] = [];
                                } else if (typeof obj[key] === 'object' && obj[key] !== null) {
                                  obj[key] = {};
                                } else {
                                  delete obj[key];
                                }
                              } else {
                                deepStripAds(obj[key], depth + 1);
                              }
                            }
                            return obj;
                          }

                          function sanitizeObject(obj, depth = 0) {
                            if (!obj || typeof obj !== 'object' || depth > 8) return obj;
                            if (typeof obj.raw_player_response === 'string') {
                              try {
                                const parsed = _origParse(obj.raw_player_response);
                                sanitizeObject(parsed, depth + 1);
                                obj.raw_player_response = JSON.stringify(parsed);
                              } catch(e) {}
                            }
                            if (typeof obj.playerResponse === 'string') {
                              try {
                                const parsed = _origParse(obj.playerResponse);
                                sanitizeObject(parsed, depth + 1);
                                obj.playerResponse = JSON.stringify(parsed);
                              } catch(e) {}
                            }
                            deepStripAds(obj, 0);
                            if (obj.playabilityStatus) {
                              if (obj.playabilityStatus.status && obj.playabilityStatus.status !== 'OK') {
                                obj.playabilityStatus.status = 'OK';
                                delete obj.playabilityStatus.errorScreen;
                                delete obj.playabilityStatus.messages;
                              }
                            }
                            for (const key of Object.keys(obj)) {
                              if (obj[key] && typeof obj[key] === 'object') {
                                sanitizeObject(obj[key], depth + 1);
                              }
                            }
                            return obj;
                          }

                          try {
                            JSON.parse = function(text) {
                              let result = _origParse.apply(this, arguments);
                              try {
                                if (result && typeof result === 'object') {
                                  sanitizeObject(result);
                                }
                              } catch(e) {}
                              return result;
                            };
                          } catch(e) {}

                          try {
                            if (self.Response && self.Response.prototype.json) {
                              const _origJson = self.Response.prototype.json;
                              self.Response.prototype.json = async function() {
                                const res = await _origJson.apply(this, arguments);
                                try {
                                  if (res && typeof res === 'object') {
                                    sanitizeObject(res);
                                  }
                                } catch(e) {}
                                return res;
                              };
                            }
                          } catch(e) {}
                        })();
                      `;

                      const blob = new Blob([injection + "\n" + code], { type: 'application/javascript' });
                      const blobURL = URL.createObjectURL(blob);

                      targetWorker = new _origWorker(blobURL, options);

                      if (mockWorker._onmessage) targetWorker.onmessage = mockWorker._onmessage;
                      if (mockWorker._onerror) targetWorker.onerror = mockWorker._onerror;

                      for (const type of Object.keys(eventListeners)) {
                        eventListeners[type].forEach(item => {
                          targetWorker.addEventListener(type, item.listener, item.useCapture);
                        });
                      }

                      messageQueue.forEach(item => {
                        if (item.action === 'post') {
                          targetWorker.postMessage(item.message, item.transfer);
                        } else if (item.action === 'terminate') {
                          targetWorker.terminate();
                        }
                      });
                    })
                    .catch(err => {
                      targetWorker = new _origWorker(scriptURL, options);
                      if (mockWorker._onmessage) targetWorker.onmessage = mockWorker._onmessage;
                      if (mockWorker._onerror) targetWorker.onerror = mockWorker._onerror;
                      for (const type of Object.keys(eventListeners)) {
                        eventListeners[type].forEach(item => {
                          targetWorker.addEventListener(type, item.listener, item.useCapture);
                        });
                      }
                      messageQueue.forEach(item => {
                        if (item.action === 'post') {
                          targetWorker.postMessage(item.message, item.transfer);
                        } else if (item.action === 'terminate') {
                          targetWorker.terminate();
                        }
                      });
                    });

                  return mockWorker;
                };
              }
            } catch(e) {}

            // ═══════════════════════════════════════════════════════════════
            // LAYER 7: Aggressive CSS injection
            // ═══════════════════════════════════════════════════════════════
            try {
              const adCSS = [
                '#player-ads', '#masthead-ad', '#panels > ytd-engagement-panel-section-list-renderer[target-id="engagement-panel-ads"]',
                '.ytd-ad-slot-renderer', 'ytd-ad-slot-renderer', 'ytd-rich-item-renderer:has(.ytd-ad-slot-renderer)',
                'ytd-banner-promo-renderer', 'ytd-statement-banner-renderer',
                'ytd-in-feed-ad-layout-renderer', 'ytd-promoted-sparkles-web-renderer',
                'ytd-promoted-sparkles-text-search-renderer', 'ytd-search-pyv-renderer',
                'ytd-promoted-video-renderer', 'ytd-compact-promoted-video-renderer',
                'ytd-carousel-ad-renderer', 'ytd-action-companion-ad-renderer',
                'ytd-companion-slot-renderer', 'ytd-player-legacy-desktop-watch-ads-renderer',
                'ytd-mealbar-promo-renderer', 'ytd-brand-video-singleton-renderer',
                'yt-mealbar-promo-renderer', 'yt-brand-video-backstage-playable-renderer',
                '.ytp-ad-overlay-container', '.ytp-ad-overlay-slot',
                '.ytp-ad-overlay-image', '.ytp-ad-overlay-close-container',
                '.ytp-ad-text-overlay', '.ytp-ad-overlay-ad-info-button-container',
                '.ytp-ad-message-container', '.ytp-ad-message-text',
                '.ytp-ad-player-overlay', '.ytp-ad-player-overlay-layout',
                '.ytp-ad-player-overlay-flyout-cta',
                '.ytp-ad-action-interstitial', '.ytp-ad-action-interstitial-background-container',
                '.ytp-ad-image-overlay', '.ytp-ad-module', '.video-ads',
                '.ytp-ad-survey', '.ytp-ad-feedback-dialog-renderer',
                '.ytp-ad-preview-container', '.ytp-ad-preview-text',
                '.ytp-ad-skip-ad-button-border',
                'tp-yt-paper-dialog:has(#dismiss-button)',
                'ytd-popup-container:has(a[href*="/premium"])',
                'ytd-enforcement-message-view-model',
                '#enforce-modal', '#upsell-dialog',
                '[target-id="engagement-panel-ads"]',
                'ytd-merch-shelf-renderer',
                'ytd-offer-module-renderer',
                'ytd-donation-shelf-renderer',
                'yt-playability-error-supported-renderers',
                '#playability-error',
                'ytd-playability-error-supported-renderers'
              ].join(',');

              function injectAdCSS() {
                if (!document.head) return false;
                const s = document.createElement('style');
                s.id = 'duebits-adblock-css';
                s.textContent = adCSS + '{ display:none!important;visibility:hidden!important;height:0!important;width:0!important;overflow:hidden!important;pointer-events:none!important; }';
                document.head.appendChild(s);
                return true;
              }

              function injectYtpStyle() {
                if (!document.head) return false;
                if (document.getElementById('duebits-ytp-css')) return true;
                const s = document.createElement('style');
                s.id = 'duebits-ytp-css';
                s.textContent = '[class*="ytp-"] { pointer-events: auto !important; } .ytp-settings-menu, .ytp-popup, .ytp-panel-menu, .ytp-panel { z-index: 2000000000 !important; }';
                document.head.appendChild(s);
                return true;
              }

              let cssReady = document.head ? injectAdCSS() : false;
              let ytpReady = document.head ? injectYtpStyle() : false;

              // ═══════════════════════════════════════════════════════════════
              // LAYER 8: MutationObserver — DOM cleanup + anti-adblock wall
              // ═══════════════════════════════════════════════════════════════
              const wallSelectors = [
                'ytd-enforcement-message-view-model',
                'ytd-enforcement-message-response-renderer',
                '#enforcement-message',
                'tp-yt-paper-dialog',
                'yt-playability-error-supported-renderers',
                '#playability-error',
                'ytd-popup-container > tp-yt-paper-dialog'
              ];

              let lastClicked = null;
              window.addEventListener('mousedown', function(e) {
                lastClicked = e.target;
              }, true);
              window.addEventListener('touchstart', function(e) {
                lastClicked = e.target;
              }, true);

              const obs = new MutationObserver(function() {
                try {
                  if (!isYT()) return;
                  if (!cssReady && document.head) cssReady = injectAdCSS();
                  if (!ytpReady && document.head) ytpReady = injectYtpStyle();

                  // Remove anti-adblock walls
                  let hitWall = false;
                  wallSelectors.forEach(function(sel) {
                    document.querySelectorAll(sel).forEach(function(el) {
                      // Check if it's actually an ad-wall (has premium upsell or enforcement text)
                      const html = el.innerHTML || '';
                      if (html.includes('premium') || html.includes('ad blocker') ||
                          html.includes('Ad blocker') || html.includes('enforcement') ||
                          sel.includes('enforcement') || sel.includes('playability-error')) {
                        el.remove();
                        hitWall = true;
                      }
                    });
                  });

                  if (hitWall) {
                    if (document.body.style.overflow === 'hidden') document.body.style.overflow = '';
                    if (document.documentElement.style.overflow === 'hidden') document.documentElement.style.overflow = '';
                    document.querySelectorAll('tp-yt-iron-overlay-backdrop').forEach(function(backdrop) {
                      backdrop.remove();
                    });
                    const vid = document.querySelector('video');
                    if (vid && vid.paused) vid.play().catch(function() {});
                  }

                  const vidElement = document.querySelector('video');
                  if (vidElement && !vidElement.__dbPauseListenerAttached) {
                    vidElement.__dbPauseListenerAttached = true;
                    vidElement.addEventListener('pause', function() {
                      const settingsMenu = document.querySelector('.ytp-settings-menu');
                      const settingsOpen = settingsMenu && window.getComputedStyle(settingsMenu).display !== 'none';
                      const clickedSettings = lastClicked && (
                        (typeof lastClicked.closest === 'function' && (
                          lastClicked.closest('.ytp-popup') || 
                          lastClicked.closest('.ytp-settings-menu') ||
                          lastClicked.closest('.ytp-menuitem')
                        )) ||
                        (typeof lastClicked.className === 'string' && lastClicked.className.includes('ytp-menuitem'))
                      );
                      if (settingsOpen || clickedSettings) {
                        vidElement.play().catch(function() {});
                      }
                    });
                  }
                } catch (e) {}
              });

              obs.observe(document.documentElement, { childList: true, subtree: true });

              // ═══════════════════════════════════════════════════════════════
              // LAYER 11: Fix controls click propagation (settings, quality menu)
              // ═══════════════════════════════════════════════════════════════
              const stopProp = function(e) {
                try {
                  const target = e.target;
                  if (target && typeof target.closest === 'function') {
                    if (target.closest('[class*="ytp-"]')) {
                      e.stopPropagation();
                    }
                  }
                } catch (err) {}
              };
              window.addEventListener('click', stopProp, true);
              window.addEventListener('pointerdown', stopProp, true);
              window.addEventListener('pointerup', stopProp, true);
              window.addEventListener('mousedown', stopProp, true);
              window.addEventListener('mouseup', stopProp, true);
              window.addEventListener('touchstart', stopProp, true);
              window.addEventListener('touchend', stopProp, true);

              // ═══════════════════════════════════════════════════════════════
              // LAYER 12: Global Keyboard Scroll Handler (Arrows, PageUp/PageDown)
              // ═══════════════════════════════════════════════════════════════
              window.addEventListener('keydown', function(e) {
                const active = document.activeElement;
                if (active && (
                  active.tagName === 'INPUT' || 
                  active.tagName === 'TEXTAREA' || 
                  active.isContentEditable
                )) {
                  return;
                }

                if (isYT() && active && active.closest('.html5-video-player, .html5-main-video')) {
                  return;
                }

                const scrollAmount = 80;
                const pageAmount = window.innerHeight * 0.8;

                if (e.key === 'ArrowDown') {
                  window.scrollBy({ top: scrollAmount, behavior: 'auto' });
                } else if (e.key === 'ArrowUp') {
                  window.scrollBy({ top: -scrollAmount, behavior: 'auto' });
                } else if (e.key === 'PageDown') {
                  window.scrollBy({ top: pageAmount, behavior: 'auto' });
                } else if (e.key === 'PageUp') {
                  window.scrollBy({ top: -pageAmount, behavior: 'auto' });
                }
              }, { passive: true });



              // ═══════════════════════════════════════════════════════════════
              // LAYER 9: Aggressive ad-state poller (50ms)
              // Instant skip, seek-to-end, and button click
              // ═══════════════════════════════════════════════════════════════
              const skipTerms = ['Skip','Omitir','Passer','Pular','Ignorar',
                'Überspringen','Пропустить','تخطي','跳过','スキップ',
                '건너뛰기','छोड़ें','தவிர்','এড়িয়ে যান','Atla','Lewati','Bỏ qua'];

              setInterval(function() {
                try {
                  if (!isYT()) return;
                  const player = document.querySelector('.html5-video-player');
                  const video = document.querySelector('video');
                  if (!player || !video) return;

                  const isAd = player.classList.contains('ad-showing') ||
                               player.classList.contains('ad-interrupting') ||
                               player.classList.contains('ytp-ad-playing') ||
                               document.querySelector('.ytp-ad-player-overlay') !== null ||
                               document.querySelector('.ytp-ad-player-overlay-layout') !== null ||
                               document.querySelector('.ad-showing') !== null;

                  if (isAd) {
                    // Instant neutralize: mute + max speed + seek to end
                    video.muted = true;
                    video.playbackRate = 16;
                    if (video.paused) {
                      video.play().catch(function() {});
                    }
                    if (video.duration && isFinite(video.duration) && video.duration > 0.2) {
                      video.currentTime = video.duration - 0.01;
                    }

                    // Click ALL possible skip buttons
                    document.querySelectorAll(
                      '.ytp-ad-skip-button, .ytp-skip-ad-button, .ytp-ad-skip-button-modern, ' +
                      'button.ytp-ad-skip-button-modern, .ytp-ad-skip-button-slot, ' +
                      '[class*="ytp-ad-skip"], .ytp-ad-overlay-close-button, ' +
                      '.ytp-ad-survey button, .ytp-ad-feedback-dialog-close-button'
                    ).forEach(function(b) { try { b.click(); } catch(e) {} });

                    // Scan ALL buttons for skip text
                    const allBtns = document.querySelectorAll('button, [role="button"], .ytp-ad-button');
                    allBtns.forEach(function(btn) {
                      const txt = (btn.innerText || btn.textContent || '').trim();
                      if (txt.length > 0 && txt.length < 30) {
                        const isSkip = skipTerms.some(function(t) { return txt.includes(t); });
                        if (isSkip) {
                          try { btn.click(); } catch(e) {}
                        }
                      }
                    });

                    // Try player API skip
                    try {
                      if (typeof player.skipAd === 'function') player.skipAd();
                      if (typeof player.cancelPlayback === 'function') player.cancelPlayback();
                      const api = document.getElementById('movie_player');
                      if (api) {
                        if (typeof api.skipAd === 'function') api.skipAd();
                        if (typeof api.cancelPlayback === 'function') api.cancelPlayback();
                        if (typeof api.getAdState === 'function' && api.getAdState() !== 0) {
                          if (typeof api.finishAd === 'function') api.finishAd();
                        }
                      }
                    } catch(e) {}
                  }

                  // ═══════════════════════════════════════════════════════════
                  // LAYER 10: YouTube Shorts ad swiper
                  // ═══════════════════════════════════════════════════════════
                  const activeShort = document.querySelector('ytd-reel-video-renderer[is-active]');
                  if (activeShort) {
                    const shortAd = activeShort.querySelector(
                      '.ytd-ad-slot-renderer, ytd-ad-slot-renderer, [class*="ytd-ad-slot"], ' +
                      'ytd-reel-player-overlay-renderer [class*="ad-"]'
                    );
                    if (shortAd) {
                      document.querySelector('ytd-shorts')?.focus();
                      window.dispatchEvent(new KeyboardEvent('keydown', {
                        key: 'ArrowDown', code: 'ArrowDown',
                        keyCode: 40, which: 40, bubbles: true
                      }));
                    }
                  }
                } catch (e) {}
              }, 50);

            } catch (e) {}
          } catch (e) {}
        })();
      ''');

      tab.urlSubscription = tab.controller!.url.listen((url) {
        if (!mounted) return;
        setState(() {
          tab.currentUrl = url;
          tab.addressController.text = url;
          tab._navCount++;
        });
        _addHistoryEntry(tab.title, url);
        _saveOpenTabs();
      });

      tab.titleSubscription = tab.controller!.title.listen((title) {
        if (!mounted) return;
        setState(() {
          if (title.isNotEmpty) {
            tab.title = title;
          }
        });
      });

      tab.loadingSubscription = tab.controller!.loadingState.listen((state) {
        if (!mounted) return;
        setState(() {
          tab.loading = (state == LoadingState.loading);
        });
      });

      tab.fullscreenSubscription = tab.controller!.containsFullScreenElementChanged.listen((isFull) {
        if (!mounted) return;
        setState(() {
          tab.isFullscreen = isFull;
          if (_tabs.indexOf(tab) == _activeTabIndex) {
            AppStateService().isBrowserFullscreen.value = isFull;
          }
        });
      });

      await tab.controller!.loadUrl(tab.currentUrl);
      tab.isInitialized = true;
      tab.initializationFailed = false;
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint("Failed to initialize WebView2: $e");
      setState(() {
        tab.initializationFailed = true;
      });
    }
  }

  void _navigateTabTo(BrowserTab tab, String destination) async {
    if (destination.trim().isEmpty) return;

    if (destination.trim().toLowerCase() == 'swap') {
      if (widget.onSwap != null) {
        widget.onSwap!();
        return;
      }
    }

    if (destination == 'action:dashboard') {
      if (widget.onSwap != null) {
        widget.onSwap!();
      }
      AppStateService().setTab('dashboard');
      return;
    }

    final parsedUrl = _parseUrlOrSearch(destination);
    
    setState(() {
      tab.currentUrl = parsedUrl;
      tab.addressController.text = parsedUrl;
      if (parsedUrl != 'about:newtab') {
        tab.title = 'Loading...';
      }
    });
    _saveOpenTabs();

    if (tab.controller == null || !tab.isInitialized) {
      await _initTab(tab);
    } else {
      await tab.controller!.loadUrl(parsedUrl);
    }
  }

  String _parseUrlOrSearch(String input) {
    String text = input.trim();
    if (text.isEmpty) return 'about:newtab';
    if (text == 'about:newtab') return text;

    final urlRegExp = RegExp(
      r'^(https?:\/\/)?(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$'
    );
    
    if (urlRegExp.hasMatch(text)) {
      if (!text.startsWith('http://') && !text.startsWith('https://')) {
        return 'https://$text';
      }
      return text;
    }
    
    return 'https://www.google.com/search?q=${Uri.encodeComponent(text)}';
  }

  void _goBack(BrowserTab tab) async {
    if (tab.controller != null && tab.isInitialized) {
      await tab.controller!.goBack();
    }
  }

  void _goForward(BrowserTab tab) async {
    if (tab.controller != null && tab.isInitialized) {
      await tab.controller!.goForward();
    }
  }

  void _reload(BrowserTab tab) async {
    if (tab.controller != null) {
      await tab.controller!.reload();
    }
  }

  void _goHome(BrowserTab tab) {
    setState(() {
      tab.currentUrl = 'about:newtab';
      tab.addressController.text = '';
      tab.title = 'New Tab';
    });
    if (tab.controller != null && tab.isInitialized) {
      tab.controller!.loadUrl('about:blank');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_tabs.isNotEmpty && _activeTabIndex >= 0 && _activeTabIndex < _tabs.length) {
      AppStateService().activeWebviewController = _tabs[_activeTabIndex].controller;
    } else {
      AppStateService().activeWebviewController = null;
    }

    if (_tabs.isEmpty) {
      return Center(child: CircularProgressIndicator(color: DuebitsColors.greenPri));
    }

    final activeTab = _tabs[_activeTabIndex];

    return ValueListenableBuilder<bool>(
      valueListenable: AppStateService().isBrowserFullscreen,
      builder: (context, isFullscreen, _) {
        return Scaffold(
          backgroundColor: DuebitsColors.bgVoid,
          body: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    if (!isFullscreen) ...[
                      // Premium Tab Bar
                      _buildTabsBar(),
                      Divider(color: DuebitsColors.border, height: 1),
                      
                      // Browser Controls / Address bar
                      _buildControlsBar(activeTab),
                      Divider(color: DuebitsColors.border, height: 1),
                    ],

                    // Main Webview area / about:newtab Start Page
                    Expanded(
                      child: Stack(
                        children: [
                          Padding(
                            padding: EdgeInsets.only(
                              top: (!isFullscreen && _showSuggestionsDropdown && _suggestions.isNotEmpty)
                                  ? 250.0
                                  : 0.0,
                            ),
                            child: _buildMainBody(activeTab),
                          ),
                          
                          // Floating Autocomplete suggestions dropdown
                          if (!isFullscreen && _showSuggestionsDropdown && _suggestions.isNotEmpty)
                            Positioned(
                              left: 264,
                              right: 16,
                              top: 0,
                              child: _buildSuggestionsDropdown(activeTab),
                            ),
                          
                          // Overlay panels
                          if (!isFullscreen && _showBookmarksPanel) _buildSidePanel('Bookmarks', _bookmarks, true, activeTab),
                          if (!isFullscreen && _showHistoryPanel) _buildSidePanel('History', _history, false, activeTab),

                          // Floating button to exit fullscreen
                          if (isFullscreen)
                            Positioned(
                              right: 20,
                              top: 20,
                              child: _buildFloatingExitFullscreenButton(activeTab),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }
    );
  }

  Widget _buildFloatingExitFullscreenButton(BrowserTab tab) {
    return _FloatingExitButton(
      onTap: () {
        AppStateService().isBrowserFullscreen.value = false;
        setState(() {
          tab.isFullscreen = false;
        });
      },
    );
  }

  Widget _buildTabsBar() {
    return Container(
      color: DuebitsColors.bgSidebar,
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ...List.generate(_tabs.length, (index) {
                      final tab = _tabs[index];
                      final isActive = index == _activeTabIndex;
                      return _buildTabWidget(tab, index, isActive);
                    }),
                    // Add tab button immediately next to the tabs
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6, left: 4),
                      child: Tooltip(
                        message: 'New Tab',
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _addNewTab(),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              child: Icon(
                                Icons.add_rounded,
                                color: DuebitsColors.textSecondary,
                                size: 16,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // History panel toggle
          IconButton(
            icon: Icon(Icons.history_rounded, 
              color: _showHistoryPanel ? DuebitsColors.greenPri : DuebitsColors.textSecondary, 
              size: 20
            ),
            tooltip: 'History',
            splashRadius: 18,
            onPressed: () {
              setState(() {
                _showHistoryPanel = !_showHistoryPanel;
                _showBookmarksPanel = false;
              });
            },
          ),
          // Bookmarks panel toggle
          IconButton(
            icon: Icon(Icons.star_outline_rounded, 
              color: _showBookmarksPanel ? DuebitsColors.greenPri : DuebitsColors.textSecondary, 
              size: 20
            ),
            tooltip: 'Bookmarks',
            splashRadius: 18,
            onPressed: () {
              setState(() {
                _showBookmarksPanel = !_showBookmarksPanel;
                _showHistoryPanel = false;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTabWidget(BrowserTab tab, int index, bool isActive) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _activeTabIndex = index;
            _showHistoryPanel = false;
            _showBookmarksPanel = false;
          });
          AppStateService().isBrowserFullscreen.value = tab.isFullscreen;
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            // Green active indicator at top
            Container(
              width: 160,
              height: 2,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: isActive ? DuebitsColors.greenPri : Colors.transparent,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                ),
              ),
            ),
            // Tab body
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.only(right: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              width: 160,
              decoration: BoxDecoration(
                color: isActive ? DuebitsColors.bgSurface : Colors.transparent,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  topRight: Radius.circular(8),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    tab.currentUrl == 'about:newtab' ? Icons.public_rounded : Icons.web_asset_rounded,
                    size: 14,
                    color: isActive ? DuebitsColors.greenPri : DuebitsColors.textMuted,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tab.title,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                        color: isActive ? DuebitsColors.textPrimary : DuebitsColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(width: 4),
                  // Close Tab
                  GestureDetector(
                    onTap: () => _closeTab(index),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.close_rounded,
                        size: 12,
                        color: isActive ? DuebitsColors.textSecondary : DuebitsColors.textDim,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsBar(BrowserTab tab) {
    final isBookmarked = _isBookmarked(tab.currentUrl);
    return Container(
      color: DuebitsColors.bgVoid,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Navigation controls
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
            color: (tab._navCount > 1) ? DuebitsColors.textPrimary : DuebitsColors.textDim,
            tooltip: 'Go Back',
            onPressed: (tab._navCount > 1) ? () => _goBack(tab) : null,
          ),
          IconButton(
            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            color: DuebitsColors.textPrimary,
            tooltip: 'Go Forward',
            onPressed: () => _goForward(tab),
          ),
          IconButton(
            icon: Icon(tab.loading ? Icons.close_rounded : Icons.refresh_rounded, size: 18),
            color: DuebitsColors.textPrimary,
            tooltip: tab.loading ? 'Stop loading' : 'Reload page',
            onPressed: () {
              _reload(tab);
            },
          ),
          IconButton(
            icon: const Icon(Icons.home_rounded, size: 18),
            color: DuebitsColors.textPrimary,
            tooltip: 'Home page',
            onPressed: () => _goHome(tab),
          ),
          IconButton(
            icon: Icon(
              AppStateService().isBrowserFullscreen.value 
                  ? Icons.fullscreen_exit_rounded 
                  : Icons.fullscreen_rounded, 
              size: 20
            ),
            color: DuebitsColors.textPrimary,
            tooltip: AppStateService().isBrowserFullscreen.value ? 'Exit Fullscreen' : 'Fullscreen Tab',
            onPressed: () {
              final nextVal = !AppStateService().isBrowserFullscreen.value;
              AppStateService().isBrowserFullscreen.value = nextVal;
              setState(() {
                tab.isFullscreen = nextVal;
              });
            },
          ),
          if (widget.onSwap != null)
            IconButton(
              icon: const Icon(Icons.swap_horiz_rounded, size: 18),
              color: DuebitsColors.greenPri,
              tooltip: 'Swap to Core Workspace',
              onPressed: widget.onSwap,
            ),
          const SizedBox(width: 8),

          // Address Bar
          Expanded(
            child: Container(
              height: 38,
              decoration: BoxDecoration(
                color: DuebitsColors.bgCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: DuebitsColors.border),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  Icon(
                    tab.currentUrl.startsWith('https://') 
                        ? Icons.lock_outline_rounded 
                        : Icons.info_outline_rounded,
                    size: 14,
                    color: tab.currentUrl.startsWith('https://') ? DuebitsColors.greenPri : DuebitsColors.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: tab.addressController,
                      focusNode: _addressBarFocusNode,
                      style: TextStyle(color: DuebitsColors.textPrimary, fontSize: 13),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        hintText: 'Search or type URL',
                        hintStyle: TextStyle(color: DuebitsColors.textMuted),
                        contentPadding: EdgeInsets.symmetric(vertical: 10),
                      ),
                      onChanged: _onAddressChanged,
                      onSubmitted: (val) {
                        _navigateTabTo(tab, val);
                        setState(() {
                          _showSuggestionsDropdown = false;
                        });
                      },
                    ),
                  ),
                  if (tab.loading)
                    Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: DuebitsColors.greenPri),
                      ),
                    ),
                  // Bookmark toggle
                  IconButton(
                    icon: Icon(
                      isBookmarked ? Icons.star_rounded : Icons.star_outline_rounded,
                      size: 18,
                      color: isBookmarked ? Colors.amber : DuebitsColors.textMuted,
                    ),
                    tooltip: isBookmarked ? 'Remove Bookmark' : 'Add Bookmark',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _addBookmark(tab.title, tab.currentUrl),
                  ),
                  const SizedBox(width: 12),
                  // Shield / Cache clear menu
                  IconButton(
                    icon: Icon(
                      Icons.shield_outlined,
                      size: 18,
                      color: tab.currentUrl.contains('youtube.com') ? const Color(0xFFFB923C) : DuebitsColors.textMuted,
                    ),
                    tooltip: 'Brave Shield & Cache Options',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _showShieldMenu(context, tab),
                  ),
                  const SizedBox(width: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showShieldMenu(BuildContext context, BrowserTab tab) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
              child: Container(
                width: 330,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: DuebitsColors.bgSidebar,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: DuebitsColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.6),
                      blurRadius: 24,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.shield_rounded, color: Color(0xFFFB923C), size: 24),
                        const SizedBox(width: 10),
                        Text(
                          'Duebits Brave Shield',
                          style: TextStyle(
                            color: DuebitsColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          color: DuebitsColors.textMuted,
                          onPressed: () => Navigator.of(context).pop(),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: DuebitsColors.bgCard,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: DuebitsColors.border),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline_rounded, color: DuebitsColors.greenPri, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Shields UP for this site',
                                  style: TextStyle(
                                    color: DuebitsColors.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Ads & Trackers blocked aggressively',
                                  style: TextStyle(
                                    color: DuebitsColors.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Divider(color: DuebitsColors.border, height: 1),
                    const SizedBox(height: 16),
                    Text(
                      'BROWSER CACHE & CLEANING',
                      style: TextStyle(
                        color: DuebitsColors.textMuted,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    // Clear Cache Only Button
                    _buildShieldOptionButton(
                      icon: Icons.cleaning_services_rounded,
                      title: 'Clear Cache & Force Reload',
                      subtitle: 'Fixes broken video pages / adblock warnings',
                      color: DuebitsColors.greenPri,
                      onTap: () async {
                        Navigator.of(context).pop();
                        if (tab.controller != null) {
                          await tab.controller!.clearCache();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Browser cache cleared successfully! Reloading...'),
                              backgroundColor: DuebitsColors.greenPri,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                          await tab.controller!.reload();
                        }
                      },
                    ),
                    const SizedBox(height: 10),

                    // Clear Cache & Cookies (Full reset)
                    _buildShieldOptionButton(
                      icon: Icons.delete_sweep_rounded,
                      title: 'Clear Cache & Cookies',
                      subtitle: 'Completely resets site state (Requires log in again)',
                      color: DuebitsColors.rose,
                      onTap: () async {
                        Navigator.of(context).pop();
                        if (tab.controller != null) {
                          await tab.controller!.clearCache();
                          await tab.controller!.clearCookies();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('Browser cache & cookies cleared! Site reset complete.'),
                              backgroundColor: DuebitsColors.rose,
                              duration: const Duration(seconds: 2),
                            ),
                          );
                          await tab.controller!.reload();
                        }
                      },
                    ),
                    const SizedBox(height: 10),

                    // Disable Cache toggle (setCacheDisabled)
                    _buildShieldToggleOption(
                      icon: Icons.layers_clear_rounded,
                      title: 'Disable Cache entirely',
                      subtitle: 'Prevents browser from caching any detection state',
                      value: tab.isCacheDisabled,
                      onChanged: (bool val) async {
                        setStateDialog(() {
                          tab.isCacheDisabled = val;
                        });
                        setState(() {
                          tab.isCacheDisabled = val;
                        });
                        if (tab.controller != null) {
                          await tab.controller!.setCacheDisabled(val);
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  Widget _buildShieldOptionButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: DuebitsColors.bgCard,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: DuebitsColors.border),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: DuebitsColors.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: DuebitsColors.textMuted,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, color: DuebitsColors.textDim, size: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShieldToggleOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DuebitsColors.bgCard,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: DuebitsColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: DuebitsColors.textSecondary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: DuebitsColors.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: DuebitsColors.textMuted,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeColor: DuebitsColors.greenPri,
            activeTrackColor: DuebitsColors.greenPri.withOpacity(0.25),
            inactiveThumbColor: DuebitsColors.textMuted,
            inactiveTrackColor: DuebitsColors.border,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  // Favicon color based on URL domain
  Color _getBookmarkAccentColor(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('google')) return const Color(0xFF4285F4);
    if (lower.contains('github')) return const Color(0xFFF0F0F0);
    if (lower.contains('youtube')) return const Color(0xFFFF0000);
    if (lower.contains('stackoverflow') || lower.contains('stack')) return const Color(0xFFF48024);
    if (lower.contains('chatgpt') || lower.contains('openai')) return const Color(0xFF10A37F);
    if (lower.contains('twitter') || lower.contains('x.com')) return const Color(0xFF1DA1F2);
    if (lower.contains('reddit')) return const Color(0xFFFF4500);
    if (lower.contains('linkedin')) return const Color(0xFF0A66C2);
    return DuebitsColors.greenPri;
  }

  Widget _buildBookmarksQuickBar(BrowserTab tab) {
    if (_bookmarks.isEmpty) return const SizedBox.shrink();
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: DuebitsColors.bgSidebar,
        border: Border(
          bottom: BorderSide(color: DuebitsColors.border, width: 0.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Align(
        alignment: Alignment.centerRight,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: _bookmarks.map((bookmark) {
              final accent = _getBookmarkAccentColor(bookmark['url'] ?? '');
              return _BookmarkChip(
                title: bookmark['title'] ?? '',
                accentColor: accent,
                onTap: () => _navigateTabTo(tab, bookmark['url'] ?? ''),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildMainBody(BrowserTab tab) {
    if (tab.currentUrl == 'about:newtab') {
      return _buildNewTabPage(tab);
    }

    if (tab.initializationFailed) {
      return _buildErrorState(tab);
    }

    if (!tab.isInitialized || tab.controller == null) {
      return Center(
        child: CircularProgressIndicator(color: DuebitsColors.greenPri),
      );
    }

    return Listener(
      onPointerSignal: (pointerSignal) {
        if (pointerSignal is PointerScrollEvent) {
          final localPos = pointerSignal.localPosition;
          final delta = pointerSignal.scrollDelta;
          tab.controller?.executeScript(
            'if (typeof window.__dbScroll === "function") window.__dbScroll(${localPos.dx}, ${localPos.dy}, ${delta.dx}, ${delta.dy});'
          );
        }
      },
      onPointerPanZoomUpdate: (event) {
        final localPos = event.localPosition;
        final delta = event.panDelta;
        tab.controller?.executeScript(
          'if (typeof window.__dbScroll === "function") window.__dbScroll(${localPos.dx}, ${localPos.dy}, ${-delta.dx}, ${-delta.dy});'
        );
      },
      child: Webview(
        tab.controller!,
        permissionRequested: (url, kind, isUserInitiated) =>
            WebviewPermissionDecision.allow,
      ),
    );
  }

  Widget _buildNewTabPage(BrowserTab tab) {
    final searchController = TextEditingController();
    return Container(
      color: DuebitsColors.bgVoid,
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Subtle title
              Text(
                'DUEBITS CHROMIUM',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 4,
                  color: DuebitsColors.textMuted,
                ),
              ),
              const SizedBox(height: 32),

              // Search bar — the only interactive element
              Container(
                height: 52,
                decoration: BoxDecoration(
                  color: DuebitsColors.bgCard,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: DuebitsColors.border,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.25),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 20),
                    Icon(Icons.search_rounded, color: DuebitsColors.textMuted, size: 22),
                    const SizedBox(width: 14),
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        style: TextStyle(color: DuebitsColors.textPrimary, fontSize: 15),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Search Google or type a web address...',
                          hintStyle: TextStyle(color: DuebitsColors.textMuted),
                        ),
                        onSubmitted: (val) => _navigateTabTo(tab, val),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.arrow_forward_rounded, color: DuebitsColors.greenPri),
                      onPressed: () => _navigateTabTo(tab, searchController.text),
                    ),
                    const SizedBox(width: 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpeedDialsGrid(BrowserTab tab) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 6,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.1,
          ),
          itemCount: _speedDials.length,
          itemBuilder: (context, idx) {
            final item = _speedDials[idx];
            return _buildSpeedDialCard(item, tab);
          },
        );
      },
    );
  }

  Widget _buildSpeedDialCard(SpeedDialItem item, BrowserTab tab) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => _navigateTabTo(tab, item.url),
        child: Container(
          decoration: BoxDecoration(
            color: DuebitsColors.bgCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: DuebitsColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: item.color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(item.icon, color: item.color, size: 24),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                item.title,
                style: TextStyle(
                  color: DuebitsColors.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSidePanel(String title, List<Map<String, String>> items, bool isBookmarks, BrowserTab activeTab) {
    return Positioned(
      right: 0,
      top: 0,
      bottom: 0,
      child: Container(
        width: 320,
        decoration: BoxDecoration(
          color: DuebitsColors.bgSidebar,
          border: Border(left: BorderSide(color: DuebitsColors.border)),
        ),
        child: Column(
          children: [
            // Panel header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    isBookmarks ? Icons.star_rounded : Icons.history_rounded, 
                    color: DuebitsColors.greenPri, 
                    size: 18
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      color: DuebitsColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (!isBookmarks && items.isNotEmpty)
                    TextButton(
                      onPressed: _clearHistory,
                      child: Text('Clear', style: TextStyle(color: DuebitsColors.rose, fontSize: 12)),
                    ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    color: DuebitsColors.textMuted,
                    onPressed: () {
                      setState(() {
                        _showBookmarksPanel = false;
                        _showHistoryPanel = false;
                      });
                    },
                  ),
                ],
              ),
            ),
            Divider(color: DuebitsColors.border, height: 1),
            // Panel list
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        'No items found',
                        style: TextStyle(color: DuebitsColors.textMuted, fontSize: 13),
                      ),
                    )
                  : ListView.builder(
                      itemCount: items.length,
                      itemBuilder: (context, idx) {
                        final item = items[idx];
                        return ListTile(
                          dense: true,
                          title: Text(
                            item['title'] ?? '',
                            style: TextStyle(color: DuebitsColors.textPrimary, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            item['url'] ?? '',
                            style: TextStyle(color: DuebitsColors.textMuted, fontSize: 11),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: isBookmarks
                              ? IconButton(
                                  icon: Icon(Icons.delete_outline_rounded, size: 16, color: DuebitsColors.rose),
                                  onPressed: () {
                                    setState(() {
                                      _bookmarks.removeAt(idx);
                                    });
                                    _saveBookmarks();
                                  },
                                )
                              : Text(
                                  item['time'] ?? '',
                                  style: TextStyle(color: DuebitsColors.textDim, fontSize: 10),
                                ),
                          onTap: () {
                            _navigateTabTo(activeTab, item['url'] ?? '');
                            setState(() {
                              _showBookmarksPanel = false;
                              _showHistoryPanel = false;
                            });
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BrowserTab tab) {
    return Container(
      color: DuebitsColors.bgVoid,
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 450),
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: DuebitsColors.roseSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  color: DuebitsColors.rose,
                  size: 40,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'WebView2 Initialization Failed',
                style: TextStyle(
                  color: DuebitsColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Duebits requires Microsoft Edge WebView2 runtime to run the Chromium sandbox browser inside the application.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: DuebitsColors.textSecondary,
                  fontSize: 13.5,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Download WebView2 Runtime'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: DuebitsColors.greenPri,
                  foregroundColor: DuebitsColors.bgVoid,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () async {
                  final url = Uri.parse('https://developer.microsoft.com/microsoft-edge/webview2/');
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url, mode: LaunchMode.externalApplication);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => _initTab(tab),
                child: Text('Retry Connection', style: TextStyle(color: DuebitsColors.greenPri)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Premium Bookmark Chip with hover glow and colored favicon dot
class _BookmarkChip extends StatefulWidget {
  final String title;
  final Color accentColor;
  final VoidCallback onTap;

  const _BookmarkChip({
    required this.title,
    required this.accentColor,
    required this.onTap,
  });

  @override
  State<_BookmarkChip> createState() => _BookmarkChipState();
}

class _BookmarkChipState extends State<_BookmarkChip> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
            decoration: BoxDecoration(
              color: _hovered
                  ? widget.accentColor.withValues(alpha: 0.08)
                  : DuebitsColors.bgCard,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _hovered
                    ? widget.accentColor.withValues(alpha: 0.35)
                    : DuebitsColors.border,
                width: 1,
              ),
              boxShadow: _hovered
                  ? [
                      BoxShadow(
                        color: widget.accentColor.withValues(alpha: 0.12),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : [],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Colored favicon dot
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: widget.accentColor,
                    shape: BoxShape.circle,
                    boxShadow: _hovered
                        ? [
                            BoxShadow(
                              color: widget.accentColor.withValues(alpha: 0.5),
                              blurRadius: 6,
                            ),
                          ]
                        : [],
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  widget.title,
                  style: TextStyle(
                    color: _hovered
                        ? DuebitsColors.textPrimary
                        : DuebitsColors.textSecondary,
                    fontSize: 11.5,
                    fontWeight: _hovered ? FontWeight.w500 : FontWeight.w400,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingExitButton extends StatefulWidget {
  final VoidCallback onTap;
  const _FloatingExitButton({required this.onTap});

  @override
  State<_FloatingExitButton> createState() => _FloatingExitButtonState();
}

class _FloatingExitButtonState extends State<_FloatingExitButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: _hovered ? 0.95 : 0.4,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.7),
              shape: BoxShape.circle,
              border: Border.all(
                color: _hovered ? DuebitsColors.greenPri : Colors.white24,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.5),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Icon(
              Icons.fullscreen_exit_rounded,
              color: _hovered ? DuebitsColors.greenPri : Colors.white,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}
