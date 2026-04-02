import 'package:yt_music_player/services/music_service.dart';

class PlaylistModel {
  final String id;
  final String name;
  final List<SongModel> songs;
  final DateTime createdAt;

  PlaylistModel({
    required this.id,
    required this.name,
    required this.songs,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'songs': songs.map((s) => s.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory PlaylistModel.fromMap(Map<String, dynamic> map) {
    return PlaylistModel(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      songs: (map['songs'] as List? ?? [])
          .map<SongModel>((s) => SongModel.fromMap(s as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(map['createdAt'] ?? DateTime.now().toIso8601String()),
    );
  }
}
