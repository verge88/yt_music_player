import 'package:dart_ytmusic_api/yt_music.dart';

void main() async {
  final ytmusic = YTMusic();
  await ytmusic.initialize();
  
  try {
    print('Searching songs for "Alan Walker Faded"...');
    final songs = await ytmusic.searchSongs('Alan Walker Faded');
    print('Found ${songs.length} songs.');
    if (songs.isNotEmpty) {
      final firstSong = songs.first;
      print('First song details:');
      print('Type: ${firstSong.runtimeType}');
      
      try {
        print('videoId: ${firstSong.videoId}');
      } catch (e) {}
      try {
        print('name: ${firstSong.name}');
      } catch (e) {}
      try {
        print('artists count: ${firstSong.artists.length}');
        if (firstSong.artists.isNotEmpty) {
           print('first artist name: ${firstSong.artists.first.name}');
        }
      } catch (e) {}
      try {
        print('duration type: ${firstSong.duration.runtimeType}');
        print('duration value: ${firstSong.duration}');
      } catch (e) {}
    }
  } catch (e, stack) {
    print('Error: $e');
    print(stack);
  }
}
