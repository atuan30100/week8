import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_theme.dart';
import '../../models/course.dart';
import '../../providers/course_provider.dart';
import 'lesson_video.dart';

class LessonPlayerScreen extends ConsumerStatefulWidget {
  const LessonPlayerScreen({
    super.key,
    required this.course,
    required this.lessonIndex,
  });

  final Course course;
  final int lessonIndex;

  @override
  ConsumerState<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends ConsumerState<LessonPlayerScreen> {
  late int lessonIndex;

  @override
  void initState() {
    super.initState();
    lessonIndex = widget.lessonIndex;
  }

  void openLessonAt(int index) => setState(() => lessonIndex = index);

  @override
  Widget build(BuildContext context) {
    final lessonAsync = ref.watch(lessonsProvider(widget.course.id));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('Course player')),
      body: lessonAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Could not load lessons')),
        data: (loadedLessons) {
          if (loadedLessons.isEmpty) {
            return const Center(
                child: Text('No lessons have been published yet.'));
          }
          if (lessonIndex < 0 || lessonIndex >= loadedLessons.length)
            lessonIndex = 0;
          final lesson = loadedLessons[lessonIndex];

          final progress = (lessonIndex + 1) / loadedLessons.length;

          return Column(
            children: [
              LessonVideo(
                key: ValueKey((lessonIndex, lesson.videoUrl)),
                url: lesson.videoUrl,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(widget.course.title,
                        style: const TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 7),
                    Text('Lesson ${lessonIndex + 1} · ${lesson.duration}',
                        style: const TextStyle(color: AppColors.muted)),
                    if (lesson.description.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(lesson.description,
                          style: const TextStyle(
                              color: AppColors.muted, height: 1.5)),
                    ],
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        const Expanded(
                            child: Text('Course lessons',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800))),
                        Text('${(progress * 100).round()}% complete',
                            style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 12,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                        value: progress,
                        color: AppColors.primary,
                        backgroundColor: const Color(0xFFEAE9FF),
                        borderRadius: BorderRadius.circular(10)),
                    const SizedBox(height: 12),
                    for (var i = 0; i < loadedLessons.length; i++)
                      _LessonTile(
                        lesson: loadedLessons[i],
                        selected: i == lessonIndex,
                        index: i,
                        onTap: () => openLessonAt(i),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                            child: OutlinedButton.icon(
                                onPressed: lessonIndex > 0
                                    ? () => openLessonAt(lessonIndex - 1)
                                    : null,
                                icon: const Icon(Icons.arrow_back_rounded),
                                label: const Text('Previous'))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: FilledButton.icon(
                                onPressed:
                                    lessonIndex < loadedLessons.length - 1
                                        ? () => openLessonAt(lessonIndex + 1)
                                        : null,
                                icon: const Icon(Icons.arrow_forward_rounded),
                                label: const Text('Next'))),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile(
      {required this.lesson,
      required this.selected,
      required this.index,
      required this.onTap});

  final Lesson lesson;
  final bool selected;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: selected ? const Color(0xFFF1F0FF) : Colors.white,
            borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: lesson.thumbnailUrl == null
                  ? Container(
                      width: 68,
                      height: 52,
                      color: const Color(0xFFEAE9FF),
                      child: const Icon(Icons.play_lesson,
                          color: AppColors.primary))
                  : CachedNetworkImage(
                      imageUrl: lesson.thumbnailUrl!,
                      width: 68,
                      height: 52,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                          width: 68,
                          height: 52,
                          color: const Color(0xFFEAE9FF),
                          child: const Icon(Icons.play_lesson,
                              color: AppColors.primary)),
                      errorWidget: (_, __, ___) => Container(
                          width: 68,
                          height: 52,
                          color: const Color(0xFFEAE9FF),
                          child: const Icon(Icons.play_lesson,
                              color: AppColors.primary)),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(lesson.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 5),
                  Text(lesson.duration,
                      style:
                          const TextStyle(color: AppColors.muted, fontSize: 11))
                ])),
            Icon(
                selected
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_outline,
                color: selected ? AppColors.primary : AppColors.muted),
          ],
        ),
      ),
    );
  }
}
