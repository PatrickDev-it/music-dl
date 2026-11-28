import 'package:design/design.dart';
import 'package:downloaders/downloaders.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:music_library/music_library.dart';
import 'package:scoped/scoped.dart';

import 'server_sheet.dart';

/// La tab "+": incolla un link YouTube e l'audio finisce nella libreria offline.
class AddPage extends StatefulWidget {
  const AddPage({super.key});

  @override
  State<AddPage> createState() => _AddPageState();
}

class _AddPageState extends State<AddPage> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty) return;
    setState(() {
      _controller.text = text;
      _error = null;
    });
  }

  void _submit() {
    final url = _controller.text.trim();
    if (url.isEmpty) {
      setState(() => _error = 'Incolla un link di YouTube');
      return;
    }
    final server = Scoped.of<ServerSettings>(context);
    if (downloadsViaServer && !server.configured) {
      // Il link resta nel campo: configurato il server, basta ripremere.
      setState(() => _error = 'Prima configura il server dei download');
      showServerSheet(context);
      return;
    }
    Scoped.of<DownloadManager>(context).start(url);
    setState(() {
      _controller.clear();
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final downloads = Scoped.of<DownloadManager>(context);
    return SafeArea(
      bottom: false,
      child: ListView(children: [
        const PageHeader('Aggiungi musica',
            subtitle: 'Incolla un link YouTube: l\'audio resta sul dispositivo.'),
        if (downloadsViaServer) const ServerCard(),
        Padding(
          padding: const EdgeInsets.fromLTRB(Gap.m, Gap.m, Gap.m, Gap.s),
          child: TextField(
            controller: _controller,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            onChanged: (_) => setState(() => _error = null),
            decoration: InputDecoration(
              hintText: 'https://youtube.com/watch?v=…',
              errorText: _error,
              prefixIcon: const Icon(Icons.link_rounded),
              suffixIcon: IconButton(
                tooltip: 'Incolla',
                icon: const Icon(Icons.content_paste_rounded),
                onPressed: _paste,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: Gap.s),
          child: FilledButton.icon(
            onPressed: _submit,
            icon: const Icon(Icons.download_rounded),
            label: const Text('Scarica audio'),
          ),
        ),
        ListenableBuilder(
          listenable: downloads,
          builder: (context, _) {
            if (downloads.jobs.isEmpty) return const _Hint();
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SectionHeader('Download',
                  actionLabel: downloads.jobs.any((j) => j.state != JobState.running) ? 'Pulisci' : null,
                  onAction: downloads.clearFinished),
              for (final job in downloads.jobs) _JobCard(job),
            ]);
          },
        ),
        const ScrollEnd(),
      ]),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) {
    final muted = context.palette.textMuted;
    return Padding(
      padding: const EdgeInsets.all(Gap.xl),
      child: Column(children: [
        Icon(Icons.offline_pin_rounded, size: 40, color: muted),
        const SizedBox(height: Gap.m),
        Text(
          'I brani scaricati funzionano anche senza connessione, in aereo o in metro.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted),
        ),
      ]),
    );
  }
}

class _JobCard extends StatelessWidget {
  const _JobCard(this.job);

  final DownloadJob job;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final running = job.state == JobState.running;
    final finishing = running && job.progress >= 1;
    final status = switch (job.state) {
      JobState.running => finishing ? 'Finalizzazione…' : 'Download ${(job.progress * 100).round()}%',
      JobState.done => 'Salvato nella libreria',
      JobState.failed => job.error ?? 'Download non riuscito',
    };
    final color = switch (job.state) {
      JobState.running => p.textMuted,
      JobState.done => p.text,
      JobState.failed => p.danger,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: 4),
      child: Container(
        padding: const EdgeInsets.all(Gap.m),
        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(Radii.tile)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            SizedBox.square(
              dimension: 24,
              child: running
                  ? const CircularProgressIndicator(strokeWidth: 3)
                  : Icon(
                      job.state == JobState.done ? Icons.check_circle_rounded : Icons.error_rounded,
                      color: color,
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(job.title ?? job.url,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ]),
          const SizedBox(height: Gap.s),
          Text(status, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: color)),
          if (running) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: finishing || job.progress == 0 ? null : job.progress,
                minHeight: 4,
              ),
            ),
          ],
        ]),
      ),
    );
  }
}
