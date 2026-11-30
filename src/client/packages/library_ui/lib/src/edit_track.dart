import 'dart:typed_data';

import 'package:design/design.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:music_library/music_library.dart';
import 'package:scoped/scoped.dart';

import 'covers.dart';

Future<void> showEditTrackSheet(BuildContext context, Track track) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _EditTrackSheet(track),
    );

class _EditTrackSheet extends StatefulWidget {
  const _EditTrackSheet(this.track);
  final Track track;

  @override
  State<_EditTrackSheet> createState() => _EditTrackSheetState();
}

class _EditTrackSheetState extends State<_EditTrackSheet> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.track.title);
  late final _artist = TextEditingController(text: widget.track.artist);
  late final _tags = TextEditingController(text: widget.track.tags.join(', '));
  Uint8List? _cover;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _tags.dispose();
    super.dispose();
  }

  Future<void> _chooseCover() async {
    try {
      const images = XTypeGroup(label: 'Immagini', extensions: ['jpg', 'jpeg', 'png', 'webp'],
          mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
          uniformTypeIdentifiers: ['public.jpeg', 'public.png', 'org.webmproject.webp']);
      final file = await openFile(acceptedTypeGroups: [images]);
      if (file == null) return;
      if (await file.length() > 15 * 1024 * 1024) throw const FormatException();
      final bytes = await file.readAsBytes();
      if (mounted) setState(() { _cover = bytes; _error = null; });
    } catch (_) {
      if (mounted) setState(() => _error = 'Impossibile aprire l’immagine. Scegli un file fino a 15 MB.');
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _saving = true; _error = null; });
    try {
      await Scoped.of<Library>(context).updateTrack(widget.track.id,
        title: _title.text, artist: _artist.text, tags: _tags.text.split(','), coverBytes: _cover);
      if (!mounted) {
        return;
      }
      Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Salvataggio non riuscito. Controlla l’immagine e riprova.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              const Expanded(child: Text('Modifica brano', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700))),
              IconButton(tooltip: 'Chiudi', onPressed: _saving ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded)),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(Radii.cover), child: _cover == null
                  ? CoverArt(widget.track, size: 88)
                  : Image.memory(_cover!, width: 88, height: 88, fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox(width: 88, height: 88, child: Icon(Icons.broken_image_outlined)))),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Copertina', style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text('JPG, PNG o WebP', style: TextStyle(color: p.textMuted, fontSize: 13)),
                TextButton.icon(onPressed: _saving ? null : _chooseCover,
                    icon: const Icon(Icons.photo_outlined, size: 19), label: const Text('Cambia immagine')),
              ])),
            ]),
            const SizedBox(height: 20),
            TextFormField(controller: _title, textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Titolo'),
              validator: (value) => value == null || value.trim().isEmpty ? 'Inserisci un titolo' : null),
            const SizedBox(height: 16),
            TextFormField(controller: _artist, textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Artista'),
              validator: (value) => value == null || value.trim().isEmpty ? 'Inserisci un artista' : null),
            const SizedBox(height: 16),
            TextFormField(controller: _tags, textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Tag', helperText: 'Separa i tag con una virgola')),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: p.danger)),
            ],
            const SizedBox(height: 24),
            SizedBox(height: 48, child: FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Salvataggio…' : 'Salva modifiche'),
            )),
          ]),
        ),
      ),
    );
  }
}
