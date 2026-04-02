import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:yt_music_player/providers/library_provider.dart';
import 'package:yt_music_player/providers/player_provider.dart';
import 'package:yt_music_player/theme/app_theme.dart';
import 'package:yt_music_player/widgets/track_tile.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController();

  void _onSearch(String query) {
    if (query.isNotEmpty) {
      context.read<PlayerProvider>().search(query);
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();

    return SafeArea(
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
                    decoration: const InputDecoration(
                      hintText: 'Search songs, artists, albums...',
                      prefixIcon: Icon(Icons.search, color: Colors.white70),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.all(16),
                    ),
                  ),
                ).animate().fadeIn(delay: 200.ms).scale(),
              ],
            ),
          ),
          Expanded(
            child: player.isSearching
                ? const Center(child: CircularProgressIndicator())
                : NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification is ScrollUpdateNotification) {
                        final offset = player.mixRecommendations.isNotEmpty ? 250.0 : 0.0;
                        final pixels = (notification.metrics.pixels - offset).clamp(0.0, double.infinity);
                        final first = (pixels / 72).floor();
                        final last = first + (notification.metrics.viewportDimension / 72).ceil() + 3;
                        player.prefetchVisibleTracks(first, last);
                      }
                      return false;
                    },
                    child: ListView(
                      padding: const EdgeInsets.only(bottom: 80),
                      children: [
                        if (player.searchResults.isEmpty && player.mixRecommendations.isNotEmpty)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 20),
                                child: Text(
                                  'Recommended for You',
                                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 200,
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  itemCount: player.mixRecommendations.length,
                                  itemBuilder: (context, index) {
                                    final song = player.mixRecommendations[index];
                                    return GestureDetector(
                                      onTap: () => player.playSong(song),
                                      child: Container(
                                        width: 140,
                                        margin: const EdgeInsets.symmetric(horizontal: 8),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(12),
                                              child: CachedNetworkImage(
                                                imageUrl: song.thumbnailMedium,
                                                width: 140,
                                                height: 140,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(song.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(fontWeight: FontWeight.bold)),
                                            Text(song.artist,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(color: Colors.white54, fontSize: 12)),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 32),
                            ],
                          ).animate().fadeIn().slideX(begin: 0.1),
                        if (player.searchResults.isEmpty && player.mixRecommendations.isEmpty)
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const SizedBox(height: 100),
                                Icon(Icons.music_note, size: 64, color: Colors.white.withOpacity(0.1)),
                                const SizedBox(height: 16),
                                Text(
                                  'Discover your next favorite song',
                                  style: TextStyle(color: Colors.white.withOpacity(0.4)),
                                ),
                              ],
                            ),
                          )
                        else
                          ...player.searchResults.map((song) => TrackTile(song: song)).toList(),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final library = context.watch<LibraryProvider>();
    final player = context.read<PlayerProvider>();
    if (library.history.isNotEmpty && player.mixRecommendations.isEmpty) {
      player.fetchMixRecommendations(library.history);
    }
  }
}
