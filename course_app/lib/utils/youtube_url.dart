const _youtubeHosts = {
  'youtu.be',
  'www.youtu.be',
  'youtube.com',
  'www.youtube.com',
  'm.youtube.com',
  'music.youtube.com',
  'youtube-nocookie.com',
  'www.youtube-nocookie.com',
};

bool isYouTubeUrl(Uri uri) => _youtubeHosts.contains(uri.host.toLowerCase());

String? youtubeVideoId(Uri uri) {
  if ((uri.scheme != 'http' && uri.scheme != 'https') || !isYouTubeUrl(uri)) {
    return null;
  }

  final parts = uri.pathSegments;
  final host = uri.host.toLowerCase();
  final id = switch (parts) {
    [final id] when host == 'youtu.be' || host == 'www.youtu.be' => id,
    ['watch'] => uri.queryParameters['v'],
    ['shorts' || 'embed' || 'live' || 'v', final id] => id,
    _ => null,
  };
  return id != null && RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(id) ? id : null;
}
