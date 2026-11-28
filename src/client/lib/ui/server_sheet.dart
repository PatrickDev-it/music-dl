import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_scope.dart';
import '../remote_downloader.dart';
import '../server_client.dart';
import '../server_settings.dart';
import 'theme.dart';

/// La riga in cima alla tab "+": a quale server vanno i download, e un tocco per cambiarlo.
class ServerCard extends StatelessWidget {
  const ServerCard({super.key});

  @override
  Widget build(BuildContext context) {
    final server = AppScope.of(context).server;
    final p = context.palette;
    return ListenableBuilder(
      listenable: server,
      builder: (context, _) {
        final ready = server.configured;
        return Padding(
          padding: const EdgeInsets.fromLTRB(Gap.m, Gap.s, Gap.m, 0),
          child: Material(
            color: p.surface,
            borderRadius: BorderRadius.circular(Radii.tile),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () => showServerSheet(context),
              leading: Icon(ready ? Icons.dns_rounded : Icons.dns_outlined, color: ready ? p.text : p.accent),
              title: const Text('Server dei download', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(ready ? server.base!.host : 'Da configurare: indirizzo e chiave',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: ready ? p.textMuted : p.accent)),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ),
        );
      },
    );
  }
}

Future<void> showServerSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => Padding(
        // Il foglio sale con la tastiera: i campi restano visibili mentre si scrive.
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: SafeArea(child: _ServerForm(AppScope.of(context).server)),
      ),
    );

class _ServerForm extends StatefulWidget {
  const _ServerForm(this.server);

  final ServerSettings server;

  @override
  State<_ServerForm> createState() => _ServerFormState();
}

class _ServerFormState extends State<_ServerForm> {
  late final _url = TextEditingController(text: widget.server.url);
  late final _key = TextEditingController(text: widget.server.key);
  bool _showKey = false;
  bool _testing = false;
  String? _urlError;

  /// Esito dell'ultima prova: null finché non si prova.
  ({bool ok, String text})? _result;

  @override
  void dispose() {
    _url.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _pasteKey() async {
    final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text?.trim();
    if (text == null || text.isEmpty) return;
    setState(() {
      _key.text = text;
      _result = null;
    });
  }

  /// Salva sempre ciò che è scritto, poi lo mette alla prova con una richiesta vera:
  /// "salvato" non vuol dire "funziona", la risposta del server sì.
  Future<void> _saveAndTest() async {
    final base = serverUri(_url.text);
    if (base == null) {
      setState(() => _urlError = 'Serve un indirizzo https, per esempio music.example.com');
      return;
    }
    setState(() {
      _urlError = null;
      _testing = true;
      _result = null;
    });
    await widget.server.save(url: _url.text, key: _key.text);
    final client = ServerClient(base, widget.server.key, timeout: const Duration(seconds: 15));
    ({bool ok, String text}) result;
    try {
      await client.status();
      result = (ok: true, text: 'Collegato: i download passano da ${base.host}.');
    } on ServerException catch (e) {
      result = (ok: false, text: serverErrorMessage(e.code));
    } finally {
      client.close();
    }
    if (!mounted) return;
    setState(() {
      _testing = false;
      _result = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final result = _result;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Gap.m, 0, Gap.m, Gap.m),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('Server dei download',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, letterSpacing: -.3)),
        const SizedBox(height: 4),
        Text('Sul telefono YouTube non dà l\'audio intero: lo scarica il server e te lo passa. '
            'Indirizzo e chiave restano solo su questo dispositivo.',
            style: TextStyle(fontSize: 13, color: p.textMuted)),
        const SizedBox(height: Gap.m),
        TextField(
          controller: _url,
          keyboardType: TextInputType.url,
          autocorrect: false,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() {
            _urlError = null;
            _result = null;
          }),
          decoration: InputDecoration(
            labelText: 'Indirizzo',
            hintText: 'music.example.com',
            errorText: _urlError,
            prefixIcon: const Icon(Icons.language_rounded),
          ),
        ),
        const SizedBox(height: Gap.s),
        TextField(
          controller: _key,
          obscureText: !_showKey,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() => _result = null),
          onSubmitted: (_) => _testing ? null : _saveAndTest(),
          decoration: InputDecoration(
            labelText: 'Chiave',
            prefixIcon: const Icon(Icons.key_rounded),
            suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
              IconButton(
                tooltip: _showKey ? 'Nascondi' : 'Mostra',
                icon: Icon(_showKey ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                onPressed: () => setState(() => _showKey = !_showKey),
              ),
              IconButton(tooltip: 'Incolla', icon: const Icon(Icons.content_paste_rounded), onPressed: _pasteKey),
            ]),
          ),
        ),
        if (result != null) ...[
          const SizedBox(height: Gap.m),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(result.ok ? Icons.check_circle_rounded : Icons.error_rounded,
                size: 20, color: result.ok ? p.text : p.danger),
            const SizedBox(width: Gap.s),
            Expanded(
              child: Text(result.text,
                  style: TextStyle(fontSize: 13, color: result.ok ? p.text : p.danger)),
            ),
          ]),
        ],
        const SizedBox(height: Gap.m),
        FilledButton.icon(
          onPressed: _testing ? null : _saveAndTest,
          icon: _testing
              ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.wifi_tethering_rounded),
          label: Text(_testing ? 'Prova in corso…' : 'Salva e prova'),
        ),
      ]),
    );
  }
}
