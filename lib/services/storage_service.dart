import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:yt_music_player/models/playlist_model.dart';
import 'package:yt_music_player/services/music_service.dart';

class StorageService {
  static const String _fileName = 'library.json';

  Future<File> get _file async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}/$_fileName');
  }

    Future<Map<String, dynamic>> loadLibrary() async {
      try {
        final file = await _file;
        if (await file.exists()) {
          final content = await file.readAsString();
          return json.decode(content);
        }
      } catch (e) {
        print('Error loading library: $e');
      }
      return {'favorites': [], 'playlists': [], 'history': []};
    }

    Future<void> saveLibrary({
      required List<SongModel> favorites,
      required List<PlaylistModel> playlists,
      required List<SongModel> history,
    }) async {
      try {
        final file = await _file;
        final data = {
          'favorites': favorites.map((s) => s.toMap()).toList(),
          'playlists': playlists.map((p) => p.toMap()).toList(),
          'history': history.map((s) => s.toMap()).toList(),
        };
        await file.writeAsString(json.encode(data));
      } catch (e) {
        print('Error saving library: $e');
      }
    }
}
