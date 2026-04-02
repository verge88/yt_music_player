import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:yt_music_player/providers/library_provider.dart';
import 'package:yt_music_player/providers/player_provider.dart';
import 'package:yt_music_player/theme/app_theme.dart';
import 'package:yt_music_player/widgets/track_tile.dart';

class MyScreen extends StatefulWidget {
  const MyScreen({super.key});

  @override
  State<MyScreen> createState() => _MyScreenState();
}

class _MyScreenState extends State<MyScreen> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final library = context.watch<LibraryProvider>();
    final player = context.read<PlayerProvider>();
    if (library.history.isNotEmpty && player.mixRecommendations.isEmpty) {
      player.fetchMixRecommendations(library.history);
    }
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final library = context.watch<LibraryProvider>();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(20.0),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Home',
                  style: Theme.of(context).textTheme.headlineLarge,
                ).animate().fadeIn().slideY(begin: -0.5),
              ),
            ),
            
            // My Mix Section
            if (player.mixRecommendations.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  child: Text(
                    'My mix',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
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
                ).animate().fadeIn(delay: 200.ms).slideX(begin: 0.1),
              ),
            ],

            // Favorites Section
            if (library.favorites.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 30, 20, 10),
                  child: Text(
                    'Favorited',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => TrackTile(song: library.favorites[index]),
                  childCount: library.favorites.length > 5 ? 5 : library.favorites.length,
                ),
              ),
            ],

            // Recently Played Section
            if (library.history.isNotEmpty) ...[
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, 30, 20, 10),
                  child: Text(
                    'History',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => TrackTile(song: library.history[index]),
                  childCount: library.history.length > 10 ? 10 : library.history.length,
                ),
              ),
            ],

            const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
          ],
        ),
      ),
    );
  }
}
