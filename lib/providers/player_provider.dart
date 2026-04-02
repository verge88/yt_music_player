import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:yt_music_player/services/audio_handler.dart';
import 'package:yt_music_player/services/music_service.dart';

class PlayerProvider with ChangeNotifier {
  final MusicService _musicService = MusicService();
  final MyAudioHandler _audioHandler;

  MediaItem? _currentSong;
  List<SongModel> _searchResults = [];
  List<SongModel> _recommendations = [];
  List<SongModel> _mixRecommendations = [];
  bool _isSearching = false;
  bool _isLoadingRecommendations = false;

  String? _loadingVideoId;
  String? get loadingVideoId => _loadingVideoId;
  bool isLoadingSong(String videoId) => _loadingVideoId == videoId;

  MediaItem? get currentSong => _currentSong;
  List<SongModel> _favorites = []; // Local cache for mix generation
  List<SongModel> get searchResults => _searchResults;
  List<SongModel> get recommendations => _recommendations;
  List<SongModel> get mixRecommendations => _mixRecommendations;
  bool get isSearching => _isSearching;
  bool get isLoadingRecommendations => _isLoadingRecommendations;

  Stream<Duration> get positionStream =>
      _audioHandler.playbackState.map((state) => state.position).distinct();
  Stream<PlaybackState> get playbackStateStream =>
      _audioHandler.playbackState;

  PlayerProvider(this._audioHandler) {
    _audioHandler.mediaItem.listen((item) {
      _currentSong = item;
      if (item != null) {
        _fetchRecommendations(item.id);
      }
      notifyListeners();
    });

    _audioHandler.playbackState.listen((state) {
      if (state.processingState == AudioProcessingState.completed) {
        _playNextRecommendation();
      }
    });
  }

  void _playNextRecommendation() {
    if (_recommendations.isNotEmpty) {
      // Берем первую рекомендацию и играем её
      final nextSong = _recommendations.first;
      playSong(nextSong);
    }
  }

  Future<void> _fetchRecommendations(String videoId) async {
    _isLoadingRecommendations = true;
    notifyListeners();
    
    _recommendations = await _musicService.getRecommendations(videoId);
    
    _isLoadingRecommendations = false;
    notifyListeners();
  }

  Future<void> fetchMixRecommendations(List<SongModel> history) async {
    if (history.isEmpty) return;
    // Используем последний прослушанный трек для генерации микса
    final seed = history.first;
    _mixRecommendations = await _musicService.getRecommendations(seed.videoId);
    notifyListeners();
  }

  Future<void> search(String query) async {
    if (query.isEmpty) return;
    _isSearching = true;
    notifyListeners();

    _searchResults = await _musicService.search(query);

    _isSearching = false;
    notifyListeners();
  }

  void prefetchVisibleTracks(int firstIndex, int lastIndex) {
    for (var i = firstIndex; i <= lastIndex && i < _searchResults.length; i++) {
      _musicService.getStreamUrl(_searchResults[i].videoId);
    }
  }

  Future<void> playSong(SongModel song) async {
  if (_loadingVideoId == song.videoId) return;

  _loadingVideoId = song.videoId;
  notifyListeners();

  try {
    final url = await _musicService.getStreamUrl(song.videoId);
    if (url == null) {
      _loadingVideoId = null;
      notifyListeners();
      return;
    }

    final mediaItem = MediaItem(
      id: song.videoId,
      album: 'YouTube Music',
      title: song.title,
      artist: song.artist,
      duration: song.duration,
      // Высокое разрешение для уведомления и плеера
      artUri: Uri.parse(song.thumbnailMax),
      extras: {
        'url': url,
        // Сохраняем разные разрешения для разных экранов
        'artLow': song.thumbnailLow,
        'artMedium': song.thumbnailMedium,
        'artHigh': song.thumbnailHigh,
        'artMax': song.thumbnailMax,
      },
    );

    await _audioHandler.playMediaItem(mediaItem);
  } catch (e) {
    print('Error playing song: $e');
  } finally {
    _loadingVideoId = null;
    notifyListeners();
  }
}


  void playPause() {
    if (_audioHandler.playbackState.value.playing) {
      _audioHandler.pause();
    } else {
      _audioHandler.play();
    }
  }

  // Вот недостающий метод
  void seek(Duration position) {
    _audioHandler.seek(position);
  }

  @override
  void dispose() {
    _musicService.dispose();
    super.dispose();
  }
}
