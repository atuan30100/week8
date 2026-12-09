import 'package:course_app/utils/youtube_url.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('extracts video IDs from supported YouTube links', () {
    const id = '4jGTmR3J7Qs';
    for (final url in [
      'https://youtu.be/$id?si=shared',
      'https://www.youtube.com/watch?v=$id&list=playlist',
      'https://m.youtube.com/shorts/$id',
      'https://www.youtube.com/live/$id',
      'https://www.youtube-nocookie.com/embed/$id',
    ]) {
      expect(youtubeVideoId(Uri.parse(url)), id, reason: url);
    }
  });

  test('does not treat non-video or non-YouTube links as embeds', () {
    for (final url in [
      'https://www.youtube.com/playlist?list=playlist',
      'https://youtu.be/invalid',
      'https://youtube.com.example.org/watch?v=4jGTmR3J7Qs',
      'https://example.org/video.mp4',
    ]) {
      expect(youtubeVideoId(Uri.parse(url)), isNull, reason: url);
    }
  });
}
