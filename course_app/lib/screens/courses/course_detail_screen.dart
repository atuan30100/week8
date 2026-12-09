import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_theme.dart';
import '../../models/course.dart';
import '../../providers/auth_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/payment_provider.dart';
import '../chat/chat_screen.dart';
import 'lesson_player_screen.dart';

class CourseDetailScreen extends ConsumerStatefulWidget {
  const CourseDetailScreen({super.key, required this.course});
  final Course course;

  @override
  ConsumerState<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends ConsumerState<CourseDetailScreen> {
  bool _enrolling = false;

  Future<void> _enrollFreeCourse() async {
    setState(() => _enrolling = true);
    try {
      await ref.read(paymentActionsProvider).enrollFreeCourse(widget.course.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đã đăng ký khóa học miễn phí.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không thể đăng ký khóa học: $error')),
      );
    } finally {
      if (mounted) setState(() => _enrolling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final free = course.price == 0;
    final supportsCheckout = (course.price * 100).round() >= minimumStripeChargeInCents;
    final enrollmentAsync = ref.watch(enrolledCourseIdsStreamProvider);
    final enrolled = enrollmentAsync.valueOrNull?.contains(course.id) ??
        ref.watch(enrolledCourseIdsProvider).contains(course.id);
    final current = ref.watch(authProvider);
    final instructorUid = course.instructorChatUid;
    var chatLabel = 'Message instructor';
    String? chatHint;
    VoidCallback? onChatPressed;
    if (instructorUid == null || instructorUid.isEmpty) {
      chatHint = 'The instructor has not linked a chat account yet.';
    } else if (current == null) {
      chatHint = 'Sign in to message the instructor.';
    } else if (current.uid == instructorUid) {
      chatLabel = 'Open Chat';
      onChatPressed = () => Navigator.of(context).push<void>(
            MaterialPageRoute(builder: (_) => const ChatScreen()),
          );
    } else if (!enrolled) {
      chatHint = enrollmentAsync.isLoading
          ? 'Checking your enrollment…'
          : 'Enroll in this course to message the instructor.';
    } else {
      onChatPressed = () => openDirectChat(
            context,
            current: current,
            otherUid: instructorUid,
            otherName: course.instructor,
          );
    }

    final bookmarked = ref.watch(bookmarkedCourseIdsProvider).contains(course.id);
    final lessonsAsync = ref.watch(lessonsProvider(course.id));
    final lessons = lessonsAsync.valueOrNull ?? course.lessons;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Course details'),
        actions: [
          IconButton(
            tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark course',
            onPressed: () {
              final next = {...ref.read(bookmarkedCourseIdsProvider)};
              if (!next.remove(course.id)) next.add(course.id);
              ref.read(bookmarkedCourseIdsProvider.notifier).state = next;
            },
            icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_border),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: SizedBox(
                    height: 205,
                    width: double.infinity,
                    child: CachedNetworkImage(
                      imageUrl: course.imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(
                        color: const Color(0xFFEAE9FF),
                        child: const Icon(Icons.play_lesson,
                            color: AppColors.primary, size: 62),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(course.category.toUpperCase(),
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                        letterSpacing: 1)),
                const SizedBox(height: 6),
                Text(course.title,
                    style: const TextStyle(
                        fontSize: 23,
                        height: 1.2,
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 9),
                Text('By ${course.instructor}',
                    style: const TextStyle(color: AppColors.muted)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: onChatPressed,
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(chatLabel),
                  ),
                ),
                if (chatHint != null)
                  Text(chatHint, style: const TextStyle(color: AppColors.muted)),
                const SizedBox(height: 15),
                Row(children: [
                  const Icon(Icons.star_rounded,
                      color: Color(0xFFFFB323)),
                  Text('${course.rating} ',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('(${course.students} students)',
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 12)),
                  const Spacer(),
                  Text(course.level,
                      style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700)),
                ]),
                const SizedBox(height: 21),
                const Text('About this course',
                    style:
                        TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 7),
                Text(course.description,
                    style:
                        const TextStyle(color: AppColors.muted, height: 1.55)),
                const SizedBox(height: 21),
                Row(children: [
                  const Expanded(
                      child: Text('Course content',
                          style: TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16))),
                  Text('${lessons.length} lessons',
                      style:
                          const TextStyle(color: AppColors.muted, fontSize: 12)),
                ]),
                const SizedBox(height: 10),
                if (lessons.isEmpty && !lessonsAsync.isLoading)
                  const Text('No lessons have been published yet.',
                      style: TextStyle(color: AppColors.muted)),
                for (var i = 0; i < lessons.length; i++)
                  _LessonTile(
                    lesson: lessons[i],
                    index: i + 1,
                    onTap: () {
                      if (!lessons[i].isPreview && !enrolled) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Enroll to unlock this lesson.')),
                        );
                        return;
                      }
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LessonPlayerScreen(
                              course: course, lessonIndex: i),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 13, 20, 20),
            color: Colors.white,
            child: Row(children: [
              if (!enrolled) ...[
                Text(free ? 'Free' : '\$${course.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink)),
                const SizedBox(width: 18),
              ],
              Expanded(
                child: SizedBox(
                  height: 50,
                  child: FilledButton(
                    onPressed: _enrolling || (enrolled && lessons.isEmpty) ? null : () async {
                      if (enrolled) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LessonPlayerScreen(
                                course: course, lessonIndex: 0),
                          ),
                        );
                      } else if (free) {
                        await _enrollFreeCourse();
                      } else if (!supportsCheckout) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Giá khóa học trả phí phải từ 0,50 USD.')),
                        );
                      } else {
                        showModalBottomSheet<void>(
                          context: context,
                          isScrollControlled: true,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                          ),
                          builder: (sheetContext) {
                            return Padding(
                              padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + MediaQuery.viewInsetsOf(sheetContext).bottom),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Confirm enrollment', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 14),
                                  Text(course.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 8),
                                  Row(children: [const Text('Payment method'), const Spacer(), const Icon(Icons.credit_card, color: AppColors.primary), const SizedBox(width: 6), const Text('Card')]),
                                  const Divider(height: 28),
                                  Row(children: [const Text('Total', style: TextStyle(fontWeight: FontWeight.w700)), const Spacer(), Text('\$${course.price.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.primary))]),
                                  const SizedBox(height: 16),
                                  SizedBox(width: double.infinity, height: 50, child: FilledButton(
                                    onPressed: () async {
                                      try {
                                        await ref.read(paymentActionsProvider).openCourseCheckout(
                                          courseId: course.id,
                                          title: course.title,
                                          amount: course.price,
                                        );
                                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                                      } catch (error) {
                                        if (!sheetContext.mounted) return;
                                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                                          SnackBar(content: Text('Không thể mở thanh toán: $error')),
                                        );
                                      }
                                    },
                                    child: const Text('Continue to Stripe'),
                                  )),
                                ],
                              ),
                            );
                          },
                        );
                      }
                    },
                    child: Text(
                      enrolled
                          ? (lessons.isEmpty ? 'No lessons yet' : 'Start learning')
                          : (free ? 'Enroll for free' : 'Enroll now'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  const _LessonTile({required this.lesson, required this.index, required this.onTap});
  final Lesson lesson; final int index; final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(onTap: onTap, contentPadding: EdgeInsets.zero, leading: CircleAvatar(radius: 17, backgroundColor: const Color(0xFFEAE9FF), child: Text('$index', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12))), title: Text(lesson.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)), subtitle: Text(lesson.duration, style: const TextStyle(color: AppColors.muted, fontSize: 11)), trailing: Icon(lesson.isPreview ? Icons.play_circle_outline : Icons.lock_outline, color: lesson.isPreview ? AppColors.primary : AppColors.muted, size: 20));
}
