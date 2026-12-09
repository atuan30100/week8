import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_theme.dart';
import '../../providers/course_provider.dart';
import '../../providers/payment_provider.dart';
import '../courses/lesson_player_screen.dart';

class MyLearningScreen extends ConsumerWidget {
  const MyLearningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrollmentAsync = ref.watch(enrolledCourseIdsStreamProvider);
    final Set<String> enrolledIds =
        enrollmentAsync.valueOrNull ?? ref.watch(enrolledCourseIdsProvider);
    final catalog = (ref.watch(catalogCoursesProvider).valueOrNull ?? ref.watch(courseProvider))!;
    final courses = catalog.where((course) => enrolledIds.contains(course.id)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('My Learning', style: TextStyle(fontWeight: FontWeight.w800))),
      body: courses.isEmpty
          ? const Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.play_lesson_outlined, size: 64, color: AppColors.primary),
                SizedBox(height: 12),
                Text('You have no enrolled courses', style: TextStyle(fontWeight: FontWeight.w800)),
                SizedBox(height: 6),
                Text('Enroll in a course to start learning', style: TextStyle(color: AppColors.muted)),
              ]),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(18),
              itemCount: courses.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final course = courses[i];
                return InkWell(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => LessonPlayerScreen(course: course, lessonIndex: 0))),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [
                      ClipRRect(borderRadius: BorderRadius.circular(12), child: CachedNetworkImage(imageUrl: course.imageUrl, width: 100, height: 82, fit: BoxFit.cover, placeholder: (_, __) => const ColoredBox(color: Color(0xFFEAE9FF)), errorWidget: (_, __, ___) => const ColoredBox(color: Color(0xFFEAE9FF), child: Icon(Icons.play_lesson, color: AppColors.primary)))),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(course.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800)), const SizedBox(height: 6), Text(course.instructor, style: const TextStyle(color: AppColors.muted, fontSize: 12)), const SizedBox(height: 10), const LinearProgressIndicator(value: 0.25, color: AppColors.primary, backgroundColor: Color(0xFFEAE9FF))])),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right),
                    ]),
                  ),
                );
              },
            ),
    );
  }
}
