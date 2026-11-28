import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:library_ui/library_ui.dart';
import 'package:playback/playback.dart';
import 'package:scoped/scoped.dart';

import 'now_playing.dart';

/// Il brano in corso, sempre a portata di pollice in una pillola sopra la barra.
/// Tocca per aprire il player completo.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key, this.gap = Gap.s});

  /// Spazio sotto la pillola, per distanziarla da ciò che la segue (la barra).
  final double gap;

  /// Larghezza della pillola (schermo meno i margini) sotto cui non c'è posto per
  /// "precedente" accanto al titolo: a 372 il titolo ha ancora circa 158 px.
  static const _wideBreakpoint = 360.0;

  @override
  Widget build(BuildContext context) {
    final player = Scoped.of<PlayerController>(context);
    final p = context.palette;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final track = player.current;
        return AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: track == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: EdgeInsets.only(bottom: gap),
                  child: FloatingPill(
                    child: InkWell(
                      onTap: () => showNowPlaying(context),
                      child: SizedBox(
                        height: 64,
                        child: LayoutBuilder(builder: (context, c) {
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(10, 0, 8, 0),
                            child: Row(children: [
                              CoverArt(track, size: 44, radius: Radii.cover - 2),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(track.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                                      Text(track.artist,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(fontSize: 12, color: p.textMuted)),
                                    ]),
                              ),
                              if (c.maxWidth >= _wideBreakpoint)
                                IconButton(
                                  tooltip: 'Brano precedente',
                                  icon: const Icon(Icons.skip_previous_rounded),
                                  onPressed: player.previous,
                                ),
                              _PlayWithProgress(track.duration, player.position, player.playing, player.toggle),
                              IconButton(
                                tooltip: 'Brano successivo',
                                icon: const Icon(Icons.skip_next_rounded),
                                onPressed: player.next,
                              ),
                            ]),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

/// Disco play/pausa con l'avanzamento del brano come anello rosso sul bordo.
class _PlayWithProgress extends StatelessWidget {
  const _PlayWithProgress(this.total, this.position, this.playing, this.onToggle);

  final Duration total;
  final Stream<Duration> position;
  final bool playing;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Stack(alignment: Alignment.center, children: [
        PlayDisc(playing: playing, onTap: onToggle),
        IgnorePointer(
          child: SizedBox.square(
            dimension: 44,
            child: StreamBuilder<Duration>(
              stream: position,
              builder: (context, snap) {
                final ms = total.inMilliseconds;
                final pos = snap.data?.inMilliseconds ?? 0;
                return CircularProgressIndicator(
                  value: ms == 0 ? 0 : (pos / ms).clamp(0, 1),
                  strokeWidth: 2.5,
                  color: context.palette.accent,
                  backgroundColor: Colors.transparent,
                );
              },
            ),
          ),
        ),
      ]);
}
