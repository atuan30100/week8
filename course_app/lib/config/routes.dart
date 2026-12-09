import 'package:flutter/material.dart';
import '../models/course.dart';
import '../screens/auth/auth_screen.dart';
import '../screens/courses/course_detail_screen.dart';

abstract final class AppRoutes {
  static const home = '/';
  static const signIn = '/sign-in';
  static Route<dynamic>? onGenerate(RouteSettings settings) {
    switch (settings.name) {
      case signIn: return MaterialPageRoute(builder: (_) => const AuthScreen());
      case '/course':
        final course = settings.arguments;
        if (course is Course) return MaterialPageRoute(builder: (_) => CourseDetailScreen(course: course));
    }
    return null;
  }
}
