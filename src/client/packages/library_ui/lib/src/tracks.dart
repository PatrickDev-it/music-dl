import 'package:design/design.dart';
import 'package:flutter/material.dart';
import 'package:music_library/music_library.dart';
import 'package:playback/playback.dart';
import 'package:scoped/scoped.dart';

import 'covers.dart';
import 'edit_track.dart';

/// Riga di un brano. [playlist] va passata quando la riga sta dentro una playlist,
/// per offrire "Rimuovi da questa playlist" nel menu.
class TrackTile extends StatelessWidget {
  const TrackTile({super.key, required this.track, required this.onTap, this.playlist});

  final Track track;
  final VoidCallback onTap;
  final Playlist? playlist;

  @override
  Widget build(BuildContext context) {
    final player = Scoped.of<PlayerController>(context);
    final p = context.palette;
    return ListenableBuilder(
      listenable: player,
      builder: (context, _) {
        final active = player.current?.id == track.id;
        return InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.s, Gap.s),
            child: Row(children: [
              CoverArt(track, size: 56, radius: Radii.cover),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(track.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: active ? p.accent : p.text,
                      )),
                  const SizedBox(height: 2),
                  Text(track.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: p.textMuted)),
                ]),
              ),
              const SizedBox(width: Gap.s),
              if (active && player.playing)
                Padding(
                  padding: const EdgeInsets.only(right: Gap.s),
                  child: Icon(Icons.graphic_eq_rounded, size: 20, color: p.accent),
                ),
              Text(formatDuration(track.duration),
                  style: TextStyle(fontSize: 12, color: p.textMuted, fontFeatures: tabularFigures)),
              IconButton(
                tooltip: 'Altre azioni',
                icon: Icon(Icons.more_vert_rounded, color: p.textMuted),
                onPressed: () => showTrackMenu(context, track, playlist: playlist),
              ),
            ]),
          ),
        );
      },
    );
  }
}

Future<void> showTrackMenu(BuildContext context, Track track, {Playlist? playlist}) {
  final library = Scoped.of<Library>(context);
  final player = Scoped.of<PlayerController>(context);
  final danger = context.palette.danger;
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheet) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: CoverArt(track, size: 48, radius: Radii.cover),
          title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.edit_outlined),
          title: const Text('Modifica brano'),
          onTap: () {
            Navigator.pop(sheet);
            showEditTrackSheet(context, track);
          },
        ),
        ListTile(
          leading: const Icon(Icons.playlist_add_rounded),
          title: const Text('Aggiungi a playlist'),
          onTap: () {
            Navigator.pop(sheet);
            showAddToPlaylistSheet(context, track);
          },
        ),
        if (playlist != null)
          ListTile(
            leading: const Icon(Icons.remove_circle_outline_rounded),
            title: const Text('Rimuovi da questa playlist'),
            onTap: () {
              Navigator.pop(sheet);
              library.removeFromPlaylist(playlist, track);
            },
          ),
        ListTile(
          leading: Icon(Icons.delete_outline_rounded, color: danger),
          title: Text('Elimina dal dispositivo', style: TextStyle(color: danger)),
          onTap: () async {
            Navigator.pop(sheet);
            final ok = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Eliminare il brano?'),
                content: Text('"${track.title}" verrà rimosso dal dispositivo e da tutte le playlist.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text('Elimina', style: TextStyle(color: danger)),
                  ),
                ],
              ),
            );
            if (ok != true) return;
            await player.stopIfPlaying(track);
            await library.remove(track);
          },
        ),
      ]),
    ),
  );
}

Future<void> showAddToPlaylistSheet(BuildContext context, Track track) {
  final library = Scoped.of<Library>(context);
  final p = context.palette;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheet) => SafeArea(
      child: ListenableBuilder(
        listenable: library,
        builder: (_, _) => Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(Gap.m, 0, Gap.m, Gap.s),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Aggiungi a playlist',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -.3)),
            ),
          ),
          ListTile(
            leading: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(Radii.cover),
              ),
              child: const Icon(Icons.add_rounded),
            ),
            title: const Text('Nuova playlist'),
            onTap: () async {
              final name = await promptPlaylistName(sheet);
              if (name == null) return;
              final playlist = await library.createPlaylist(name);
              await library.addToPlaylist(playlist, track);
              if (sheet.mounted) Navigator.pop(sheet);
              if (context.mounted) toast(context, 'Aggiunto a "$name"');
            },
          ),
          Flexible(
            child: ListView(shrinkWrap: true, children: [
              for (final pl in library.playlists)
                ListTile(
                  leading: SizedBox.square(
                    dimension: 48,
                    child: PlaylistCover(library.tracksOf(pl), radius: Radii.cover),
                  ),
                  title: Text(pl.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text('${pl.trackIds.length} brani'),
                  trailing: pl.trackIds.contains(track.id)
                      ? Icon(Icons.check_circle_rounded, color: p.accent)
                      : null,
                  onTap: () async {
                    await library.addToPlaylist(pl, track);
                    if (sheet.mounted) Navigator.pop(sheet);
                    if (context.mounted) toast(context, 'Aggiunto a "${pl.name}"');
                  },
                ),
            ]),
          ),
        ]),
      ),
    ),
  );
}

/// Chiede il nome di una playlist; null se annullato o lasciato vuoto.
Future<String?> promptPlaylistName(
  BuildContext context, {
  String? initial,
  String title = 'Nuova playlist',
}) async {
  final controller = TextEditingController(text: initial);
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'Nome della playlist'),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annulla')),
        TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Salva')),
      ],
    ),
  );
  final trimmed = name?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}
