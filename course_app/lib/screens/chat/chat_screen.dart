import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_theme.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../providers/course_provider.dart';
import '../../providers/payment_provider.dart';

class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  String search = '';

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(authProvider);
    if (current == null) {
      return const Scaffold(
          body: Center(child: Text('Please log in to use chat')));
    }
    final inbox = ref.watch(chatInboxProvider);
    final chats = inbox.valueOrNull ?? const <String, ChatSummary>{};
    final contacts = ref.watch(chatContactsProvider);
    final localEnrollmentIds = ref.watch(enrolledCourseIdsProvider);
    final enrolledIds =
        ref.watch(enrolledCourseIdsStreamProvider).valueOrNull ??
            localEnrollmentIds;
    final courses = ref.watch(catalogCoursesProvider).valueOrNull ?? [];
    final instructors = <String, String>{};
    for (final course in courses) {
      final uid = course.instructorChatUid;
      if (uid != null &&
          uid.isNotEmpty &&
          uid != current.uid &&
          enrolledIds.contains(course.id)) {
        instructors.putIfAbsent(uid, () => course.instructor);
      }
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Messages',
            style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Refresh accounts',
            onPressed: () async {
              try {
                await ref.read(authActionsProvider).ensureCurrentUserProfile();
                if (!context.mounted) return;
                ref.invalidate(catalogCoursesProvider);
                ref.invalidate(chatInboxProvider);
                ref.invalidate(chatContactsProvider);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Đã đồng bộ tài khoản và làm mới danh bạ')),
                );
              } catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Lỗi đồng bộ tài khoản: $error')),
                );
              }
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: TextField(
              onChanged: (value) =>
                  setState(() => search = value.trim().toLowerCase()),
              decoration: const InputDecoration(
                hintText: 'Search students and instructors',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          if (inbox.hasError)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('Không thể tải số tin chưa đọc. Hãy thử làm mới.',
                  style: TextStyle(color: AppColors.muted)),
            ),
          Expanded(
            child: Builder(
              builder: (context) {
                if (contacts.hasError && chats.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Không thể tải tài khoản: ${contacts.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.muted),
                      ),
                    ),
                  );
                }
                if (!contacts.hasValue && chats.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allUsers = {
                  for (final contact in (contacts.valueOrNull ??
                          const <String, Map<String, dynamic>>{})
                      .entries)
                    if (contact.key != current.uid)
                      contact.key: {...contact.value},
                };
                for (final instructor in instructors.entries) {
                  final profile =
                      allUsers.putIfAbsent(instructor.key, () => {});
                  profile['name'] ??= instructor.value;
                  profile['role'] = UserRole.instructor.name;
                }
                for (final chat in chats.entries) {
                  final profile = allUsers.putIfAbsent(chat.key, () => {});
                  profile['name'] ??= chat.value.contactName;
                }

                final users = allUsers.entries.where((contact) {
                  final data = contact.value;
                  final name = (data['name'] as String? ?? '').toLowerCase();
                  final email = (data['email'] as String? ?? '').toLowerCase();
                  return search.isEmpty ||
                      name.contains(search) ||
                      (instructors[contact.key]
                              ?.toLowerCase()
                              .contains(search) ??
                          false) ||
                      email.contains(search);
                }).toList()
                  ..sort((a, b) {
                    final aTime = chats[a.key]?.lastMessageAt;
                    final bTime = chats[b.key]?.lastMessageAt;
                    if (aTime != null || bTime != null) {
                      if (aTime == null) return 1;
                      if (bTime == null) return -1;
                      final newestFirst = bTime.compareTo(aTime);
                      if (newestFirst != 0) return newestFirst;
                    }
                    final aIsInstructor = instructors.containsKey(a.key);
                    final bIsInstructor = instructors.containsKey(b.key);
                    if (aIsInstructor != bIsInstructor) {
                      return aIsInstructor ? -1 : 1;
                    }
                    final aName =
                        (a.value['name'] as String? ?? '').toLowerCase();
                    final bName =
                        (b.value['name'] as String? ?? '').toLowerCase();
                    return aName.compareTo(bName);
                  });

                if (allUsers.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.people_outline,
                              size: 52, color: AppColors.primary),
                          SizedBox(height: 12),
                          Text(
                            'Chưa có tài khoản khác để nhắn tin',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Đăng ký thêm tài khoản hoặc đăng nhập bằng tài khoản khác để kết nối.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (users.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Không tìm thấy tài khoản phù hợp',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  itemCount: users.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final contact = users[index];
                    final data = contact.value;
                    final name = data['name'] as String? ?? 'Người dùng';
                    final role = data['role'] as String? ?? 'student';
                    final chat = chats[contact.key];
                    final roleLabel = switch (role) {
                      'instructor' => 'Instructor',
                      'admin' => 'Admin',
                      _ => 'Student',
                    };
                    return Card(
                      elevation: 0,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFEAE9FF),
                          backgroundImage:
                              chatAvatarImage(data['avatarUrl'] as String?),
                          child:
                              chatAvatarImage(data['avatarUrl'] as String?) ==
                                      null
                                  ? Text(
                                      name.isEmpty
                                          ? '?'
                                          : name.substring(0, 1).toUpperCase(),
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    )
                                  : null,
                        ),
                        title: Text(name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(chat?.lastMessage ?? roleLabel,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        trailing: UnreadMessagesBadge(
                          count: chat?.unreadCount ?? 0,
                          child: const Icon(Icons.chat_bubble_outline),
                        ),
                        onTap: () => openDirectChat(
                          context,
                          current: current,
                          otherUid: contact.key,
                          otherName: name,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> openDirectChat(
  BuildContext context, {
  required AppUser current,
  required String otherUid,
  required String otherName,
}) async {
  if (otherUid == current.uid) return;

  final ids = [current.uid, otherUid]..sort();
  final chatId = ids.join('_');

  try {
    await FirebaseFirestore.instance.collection('chats').doc(chatId).set({
      'participantIds': ids,
      'participantNames': {current.uid: current.name, otherUid: otherName},
    }, SetOptions(merge: true));
  } on FirebaseException {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Không thể mở cuộc trò chuyện. Vui lòng thử lại.')),
    );
    return;
  }

  if (!context.mounted) return;
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => ChatThreadScreen(
        chatId: chatId,
        otherUid: otherUid,
        otherName: otherName,
      ),
    ),
  );
}

class UnreadMessagesBadge extends StatelessWidget {
  const UnreadMessagesBadge(
      {super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child;
    return Badge(
      backgroundColor: Colors.red.shade700,
      label: Text('$count', semanticsLabel: '$count unread messages'),
      child: child,
    );
  }
}

class ChatThreadScreen extends ConsumerStatefulWidget {
  const ChatThreadScreen({
    super.key,
    required this.chatId,
    required this.otherUid,
    required this.otherName,
  });

  final String chatId;
  final String otherUid;
  final String otherName;

  @override
  ConsumerState<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends ConsumerState<ChatThreadScreen> {
  final controller = TextEditingController();
  late final _chat =
      FirebaseFirestore.instance.collection('chats').doc(widget.chatId);
  late final _messages = _chat
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .snapshots();
  late final _contact = FirebaseFirestore.instance
      .collection('users')
      .doc(widget.otherUid)
      .snapshots();
  late final AppLifecycleListener _lifecycle;
  bool _sending = false;
  bool _markingRead = false;
  int _readThrough = 0;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => setState(() {}));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    controller.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final draft = controller.text;
    final text = draft.trim();
    final current = ref.read(authProvider);
    if (text.isEmpty || current == null || _sending) return;

    setState(() => _sending = true);
    try {
      await sendChatMessage(
        _chat,
        senderUid: current.uid,
        senderName: current.name,
        text: text,
      );
      if (mounted && controller.text == draft) controller.clear();
    } catch (error, stack) {
      final code = switch (error) {
        FirebaseException(:final code) => code,
        TimeoutException() => 'deadline-exceeded',
        _ => 'unexpected',
      };
      debugPrint('Chat send failed ($code): $error');
      debugPrintStack(stackTrace: stack);
      if (!mounted) return;
      final message = switch (code) {
        'permission-denied' =>
          'Bạn không có quyền gửi tin nhắn trong cuộc trò chuyện này.',
        'unauthenticated' => 'Vui lòng đăng nhập lại để gửi tin nhắn.',
        'unavailable' || 'deadline-exceeded' =>
          'Không kết nối được với dịch vụ nhắn tin. Vui lòng thử lại.',
        _ => 'Không thể gửi tin nhắn. Vui lòng thử lại.',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$message\nMã lỗi: $code')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _markRead(String uid, int through) async {
    if (!mounted ||
        _markingRead ||
        through <= _readThrough ||
        ModalRoute.isCurrentOf(context) != true ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        ref.read(authProvider)?.uid != uid) {
      return;
    }

    _markingRead = true;
    try {
      await markChatMessagesRead(_chat, uid, through);
    } on FirebaseException {
      return;
    } finally {
      _markingRead = false;
    }
    if (mounted) setState(() => _readThrough = through);
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(authProvider);
    final isCurrent = ModalRoute.isCurrentOf(context) == true;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: _contact,
          builder: (context, snapshot) {
            final data = snapshot.data?.data();
            final avatarUrl = data?['avatarUrl'] as String?;
            final image = chatAvatarImage(avatarUrl);
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFFEAE9FF),
                  backgroundImage: image,
                  child: image == null
                      ? Text(
                          widget.otherName.isEmpty
                              ? '?'
                              : widget.otherName.substring(0, 1).toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Text(
                  widget.otherName,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            );
          },
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _messages,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Không thể tải tin nhắn'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.data!.docs;
                if (messages.isEmpty) {
                  return Center(
                      child: Text('Bắt đầu trò chuyện với ${widget.otherName}',
                          style: const TextStyle(color: AppColors.muted)));
                }

                if (current != null && isCurrent && !_markingRead) {
                  final received = countReceivedChatMessages(
                    messages.map((message) => message.data()),
                    widget.otherUid,
                  );
                  if (received > _readThrough) {
                    WidgetsBinding.instance.addPostFrameCallback(
                        (_) => _markRead(current.uid, received));
                  }
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (_, index) {
                    final data = messages[index].data();
                    final mine = data['senderId'] == current?.uid;
                    return Align(
                      alignment:
                          mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 280),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 11),
                        decoration: BoxDecoration(
                          color: mine ? AppColors.primary : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          data['text'] as String? ?? '',
                          style: TextStyle(
                              color: mine ? Colors.white : AppColors.ink),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: controller,
                          decoration: const InputDecoration(
                              hintText: 'Type a message'))),
                  const SizedBox(width: 8),
                  IconButton.filled(
                      onPressed: _sending ? null : send,
                      icon: const Icon(Icons.send_rounded)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

ImageProvider<Object>? chatAvatarImage(String? avatarUrl) {
  if (avatarUrl == null || avatarUrl.isEmpty) return null;
  if (avatarUrl.startsWith('http')) return NetworkImage(avatarUrl);
  if (avatarUrl.startsWith('data:image')) {
    try {
      return MemoryImage(base64Decode(avatarUrl.split(',').last));
    } catch (_) {}
  }
  return null;
}
