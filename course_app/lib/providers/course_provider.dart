import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/course.dart';
import '../services/api_service.dart';

const _flutterVideo = 'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4';

const _lessons = [
  Lesson(title: 'Welcome to the course', duration: '04:32', isPreview: true, videoUrl: _flutterVideo, thumbnailUrl: 'https://images.unsplash.com/photo-1516321318423-f06f85e504b3?w=900', description: 'Introduction and course roadmap.'),
  Lesson(title: 'Setting up your workspace', duration: '12:18', videoUrl: _flutterVideo, thumbnailUrl: 'https://images.unsplash.com/photo-1498050108023-c5249f4df085?w=900', description: 'Prepare your tools and development workspace.'),
  Lesson(title: 'Core concepts and foundations', duration: '18:45', videoUrl: _flutterVideo, thumbnailUrl: 'https://images.unsplash.com/photo-1515879218367-8466d910aaa4?w=900', description: 'Learn the core concepts used throughout the course.'),
  Lesson(title: 'Build your first real project', duration: '24:10', videoUrl: _flutterVideo, thumbnailUrl: 'https://images.unsplash.com/photo-1555066931-4365d14bab8c?w=900', description: 'Build a complete practical project step by step.'),
];

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

final lessonsProvider = FutureProvider.family<List<Lesson>, String>((ref, courseId) async {
  try {
    final data = await ref.watch(apiServiceProvider).getObject('/courses/$courseId');
    final lessons = data['lessons'];
    if (lessons is! List) return _lessons;
    return lessons.map((item) {
      final map = item as Map<String, dynamic>;
      final seconds = map['duration_seconds'] as int? ?? 0;
      final minutes = seconds ~/ 60;
      final remaining = seconds % 60;
      return Lesson(
        title: map['title']?.toString() ?? 'Untitled lesson',
        duration: seconds == 0 ? 'Preview' : '$minutes:${remaining.toString().padLeft(2, '0')}',
        isPreview: map['is_preview'] == true,
        videoUrl: map['video_url']?.toString(),
        thumbnailUrl: map['thumbnail_url']?.toString(),
        description: map['description']?.toString() ?? '',
      );
    }).toList();
  } catch (_) {
    return _lessons;
  }
});

final courseProvider = Provider<List<Course>>((ref) => const [
  Course(id: 'c1', title: 'Flutter & Dart: Build Real Apps', instructor: 'Sarah Johnson', category: 'Development', description: 'Learn Flutter from the ground up and build polished, production-ready mobile apps. You will work with layouts, state, navigation, and a complete project.', imageUrl: 'https://images.unsplash.com/photo-1551650975-87deedd944c3?w=900', price: 49.99, rating: 4.9, students: 12400, lessons: _lessons),
  Course(id: 'c2', title: 'UI/UX Design Masterclass', instructor: 'Daniel Kim', category: 'Design', description: 'A practical guide to user research, wireframes, visual systems, and interactive prototypes. Create a portfolio-ready product design.', imageUrl: 'https://images.unsplash.com/photo-1561070791-2526d30994b5?w=900', price: 39.99, rating: 4.8, students: 8300, lessons: _lessons),
  Course(id: 'c3', title: 'Python for Data Science', instructor: 'Ava Martinez', category: 'Data Science', description: 'Explore Python, data analysis, and clear visual storytelling through hands-on exercises and real datasets.', imageUrl: 'https://images.unsplash.com/photo-1526379095098-d400fd0bf935?w=900', price: 59.00, rating: 4.7, students: 6800, lessons: _lessons),
  Course(id: 'c4', title: 'Digital Marketing Essentials', instructor: 'Noah Williams', category: 'Business', description: 'Plan campaigns, understand audiences, and measure results across the channels modern businesses use every day.', imageUrl: 'https://images.unsplash.com/photo-1460925895917-afdab827c52f?w=900', price: 34.99, rating: 4.8, students: 5100, lessons: _lessons),
]);

final catalogCoursesProvider = FutureProvider<List<Course>>((ref) async {
  try {
    final data = await ref.watch(apiServiceProvider).getList('/courses');
    final courses = data
        .whereType<Map>()
        .map((item) => Course.fromMap(Map<String, dynamic>.from(item)))
        .toList();
    return courses.isEmpty ? ref.read(courseProvider) : courses;
  } catch (_) {
    return ref.read(courseProvider);
  }
});

final selectedCategoryProvider = StateProvider<String>((ref) => 'All');
final searchQueryProvider = StateProvider<String>((ref) => '');
final enrolledCourseIdsProvider = StateProvider<Set<String>>((ref) => {});
final bookmarkedCourseIdsProvider = StateProvider<Set<String>>((ref) => {});
final visibleCoursesProvider = Provider<List<Course>>((ref) {
  final category = ref.watch(selectedCategoryProvider);
  final query = ref.watch(searchQueryProvider).trim().toLowerCase();
  final courses = ref.watch(catalogCoursesProvider).valueOrNull;
  final catalog = (courses ?? ref.watch(courseProvider))!;
  return catalog.where((course) =>
    (category == 'All' || course.category == category) &&
    (query.isEmpty || course.title.toLowerCase().contains(query) || course.instructor.toLowerCase().contains(query))).toList();
});
