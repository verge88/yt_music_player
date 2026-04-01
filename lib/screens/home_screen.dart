import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yt_music_player/providers/player_provider.dart';
import 'package:yt_music_player/widgets/track_tile.dart';
import 'package:yt_music_player/widgets/mini_player.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:yt_music_player/theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  void _onSearch(String query) {
    if (query.isNotEmpty) {
      context.read<PlayerProvider>().search(query);
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();

    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good evening',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ).animate().fadeIn().slideY(begin: -0.5),
                      const SizedBox(height: 20),
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: TextField(
                          controller: _searchController,
                          onSubmitted: _onSearch,
                          decoration: InputDecoration(
                            hintText: 'Search songs, artists, albums...',
                            prefixIcon: const Icon(Icons.search, color: Colors.white70),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.all(16),
                          ),
                        ),
                      ).animate().fadeIn(delay: 200.ms).scale(),
                    ],
                  ),
                ),
                Expanded(
                  child: player.isSearching
                      ? const Center(child: CircularProgressIndicator())
                      : player.searchResults.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.music_note, size: 64, color: Colors.white.withOpacity(0.1)),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Discover your next favorite song',
                                    style: TextStyle(color: Colors.white.withOpacity(0.4)),
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              itemCount: player.searchResults.length,
                              padding: const EdgeInsets.only(bottom: 80),
                              itemBuilder: (context, index) {
                                return TrackTile(song: player.searchResults[index]);
                              },
                            ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: const MiniPlayer().animate().fadeIn(delay: 500.ms).slideY(begin: 0.5),
          ),
        ],
      ),
    );
  }
}
