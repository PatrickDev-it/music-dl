import 'package:flutter_test/flutter_test.dart';
import 'package:downloaders/downloaders.dart';

const _id = 'dQw4w9WgXcQ';

/// (testo incollato dall'utente, id atteso o null se non è un singolo video).
/// Le forme vengono dalle fonti elencate in lib/src/youtube_link.dart.
const _cases = <(String, String?)>[
  // l'id da solo
  (_id, _id),
  ('a-b_cD2e3F4', 'a-b_cD2e3F4'),
  ('  $_id\n', _id),

  // watch?v= su ogni host
  ('https://www.youtube.com/watch?v=$_id', _id),
  ('http://youtube.com/watch?v=$_id', _id),
  ('https://m.youtube.com/watch?v=$_id', _id),
  ('https://music.youtube.com/watch?v=$_id', _id),
  ('https://gaming.youtube.com/watch?v=$_id', _id),
  ('https://www.youtubekids.com/watch?v=$_id', _id),
  ('HTTPS://WWW.YOUTUBE.COM/watch?v=$_id', _id),
  // quelli incollati dall'utente: con si= e drli= di YouTube Music
  ('https://music.youtube.com/watch?v=j23SO29LNWE&si=269hKn-BxPRnLxhQ&drli=1', 'j23SO29LNWE'),
  ('https://music.youtube.com/watch?v=2H1Gho3LOUE&si=FcWFkURFL26CpJ5L&drli=1', '2H1Gho3LOUE'),

  // senza schema, come si copia dalla barra degli indirizzi
  ('youtube.com/watch?v=$_id', _id),
  ('www.youtube.com/watch?v=$_id', _id),
  ('music.youtube.com/watch?v=$_id', _id),
  ('youtu.be/$_id', _id),

  // parametri attorno a v=
  ('https://www.youtube.com/watch?v=$_id&list=PLx0sYbCqOb8TBPRdmBHs5Iftvv9TPboYG&index=2', _id),
  ('https://www.youtube.com/watch?list=PLx0sYbCqOb8TBPRdmBHs5Iftvv9TPboYG&v=$_id', _id),
  ('https://www.youtube.com/watch?feature=share&v=$_id', _id),
  ('https://www.youtube.com/watch?app=desktop&v=$_id', _id),
  ('https://www.youtube.com/watch?v=$_id#t=1m2s', _id),
  ('https://www.youtube.com/watch/?v=$_id', _id),
  ('https://music.youtube.com/watch?v=$_id&list=RDAMVM$_id', _id),

  // link corti
  ('https://youtu.be/$_id', _id),
  ('https://youtu.be/$_id?si=abc123&t=43', _id),
  ('https://youtu.be/a-b_cD2e3F4', 'a-b_cD2e3F4'),

  // incorporati, brevi, dirette, vecchie forme
  ('https://www.youtube.com/embed/$_id', _id),
  ('https://www.youtube.com/embed/$_id?start=30', _id),
  ('https://www.youtube-nocookie.com/embed/$_id', _id),
  ('https://www.youtube.com/shorts/$_id', _id),
  ('https://youtube.com/shorts/$_id?feature=share', _id),
  ('https://m.youtube.com/shorts/$_id?si=xyz', _id),
  ('https://www.youtube.com/live/$_id?feature=share', _id),
  ('https://www.youtube.com/v/$_id', _id),
  ('https://youtube.googleapis.com/v/$_id', _id),
  ('https://www.youtube.com/e/$_id', _id),

  // link che ne contengono un altro
  ('https://www.youtube.com/attribution_link?a=JdfC0C9V6ZI&u=%2Fwatch%3Fv%3D$_id%26feature%3Dshare', _id),
  ('https://www.youtube.com/oembed?url=https%3A%2F%2Fyoutu.be%2F$_id&format=json', _id),

  // non sono un singolo video: devono dare null, non un id sbagliato
  ('https://www.youtube.com/playlist?list=PLx0sYbCqOb8TBPRdmBHs5Iftvv9TPboYG', null),
  ('https://music.youtube.com/playlist?list=OLAK5uy_kP4Ke8lY5UoVdAYVBFUjUQIbWR3gBj0Ek', null),
  ('https://www.youtube.com/@RickAstleyYT', null),
  ('https://www.youtube.com/channel/UCuAXFkgsw1L7xaCfnd5JJOw', null),
  ('https://www.youtube.com/clip/UgkxXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX', null),
  ('https://www.youtube.com/results?search_query=$_id', null),
  ('https://www.youtube.com/', null),
  ('https://youtu.be/', null),

  // sembra YouTube ma non lo è, o l'id non è un id
  ('https://notyoutube.com/watch?v=$_id', null),
  ('https://youtu.be.example.com/$_id', null),
  ('https://example.com/?u=youtu.be/$_id', null),
  ('https://www.youtube.com/watch?v=corto', null),
  ('https://www.youtube.com/watch?v=${_id}X', null),
  ('hello', null),
  ('', null),
];

void main() {
  for (final (input, expected) in _cases) {
    test('${expected ?? 'nessun id'}  <-  $input', () => expect(youtubeVideoId(input), expected));
  }

  test("un link dentro l'altro non si annida all'infinito", () {
    const inner = 'https://www.youtube.com/oembed?url=https%3A%2F%2Fwww.youtube.com%2Foembed%3Furl%3Dx';
    expect(youtubeVideoId(inner), isNull);
  });
}
