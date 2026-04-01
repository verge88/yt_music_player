import 'package:youtube_explode_dart/youtube_explode_dart.dart';

void main() async {
  final yt = YoutubeExplode();
  try {
    final manifest = await yt.videos.streamsClient.getManifest('60ItHLz5WEA');
    final streamInfo = manifest.audioOnly.withHighestBitrate();
    // Does streamInfo have headers? let's introspect
    print('Has headers property?');
    // Using dynamic to avoid compiler error if it doesn't
    final dynamic info = streamInfo;
    try {
      print((info.headers as Map<String, String>?) ?? 'no headers');
    } catch(e) {
      print('Not available');
    }
  } catch (e) {
  } finally {
    yt.close();
  }
}
