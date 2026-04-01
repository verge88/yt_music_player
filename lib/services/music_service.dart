import 'package:dart_ytmusic_api/yt_music.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

class SongModel {
  final String videoId;
  final String title;
  final String artist;
  final String thumbnailUrl;
  final Duration duration;

  SongModel({
    required this.videoId,
    required this.title,
    required this.artist,
    required this.thumbnailUrl,
    required this.duration,
  });
}

class MusicService {
  final _ytMusic = YTMusic();
  final _ytExplode = YoutubeExplode();
  bool _initialized = false;

  Future<void> initialize() async {
    if (!_initialized) {
      await _ytMusic.initialize();
      _initialized = true;
    }
  }

  Future<List<SongModel>> search(String query) async {
    await initialize();
    try {
      // Use specific methods for playable items
      final songs = await _ytMusic.searchSongs(query);
      final videos = await _ytMusic.searchVideos(query);
      
      final results = [...songs, ...videos];

      return results.map((item) {
        try {
          // Both SongDetailed and VideoDetailed have these properties
          // We can use duck typing via dynamic, but we must use exact names.
          final dynamic dynItem = item;
          
          final String videoId = dynItem.videoId as String? ?? '';
          if (videoId.isEmpty) return null;

          final String title = dynItem.name as String? ?? 'Unknown Title';
          
          // Artist extraction (it's a single ArtistBasic object, not a list)
          String artistName = 'Unknown Artist';
          try {
            if (dynItem.artist != null) {
              artistName = dynItem.artist.name as String? ?? 'Unknown Artist';
            }
          } catch(e) {}

          // Thumbnail extraction (List of ThumbnailFull objects)
          String thumbnailUrl = '';
          try {
            if (dynItem.thumbnails != null && (dynItem.thumbnails as List).isNotEmpty) {
              thumbnailUrl = (dynItem.thumbnails as List).last.url as String;
            }
          } catch(e) {}

          // Duration extraction
          int durationSeconds = 0;
          try {
            if (dynItem.duration != null) {
              durationSeconds = dynItem.duration as int;
            }
          } catch (e) {}

          return SongModel(
            videoId: videoId,
            title: title,
            artist: artistName,
            thumbnailUrl: thumbnailUrl,
            duration: Duration(seconds: durationSeconds),
          );
        } catch (err) {
          print('Error parsing item: $err');
          return null;
        }
      }).whereType<SongModel>().toList();
    } catch (e) {
      print('Error searching: $e');
      return [];
    }
  }

  Future<String?> getStreamUrl(String videoId) async {
    try {
      final manifest = await _ytExplode.videos.streamsClient.getManifest(
        videoId,
        ytClients: [YoutubeApiClient.androidVr, YoutubeApiClient.ios],
      );
      final streamInfo = manifest.audioOnly.withHighestBitrate();
      return streamInfo.url.toString();
    } catch (e) {
      print('Error getting stream URL: $e');
      return null;
    }
  }

  void dispose() {
    _ytExplode.close();
  }
}
