/// Un brano scaricato. I file sono salvati per **nome**, mai per percorso
/// assoluto: su iOS il container dell'app cambia tra un aggiornamento e l'altro.
class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.duration,
    required this.audioFile,
    required this.addedAt,
    this.coverFile,
  });

  /// Id del video YouTube: identifica il brano e dà il nome ai suoi file.
  final String id;
  final String title;
  final String artist;
  final Duration duration;
  final String audioFile;
  final String? coverFile;
  final DateTime addedAt;

  factory Track.fromJson(Map<String, dynamic> j) => Track(
        id: j['id'] as String,
        title: j['title'] as String,
        artist: j['artist'] as String,
        duration: Duration(milliseconds: j['durationMs'] as int),
        audioFile: j['audioFile'] as String,
        coverFile: j['coverFile'] as String?,
        addedAt: DateTime.parse(j['addedAt'] as String),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'durationMs': duration.inMilliseconds,
        'audioFile': audioFile,
        'coverFile': coverFile,
        'addedAt': addedAt.toIso8601String(),
      };
}

class Playlist {
  Playlist({required this.id, required this.name, List<String>? trackIds})
      : trackIds = trackIds ?? [];

  final String id;
  String name;
  final List<String> trackIds;

  factory Playlist.fromJson(Map<String, dynamic> j) => Playlist(
        id: j['id'] as String,
        name: j['name'] as String,
        trackIds: (j['trackIds'] as List).cast<String>(),
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'trackIds': trackIds};
}
