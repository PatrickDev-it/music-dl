import 'package:flutter/material.dart';

import '../app_scope.dart';
import 'add_page.dart';
import 'home_page.dart';
import 'library_page.dart';
import 'mini_player.dart';
import 'playlists_page.dart';
import 'search_page.dart';
import 'theme.dart';
import 'widgets.dart';

/// Scheletro dell'app: le cinque tab e, sopra il contenuto, due pillole
/// galleggianti: il player e la navigazione.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  AppScope? _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_scope != null) return;
    _scope = AppScope.of(context)..player.addListener(_showPlayerError);
  }

  @override
  void dispose() {
    _scope?.player.removeListener(_showPlayerError);
    super.dispose();
  }

  void _showPlayerError() {
    final player = _scope!.player;
    final message = player.error;
    if (message == null) return;
    player.error = null;
    toast(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final tab = AppScope.of(context).tab;
    return ValueListenableBuilder<int>(
      valueListenable: tab,
      builder: (context, index, _) => Scaffold(
        // Il contenuto scorre dietro le pillole; le pagine leggono lo spazio
        // da lasciare in fondo da MediaQuery (vedi ScrollEnd).
        extendBody: true,
        body: IndexedStack(
          index: index,
          children: const [
            HomePage(),
            SearchPage(),
            AddPage(),
            LibraryPage(),
            PlaylistsPage(),
          ],
        ),
        bottomNavigationBar: FloatingBars(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const MiniPlayer(),
            _NavBar(index: index, onSelect: (i) => tab.value = i),
          ]),
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    Widget item(int tab, String label, IconData icon, IconData selectedIcon) => Expanded(
          child: _NavItem(
            label: label,
            icon: index == tab ? selectedIcon : icon,
            selected: index == tab,
            onTap: () => onSelect(tab),
          ),
        );

    return FloatingPill(
      child: SizedBox(
        height: 68,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Row(children: [
            item(Tabs.home, 'Home', Icons.home_outlined, Icons.home_rounded),
            item(Tabs.search, 'Cerca', Icons.search_rounded, Icons.search_rounded),
            Expanded(
              child: _AddButton(selected: index == Tabs.add, onTap: () => onSelect(Tabs.add)),
            ),
            item(Tabs.library, 'Libreria', Icons.library_music_outlined, Icons.library_music_rounded),
            item(Tabs.playlists, 'Playlist', Icons.queue_music_rounded, Icons.queue_music_rounded),
          ]),
        ),
      ),
    );
  }
}

/// Una voce della barra: la tab attiva sta in una capsula, icona e nome in rosso.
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
    final color = selected ? p.chipAccent : p.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: selected ? p.chip : Colors.transparent,
            borderRadius: BorderRadius.circular(Radii.pill),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(height: 2),
            // La barra è alta 68: con testo molto ingrandito le etichette non devono uscire.
            MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: color,
                  )),
            ),
          ]),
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
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected ? p.accent : p.ink,
          ),
          child: Material(
            type: MaterialType.transparency,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Icon(Icons.add_rounded, size: 28, color: selected ? p.onAccent : p.onInk),
            ),
          ),
        ),
      ),
    );
  }
}
