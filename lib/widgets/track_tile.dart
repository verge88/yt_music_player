import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:yt_music_player/providers/library_provider.dart';
import 'package:yt_music_player/providers/player_provider.dart';
import 'package:yt_music_player/services/music_service.dart';
import 'package:yt_music_player/models/playlist_model.dart';

class TrackTile extends StatelessWidget {
  final SongModel song;

  const TrackTile({super.key, required this.song});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final isLoading = player.isLoadingSong(song.videoId);
    final isPlaying = player.currentSong?.id == song.videoId;

    return InkWell(
      onTap: isLoading
          ? null
          : () => context.read<PlayerProvider>().playSong(song),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isPlaying
              ? Colors.white.withOpacity(0.05)
              : Colors.transparent,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CachedNetworkImage(
                      imageUrl: song.thumbnailLow, // маленькая картинка для списка
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(color: Colors.grey[900]),
                      errorWidget: (context, url, error) => const Icon(Icons.music_note),
                    ),

                  // Индикатор загрузки поверх обложки
                  if (isLoading)
                    Container(
                      width: 56,
                      height: 56,
                      color: Colors.black54,
                      child: const Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  // Иконка «сейчас играет»
                  if (isPlaying && !isLoading)
                    Container(
                      width: 56,
                      height: 56,
                      color: Colors.black54,
                      child: const Center(
                        child: Icon(
                          Icons.equalizer,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isPlaying ? Colors.greenAccent : Colors.white,
                    ),
                  ),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.6), fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (isLoading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white38,
                ),
              )
            else
              Text(
                _formatDuration(song.duration),
                style: TextStyle(
                    color: Colors.white.withOpacity(0.4), fontSize: 12),
              ),
            const SizedBox(width: 8),
            Consumer<LibraryProvider>(
              builder: (context, library, _) {
                final isFav = library.isFavorite(song.videoId);
                return IconButton(
                  icon: Icon(
                    isFav ? Icons.favorite : Icons.favorite_border,
                    color: isFav ? Colors.red : Colors.white54,
                    size: 20,
                  ),
                  onPressed: () => library.toggleFavorite(song),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.more_vert, color: Colors.white54, size: 20),
              onPressed: () => _showPlaylistPicker(context),
            ),
          ],
        ),
      ).animate().fadeIn(duration: 400.ms).slideX(begin: 0.1),
    );
  }

  void _showPlaylistPicker(BuildContext context) {
    final library = context.read<LibraryProvider>();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Add to Playlist',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: const Icon(Icons.add),
                    title: const Text('Create New Playlist'),
                    onTap: () async {
                      final nameCtrl = TextEditingController();
                      final name = await showDialog<String>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('New Playlist'),
                          content: TextField(
                            controller: nameCtrl,
                            autofocus: true,
                            decoration: const InputDecoration(hintText: 'Playlist Name'),
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                            TextButton(onPressed: () => Navigator.pop(context, nameCtrl.text), child: const Text('Create')),
                          ],
                        ),
                      );
                      if (name != null && name.isNotEmpty) {
                        library.createPlaylist(name);
                        setModalState(() {}); // Refresh list in modal
                      }
                    },
                  ),
                  const Divider(color: Colors.white24),
                  if (library.playlists.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20.0),
                      child: Text('No playlists yet', style: TextStyle(color: Colors.white54)),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: library.playlists.length,
                        itemBuilder: (context, index) {
                          final playlist = library.playlists[index];
                          return ListTile(
                            leading: const Icon(Icons.playlist_play),
                            title: Text(playlist.name),
                            onTap: () {
                              library.addSongToPlaylist(playlist.id, song);
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Added to ${playlist.name}')),
                              );
                            },
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }
}
