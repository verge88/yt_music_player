import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:yt_music_player/services/audio_handler.dart';
import 'package:yt_music_player/services/music_service.dart';

class PlayerProvider with ChangeNotifier {
  final MusicService _musicService = MusicService();
  final MyAudioHandler _audioHandler;

  MediaItem? _currentSong;
  List<SongModel> _searchResults = [];
  bool _isSearching = false;

  String? _loadingVideoId;
  String? get loadingVideoId => _loadingVideoId;
  bool isLoadingSong(String videoId) => _loadingVideoId == videoId;

  MediaItem? get currentSong => _currentSong;
  List<SongModel> get searchResults => _searchResults;
  bool get isSearching => _isSearching;

  Stream<Duration> get positionStream =>
      _audioHandler.playbackState.map((state) => state.position).distinct();
  Stream<PlaybackState> get playbackStateStream =>
      _audioHandler.playbackState;

  PlayerProvider(this._audioHandler) {
    _audioHandler.mediaItem.listen((item) {
      _currentSong = item;
      notifyListeners();
    });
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
        artUri: Uri.parse(song.thumbnailUrl),
        extras: {'url': url},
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
