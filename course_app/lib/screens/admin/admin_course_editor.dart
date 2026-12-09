import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../providers/auth_provider.dart';
import '../../services/admin_course_api.dart';

class AdminCourseEditor extends ConsumerStatefulWidget {
  const AdminCourseEditor({
    super.key,
    this.categories = const [],
    this.courseId,
    this.record,
  });

  final List<AdminRecord> categories;
  final int? courseId;
  final AdminRecord? record;

  @override
  ConsumerState<AdminCourseEditor> createState() => _AdminCourseEditorState();
}

class _AdminCourseEditorState extends ConsumerState<AdminCourseEditor> {
  final form = GlobalKey<FormState>();
  final fields = <String, dynamic>{};
  final picker = ImagePicker();
  XFile? thumbnail;
  XFile? video;
  bool saving = false;
  bool picking = false;
  String? errorMessage;

  bool get isLesson => widget.courseId != null;
  bool get editing => widget.record != null;
  bool get canUploadVideo => isLesson || !editing;

  Future<void> _pick({required bool pickVideo}) async {
    setState(() {
      picking = true;
      errorMessage = null;
    });
    try {
      final file = pickVideo
          ? await picker.pickVideo(source: ImageSource.gallery)
          : await picker.pickImage(source: ImageSource.gallery);
      if (file == null || !mounted) return;
      final limit = pickVideo ? 100 : 5;
      if (await file.length() > limit * 1024 * 1024) {
        throw AdminCourseException('${file.name} exceeds $limit MB.');
      }
      if (!mounted) return;
      setState(() {
        if (pickVideo) {
          video = file;
        } else {
          thumbnail = file;
        }
      });
    } catch (error) {
      if (mounted) {
        setState(() => errorMessage = error is AdminCourseException
            ? error.message
            : 'Could not open the gallery.');
      }
    } finally {
      if (mounted) setState(() => picking = false);
    }
  }

  Future<void> _save() async {
    if (saving || picking || !form.currentState!.validate()) return;
    form.currentState!.save();
    setState(() {
      saving = true;
      errorMessage = null;
    });
    try {
      final api = ref.read(adminCourseApiProvider);
      final id = widget.record?['id'] as int?;
      if (isLesson) {
        await api.saveLesson(widget.courseId!, fields,
            id: id, thumbnail: thumbnail, video: video);
      } else {
        await api.saveCourse(fields,
            id: id, thumbnail: thumbnail, video: video);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => errorMessage = '$error');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _text(
    String name,
    String label, {
    String fallback = '',
    String? hint,
    int lines = 1,
    int? maxLength,
    bool required = false,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) =>
      TextFormField(
        initialValue: widget.record?[name]?.toString() ?? fallback,
        enabled: !saving,
        decoration:
            InputDecoration(labelText: label, hintText: hint, counterText: ''),
        maxLines: lines,
        maxLength: maxLength,
        keyboardType: keyboard,
        validator: validator ??
            (required
                ? (value) =>
                    value?.trim().isNotEmpty == true ? null : 'Required'
                : null),
        onSaved: (value) => fields[name] = value?.trim() ?? '',
      );

  Widget _choice(
      String name, String label, String initial, Map<String, String> choices) {
    return DropdownButtonFormField<String>(
      initialValue: initial,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final entry in choices.entries)
          DropdownMenuItem(value: entry.key, child: Text(entry.value)),
      ],
      onChanged: saving ? null : (_) {},
      onSaved: (value) => fields[name] = value ?? '',
    );
  }

  Widget _fileButton({required bool pickVideo}) {
    final file = pickVideo ? video : thumbnail;
    return Row(children: [
      Expanded(
        child: OutlinedButton.icon(
          icon: Icon(
              pickVideo ? Icons.video_library_outlined : Icons.image_outlined),
          label: Text(
            file?.name ??
                (pickVideo
                    ? 'Choose video · 100 MB max'
                    : 'Choose thumbnail · 5 MB max'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onPressed:
              saving || picking ? null : () => _pick(pickVideo: pickVideo),
        ),
      ),
      if (file != null)
        IconButton(
          tooltip: 'Remove selected file',
          onPressed: saving
              ? null
              : () => setState(() {
                    if (pickVideo) {
                      video = null;
                    } else {
                      thumbnail = null;
                    }
                  }),
          icon: const Icon(Icons.close),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final level = widget.record?['level'] as String? ?? 'Beginner';
    final categoryId = widget.record?['category_id']?.toString() ?? '';
    final categories = {
      '': 'Uncategorized',
      for (final category in widget.categories)
        '${category['id']}': '${category['name']}',
    };
    final title = isLesson
        ? (editing ? 'Edit lesson' : 'Add lesson')
        : (editing ? 'Edit course' : 'Create course');
    final userName = ref.watch(authProvider)?.name ?? 'Learnify Team';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Form(
          key: form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (saving) const LinearProgressIndicator(),
                _text('title', isLesson ? 'Lesson title' : 'Course title',
                    maxLength: 180, required: true),
                if (isLesson) ...[
                  _text('duration', 'Duration', hint: '12:30', maxLength: 20),
                  _text('description', 'Description',
                      lines: 3, maxLength: 2000),
                  _text('video_url', 'Video URL',
                      keyboard: TextInputType.url, maxLength: 255),
                  FormField<bool>(
                    initialValue: widget.record?['is_preview'] == true,
                    onSaved: (value) =>
                        fields['is_preview'] = value == true ? '1' : '0',
                    builder: (field) => SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Free preview'),
                      value: field.value ?? false,
                      onChanged: saving ? null : field.didChange,
                    ),
                  ),
                ] else ...[
                  _text('instructor', 'Instructor display name',
                      fallback: userName, maxLength: 120, required: true),
                  _choice(
                      'category_id',
                      'Category',
                      categories.containsKey(categoryId) ? categoryId : '',
                      categories),
                  _choice('level', 'Level', level, {
                    for (final value in {
                      'Beginner',
                      'Intermediate',
                      'Advanced',
                      level
                    })
                      value: value,
                  }),
                  _text('price', 'Price (USD)',
                      fallback: '0',
                      keyboard:
                          const TextInputType.numberWithOptions(decimal: true),
                      validator: (value) {
                    final price = double.tryParse(value?.trim() ?? '');
                    return price != null && price >= 0 && price <= 99999999.99
                        ? null
                        : 'Enter a valid price.';
                  }),
                  _choice(
                      'status',
                      'Status',
                      widget.record?['status'] == 'published'
                          ? 'published'
                          : 'draft',
                      {'draft': 'Draft', 'published': 'Public'}),
                  _text('description', 'Description', lines: 3),
                ],
                _text('thumbnail_url', 'Thumbnail URL',
                    keyboard: TextInputType.url, maxLength: 255),
                _fileButton(pickVideo: false),
                if (canUploadVideo) _fileButton(pickVideo: true),
                if (!isLesson && video != null)
                  _text('lesson_title', 'First lesson title',
                      hint: 'Introduction', maxLength: 180),
                if (errorMessage != null)
                  Text(errorMessage!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error)),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: saving || picking ? null : _save,
                  child: Text(saving
                      ? 'Saving…'
                      : editing
                          ? 'Save changes'
                          : title),
                ),
              ].expand((child) => [child, const SizedBox(height: 8)]).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
