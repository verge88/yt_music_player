import 'package:audio_service/audio_service.dart';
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

  /// Обложка низкого разрешения для списка (быстрая загрузка)
  String get thumbnailLow => _resizeThumbnail(thumbnailUrl, 120);

  /// Обложка среднего разрешения для mini player
  String get thumbnailMedium => _resizeThumbnail(thumbnailUrl, 226);

  /// Обложка высокого разрешения для экрана плеера
  String get thumbnailHigh => _resizeThumbnail(thumbnailUrl, 544);

  /// Максимальное разрешение
  String get thumbnailMax => _resizeThumbnail(thumbnailUrl, 1024);

  static String _resizeThumbnail(String url, int size) {
    // YouTube Music (lh3.googleusercontent.com)
    // Формат: =w120-h120-l90-rj → =w544-h544-l90-rj
    if (url.contains('lh3.googleusercontent.com')) {
      // Убираем существующие параметры размера и ставим свои
      return url.replaceAllMapped(
        RegExp(r'=w\d+-h\d+.*$'),
        (match) => '=w${size}-h${size}-l90-rj',
      );
    }

    // YouTube видео обложки (i.ytimg.com)
    // default.jpg (120x90) → maxresdefault.jpg (1280x720)
    if (url.contains('i.ytimg.com') || url.contains('img.youtube.com')) {
      if (size >= 500) {
        return url
            .replaceAll('default.jpg', 'maxresdefault.jpg')
            .replaceAll('mqdefault.jpg', 'maxresdefault.jpg')
            .replaceAll('hqdefault.jpg', 'maxresdefault.jpg')
            .replaceAll('sddefault.jpg', 'maxresdefault.jpg');
      } else if (size >= 200) {
        return url
            .replaceAll('default.jpg', 'hqdefault.jpg')
            .replaceAll('mqdefault.jpg', 'hqdefault.jpg')
            .replaceAll('sddefault.jpg', 'hqdefault.jpg');
      }
    }

    return url;
  }

  Map<String, dynamic> toMap() {
    return {
      'videoId': videoId,
      'title': title,
      'artist': artist,
      'thumbnailUrl': thumbnailUrl,
      'durationMs': duration.inMilliseconds,
    };
  }

  factory SongModel.fromMap(Map<String, dynamic> map) {
    return SongModel(
      videoId: map['videoId'] ?? '',
      title: map['title'] ?? '',
      artist: map['artist'] ?? '',
      thumbnailUrl: map['thumbnailUrl'] ?? '',
      duration: Duration(milliseconds: map['durationMs'] ?? 0),
    );
  }

  factory SongModel.fromMediaItem(MediaItem item) {
    return SongModel(
      videoId: item.id,
      title: item.title,
      artist: item.artist ?? 'Unknown Artist',
      thumbnailUrl: item.artUri?.toString() ?? '',
      duration: item.duration ?? Duration.zero,
    );
  }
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

      final songModels = combined.map((item) => _mapToSongModel(item)).whereType<SongModel>().toList();

      _prefetchUrls(songModels.take(3).toList());
      return songModels;
    } catch (e) {
      print('Error searching: $e');
      return [];
    }
  }

  SongModel? _mapToSongModel(dynamic item) {
    try {
      final dynamic dynItem = item;
      final String videoId = (dynItem.videoId as String?) ?? '';
      if (videoId.isEmpty) return null;

      final String title = (dynItem.name as String?) ?? (dynItem.title as String?) ?? 'Unknown Title';

      String artistName = 'Unknown Artist';
      try {
        if (dynItem.artist != null) {
          if (dynItem.artist is String) {
            artistName = dynItem.artist;
          } else {
            artistName = (dynItem.artist.name as String?) ?? 'Unknown Artist';
          }
        }
      } catch (e) {}

      String thumbnailUrl = '';
      try {
        if (dynItem.thumbnails != null && (dynItem.thumbnails as List).isNotEmpty) {
          thumbnailUrl = (dynItem.thumbnails as List).last.url as String;
          thumbnailUrl = thumbnailUrl.replaceAll(RegExp(r'=w\d+-h\d+'), '=w1000-h1000');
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
  }

  Future<List<SongModel>> getRecommendations(String videoId) async {
    await initialize();
    try {
      final results = await _ytMusic.getUpNexts(videoId);
      return results.map((item) => _mapToSongModel(item)).whereType<SongModel>().toList();
    } catch (e) {
      print('Error getting recommendations: $e');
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
