import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yt_music_player/providers/library_provider.dart';
import 'package:yt_music_player/theme/app_theme.dart';
import 'package:yt_music_player/widgets/track_tile.dart';
import 'package:flutter_animate/flutter_animate.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Your Library', style: TextStyle(fontWeight: FontWeight.bold)),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Favorites'),
              Tab(text: 'Playlists'),
            ],
            indicatorColor: AppTheme.primaryColor,
            labelColor: AppTheme.primaryColor,
            unselectedLabelColor: Colors.white70,
          ),
        ),
        body: TabBarView(
          children: [
            _FavoritesTab(),
            _PlaylistsTab(),
          ],
        ),
      ),
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final favorites = library.favorites;

    if (favorites.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.favorite_border, size: 64, color: Colors.white.withOpacity(0.1)),
            const SizedBox(height: 16),
            const Text('No favorite songs yet', style: TextStyle(color: Colors.white54)),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: favorites.length,
      padding: const EdgeInsets.only(bottom: 80, top: 10),
      itemBuilder: (context, index) {
        return TrackTile(song: favorites[index]);
      },
    );
  }
}

class _PlaylistsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final library = context.watch<LibraryProvider>();
    final playlists = library.playlists;

    return ListView(
      padding: const EdgeInsets.only(bottom: 80, top: 10),
      children: [
        ListTile(
          leading: const CircleAvatar(
            backgroundColor: AppTheme.primaryColor,
            child: Icon(Icons.add, color: Colors.white),
          ),
          title: const Text('Create Playlist'),
          onTap: () => _showCreatePlaylistDialog(context),
        ),
        const Divider(color: Colors.white10),
        ...playlists.map((playlist) => ListTile(
          leading: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.playlist_play, color: Colors.white54),
          ),
          title: Text(playlist.name),
          subtitle: Text('${playlist.songs.length} songs', style: const TextStyle(color: Colors.white38)),
          trailing: IconButton(
            icon: const Icon(Icons.delete_outline, size: 20, color: Colors.white24),
            onPressed: () => library.deletePlaylist(playlist.id),
          ),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => PlaylistDetailScreen(playlist: playlist)),
          ),
        )),
      ],
    );
  }

  void _showCreatePlaylistDialog(BuildContext context) async {
    final library = context.read<LibraryProvider>();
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
    }
  }
}

class PlaylistDetailScreen extends StatelessWidget {
  final dynamic playlist; // Using dynamic for simplicity or import PlaylistModel
  const PlaylistDetailScreen({super.key, required this.playlist});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(playlist.name)),
      body: playlist.songs.isEmpty
          ? const Center(child: Text('This playlist is empty', style: TextStyle(color: Colors.white54)))
          : ListView.builder(
              itemCount: playlist.songs.length,
              itemBuilder: (context, index) => TrackTile(song: playlist.songs[index]),
            ),
    );
  }
}
