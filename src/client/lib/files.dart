import 'dart:convert';
import 'dart:io';

extension DirectoryFile on Directory {
  File file(String name) => File('$path${Platform.pathSeparator}$name');
}

/// Scrittura atomica: file temporaneo + rename, così un crash a metà non lascia
/// mai un file troncato. La usano la libreria e le impostazioni del server.
Future<void> writeJsonAtomic(File file, Object json) async {
  final tmp = File('${file.path}.tmp');
  await tmp.writeAsString(jsonEncode(json));
  await tmp.rename(file.path);
}
