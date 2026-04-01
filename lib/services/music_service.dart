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

  // Кэш URL потоков — не нужно повторно запрашивать
  final Map<String, _CachedUrl> _urlCache = {};
  static const _cacheDuration = Duration(minutes: 15);

  Future<void> initialize() async {
    if (!_initialized) {
      await _ytMusic.initialize();
      _initialized = true;
    }
  }

  Future<List<SongModel>> search(String query) async {
    await initialize();
    try {
      // Запускаем оба поиска параллельно
      final results = await Future.wait([
        _ytMusic.searchSongs(query),
        _ytMusic.searchVideos(query),
      ]);

      final songs = results[0];
      final videos = results[1];
      final combined = [...songs, ...videos];

      final songModels = combined.map((item) {
        try {
          final dynamic dynItem = item;

          final String videoId = dynItem.videoId as String? ?? '';
          if (videoId.isEmpty) return null;

          final String title = dynItem.name as String? ?? 'Unknown Title';

          String artistName = 'Unknown Artist';
          try {
            if (dynItem.artist != null) {
              artistName = dynItem.artist.name as String? ?? 'Unknown Artist';
            }
          } catch (e) {}

          String thumbnailUrl = '';
          try {
            if (dynItem.thumbnails != null &&
                (dynItem.thumbnails as List).isNotEmpty) {
              thumbnailUrl = (dynItem.thumbnails as List).last.url as String;
            }
          } catch (e) {}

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
          return null;
        }
      }).whereType<SongModel>().toList();

      // Предзагружаем URL для первых 3 треков в фоне
      _prefetchUrls(songModels.take(3).toList());

      return songModels;
    } catch (e) {
      print('Error searching: $e');
      return [];
    }
  }

  void _prefetchUrls(List<SongModel> songs) {
    for (final song in songs) {
      // Запускаем без await — пусть работает в фоне
      getStreamUrl(song.videoId);
    }
  }

  Future<String?> getStreamUrl(String videoId) async {
    // Проверяем кэш
    final cached = _urlCache[videoId];
    if (cached != null && !cached.isExpired) {
      return cached.url;
    }

    try {
      final manifest = await _ytExplode.videos.streamsClient.getManifest(
        videoId,
        ytClients: [YoutubeApiClient.androidVr, YoutubeApiClient.ios],
      );
      final streamInfo = manifest.audioOnly.withHighestBitrate();
      final url = streamInfo.url.toString();

      // Сохраняем в кэш
      _urlCache[videoId] = _CachedUrl(url: url, cachedAt: DateTime.now());

      return url;
    } catch (e) {
      print('Error getting stream URL: $e');
      return null;
    }
  }

  void dispose() {
    _ytExplode.close();
    _urlCache.clear();
  }
}

class _CachedUrl {
  final String url;
  final DateTime cachedAt;

  _CachedUrl({required this.url, required this.cachedAt});

  bool get isExpired =>
      DateTime.now().difference(cachedAt) > MusicService._cacheDuration;
}
