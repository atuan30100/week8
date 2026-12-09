import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'config/app_theme.dart';
import 'config/routes.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/payment_provider.dart';
import 'screens/auth/onboarding_screen.dart';
import 'screens/home/app_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    debugPrint('Firebase initialization failed: $error');
  }
  runApp(const ProviderScope(child: CourseApp()));
}

class CourseApp extends ConsumerWidget {
  const CourseApp({super.key});

  static final Set<String> processedStripeSessions = <String>{};
  static final Set<String> processingStripeSessions = <String>{};

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(appUserProfileProvider);

    if (kIsWeb) {
      final sessionId = Uri.base.queryParameters['session_id'];
      final courseId = Uri.base.queryParameters['course_id'];
      if (sessionId != null &&
          !processedStripeSessions.contains(sessionId) &&
          processingStripeSessions.add(sessionId)) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          try {
            final paid = await ref
                .read(paymentActionsProvider)
                .verifyStripeSession(sessionId, fallbackCourseId: courseId);

            if (paid) {
              processedStripeSessions.add(sessionId);
            }
          } catch (error) {
            debugPrint('Stripe verification failed: $error');
            // Keep the session retryable if auth or Firestore is not ready yet.
          } finally {
            processingStripeSessions.remove(sessionId);
          }
        });
      }
    }

    return MaterialApp(
      title: 'Learnify',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: profile.when(
        loading: () => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        error: (_, __) => const OnboardingScreen(),
        data: (user) => user == null ? const OnboardingScreen() : const AppShell(),
      ),
      onGenerateRoute: AppRoutes.onGenerate,
    );
  }
}
