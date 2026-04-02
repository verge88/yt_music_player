import 'package:audio_service/audio_service.dart';
import 'package:yt_music_player/services/audio_handler.dart';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:yt_music_player/models/playlist_model.dart';
import 'package:yt_music_player/services/music_service.dart';
import 'package:yt_music_player/services/storage_service.dart';
class LibraryProvider with ChangeNotifier {
  final StorageService _storageService = StorageService();
  final MyAudioHandler _audioHandler;
  final _uuid = const Uuid();

  List<SongModel> _favorites = [];
  List<PlaylistModel> _playlists = [];
  List<SongModel> _history = [];
  bool _isLoading = true;

  List<SongModel> get favorites => _favorites;
  List<PlaylistModel> get playlists => _playlists;
  List<SongModel> get history => _history;
  bool get isLoading => _isLoading;

  LibraryProvider(this._audioHandler) {
    _loadLibrary();

    _audioHandler.mediaItem.listen((item) {
      if (item != null) {
        final song = SongModel.fromMediaItem(item);
        addToHistory(song);
      }
    });
  }



  Future<void> _loadLibrary() async {
    final data = await _storageService.loadLibrary();
    
    _favorites = (data['favorites'] as List? ?? [])
        .map<SongModel>((s) => SongModel.fromMap(s as Map<String, dynamic>))
        .toList();
    
    _playlists = (data['playlists'] as List? ?? [])
        .map<PlaylistModel>((p) => PlaylistModel.fromMap(p as Map<String, dynamic>))
        .toList();

    _history = (data['history'] as List? ?? [])
        .map<SongModel>((s) => SongModel.fromMap(s as Map<String, dynamic>))
        .toList();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _save() async {
    await _storageService.saveLibrary(
      favorites: _favorites,
      playlists: _playlists,
      history: _history,
    );
  }

  void addToHistory(SongModel song) {
    _history.removeWhere((s) => s.videoId == song.videoId);
    _history.insert(0, song);
    if (_history.length > 50) {
      _history = _history.sublist(0, 50);
    }
    notifyListeners();
    _save();
  }

  // Favorites
  bool isFavorite(String videoId) => _favorites.any((s) => s.videoId == videoId);

  void toggleFavorite(SongModel song) {
    if (isFavorite(song.videoId)) {
      _favorites.removeWhere((s) => s.videoId == song.videoId);
    } else {
      _favorites.insert(0, song);
    }
    notifyListeners();
    _save();
  }

  // Playlists
  void createPlaylist(String name) {
    final newPlaylist = PlaylistModel(
      id: _uuid.v4(),
      name: name,
      songs: [],
      createdAt: DateTime.now(),
    );
    _playlists.insert(0, newPlaylist);
    notifyListeners();
    _save();
  }

  void deletePlaylist(String id) {
    _playlists.removeWhere((p) => p.id == id);
    notifyListeners();
    _save();
  }

  void addSongToPlaylist(String playlistId, SongModel song) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      if (!_playlists[index].songs.any((s) => s.videoId == song.videoId)) {
        _playlists[index].songs.add(song);
        notifyListeners();
        _save();
      }
    }
  }

  void removeSongFromPlaylist(String playlistId, String videoId) {
    final index = _playlists.indexWhere((p) => p.id == playlistId);
    if (index != -1) {
      _playlists[index].songs.removeWhere((s) => s.videoId == videoId);
      notifyListeners();
      _save();
    }
  }
}
