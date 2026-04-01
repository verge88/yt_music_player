import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import 'package:yt_music_player/providers/player_provider.dart';
import 'package:yt_music_player/theme/app_theme.dart';

class PlayerScreen extends StatelessWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerProvider>();
    final song = player.currentSong;

    if (song == null) return const Scaffold();

    return Dismissible(
      key: const Key('player-screen'),
      direction: DismissDirection.down,
      onDismissed: (_) => Navigator.of(context).pop(),
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.expand_more),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text('Playing From YouTube Music',
              style: TextStyle(fontSize: 12, color: Colors.white70)),
          centerTitle: true,
        ),
        body: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          width: double.infinity,
          child: Column(
            children: [
              const Spacer(),
              Hero(
                tag: 'song-art',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: CachedNetworkImage(
                    imageUrl: song.artUri?.toString() ?? '',
                    width: MediaQuery.of(context).size.width * 0.8,
                    height: MediaQuery.of(context).size.width * 0.8,
                    fit: BoxFit.cover,
                    errorWidget: (context, url, error) =>
                        const Icon(Icons.music_note, size: 64),
                  ),
                ),
              ).animate().shimmer(duration: 2.seconds).scale(delay: 200.ms),
              const SizedBox(height: 48),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 24),
                        ),
                        Text(
                          song.artist ?? 'Unknown Artist',
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.favorite_border),
                    onPressed: () {},
                  ),
                ],
              ).animate().fadeIn(delay: 400.ms).slideX(begin: -0.1),
              const SizedBox(height: 32),
              // Real-time Progress with Seeking
              StreamBuilder<Duration>(
                stream: player.positionStream,
                builder: (context, snapshot) {
                  final position = snapshot.data ?? Duration.zero;
                  final duration = song.duration ?? Duration.zero;
                  return Column(
                    children: [
                      Slider(
                        value: position.inSeconds
                            .toDouble()
                            .clamp(0, duration.inSeconds.toDouble()),
                        max: duration.inSeconds.toDouble() > 0
                            ? duration.inSeconds.toDouble()
                            : 1.0,
                        activeColor: AppTheme.primaryColor,
                        inactiveColor: Colors.white.withOpacity(0.1),
                        onChanged: (v) {
                          player.seek(Duration(seconds: v.toInt()));
                        },
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_formatDuration(position),
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.4),
                                  fontSize: 12)),
                          Text(
                            _formatDuration(duration),
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.4),
                                fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              StreamBuilder<PlaybackState>(
                stream: player.playbackStateStream,
                builder: (context, snapshot) {
                  final playing = snapshot.data?.playing ?? false;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.shuffle, size: 24),
                          onPressed: () {}),
                      IconButton(
                          icon: const Icon(Icons.skip_previous, size: 36),
                          onPressed: () {}),
                      Container(
                        height: 80,
                        width: 80,
                        decoration: const BoxDecoration(
                          color: AppTheme.primaryColor,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryColor,
                              blurRadius: 20,
                              spreadRadius: 2,
                            )
                          ],
                        ),
                        child: IconButton(
                          icon: Icon(playing ? Icons.pause : Icons.play_arrow,
                              size: 48, color: Colors.white),
                          onPressed: () => player.playPause(),
                        ),
                      ),
                      IconButton(
                          icon: const Icon(Icons.skip_next, size: 36),
                          onPressed: () {}),
                      IconButton(
                          icon: const Icon(Icons.repeat, size: 24),
                          onPressed: () {}),
                    ],
                  );
                },
              ).animate().fadeIn(delay: 600.ms).slideY(begin: 0.2),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }
}
