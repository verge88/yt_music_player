import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yt_music_player/providers/library_provider.dart';
import 'package:yt_music_player/providers/player_provider.dart';
import 'package:yt_music_player/screens/home_screen.dart';
import 'package:yt_music_player/services/audio_handler.dart';
import 'package:yt_music_player/theme/app_theme.dart';

late MyAudioHandler _audioHandler;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  _audioHandler = await AudioService.init(
    builder: () => MyAudioHandler(),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.antigravity.ytmusic.channel.audio',
      androidNotificationChannelName: 'Music Playback',
      androidStopForegroundOnPause: true,
    ),
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PlayerProvider(_audioHandler)),
        ChangeNotifierProvider(create: (_) => LibraryProvider(_audioHandler)),
      ],
      child: const YTMusicApp(),
    ),
  );
}

class YTMusicApp extends StatelessWidget {
  const YTMusicApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YouTube Music Player',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const HomeScreen(),
    );
  }
}
