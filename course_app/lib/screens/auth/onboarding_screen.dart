import 'package:flutter/material.dart';
import '../../config/app_theme.dart';
import 'auth_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final controller = PageController();
  int page = 0;

  final items = const [
    (
      'First-Step Learning',
      'Everyone has the right to learn, every person can learn. There is no barrier for anyone.',
      Icons.school_rounded,
    ),
    (
      'Connect With Everyone',
      'Find and connect with teachers and learners around the world.',
      Icons.people_alt_rounded,
    ),
    (
      'Always Fascinated Learning',
      'Learn new courses every day and improve your skills.',
      Icons.rocket_launch_rounded,
    ),
  ];

  void next() {
    if (page < items.length - 1) {
      controller.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                ),
                child: const Text(
                  'Skip',
                  style: TextStyle(color: AppColors.muted),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: controller,
                itemCount: items.length,
                onPageChanged: (value) => setState(() => page = value),
                itemBuilder: (_, i) {
                  final item = items[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 260,
                          height: 260,
                          decoration: BoxDecoration(
                            color: i == 0
                                ? const Color(0xFFEDEBFF)
                                : i == 1
                                    ? const Color(0xFFEAF4FF)
                                    : const Color(0xFFEAF8F5),
                            shape: BoxShape.circle,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Container(
                                width: 190,
                                height: 190,
                                decoration: BoxDecoration(
                                  color: i == 0
                                      ? const Color(0xFFE0DCFF)
                                      : i == 1
                                          ? const Color(0xFFD7EAFF)
                                          : const Color(0xFFCFEFE7),
                                  borderRadius: BorderRadius.circular(28),
                                ),
                                child: Icon(
                                  item.$3,
                                  size: 110,
                                  color: i == 0
                                      ? AppColors.primary
                                      : i == 1
                                          ? const Color(0xFF4A82D8)
                                          : const Color(0xFF2F9B86),
                                ),
                              ),
                              Positioned(
                                top: 42,
                                right: 55,
                                child: Container(
                                  width: 35,
                                  height: 35,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFFFC94D),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 38),
                        Text(
                          item.$1,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            color: AppColors.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          item.$2,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.muted,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(items.length, (i) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == page ? 22 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: i == page
                        ? AppColors.primary
                        : const Color(0xFFD8D8E4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 30),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: next,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(page == items.length - 1 ? 'Get Started' : 'Next'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
