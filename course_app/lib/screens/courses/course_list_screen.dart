import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../config/app_theme.dart';
import '../../providers/course_provider.dart';
import 'course_detail_screen.dart';

class CourseListScreen extends ConsumerWidget {
  const CourseListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final courses = ref.watch(visibleCoursesProvider);
    final selectedCategory = ref.watch(selectedCategoryProvider);
    final categories = <String>{
      'All',
      ...ref.watch(catalogCoursesProvider).valueOrNull?.map((course) => course.category) ?? ref.watch(courseProvider).map((course) => course.category),
    }.toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Hello,', style: TextStyle(fontSize: 14, color: AppColors.muted)),
                    const SizedBox(height: 2),
                    const Text('What will you learn today?', style: TextStyle(fontSize: 22, color: AppColors.ink, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 18),
                    TextField(
                      onChanged: (value) => ref.read(searchQueryProvider.notifier).state = value,
                      decoration: const InputDecoration(
                        hintText: 'Search courses or instructors',
                        prefixIcon: Icon(Icons.search),
                        suffixIcon: Icon(Icons.tune_rounded),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      height: 150,
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF1C56A5), Color(0xFF5D1A9A)]),
                      ),
                      child: const Row(
                        children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [Text('Featured course', style: TextStyle(color: Color(0xFFD4D2FF), fontSize: 11, fontWeight: FontWeight.w700)), SizedBox(height: 7), Text('Learn practical skills\nfrom expert teachers', style: TextStyle(color: Colors.white, fontSize: 17, height: 1.15, fontWeight: FontWeight.w800))])),
                          Icon(Icons.school_rounded, color: Colors.white, size: 82),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text('Categories', style: TextStyle(fontSize: 17, color: AppColors.ink, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final category = categories[i];
                          final selected = selectedCategory == category;
                          return ChoiceChip(
                            label: Text(category),
                            selected: selected,
                            showCheckmark: false,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(color: selected ? Colors.white : AppColors.ink, fontSize: 11, fontWeight: FontWeight.w700),
                            onSelected: (_) => ref.read(selectedCategoryProvider.notifier).state = category,
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(children: [const Expanded(child: Text('Popular courses', style: TextStyle(fontSize: 17, color: AppColors.ink, fontWeight: FontWeight.w800))), Text('${courses.length} courses', style: const TextStyle(color: AppColors.muted, fontSize: 12))]),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
            if (courses.isEmpty)
              const SliverFillRemaining(child: Center(child: Text('No courses found', style: TextStyle(color: AppColors.muted))))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) {
                      final course = courses[i];
                      final bookmarked = ref.watch(bookmarkedCourseIdsProvider).contains(course.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course))),
                          child: Container(
                            height: 126,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                            child: Row(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: CachedNetworkImage(
                                    imageUrl: course.imageUrl,
                                    width: 112,
                                    height: 106,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Container(
                                      width: 112,
                                      height: 106,
                                      color: const Color(0xFFEAE9FF),
                                      child: const Icon(Icons.play_lesson, color: AppColors.primary, size: 44),
                                    ),
                                    errorWidget: (context, url, error) => Container(
                                      width: 112,
                                      height: 106,
                                      color: const Color(0xFFEAE9FF),
                                      child: const Icon(Icons.play_lesson, color: AppColors.primary, size: 44),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(course.category, style: const TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w800)),
                                      const SizedBox(height: 5),
                                      Text(course.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14, height: 1.2, fontWeight: FontWeight.w800)),
                                      const SizedBox(height: 6),
                                      Text('By ${course.instructor}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
                                      const Spacer(),
                                      Row(
                                        children: [
                                          const Icon(Icons.star_rounded, color: Color(0xFFFFB323), size: 16),
                                          Text('${course.rating}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                                          const Spacer(),
                                          Text('\$${course.price.toStringAsFixed(2)}', style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w800)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark',
                                  onPressed: () {
                                    final next = {...ref.read(bookmarkedCourseIdsProvider)};
                                    if (!next.remove(course.id)) next.add(course.id);
                                    ref.read(bookmarkedCourseIdsProvider.notifier).state = next;
                                  },
                                  icon: Icon(bookmarked ? Icons.bookmark : Icons.bookmark_border, color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: courses.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
