import 'package:dart_ytmusic_api/yt_music.dart';

void main() async {
  final yt = YTMusic();
  await yt.initialize();
  final results = await yt.searchSongs('Alan Walker Faded');
  if (results.isNotEmpty) {
    final song = results.first;
    print('Title: ${song.name}');
    for (var thumb in song.thumbnails) {
      print('Thumbnail: ${thumb.url} (${thumb.width}x${thumb.height})');
    }
  }
}
