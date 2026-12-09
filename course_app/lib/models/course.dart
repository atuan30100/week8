class Lesson {
  const Lesson({
    required this.title,
    required this.duration,
    this.isPreview = false,
    this.videoUrl,
    this.thumbnailUrl,
    this.description = '',
  });

  final String title;
  final String duration;
  final bool isPreview;
  final String? videoUrl;
  final String? thumbnailUrl;
  final String description;

  factory Lesson.fromMap(Map<String, dynamic> map) {
    final seconds = map['duration_seconds'] is num
        ? (map['duration_seconds'] as num).toInt()
        : null;
    final duration = map['duration']?.toString();
    String formattedDuration = duration?.isNotEmpty == true
        ? duration!
        : seconds == null || seconds == 0
            ? 'Preview'
            : '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

    return Lesson(
      title: map['title']?.toString() ?? 'Untitled lesson',
      duration: formattedDuration,
      isPreview: map['is_preview'] == true,
      videoUrl: map['video_url']?.toString(),
      thumbnailUrl: map['thumbnail_url']?.toString(),
      description: map['description']?.toString() ?? '',
    );
  }
}

class Course {
  const Course({required this.id, required this.title, required this.instructor,
    required this.category, required this.description, required this.imageUrl,
    required this.price, required this.rating, required this.students,
    required this.lessons, this.level = 'Beginner', this.instructorChatUid});
  final String id, title, instructor, category, description, imageUrl, level;
  final String? instructorChatUid;
  final double price, rating;
  final int students;
  final List<Lesson> lessons;
  String get lessonCount => '${lessons.length} lessons';

  factory Course.fromMap(Map<String, dynamic> map) {
    final category = map['category'] is Map<String, dynamic>
        ? (map['category'] as Map<String, dynamic>)['name']?.toString()
        : null;
    final lessons = map['lessons'] is List
        ? (map['lessons'] as List)
            .whereType<Map>()
            .map((item) => Lesson.fromMap(Map<String, dynamic>.from(item)))
            .toList()
        : const <Lesson>[];

    return Course(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Untitled course',
      instructor: map['instructor']?.toString() ?? 'Learnify Team',
      instructorChatUid: map['instructor_chat_uid'] as String?,
      category: category ?? 'General',
      description: map['description']?.toString() ?? '',
      imageUrl: map['thumbnail_url']?.toString() ??
          'https://images.unsplash.com/photo-1516321318423-f06f85e504b3?w=900',
      price: (map['price'] is num)
          ? (map['price'] as num).toDouble()
          : double.tryParse(map['price']?.toString() ?? '0') ?? 0,
      rating: (map['rating'] is num)
          ? (map['rating'] as num).toDouble()
          : double.tryParse(map['rating']?.toString() ?? '0') ?? 0,
      students: (map['student_count'] is num)
          ? (map['student_count'] as num).toInt()
          : int.tryParse(map['student_count']?.toString() ?? '0') ?? 0,
      lessons: lessons,
      level: map['level']?.toString() ?? 'Beginner',
    );
  }
}
