import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_theme.dart';
import '../../providers/chat_provider.dart';
import '../profile/profile_screen.dart';
import '../profile/my_learning_screen.dart';
import '../courses/course_list_screen.dart';
import '../chat/chat_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final chats = ref.watch(chatInboxProvider).valueOrNull;
    final unreadMessages =
        chats?.values.fold(0, (total, chat) => total + chat.unreadCount) ?? 0;
    final pages = <Widget>[
      const CourseListScreen(),
      const MyLearningScreen(),
      const ChatScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
                color: Color(0x16000000),
                blurRadius: 14,
                offset: Offset(0, -3)),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 68,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _NavItem(
                    selected: index == 0,
                    icon: Icons.home_filled,
                    label: 'Home',
                    onTap: () => setState(() => index = 0)),
                _NavItem(
                    selected: index == 1,
                    icon: Icons.play_circle_outline,
                    label: 'My Learning',
                    onTap: () => setState(() => index = 1)),
                _NavItem(
                    selected: index == 2,
                    icon: Icons.chat_bubble_outline,
                    label: 'Chat',
                    unreadCount: unreadMessages,
                    onTap: () => setState(() => index = 2)),
                _NavItem(
                    selected: index == 3,
                    icon: Icons.person_outline,
                    label: 'Profile',
                    onTap: () => setState(() => index = 3)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem(
      {required this.selected,
      required this.icon,
      required this.label,
      required this.onTap,
      this.unreadCount = 0});
  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : const Color(0xFF9B9BA8);
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 82,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            UnreadMessagesBadge(
              count: unreadCount,
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 3),
            Text(label,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: color, fontSize: 9, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
