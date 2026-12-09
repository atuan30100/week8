import 'package:course_app/models/course.dart';
import 'package:course_app/models/user.dart';
import 'package:course_app/providers/auth_provider.dart';
import 'package:course_app/providers/chat_provider.dart';
import 'package:course_app/providers/course_provider.dart';
import 'package:course_app/providers/payment_provider.dart';
import 'package:course_app/screens/chat/chat_screen.dart';
import 'package:course_app/screens/courses/course_detail_screen.dart';
import 'package:course_app/screens/profile/my_learning_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingPaymentActions extends PaymentActions {
  _RecordingPaymentActions(super.ref);

  final freeEnrollments = <String>[];

  @override
  Future<void> enrollFreeCourse(String courseId) async {
    freeEnrollments.add(courseId);
  }
}

void main() {
  Future<_RecordingPaymentActions> showCourse(
    WidgetTester tester,
    double price, {
    String? instructorUid,
    String currentUid = 'student-uid',
    bool enrolled = false,
  }) async {
    final course = Course(
      id: '6', title: 'Flutter course', instructor: 'Teacher',
      category: 'Development', description: '', imageUrl: '', price: price,
      rating: 0, students: 0, lessons: const [],
      instructorChatUid: instructorUid,
    );
    late _RecordingPaymentActions payments;
    await tester.pumpWidget(ProviderScope(
      overrides: [
        lessonsProvider(course.id).overrideWith((ref) async => []),
        authProvider.overrideWith((ref) => AppUser(
          uid: currentUid, name: 'Test user', email: 'user@example.com',
        )),
        catalogCoursesProvider.overrideWith((ref) async => []),
        chatInboxProvider.overrideWith((ref) => Stream.value({})),
        chatContactsProvider.overrideWith((ref) => Stream.value({})),
        enrolledCourseIdsStreamProvider.overrideWith(
          (ref) => Stream.value(<String>{if (enrolled) course.id}),
        ),
        paymentActionsProvider.overrideWith((ref) => payments = _RecordingPaymentActions(ref)),
      ],
      child: MaterialApp(home: CourseDetailScreen(course: course)),
    ));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(tester.element(find.byType(CourseDetailScreen)));
    container.read(paymentActionsProvider);
    return payments;
  }

  testWidgets('a free course enrolls without opening Stripe', (tester) async {
    final payments = await showCourse(tester, 0);
    await tester.tap(find.text('Enroll for free'));
    await tester.pumpAndSettle();

    expect(payments.freeEnrollments, ['6']);
    expect(find.text('Continue to Stripe'), findsNothing);
  });

  testWidgets('a paid course at the minimum still uses Stripe', (tester) async {
    final payments = await showCourse(tester, 0.50);
    expect(find.text(r'$0.50'), findsOneWidget);
    await tester.tap(find.text('Enroll now'));
    await tester.pumpAndSettle();

    expect(payments.freeEnrollments, isEmpty);
    expect(find.text('Continue to Stripe'), findsOneWidget);
  });

  testWidgets('a positive price below the minimum cannot start checkout', (tester) async {
    final payments = await showCourse(tester, 0.49);
    await tester.tap(find.text('Enroll now'));
    await tester.pumpAndSettle();

    expect(payments.freeEnrollments, isEmpty);
    expect(find.text('Continue to Stripe'), findsNothing);
    expect(find.text('Giá khóa học trả phí phải từ 0,50 USD.'), findsOneWidget);
  });

  testWidgets('the chat button explains when the instructor is not linked', (tester) async {
    await showCourse(tester, 0, enrolled: true);

    final button = find.widgetWithText(OutlinedButton, 'Message instructor');
    expect(tester.widget<OutlinedButton>(button).onPressed, isNull);
    expect(find.text('The instructor has not linked a chat account yet.'), findsOneWidget);
  });

  testWidgets('the chat button is enabled for enrolled learners with a linked instructor', (tester) async {
    await showCourse(tester, 11, instructorUid: 'teacher-uid', enrolled: true);

    final button = find.widgetWithText(OutlinedButton, 'Message instructor');
    expect(tester.widget<OutlinedButton>(button).onPressed, isNotNull);
    expect(find.text(r'$11.00'), findsNothing);
  });

  testWidgets('an instructor can open their inbox from their own course', (tester) async {
    await showCourse(tester, 11, instructorUid: 'teacher-uid', currentUid: 'teacher-uid');

    expect(find.text('Message instructor'), findsNothing);
    await tester.tap(find.text('Open Chat'));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('course details disable playback for an empty course', (tester) async {
    await showCourse(tester, 0, enrolled: true);

    final button = find.widgetWithText(FilledButton, 'No lessons yet');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    final emptyMessage = find.text('No lessons have been published yet.');
    await tester.scrollUntilVisible(emptyMessage, 100);
    expect(emptyMessage, findsOneWidget);
  });

  testWidgets('opening an empty course from My Learning shows the empty player state', (tester) async {
    const course = Course(
      id: '6', title: 'Empty course', instructor: 'Teacher',
      category: 'Development', description: '', imageUrl: '', price: 0,
      rating: 0, students: 0, lessons: [],
    );
    await tester.pumpWidget(ProviderScope(
      overrides: [
        catalogCoursesProvider.overrideWith((ref) async => [course]),
        enrolledCourseIdsStreamProvider.overrideWith((ref) => Stream.value({course.id})),
        lessonsProvider(course.id).overrideWith((ref) async => []),
      ],
      child: const MaterialApp(home: MyLearningScreen()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text(course.title));
    await tester.pumpAndSettle();

    expect(find.text('No lessons have been published yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
