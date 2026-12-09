import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_provider.dart';

class ChatSummary {
  const ChatSummary({
    required this.contactName,
    required this.unreadCount,
    this.lastMessage,
    this.lastMessageAt,
  });

  factory ChatSummary.fromMap(
      Map<String, dynamic> data, String uid, String otherUid) {
    final lastMessage = data['lastMessage'] as String?;
    final sent = chatMessageCount(data['sentCounts'], otherUid);
    final read = chatMessageCount(data['readCounts'], uid);
    return ChatSummary(
      contactName: (data['participantNames'] as Map?)?[otherUid] as String?,
      unreadCount: sent > read ? sent - read : 0,
      lastMessage: lastMessage,
      lastMessageAt: (data['lastMessageAt'] ??
          (lastMessage == null ? null : data['updatedAt'])) as Timestamp?,
    );
  }

  final String? contactName;
  final int unreadCount;
  final String? lastMessage;
  final Timestamp? lastMessageAt;
}

int chatMessageCount(Object? counts, String uid) {
  final value = counts is Map ? counts[uid] : null;
  return value is int && value > 0 ? value : 0;
}

int countReceivedChatMessages(
    Iterable<Map<String, dynamic>> messages, String senderUid) {
  return messages.where((message) {
    if (message['senderId'] != senderUid) return false;
    final sequence = message['senderSequence'];
    return message['countsTowardUnread'] == true ||
        (sequence is int && sequence > 0);
  }).length;
}

Future<void> sendChatMessage(
  DocumentReference<Map<String, dynamic>> chat, {
  required String senderUid,
  required String senderName,
  required String text,
}) {
  final batch = chat.firestore.batch();
  batch.set(chat.collection('messages').doc(), {
    'text': text,
    'senderId': senderUid,
    'senderName': senderName,
    'countsTowardUnread': true,
    'createdAt': FieldValue.serverTimestamp(),
  });
  batch.set(chat, {
    'sentCounts': {senderUid: FieldValue.increment(1)},
    'lastMessage': text,
    'lastSenderId': senderUid,
    'lastMessageAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));
  return batch.commit();
}

Future<void> markChatMessagesRead(
  DocumentReference<Map<String, dynamic>> chat,
  String readerUid,
  int receivedCount,
) {
  return chat.set({
    'readCounts': {readerUid: FieldValue.maximum(receivedCount)},
  }, SetOptions(merge: true));
}

final chatInboxProvider =
    StreamProvider.autoDispose<Map<String, ChatSummary>>((ref) {
  final uid = ref.watch(authProvider.select((user) => user?.uid));
  if (uid == null) return Stream.value(const {});

  return FirebaseFirestore.instance
      .collection('chats')
      .where('participantIds', arrayContains: uid)
      .snapshots()
      .map((snapshot) {
    final chats = <String, ChatSummary>{};
    for (final doc in snapshot.docs) {
      final data = doc.data();
      final participants = (data['participantIds'] as List).whereType<String>();
      final others = participants.where((id) => id != uid).toList();
      if (others.length != 1) continue;
      final otherUid = others.single;
      chats[otherUid] = ChatSummary.fromMap(data, uid, otherUid);
    }
    return chats;
  });
});

final chatContactsProvider = StreamProvider.autoDispose((ref) {
  return FirebaseFirestore.instance
      .collection('users')
      .snapshots()
      .map((snapshot) => {
            for (final doc in snapshot.docs) doc.id: doc.data(),
          });
});
