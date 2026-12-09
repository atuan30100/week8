import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/admin_course_api.dart';

enum AdminDirectory {
  catalog('Published catalog', 'catalog'),
  orders('Course orders', 'orders'),
  users('Users', 'users'),
  teachers('Teacher accounts', 'teachers');

  const AdminDirectory(this.title, this.path);
  final String title;
  final String path;
}

class AdminDirectoryScreen extends ConsumerStatefulWidget {
  const AdminDirectoryScreen({super.key, required this.directory});

  final AdminDirectory directory;

  @override
  ConsumerState<AdminDirectoryScreen> createState() => _AdminDirectoryState();
}

class _AdminDirectoryState extends ConsumerState<AdminDirectoryScreen> {
  final search = TextEditingController();
  int page = 1;
  late Future<AdminRecord> entries;

  AdminDirectory get directory => widget.directory;

  @override
  void initState() {
    super.initState();
    entries = _load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<AdminRecord> _load() => ref.read(adminCourseApiProvider).directory(
        directory.path,
        page: page,
        search: search.text.trim(),
      );

  void _reload([int? nextPage]) {
    setState(() {
      page = nextPage ?? page;
      entries = _load();
    });
  }

  Future<void> _editTeacher([AdminRecord? record]) async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => _TeacherAccountEditor(record: record),
    ));
    if (mounted && changed == true) _reload(1);
  }

  void _showOrder(AdminRecord order) {
    showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Order #${order['id']}'),
        content: SingleChildScrollView(
          child: ListBody(children: [
            Text('Course · ${(order['course'] as Map?)?['title'] ?? '—'}'),
            Text(
                'Student · ${order['student_name'] ?? (order['student'] as Map?)?['name'] ?? order['student_uid']}'),
            Text('Amount · \$${order['amount']}'),
            Text('Status · ${order['status']}'),
            Text('Date · ${_date(order['created_at'])}'),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: const Text('Close'),
          )
        ],
      ),
    );
  }

  String _date(dynamic raw) {
    final date = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
    return date?.toIso8601String().split('T').first ?? '—';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(directory.title)),
        floatingActionButton: directory == AdminDirectory.teachers
            ? FloatingActionButton.extended(
                onPressed: () => _editTeacher(),
                icon: const Icon(Icons.add),
                label: const Text('Create teacher'),
              )
            : null,
        body: SafeArea(
          child: Column(children: [
            if (directory != AdminDirectory.catalog)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TextField(
                  controller: search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _reload(1),
                  decoration: InputDecoration(
                    labelText: 'Search',
                    suffixIcon: IconButton(
                      tooltip: 'Search',
                      onPressed: () => _reload(1),
                      icon: const Icon(Icons.search),
                    ),
                  ),
                ),
              ),
            if (directory == AdminDirectory.users)
              TextButton.icon(
                onPressed: () =>
                    Navigator.of(context).push<void>(MaterialPageRoute(
                  builder: (_) => const AdminDirectoryScreen(
                      directory: AdminDirectory.teachers),
                )),
                icon: const Icon(Icons.manage_accounts_outlined),
                label: const Text('Teacher accounts'),
              ),
            Expanded(
              child: FutureBuilder<AdminRecord>(
                future: entries,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                        child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text('${snapshot.error}', textAlign: TextAlign.center),
                        TextButton(
                            onPressed: () => _reload(),
                            child: const Text('Retry')),
                      ]),
                    ));
                  }
                  final data = snapshot.data!;
                  final records = List<AdminRecord>.from(data['data'] as List);
                  final lastPage = data['last_page'] as int;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    children: [
                      if (records.isEmpty)
                        const ListTile(title: Text('No matching records.')),
                      for (final record in records) Card(child: _tile(record)),
                      if (page > 1 || lastPage > 1)
                        Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                tooltip: 'Previous page',
                                onPressed:
                                    page > 1 ? () => _reload(page - 1) : null,
                                icon: const Icon(Icons.chevron_left),
                              ),
                              Text('$page / $lastPage'),
                              IconButton(
                                tooltip: 'Next page',
                                onPressed: page < lastPage
                                    ? () => _reload(page + 1)
                                    : null,
                                icon: const Icon(Icons.chevron_right),
                              ),
                            ]),
                    ],
                  );
                },
              ),
            ),
          ]),
        ),
      );

  Widget _tile(AdminRecord record) => switch (directory) {
        AdminDirectory.catalog => ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(record['title'] as String),
            subtitle: Text(
                '${record['instructor']} · ${record['lessons_count']} lessons'),
            trailing: Text('\$${record['price']}'),
          ),
        AdminDirectory.orders => ListTile(
            leading: const Icon(Icons.receipt_long_outlined),
            title: Text(
                '#${record['id']} · ${(record['course'] as Map?)?['title'] ?? '—'}'),
            subtitle:
                Text('${record['status']} · ${_date(record['created_at'])}'),
            trailing: Text('\$${record['amount']}'),
            onTap: () => _showOrder(record),
          ),
        AdminDirectory.users => ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text('${record['name'] ?? record['firebase_uid']}'),
            subtitle: Text('${record['email'] ?? 'From orders'}'),
          ),
        AdminDirectory.teachers => ListTile(
            leading: const Icon(Icons.school_outlined),
            title: Text(record['name'] as String),
            subtitle: Text(
                '${record['email']} · ${record['active'] == true ? 'Active' : 'Disabled'}'),
            trailing: IconButton(
              tooltip: 'Edit account',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editTeacher(record),
            ),
          ),
      };
}

class _TeacherAccountEditor extends ConsumerStatefulWidget {
  const _TeacherAccountEditor({this.record});

  final AdminRecord? record;

  @override
  ConsumerState<_TeacherAccountEditor> createState() =>
      _TeacherAccountEditorState();
}

class _TeacherAccountEditorState extends ConsumerState<_TeacherAccountEditor> {
  final form = GlobalKey<FormState>();
  final fields = <String, dynamic>{};
  late bool active = widget.record?['active'] as bool? ?? true;
  bool saving = false;
  String? error;

  Future<void> _save() async {
    if (saving || !form.currentState!.validate()) return;
    form.currentState!.save();
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await ref.read(adminCourseApiProvider).saveTeacher(
        {...fields, 'active': active},
        id: widget.record?['id'] as int?,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget _field(String key, String label) => TextFormField(
        initialValue: widget.record?[key] as String?,
        decoration: InputDecoration(labelText: label),
        enabled: !saving,
        obscureText: key == 'password',
        keyboardType: key == 'email' ? TextInputType.emailAddress : null,
        validator: (value) {
          final text = value?.trim() ?? '';
          if (key == 'password') {
            if (text.isEmpty && widget.record != null) return null;
            return text.length >= 6 ? null : 'Use at least 6 characters.';
          }
          return text.isEmpty ? 'Required' : null;
        },
        onSaved: (value) => fields[key] = value?.trim() ?? '',
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(
                widget.record == null ? 'Create teacher' : 'Edit account')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: form,
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _field('name', 'Name'),
                    const SizedBox(height: 10),
                    _field('email', 'Email'),
                    const SizedBox(height: 10),
                    _field(
                        'password',
                        widget.record == null
                            ? 'Password'
                            : 'New password (optional)'),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Active account'),
                      value: active,
                      onChanged: saving
                          ? null
                          : (value) => setState(() => active = value),
                    ),
                    if (error != null)
                      Text(error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    FilledButton(
                        onPressed: saving ? null : _save,
                        child: Text(saving ? 'Saving…' : 'Save account')),
                  ]),
            ),
          ),
        ),
      );
}
