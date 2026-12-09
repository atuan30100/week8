import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../providers/course_provider.dart';
import '../../services/admin_course_api.dart';
import 'admin_course_editor.dart';
import 'admin_directory_screen.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends ConsumerState<AdminDashboardScreen> {
  int? updating;

  void _refresh() {
    ref.invalidate(adminCoursesProvider);
    ref.invalidate(catalogCoursesProvider);
  }

  void _openDirectory(AdminDirectory directory) {
    Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => AdminDirectoryScreen(directory: directory),
    ));
  }

  Future<void> _edit(AdminCourseData data, [AdminRecord? record]) async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) =>
          AdminCourseEditor(categories: data.categories, record: record),
    ));
    if (mounted && changed == true) _refresh();
  }

  Future<void> _setStatus(AdminRecord course, bool published) async {
    if (updating != null) return;
    final id = course['id'] as int;
    setState(() => updating = id);
    try {
      await ref.read(adminCourseApiProvider).updateStatus(
            id,
            published ? 'draft' : 'published',
          );
      if (mounted) _refresh();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => updating = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(adminCoursesProvider);
    final data = state.valueOrNull;
    return Scaffold(
      appBar: AppBar(
        title:
            Text(data?.isAdmin == true ? 'Admin dashboard' : 'Manage courses'),
      ),
      floatingActionButton: data == null
          ? null
          : FloatingActionButton.extended(
              onPressed: updating == null ? () => _edit(data) : null,
              icon: const Icon(Icons.add),
              label: const Text('Create course'),
            ),
      body: SafeArea(
        child: state.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _Retry(message: '$error', onRetry: _refresh),
          data: (data) => data == null
              ? const Center(child: Text('Sign in to manage courses.'))
              : RefreshIndicator(
                  onRefresh: () async {
                    _refresh();
                    await ref.read(adminCoursesProvider.future);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
                    children: [
                      Text(data.isAdmin ? 'Courses' : 'My courses',
                          style: Theme.of(context).textTheme.headlineSmall),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          if (data.isAdmin) ...[
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _openDirectory(AdminDirectory.orders),
                              icon: const Icon(Icons.receipt_long_outlined),
                              label: const Text('Orders'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _openDirectory(AdminDirectory.users),
                              icon: const Icon(Icons.people_outline),
                              label: const Text('Users'),
                            ),
                          ] else
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _openDirectory(AdminDirectory.catalog),
                              icon: const Icon(Icons.menu_book_outlined),
                              label: const Text('Published catalog'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (data.courses.isEmpty)
                        const Card(
                            child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Text('No courses yet.'),
                        )),
                      for (final course in data.courses) ...[
                        _courseCard(data, course),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _courseCard(AdminCourseData data, AdminRecord course) {
    final published = course['status'] == 'published';
    final thumbnail = course['thumbnail_url'] as String?;
    final category = (course['category'] as Map?)?['name'] ?? 'Uncategorized';
    final title = course['title'] as String;
    final api = ref.read(adminCourseApiProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: 54,
                  height: 48,
                  child: thumbnail == null || thumbnail.isEmpty
                      ? const _CourseIcon()
                      : Image.network(api.mediaUrl(thumbnail),
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const _CourseIcon()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: Theme.of(context).textTheme.titleMedium),
                      Text('$category · ${course['lessons_count']} lessons'),
                    ]),
              ),
              const SizedBox(width: 8),
              Chip(
                label: Text(published ? 'Public' : 'Draft'),
                backgroundColor: published
                    ? const Color(0xffdff7e9)
                    : const Color(0xfffff1d6),
              ),
            ]),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                TextButton.icon(
                  onPressed:
                      updating == null ? () => _edit(data, course) : null,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                TextButton.icon(
                  onPressed: updating == null
                      ? () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                                builder: (_) => _AdminLessonsScreen(
                                      courseId: course['id'] as int,
                                      title: title,
                                    )),
                          )
                      : null,
                  icon: const Icon(Icons.video_library_outlined),
                  label: const Text('Lessons'),
                ),
                OutlinedButton(
                  onPressed: updating == null
                      ? () => _setStatus(course, published)
                      : null,
                  child: Text(updating == course['id']
                      ? 'Saving…'
                      : published
                          ? 'Move to draft'
                          : 'Publish'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CourseIcon extends StatelessWidget {
  const _CourseIcon();

  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: Color(0xffeae9ff),
        child: Icon(Icons.menu_book_outlined, color: AppColors.primary),
      );
}

class _AdminLessonsScreen extends ConsumerStatefulWidget {
  const _AdminLessonsScreen({required this.courseId, required this.title});

  final int courseId;
  final String title;

  @override
  ConsumerState<_AdminLessonsScreen> createState() => _AdminLessonsState();
}

class _AdminLessonsState extends ConsumerState<_AdminLessonsScreen> {
  late Future<List<AdminRecord>> lessons;

  @override
  void initState() {
    super.initState();
    lessons = _load();
  }

  Future<List<AdminRecord>> _load() =>
      ref.read(adminCourseApiProvider).lessons(widget.courseId);

  Future<void> _edit([AdminRecord? record]) async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) =>
          AdminCourseEditor(courseId: widget.courseId, record: record),
    ));
    if (mounted && changed == true) {
      setState(() => lessons = _load());
      ref.invalidate(adminCoursesProvider);
      ref.invalidate(catalogCoursesProvider);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Lessons')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _edit(),
          icon: const Icon(Icons.add),
          label: const Text('Add lesson'),
        ),
        body: FutureBuilder<List<AdminRecord>>(
          future: lessons,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _Retry(
                  message: '${snapshot.error}',
                  onRetry: () => setState(() => lessons = _load()));
            }
            if (!snapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              children: [
                Text(widget.title,
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 12),
                if (snapshot.data!.isEmpty) const Text('No lessons yet.'),
                for (final lesson in snapshot.data!)
                  Card(
                      child: ListTile(
                    leading: const Icon(Icons.play_circle_outline),
                    title: Text(lesson['title'] as String),
                    trailing: TextButton(
                      onPressed: () => _edit(lesson),
                      child: const Text('Edit lesson'),
                    ),
                    onTap: () => _edit(lesson),
                  )),
              ],
            );
          },
        ),
      );
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
          child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(message, textAlign: TextAlign.center),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ]),
      ));
}
