import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'package:design/design.dart';
import 'package:playback/playback.dart';
import 'package:scoped/scoped.dart';

import 'features/add/add_page.dart';
import 'features/home/home_page.dart';
import 'features/library/library_page.dart';
import 'features/player/mini_player.dart';
import 'features/playlists/playlists_page.dart';
import 'features/search/search_page.dart';

/// Indici delle tab della barra in basso.
abstract final class Tabs {
  static const home = 0;
  static const search = 1;
  static const add = 2;
  static const library = 3;
  static const playlists = 4;
}

/// Scheletro dell'app: le cinque tab e, sopra il contenuto, due pillole
/// galleggianti: il player e la navigazione.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  /// Tab selezionata (vedi [Tabs]).
  final _tab = ValueNotifier(Tabs.home);
  PlayerController? _player;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_player != null) return;
    _player = Scoped.of<PlayerController>(context)..addListener(_showPlayerError);
  }

  @override
  void dispose() {
    _player?.removeListener(_showPlayerError);
    _tab.dispose();
    super.dispose();
  }

  void _open(int tab) => _tab.value = tab;

  void _showPlayerError() {
    final player = _player!;
    final message = player.error;
    if (message == null) return;
    player.error = null;
    toast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: _tab,
      builder: (context, index, _) => ScrollResponsiveNavigation(
        builder: (context, progress, expand) => Scaffold(
          // Il contenuto scorre dietro le pillole; le pagine leggono lo spazio
          // da lasciare in fondo da MediaQuery (vedi ScrollEnd).
          extendBody: true,
          body: IndexedStack(
            index: index,
            children: [
              HomePage(
                onAdd: () => _open(Tabs.add),
                onSearch: () => _open(Tabs.search),
                onLibrary: () => _open(Tabs.library),
              ),
              const SearchPage(),
              const AddPage(),
              LibraryPage(onAdd: () => _open(Tabs.add)),
              const PlaylistsPage(),
            ],
          ),
          bottomNavigationBar: FloatingBars(
            child: ListenableBuilder(
              listenable: Listenable.merge([progress, _player!]),
              builder: (context, _) => NavigationChrome(
                progress: progress.value,
                index: index,
                onSelect: _open,
                onExpand: expand,
                player: _player!.current == null
                    ? null
                    : MiniPlayer(gap: 0, collapse: progress.value),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Segue lo scroll principale; la transizione si può invertire in ogni punto.
class ScrollResponsiveNavigation extends StatefulWidget {
  const ScrollResponsiveNavigation({super.key, required this.builder});
  final Widget Function(BuildContext context, Animation<double> progress, VoidCallback expand) builder;

  @override
  State<ScrollResponsiveNavigation> createState() => _ScrollResponsiveNavigationState();
}

class _ScrollResponsiveNavigationState extends State<ScrollResponsiveNavigation>
    with SingleTickerProviderStateMixin {
  static const _travelToCompact = 120.0;
  late final AnimationController _progress = AnimationController(vsync: this);
  double _reducedProgress = 0;
  bool _scrolling = false;
  bool _suppressUntilEnd = false;

  void _settle(double target) {
    _reducedProgress = target;
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = target;
    } else {
      _progress.animateTo(target, duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic);
    }
  }

  void _expand() {
    _suppressUntilEnd = _scrolling;
    _settle(0);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) return false;
    if (notification is ScrollStartNotification) {
      _scrolling = true;
      _suppressUntilEnd = false;
      _progress.stop();
    } else if (notification is ScrollEndNotification) {
      _scrolling = false;
      if (!_suppressUntilEnd) _settle(_progress.value >= .5 ? 1 : 0);
      _suppressUntilEnd = false;
    } else if (notification is ScrollUpdateNotification && !_suppressUntilEnd) {
      final delta = notification.scrollDelta ?? 0;
      if (notification.metrics.pixels <= 0) {
        _reducedProgress = 0;
        _progress.value = 0;
      } else if (delta != 0) {
        final reduced = MediaQuery.disableAnimationsOf(context);
        final current = reduced ? _reducedProgress : _progress.value;
        final next = (current + delta / _travelToCompact).clamp(0.0, 1.0);
        _reducedProgress = next;
        _progress.value = reduced ? (next >= .5 ? 1 : 0) : next;
      }
    }
    return false;
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: widget.builder(context, _progress, _expand),
      );
}

/// Un solo player e una sola superficie di navigazione cambiano geometria insieme.
class NavigationChrome extends StatelessWidget {
  const NavigationChrome({super.key, required this.progress, required this.index,
    required this.onSelect, required this.onExpand, this.player});

  final double progress;
  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onExpand;
  final Widget? player;

  @override
  Widget build(BuildContext context) {
    final t = progress.clamp(0.0, 1.0);
    final hasTrack = player != null;
    const barHeight = MiniPlayer.expandedHeight;
    const compactHeight = MiniPlayer.compactHeight;
    const barTop = 10.0;
    const playerGap = 18.0;
    final expandedHeight = hasTrack ? barHeight + playerGap + barHeight : barHeight + barTop;
    final height = lerpDouble(expandedHeight, compactHeight, t)!;
    final navigationOpacity = (1 - t / .65).clamp(0.0, 1.0);
    final compactOpacity = ((t - .35) / .65).clamp(0.0, 1.0);
    void showEnvironment() => toast(context, 'Musica è l’unico ambiente disponibile');

    return LayoutBuilder(builder: (context, constraints) {
      final width = constraints.maxWidth;
      final sideInset = ((width - 100) / 2).clamp(0.0, 60.0);
      return SizedBox(height: height, child: Stack(clipBehavior: Clip.none, children: [
        Positioned(
          key: const ValueKey('navigation-surface'),
          right: 0,
          bottom: 0,
          width: lerpDouble(width, 52, t),
          height: lerpDouble(barHeight, compactHeight, t),
          child: const FloatingPill(child: SizedBox.expand()),
        ),
        Positioned(left: 0, right: 0, bottom: 0, height: barHeight + barTop,
          child: IgnorePointer(
            ignoring: t >= .5,
            child: ExcludeSemantics(
              excluding: t >= .5,
              child: Opacity(opacity: navigationOpacity,
                child: AppNavigationBar(index: index, onSelect: onSelect, showSurface: false)),
            ),
          ),
        ),
        if (hasTrack) ...[
          Positioned(
            key: const ValueKey('mini-player-transition'),
            left: sideInset * t,
            right: sideInset * t,
            bottom: lerpDouble(barHeight + playerGap, 0, t),
            height: lerpDouble(barHeight, compactHeight, t),
            child: player!,
          ),
          Positioned(left: 0, bottom: 0, width: 52, height: 52,
            child: IgnorePointer(
              ignoring: t < .5,
              child: ExcludeSemantics(
                excluding: t < .5,
                child: Opacity(opacity: compactOpacity,
                  child: Transform.scale(scale: lerpDouble(.75, 1, t),
                    child: _GlassAction(
                      key: const ValueKey('environment-action'),
                      icon: Icons.graphic_eq_rounded,
                      label: 'Ambiente attuale: Musica',
                      onTap: showEnvironment,
                      onLongPress: showEnvironment,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        Positioned(right: 0, bottom: 0, width: 52, height: 52,
          child: IgnorePointer(
            ignoring: t < .5,
            child: ExcludeSemantics(
              excluding: t < .5,
              child: Opacity(opacity: compactOpacity,
                child: _GlassAction(icon: Icons.grid_view_rounded,
                  label: 'Apri navigazione', onTap: onExpand, showSurface: false)),
            ),
          ),
        ),
      ]));
    });
  }
}

class _GlassAction extends StatelessWidget {
  const _GlassAction({super.key, required this.icon, required this.label, required this.onTap,
    this.onLongPress, this.showSurface = true});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool showSurface;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: label,
        child: Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: _surface(InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            customBorder: const CircleBorder(),
            child: SizedBox.square(dimension: 52, child: Icon(icon, size: 24, color: context.palette.text)),
          )),
        ),
      );

  Widget _surface(Widget child) => showSurface
      ? FloatingPill(child: child)
      : Material(type: MaterialType.transparency, child: child);
}

/// Barra condivisa: un unico indicatore collega tutte le destinazioni.
class AppNavigationBar extends StatelessWidget {
  const AppNavigationBar({super.key, required this.index, required this.onSelect, this.showSurface = true});

  final int index;
  final ValueChanged<int> onSelect;
  final bool showSurface;

  @override
  Widget build(BuildContext context) {
    Widget item(int tab, String label, IconData icon, IconData selectedIcon, double size) =>
        SizedBox(
          width: size,
          height: 48,
          child: _NavItem(
            label: label,
            icon: index == tab ? selectedIcon : icon,
            selected: index == tab,
            onTap: () => onSelect(tab),
          ),
        );

    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 400);
    final isAdd = index == Tabs.add;
    return SizedBox(
      width: double.infinity,
      height: MiniPlayer.expandedHeight + 10,
      child: LayoutBuilder(builder: (context, constraints) {
        // Compromesso tra i precedenti margini da 4 e 10, uguale sui lati esterni.
        const inset = 7.0;
        const barTop = 10.0;
        const barHeight = MiniPlayer.expandedHeight;
        const addSize = 52.0;
        final innerWidth = (constraints.maxWidth - inset * 2).clamp(0.0, double.infinity);
        final itemWidth = (innerWidth / 5 - 4).clamp(0.0, 76.0);
        final indicatorWidth = isAdd ? addSize : itemWidth;
        final indicatorHeight = isAdd ? addSize : barHeight - inset * 2;
        final center = inset + itemWidth / 2 + (innerWidth - itemWidth) / 4 * index;
        return Stack(alignment: Alignment.topCenter, children: [
          if (showSurface) const Positioned.fill(top: barTop, child: FloatingPill(child: SizedBox.expand())),
          AnimatedPositionedDirectional(
            key: const ValueKey('navigation-indicator'),
            duration: duration,
            curve: Curves.easeInOutCubic,
            start: center - indicatorWidth / 2,
            top: isAdd ? 0 : barTop + (barHeight - indicatorHeight) / 2,
            width: indicatorWidth,
            height: indicatorHeight,
            child: IgnorePointer(
              child: AnimatedContainer(
                duration: duration,
                curve: Curves.easeInOutCubic,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(isAdd ? addSize / 2 : 24),
                  color: isAdd
                      ? context.palette.accent
                      : context.palette.text.withValues(
                          alpha: Theme.of(context).brightness == Brightness.dark ? .16 : .08,
                        ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            top: barTop,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: inset, vertical: 6),
              child: Material(
                type: MaterialType.transparency,
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  item(Tabs.home, 'Home', Icons.home_outlined, Icons.home_rounded, itemWidth),
                  item(Tabs.search, 'Cerca', Icons.search_rounded, Icons.search_rounded, itemWidth),
                  SizedBox(width: itemWidth),
                  item(Tabs.library, 'Libreria', Icons.library_music_outlined, Icons.library_music_rounded, itemWidth),
                  item(Tabs.playlists, 'Playlist', Icons.queue_music_rounded, Icons.queue_music_rounded, itemWidth),
                ]),
              ),
            ),
          ),
          _AddButton(selected: isAdd, onTap: () => onSelect(Tabs.add)),
        ]);
      }),
    );
  }
}

/// L'icona e l'etichetta restano sovrapposte alla capsula mobile della tab attiva.
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.accent : p.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 27, color: color),
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ),
            ],
        ),
      ),
    );
  }
}

/// La tab "+": un tondo pieno al centro, perché è l'azione principale dell'app.
/// Rosso solo quando è la tab attiva, come ogni altra voce.
class _AddButton extends StatelessWidget {
  const _AddButton({required this.selected, required this.onTap});

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Aggiungi musica',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? Colors.transparent : p.ink,
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Icon(
              Icons.add_rounded,
              size: 28,
              color: selected ? p.onAccent : p.onInk,
            ),
          ),
        ),
      ),
    );
  }
}
