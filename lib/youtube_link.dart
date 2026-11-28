/// Unico punto in cui un testo incollato diventa l'id di un video YouTube, per ogni
/// piattaforma: su Windows yt-dlp riceve il link già ripulito e il server dei download
/// (dal telefono) solo l'id, quindi accettano e rifiutano le stesse cose.
///
/// Le forme coperte sono quelle raccolte da get-video-id (npm), dalla documentazione
/// di ytdl-core, da `VideoId.parseVideoId` di youtube_explode_dart e dai gist di
/// regex per URL YouTube; il test `test/youtube_link_test.dart` le elenca una per una.
library;

final _idShape = RegExp(r'^[A-Za-z0-9_-]{11}$');

/// Domìni (con tutti i loro sottodomìni: www., m., music., gaming....) che portano a un video.
const _domains = [
  'youtube.com',
  'youtube-nocookie.com',
  'youtubekids.com',
  'youtube.googleapis.com',
];

/// Prime parti di percorso nella forma `/<parte>/<id>`.
const _idInPath = {'embed', 'shorts', 'live', 'v', 'e'};

/// Quante volte un link può contenerne un altro (attribution_link, oembed).
const _maxNesting = 2;

/// Link canonico del video [id], quello che si passa ai downloader.
String youtubeWatchUrl(String id) => 'https://www.youtube.com/watch?v=$id';

/// L'id del singolo video a cui punta [text], o null se non è un link a un video
/// (playlist, canale, ricerca, altro sito) o se l'id non è un id.
String? youtubeVideoId(String text) => _idOf(text.trim(), _maxNesting);

String? _idOf(String text, int nesting) {
  if (_idShape.hasMatch(text)) return text;

  final uri = Uri.tryParse(text.contains('://') ? text : 'https://$text');
  if (uri == null || !uri.hasAuthority || !{'http', 'https'}.contains(uri.scheme)) return null;

  final host = uri.host; // Dart lo porta già in minuscolo
  final path = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (path.isEmpty) return null;

  String? id;
  if (host == 'youtu.be' || host == 'www.youtu.be') {
    id = path.first;
  } else if (_domains.any((d) => host == d || host.endsWith('.$d'))) {
    final query = uri.queryParameters;
    id = switch (path.first) {
      'watch' => query['v'],
      final p when _idInPath.contains(p) && path.length > 1 => path[1],
      // Link che ne contengono un altro, scritto nel parametro: lo si legge una volta in più.
      'attribution_link' when nesting > 0 && query['u'] != null =>
        _idOf('https://www.youtube.com${query['u']}', nesting - 1),
      'oembed' when nesting > 0 && query['url'] != null => _idOf(query['url']!, nesting - 1),
      _ => null,
    };
  }
  return id != null && _idShape.hasMatch(id) ? id : null;
}
