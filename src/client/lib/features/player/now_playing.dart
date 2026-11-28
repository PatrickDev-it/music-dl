import 'dart:math';

import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:library_ui/library_ui.dart';
import 'package:music_library/music_library.dart';
import 'package:playback/playback.dart';
import 'package:scoped/scoped.dart';

Future<void> showNowPlaying(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.bg,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.card)),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).top,
        child: const _NowPlaying(),
      ),
    );

class _NowPlaying extends StatelessWidget {
  const _NowPlaying();

  @override
  Widget build(BuildContext context) {
    final player = Scoped.of<PlayerController>(context);
    final p = context.palette;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final track = player.current;
        // Il brano può sparire (eliminato mentre suona): il player si chiude da solo.
        if (track == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && Navigator.canPop(context)) Navigator.pop(context);
          });
          return const SizedBox.shrink();
        }
        return Stack(fit: StackFit.expand, children: [
          _Backdrop(track),
          SafeArea(
            child: LayoutBuilder(builder: (context, c) {
              final cover = max(160.0, min(c.maxWidth - 2 * Gap.l, c.maxHeight * .42));
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.l),
                child: Column(children: [
                  _Header(track),
                  const Spacer(),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Container(
                      key: ValueKey(track.id),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Radii.card),
                        boxShadow: [BoxShadow(color: p.shadow, blurRadius: 40, offset: const Offset(0, 20))],
                      ),
                      child: CoverArt(track, size: cover, radius: Radii.card),
                    ),
                  ),
                  const Spacer(),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(track.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 24, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: -.5)),
                      const SizedBox(height: 2),
                      Text(track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 15, color: p.textMuted)),
                    ]),
                  ),
                  const SizedBox(height: Gap.s),
                  _SeekBar(track: track, player: player),
                  const SizedBox(height: Gap.m),
                  _Controls(player),
                  const SizedBox(height: Gap.m),
                ]),
              );
            }),
          ),
        ]);
      },
    );
  }
}

/// Cover sfocata e coperta dal colore di fondo: dà una tinta alla schermata
/// senza leggere pixel e senza toccare il contrasto del testo.
class _Backdrop extends StatelessWidget {
  const _Backdrop(this.track);

  final Track track;

  @override
  Widget build(BuildContext context) {
    final bg = context.palette.bg;
    // In chiaro il velo è quasi pieno: il bianco del fondo non deve virare al grigio.
    final light = Theme.of(context).brightness == Brightness.light;
    return Stack(fit: StackFit.expand, children: [
      CoverGlow(track),
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [bg.withValues(alpha: light ? .93 : .78), bg.withValues(alpha: light ? .98 : .96)],
          ),
        ),
      ),
    ]);
  }
}

class _Header extends StatelessWidget {
  const _Header(this.track);

  final Track track;

  @override
  Widget build(BuildContext context) => Row(children: [
        IconButton(
          tooltip: 'Chiudi',
          iconSize: 32,
          icon: const Icon(Icons.keyboard_arrow_down_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        Expanded(
          child: Text('In riproduzione',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.palette.textMuted)),
        ),
        IconButton(
          tooltip: 'Altre azioni',
          icon: const Icon(Icons.more_vert_rounded),
          onPressed: () => showTrackMenu(context, track),
        ),
      ]);
}

class _SeekBar extends StatefulWidget {
  const _SeekBar({required this.track, required this.player});

  final Track track;
  final PlayerController player;

  @override
  State<_SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<_SeekBar> {
  double? _dragMs; // posizione mentre il dito trascina, prima di fare seek

  @override
  Widget build(BuildContext context) => StreamBuilder<Duration>(
        stream: widget.player.position,
        builder: (context, snap) {
          final pos = snap.data ?? Duration.zero;
          final maxMs = max(1, max(widget.track.duration.inMilliseconds, pos.inMilliseconds)).toDouble();
          final valueMs = min(_dragMs ?? pos.inMilliseconds.toDouble(), maxMs);
          final label = TextStyle(fontSize: 12, color: context.palette.textMuted, fontFeatures: tabularFigures);
          return Column(children: [
            Slider(
              value: valueMs,
              max: maxMs,
              onChanged: (v) => setState(() => _dragMs = v),
              onChangeEnd: (v) {
                widget.player.seek(Duration(milliseconds: v.round()));
                setState(() => _dragMs = null);
              },
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.m),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(formatDuration(Duration(milliseconds: valueMs.round())), style: label),
                Text(formatDuration(widget.track.duration), style: label),
              ]),
            ),
          ]);
        },
      );
}

/// I controlli in una pillola, come quella del mini player ma più grande.
class _Controls extends StatelessWidget {
  const _Controls(this.player);

  final PlayerController player;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final loopIcon = player.loop == LoopMode.one ? Icons.repeat_one_rounded : Icons.repeat_rounded;
    // Lo stato attivo non sta solo nel colore: un puntino sotto il glifo lo ripete.
    Widget toggle(String tooltip, IconData icon, bool active, VoidCallback onPressed) => IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          icon: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
            Icon(icon, color: active ? p.accent : p.textMuted),
            if (active)
              Positioned(
                bottom: -7,
                child: DecoratedBox(
                  decoration: BoxDecoration(shape: BoxShape.circle, color: p.accent),
                  child: const SizedBox.square(dimension: 4),
                ),
              ),
          ]),
        );
    return FloatingPill(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.s, vertical: 10),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          toggle(player.shuffle ? 'Casuale attivo' : 'Casuale', Icons.shuffle_rounded, player.shuffle,
              player.toggleShuffle),
          IconButton(
            tooltip: 'Brano precedente',
            iconSize: 36,
            icon: const Icon(Icons.skip_previous_rounded),
            onPressed: player.previous,
          ),
          PlayDisc(playing: player.playing, onTap: player.toggle, size: 64),
          IconButton(
            tooltip: 'Brano successivo',
            iconSize: 36,
            icon: const Icon(Icons.skip_next_rounded),
            onPressed: player.next,
          ),
          toggle(
            switch (player.loop) {
              LoopMode.off => 'Ripeti',
              LoopMode.all => 'Ripeti tutto attivo',
              LoopMode.one => 'Ripeti brano attivo',
            },
            loopIcon,
            player.loop != LoopMode.off,
            player.cycleLoop,
          ),
        ]),
      ),
    );
  }
}
