import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/duebits_theme.dart';
import '../services/desktop_ota_update_service.dart';
import 'ota_update_dialog.dart';

class _NavItem {
  final String id;
  final String label;
  final IconData icon;
  const _NavItem(this.id, this.label, this.icon);
}

const _navItems = [
  _NavItem('dashboard', 'Workspace Hub', Icons.hub_rounded),
  _NavItem('roadmap', 'Roadmap', Icons.layers_rounded),
  _NavItem('backend', 'Backend', Icons.dns_rounded),
  _NavItem('devops', 'DevOps', Icons.terminal_rounded),
  _NavItem('progress', 'Progress', Icons.bar_chart_rounded),
  _NavItem('tracking', 'Analysis', Icons.insights_rounded),
  _NavItem('youtube', 'YouTube', Icons.play_circle_fill_rounded),
];

class Sidebar extends StatefulWidget {
  final String activeTab;
  final ValueChanged<String> onTabChange;

  const Sidebar({
    super.key,
    required this.activeTab,
    required this.onTabChange,
  });

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  bool _isCollapsed = false;
  bool _toggleHovered = false;

  @override
  void initState() {
    super.initState();
    _loadCollapsedState();
  }

  Future<void> _loadCollapsedState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final collapsed = prefs.getBool('duebits_sidebar_collapsed') ?? false;
      if (mounted) {
        setState(() {
          _isCollapsed = collapsed;
        });
      }
    } catch (e) {
      // Ignore
    }
  }

  Future<void> _saveCollapsedState(bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('duebits_sidebar_collapsed', value);
    } catch (e) {
      // Ignore
    }
  }

  Widget _buildLogoIcon() {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(
          'assets/logo.png',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [DuebitsColors.greenPri, DuebitsColors.purple],
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.bolt_rounded,
                  color: DuebitsColors.bgVoid,
                  size: 22,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = _isCollapsed ? 76.0 : 240.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      width: width,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Sidebar Column
          Container(
            decoration: BoxDecoration(
              color: DuebitsColors.bgSidebar,
              border: Border(
                right: BorderSide(
                  color: DuebitsColors.border,
                  width: 1,
                ),
              ),
              gradient: _isCollapsed
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        DuebitsColors.bgSidebar,
                        DuebitsColors.bgVoid,
                      ],
                    )
                  : null,
            ),
            child: Column(
              children: [
                // Logo
                LayoutBuilder(
                  builder: (context, constraints) {
                    final bool useCollapsedPadding = _isCollapsed || constraints.maxWidth < 180;
                    final double horizPadding = useCollapsedPadding ? 0 : 24;
                    final bool showText = !_isCollapsed && constraints.maxWidth > 180;
                    return Padding(
                      padding: EdgeInsets.fromLTRB(horizPadding, 20, horizPadding, 24),
                      child: Row(
                        mainAxisAlignment: useCollapsedPadding
                            ? MainAxisAlignment.center
                            : MainAxisAlignment.start,
                        children: [
                          _buildLogoIcon(),
                          if (showText) ...[
                            const SizedBox(width: 14),
                            Text(
                              'DUEBITS',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 19,
                                letterSpacing: -0.4,
                                color: DuebitsColors.textPrimary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),

                // Nav items
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: _isCollapsed ? 12 : 16,
                    ),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          for (final item in _navItems)
                            _SidebarButton(
                              icon: item.icon,
                              label: item.label,
                              isActive: widget.activeTab == item.id,
                              onTap: () => widget.onTabChange(item.id),
                              isCollapsed: _isCollapsed,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Bottom — Updates & Settings
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: _isCollapsed ? 12 : 16,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: _isCollapsed
                            ? DuebitsColors.greenPri.withValues(alpha: 0.1)
                            : DuebitsColors.border,
                        width: 1,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 24),
                    child: Column(
                      children: [
                        ValueListenableBuilder<OtaState>(
                          valueListenable: DesktopOtaUpdateService().state,
                          builder: (context, otaState, _) {
                            final hasUpdate = otaState.status == OtaStatus.available || 
                                              otaState.status == OtaStatus.readyToInstall ||
                                              otaState.status == OtaStatus.downloading;

                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                _SidebarButton(
                                  icon: hasUpdate
                                      ? Icons.system_update_alt_rounded
                                      : Icons.update_rounded,
                                  label: hasUpdate
                                      ? 'Update (${otaState.updateInfo?.version ?? "New"})'
                                      : 'Check Updates',
                                  isActive: false,
                                  onTap: () {
                                    OtaUpdateDialog.show(context);
                                    if (!hasUpdate) {
                                      DesktopOtaUpdateService().checkForUpdates(silent: false);
                                    }
                                  },
                                  isCollapsed: _isCollapsed,
                                ),
                                if (hasUpdate)
                                  Positioned(
                                    right: _isCollapsed ? 10 : 12,
                                    top: 8,
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF97316),
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFFF97316).withOpacity(0.6),
                                            blurRadius: 6,
                                            spreadRadius: 2,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 4),
                        _SidebarButton(
                          icon: Icons.settings_rounded,
                          label: 'Settings',
                          isActive: widget.activeTab == 'settings',
                          onTap: () => widget.onTabChange('settings'),
                          isCollapsed: _isCollapsed,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Collapse Toggle Button floating on the right border
          Positioned(
            right: -14,
            top: 34, // Centered with logo
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _toggleHovered = true),
              onExit: (_) => setState(() => _toggleHovered = false),
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _isCollapsed = !_isCollapsed;
                  });
                  _saveCollapsedState(_isCollapsed);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: _toggleHovered ? DuebitsColors.greenPriSoft : DuebitsColors.bgSidebar,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _toggleHovered ? DuebitsColors.greenPri : DuebitsColors.border,
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.4),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Icon(
                      _isCollapsed
                          ? Icons.chevron_right_rounded
                          : Icons.chevron_left_rounded,
                      color: _toggleHovered ? DuebitsColors.textPrimary : DuebitsColors.greenPri,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final bool isCollapsed;

  const _SidebarButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
    required this.isCollapsed,
  });

  @override
  State<_SidebarButton> createState() => _SidebarButtonState();
}

class _SidebarButtonState extends State<_SidebarButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isActive = widget.isActive;
    final isCollapsed = widget.isCollapsed;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool useCollapsedPadding = isCollapsed || constraints.maxWidth < 180;
          final double horizPadding = useCollapsedPadding ? 12 : 18;
          final bool showText = !isCollapsed && constraints.maxWidth > 180;

          return MouseRegion(
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: GestureDetector(
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOut,
                padding: EdgeInsets.symmetric(
                  horizontal: horizPadding,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? DuebitsColors.greenPriSoft
                      : (_hovered ? const Color(0x0AFFFFFF) : Colors.transparent),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(
                      left: useCollapsedPadding ? -12 : -18,
                      top: 0,
                      bottom: 0,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: isActive
                            ? Center(
                                key: const ValueKey('active-indicator'),
                                child: Container(
                                  width: 3,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    color: DuebitsColors.greenPri,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(key: ValueKey('inactive-indicator')),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: useCollapsedPadding
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Icon(
                            widget.icon,
                            key: ValueKey('${widget.icon}_${isActive ? 'active' : 'inactive'}'),
                            size: isCollapsed ? 20 : 18,
                            color: isActive
                                ? DuebitsColors.greenPri
                                : (_hovered
                                    ? DuebitsColors.textPrimary
                                    : DuebitsColors.textSecondary),
                            shadows: const [],
                          ),
                        ),
                        if (showText) ...[
                          const SizedBox(width: 14),
                          Expanded(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: isActive
                                    ? DuebitsColors.greenPri
                                    : (_hovered
                                        ? DuebitsColors.textPrimary
                                        : DuebitsColors.textSecondary),
                              ),
                              child: Text(
                                widget.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
