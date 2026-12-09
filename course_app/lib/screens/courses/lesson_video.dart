import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player/youtube_player.dart';

import '../../config/app_theme.dart';
import '../../utils/youtube_url.dart';

const _background = Color(0xFF202138);

class LessonVideo extends StatelessWidget {
  const LessonVideo({super.key, required this.url});

  final String? url;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url?.trim() ?? '');
    if (uri == null ||
        !uri.hasAuthority ||
        !{'https', 'http'}.contains(uri.scheme)) {
      return _VideoMessage(
        url == null || url!.trim().isEmpty
            ? 'This lesson has no video yet.'
            : 'This lesson has an invalid video URL.',
      );
    }
    if (isYouTubeUrl(uri)) {
      final videoId = youtubeVideoId(uri);
      return videoId == null
          ? const _VideoMessage('Enter a link to a specific YouTube video.')
          : _YouTubeLessonVideo(key: ValueKey(videoId), videoId: videoId);
    }
    return _DirectLessonVideo(key: ValueKey(uri), uri: uri);
  }
}

class _VideoMessage extends StatelessWidget {
  const _VideoMessage(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: _background,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white)),
            ),
          ),
        ),
      );
}

class _YouTubeLessonVideo extends StatefulWidget {
  const _YouTubeLessonVideo({super.key, required this.videoId});
  final String videoId;

  @override
  State<_YouTubeLessonVideo> createState() => _YouTubeLessonVideoState();
}

class _YouTubeLessonVideoState extends State<_YouTubeLessonVideo> {
  late final _controller =
      YoutubePlayerController.fromVideoId(videoId: widget.videoId);
  late final _supportsEmbed = kIsWeb ||
      const {TargetPlatform.android, TargetPlatform.iOS, TargetPlatform.macOS}
          .contains(defaultTargetPlatform);

  @override
  void dispose() {
    if (_supportsEmbed) _controller.close();
    super.dispose();
  }

  Future<void> _openOnYouTube() async {
    final uri = Uri.https('www.youtube.com', '/watch', {'v': widget.videoId});
    bool opened;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open YouTube.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          if (_supportsEmbed)
            LayoutBuilder(
              builder: (_, constraints) => YoutubePlayer(
                controller: _controller,
                backgroundColor: _background,
                aspectRatio: constraints.maxWidth >= 200 * 16 / 9
                    ? 16 / 9
                    : constraints.maxWidth / 200,
              ),
            )
          else
            const _VideoMessage('Watch this lesson on YouTube.'),
          if (_supportsEmbed)
            YoutubeValueBuilder(
              controller: _controller,
              builder: (_, value) {
                final message = switch (value.error) {
                  YoutubeError.notEmbeddable =>
                    'The owner has disabled playback outside YouTube.',
                  YoutubeError.videoNotFound =>
                    'This YouTube video is unavailable or private.',
                  YoutubeError.none when value.loadError == null => null,
                  _ => 'Could not load the YouTube player.',
                };
                return message == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        child: Text(message, textAlign: TextAlign.center),
                      );
              },
            ),
          TextButton.icon(
            onPressed: _openOnYouTube,
            icon: const Icon(Icons.open_in_new, size: 16),
            label: const Text('Open in YouTube'),
          ),
        ],
      );
}

class _DirectLessonVideo extends StatefulWidget {
  const _DirectLessonVideo({super.key, required this.uri});
  final Uri uri;

  @override
  State<_DirectLessonVideo> createState() => _DirectLessonVideoState();
}

class _DirectLessonVideoState extends State<_DirectLessonVideo> {
  late final _controller = VideoPlayerController.networkUrl(widget.uri);
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    if (mounted) await _play();
  }

  Future<void> _play() async {
    try {
      await _controller.play();
    } catch (_) {
      // Web browsers may require the user to press Play to start playback.
      if (mounted && _controller.value.isPlaying) await _controller.pause();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatPosition(Duration position) {
    final minutes = position.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = position.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '${position.inHours > 0 ? '${position.inHours}:' : ''}$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: _controller,
        builder: (context, value, _) {
          if (_failed || value.hasError) {
            return const _VideoMessage('Could not play this video.');
          }
          return AspectRatio(
            aspectRatio: 16 / 9,
            child: ColoredBox(
              color: _background,
              child: !value.isInitialized
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white))
                  : Stack(
                      fit: StackFit.expand,
                      children: [
                        FittedBox(
                          fit: BoxFit.contain,
                          child: SizedBox(
                            width: value.size.width,
                            height: value.size.height,
                            child: VideoPlayer(_controller),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 8,
                          child: Row(
                            children: [
                              IconButton(
                                onPressed:
                                    value.isPlaying ? _controller.pause : _play,
                                icon: Icon(
                                  value.isPlaying
                                      ? Icons.pause_circle_filled
                                      : Icons.play_circle_fill,
                                  color: Colors.white,
                                  size: 38,
                                ),
                              ),
                              Expanded(
                                child: VideoProgressIndicator(
                                  _controller,
                                  allowScrubbing: true,
                                  colors: const VideoProgressColors(
                                    playedColor: AppColors.primary,
                                    bufferedColor: Color(0x66FFFFFF),
                                    backgroundColor: Color(0x55FFFFFF),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(_formatPosition(value.position),
                                  style: const TextStyle(
                                      color: Colors.white, fontSize: 10)),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          );
        },
      );
}
