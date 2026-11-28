import 'dart:ui' show FontFeature, ImageFilter;

import 'package:flutter/material.dart';
import 'package:scoped/scoped.dart';

import 'theme.dart';

/// 3:05 oppure 1:02:03.
String formatDuration(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60);
  return h > 0 ? '$h:${two(m)}:${two(s)}' : '$m:${two(s)}';
}

void toast(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message)));

/// Gradiente stabile derivato da un testo: ogni brano senza cover ha il suo colore.
LinearGradient seedGradient(String seed) {
  final hue = seed.codeUnits.fold<int>(0, (h, c) => (h * 31 + c) & 0x7fffffff) % 360;
  return LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      HSLColor.fromAHSL(1, hue.toDouble(), .55, .42).toColor(),
      HSLColor.fromAHSL(1, (hue + 50) % 360, .6, .2).toColor(),
    ],
  );
}

/// Cifre di larghezza fissa: i tempi non ballano mentre scorrono.
const tabularFigures = [FontFeature.tabularFigures()];


/// Pillola galleggiante in vetro: sfoca ciò che le scorre sotto. Player e barra
/// di navigazione sono fatti della stessa materia, così sembrano una cosa sola.
class FloatingPill extends StatelessWidget {
  const FloatingPill({super.key, required this.child, this.radius = Radii.pill});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: [BoxShadow(color: p.shadow, blurRadius: 28, offset: const Offset(0, 10))],
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: p.floating,
              borderRadius: shape,
              border: Border.all(color: p.hairline),
            ),
            // Le onde dei tocchi devono stare sopra il vetro, non sotto.
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
      ),
    );
  }
}

/// Sfondo sfumato e margini comuni alle pillole in basso: il contenuto svanisce
/// sotto di loro invece di finire contro un bordo.
class FloatingBars extends StatelessWidget {
  const FloatingBars({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bg = context.palette.bg;
    return Stack(children: [
      Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [bg.withValues(alpha: 0), bg.withValues(alpha: .92)],
              ),
            ),
          ),
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Gap.m, Gap.l, Gap.m, Gap.s),
          child: child,
        ),
      ),
    ]);
  }
}

/// Tondo piccolo con un'icona (tema, azioni di testata).
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon),
      style: IconButton.styleFrom(
        backgroundColor: p.surface,
        foregroundColor: p.text,
        fixedSize: const Size.square(44),
      ),
    );
  }
}

/// La lente della ricerca dentro un tondo pieno, come nel campo della Home.
class SearchGlyph extends StatelessWidget {
  const SearchGlyph({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: p.ink),
      child: Icon(Icons.search_rounded, size: size * .56, color: p.onInk),
    );
  }
}

/// Il tondo che alterna chiaro e scuro per la sessione corrente.
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final mode = Scoped.of<ValueNotifier<ThemeMode>>(context);
    return CircleIconButton(
      icon: dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
      tooltip: dark ? 'Tema chiaro' : 'Tema scuro',
      onPressed: () => mode.value = dark ? ThemeMode.light : ThemeMode.dark,
    );
  }
}

/// Disco play/pausa: l'unico gesto sempre uguale, nel mini player e a schermo intero.
class PlayDisc extends StatelessWidget {
  const PlayDisc({super.key, required this.playing, required this.onTap, this.size = 44});

  final bool playing;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: playing ? 'Pausa' : 'Riproduci',
      excludeSemantics: true,
      child: Material(
        color: p.chip,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: size,
            child: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: size * .56,
              color: p.onChip,
            ),
          ),
        ),
      ),
    );
  }
}

/// Spazio in fondo a una lista: le pillole galleggianti stanno sopra il contenuto,
/// quindi l'ultima riga deve poterle superare.
class ScrollEnd extends StatelessWidget {
  const ScrollEnd({super.key});

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: Gap.l + MediaQuery.paddingOf(context).bottom);
}

/// Titolo grande di una tab, con una riga di contesto sotto.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(Gap.m, Gap.l, Gap.m, Gap.s),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(
                header: true,
                child: Text(title,
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w700, height: 1.15, letterSpacing: -.6)),
              ),
              if (subtitle != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(subtitle!,
                      style: TextStyle(fontSize: 14, color: context.palette.textMuted)),
                ),
            ]),
          ),
          ?trailing,
        ]),
      );
}

/// "Riproduci" + "Casuale", i due modi di far partire una lista di brani.
class PlayButtons extends StatelessWidget {
  const PlayButtons({super.key, required this.onPlay, required this.onShuffle});

  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: Gap.s),
        child: Row(children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: onPlay,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Riproduci'),
            ),
          ),
          const SizedBox(width: Gap.s + 4),
          Expanded(
            child: FilledButton.tonalIcon(
              onPressed: onShuffle,
              icon: const Icon(Icons.shuffle_rounded),
              label: const Text('Casuale'),
            ),
          ),
        ]),
      );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.m, Gap.l, Gap.s + 4, Gap.s),
      child: Row(children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -.3)),
          ),
        ),
        if (actionLabel != null)
          TextButton.icon(
            onPressed: onAction,
            iconAlignment: IconAlignment.end,
            icon: Icon(Icons.north_east_rounded, size: 14, color: p.textMuted),
            label: Text(actionLabel!, style: TextStyle(color: p.textMuted, fontSize: 13)),
          ),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Gap.xl),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(shape: BoxShape.circle, color: p.surface),
            child: Icon(icon, size: 40, color: p.text),
          ),
          const SizedBox(height: Gap.l),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, letterSpacing: -.3)),
          const SizedBox(height: Gap.s),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: p.textMuted)),
          if (actionLabel != null) ...[
            const SizedBox(height: Gap.l),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ]),
      ),
    );
  }
}
