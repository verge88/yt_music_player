import 'package:http/http.dart' as http;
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
  final _httpClient = http.Client();
  bool _initialized = false;

  final Map<String, _CachedUrl> _urlCache = {};
  static const _cacheTtl = Duration(minutes: 30);
  final Map<String, Future<String?>> _pendingRequests = {};

  Future<void> initialize() async {
    if (!_initialized) {
      await _ytMusic.initialize();
      _initialized = true;
    }
  }

  Future<List<SongModel>> search(String query) async {
    await initialize();
    try {
      final results = await Future.wait([
        _ytMusic.searchSongs(query),
        _ytMusic.searchVideos(query),
      ]);

      final combined = [...results[0], ...results[1]];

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

      _prefetchUrls(songModels.take(3).toList());
      return songModels;
    } catch (e) {
      print('Error searching: $e');
      return [];
    }
  }

  void _prefetchUrls(List<SongModel> songs) {
    for (final song in songs) {
      getStreamUrl(song.videoId);
    }
  }

  Future<String?> getStreamUrl(String videoId) {
    final cached = _urlCache[videoId];
    if (cached != null && !cached.isExpired) {
      return Future.value(cached.url);
    }

    if (_pendingRequests.containsKey(videoId)) {
      return _pendingRequests[videoId]!;
    }

    final future = _fetchStreamUrl(videoId);
    _pendingRequests[videoId] = future;
    future.whenComplete(() => _pendingRequests.remove(videoId));
    return future;
  }

  Future<String?> _fetchStreamUrl(String videoId) async {
    // Перебираем клиентов
    final clientSets = <List<YoutubeApiClient>?>[
      null, // дефолтный (watch page + decipher)
      [YoutubeApiClient.androidVr],
      [YoutubeApiClient.android],
    ];

    for (final clients in clientSets) {
      try {
        final StreamManifest manifest;
        if (clients == null) {
          manifest = await _ytExplode.videos.streamsClient.getManifest(videoId);
        } else {
          manifest = await _ytExplode.videos.streamsClient.getManifest(
            videoId,
            ytClients: clients,
          );
        }

        final audioStreams = manifest.audioOnly.sortByBitrate();
        if (audioStreams.isEmpty) continue;

        // Пробуем стримы от среднего к краям
        // (высокий битрейт = itag 137/248 чаще даёт 403)
        for (final stream in _prioritizeStreams(audioStreams)) {
          final url = stream.url.toString();

          // Быстрая проверка доступности
          try {
            final response = await _httpClient
                .head(Uri.parse(url))
                .timeout(const Duration(seconds: 3));
            if (response.statusCode == 200) {
              _urlCache[videoId] =
                  _CachedUrl(url: url, cachedAt: DateTime.now());
              return url;
            }
          } catch (_) {
            continue; // этот стрим не работает, пробуем следующий
          }
        }
      } catch (e) {
        print('Client ${clients ?? "default"} failed for $videoId: $e');
        continue;
      }
    }

    print('All clients failed for $videoId');
    return null;
  }

  List<AudioOnlyStreamInfo> _prioritizeStreams(
      List<AudioOnlyStreamInfo> sorted) {
    if (sorted.length <= 2) return sorted;
    // sorted по возрастанию битрейта
    // Берём средний первым, потом вниз, потом вверх
    final mid = sorted.length ~/ 2;
    return [
      sorted[mid],
      for (var i = mid - 1; i >= 0; i--) sorted[i],
      for (var i = mid + 1; i < sorted.length; i++) sorted[i],
    ];
  }

  void dispose() {
    _httpClient.close();
    _ytExplode.close();
    _urlCache.clear();
  }
}

class _CachedUrl {
  final String url;
  final DateTime cachedAt;

  _CachedUrl({required this.url, required this.cachedAt});

  bool get isExpired =>
      DateTime.now().difference(cachedAt) > MusicService._cacheTtl;
}
