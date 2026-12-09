import 'package:course_app/models/user.dart';
import 'package:course_app/providers/auth_provider.dart';
import 'package:course_app/screens/admin/admin_dashboard_screen.dart';
import 'package:course_app/services/admin_course_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

class _AdminApi extends AdminCourseApi {
  final record = <String, dynamic>{
    'id': 1,
    'title': 'Mobile development',
    'status': 'draft',
    'lessons_count': 0,
  };
  AdminRecord? submitted;

  @override
  Future<AdminCourseData> courses() async => AdminCourseData({
        'data': [record],
        'categories': [],
        'role': 'instructor',
      });

  @override
  Future<void> updateStatus(int courseId, String status) async {
    expect(courseId, 1);
    record['status'] = status;
  }

  @override
  Future<void> saveCourse(AdminRecord fields,
      {int? id, XFile? thumbnail, XFile? video}) async {
    submitted = Map.of(fields);
  }
}

void main() {
  testWidgets('an instructor publishes and creates a course on a phone layout',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = _AdminApi();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        adminCourseApiProvider.overrideWithValue(api),
        authProvider.overrideWith((ref) => const AppUser(
              uid: 'teacher',
              name: 'Teacher Name',
              email: 'teacher@example.com',
            )),
      ],
      child: const MaterialApp(home: AdminDashboardScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Draft'), findsOneWidget);
    await tester.tap(find.text('Publish'));
    await tester.pumpAndSettle();
    expect(find.text('Public'), findsOneWidget);
    await tester.tap(find.text('Create course'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byType(TextFormField).first, 'New Android course');
    await tester
        .ensureVisible(find.widgetWithText(FilledButton, 'Create course'));
    await tester.tap(find.widgetWithText(FilledButton, 'Create course'));
    await tester.pumpAndSettle();
    expect(api.submitted?['title'], 'New Android course');
    expect(api.submitted?['instructor'], 'Teacher Name');
    expect(api.submitted?['status'], 'draft');
    expect(tester.takeException(), isNull);
  });
}
