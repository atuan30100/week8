import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import 'auth_provider.dart';
import 'course_provider.dart';
import '../services/api_service.dart';

const minimumStripeChargeInCents = 50;

class PaymentActions {
  PaymentActions(this.ref);

  final Ref ref;

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  Future<void> enrollFreeCourse(String courseId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw Exception('Bạn cần đăng nhập để đăng ký khóa học');

    final response = await ref.read(apiServiceProvider).getObject('/courses/$courseId');
    final course = response['course'];
    final price = course is Map<String, dynamic>
        ? num.tryParse(course['price']?.toString() ?? '')
        : null;
    if (price != 0) {
      throw Exception('Giá khóa học đã thay đổi. Vui lòng tải lại danh sách khóa học.');
    }

    final enrollment = _firestore.collection('users').doc(user.uid)
        .collection('enrollments').doc(courseId);
    await _firestore.runTransaction((transaction) async {
      if ((await transaction.get(enrollment)).exists) return;
      transaction.set(enrollment, {
        'courseId': courseId,
        'amount': 0,
        'method': 'Free',
        'status': 'enrolled',
        'enrolledAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<bool> enrollCourse({
    required String courseId,
    required double amount,
    required String method,
    String? userUid,
  }) async {
    final user = ref.read(authProvider);
    final resolvedUid = userUid ?? user?.uid ?? FirebaseAuth.instance.currentUser?.uid;
    if (resolvedUid == null || resolvedUid.isEmpty) {
      throw Exception('Bạn cần đăng nhập để thanh toán');
    }

    final normalizedMethod = method.trim();
    if (normalizedMethod.isEmpty) {
      throw Exception('Vui lòng chọn phương thức thanh toán');
    }

    final payments = _firestore
        .collection('users')
        .doc(resolvedUid)
        .collection('payments');

    final enrollment = _firestore
        .collection('users')
        .doc(resolvedUid)
        .collection('enrollments')
        .doc(courseId);

    await enrollment.set({
      'courseId': courseId,
      'amount': amount,
      'method': normalizedMethod,
      'status': 'paid',
      'enrolledAt': FieldValue.serverTimestamp(),
    });

    await payments.add({
      'courseId': courseId,
      'amount': amount,
      'currency': 'USD',
      'method': normalizedMethod,
      'status': 'paid',
      'type': 'course',
      'paidAt': FieldValue.serverTimestamp(),
    });

    final enrolled = {...ref.read(enrolledCourseIdsProvider)};
    enrolled.add(courseId);
    ref.read(enrolledCourseIdsProvider.notifier).state = enrolled;
    return true;
  }

  Future<void> checkoutProducts({
    required Map<String, int> items,
    required double amount,
    required String method,
  }) async {
    final user = ref.read(authProvider);
    if (user == null) throw Exception('Bạn cần đăng nhập để thanh toán');

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('payments')
        .add({
      'items': items,
      'amount': amount,
      'currency': 'USD',
      'method': method,
      'status': 'paid',
      'type': 'shop',
      'paidAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> addPaymentMethod({
    required String brand,
    required String last4,
    String? cardHolder,
  }) async {
    final user = ref.read(authProvider);
    if (user == null) throw Exception('Bạn cần đăng nhập');

    final methods = _firestore
        .collection('users')
        .doc(user.uid)
        .collection('paymentMethods');

    final existing = await methods.limit(1).get();
    if (existing.docs.isNotEmpty) {
      for (final doc in existing.docs) {
        await doc.reference.update({'isDefault': false});
      }
    }

    await methods.add({
      'brand': brand,
      'last4': last4,
      'cardHolder': cardHolder?.trim(),
      'isDefault': true,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deletePaymentMethod(String methodId) async {
    final user = ref.read(authProvider);
    if (user == null) throw Exception('Bạn cần đăng nhập');

    await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('paymentMethods')
        .doc(methodId)
        .delete();
  }

  Future<void> openCourseCheckout({
    required String courseId,
    required String title,
    required double amount,
  }) async {
    final user = ref.read(authProvider);
    if (user == null) throw Exception('Bạn cần đăng nhập để thanh toán');
    final amountInCents = (amount * 100).round();
    if (amountInCents < minimumStripeChargeInCents) {
      throw Exception('Giá khóa học trả phí phải từ 0,50 USD.');
    }

    final origin = Uri.base.origin;
    final api = ApiService();
    final response = await api.postObject('/payments/checkout', {
      'amount': amountInCents,
      'title': title,
      'type': 'course',
      'course_id': courseId,
      'user_uid': user.uid,
      'success_url': '$origin/payments/success?session_id={CHECKOUT_SESSION_ID}&course_id=$courseId',
      'cancel_url': '$origin/payments/cancel',
    });

    final checkoutUrl = response['checkout_url'] as String?;
    if (checkoutUrl == null || checkoutUrl.isEmpty) {
      throw Exception('Không nhận được Stripe Checkout URL');
    }

    final opened = await launchUrl(
      Uri.parse(checkoutUrl),
      mode: kIsWeb
          ? LaunchMode.platformDefault
          : LaunchMode.externalApplication,
      webOnlyWindowName: kIsWeb ? '_self' : null,
    );
    if (!opened) throw Exception('Không thể mở trang thanh toán Stripe');
  }

  Future<bool> verifyStripeSession(String sessionId, {String? fallbackCourseId}) async {
    var user = ref.read(authProvider);

    // On web, Stripe redirects and rebuilds the app. The app auth profile may
    // not be loaded yet at this point, so wait briefly before enrolling.
    for (var i = 0; i < 40 && user == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
      user = ref.read(authProvider);
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (user == null && firebaseUser == null) {
      throw Exception('Bạn cần đăng nhập để xác nhận thanh toán');
    }

    final uid = user?.uid ?? firebaseUser!.uid;

    final response = await ApiService().postObject('/payments/verify', {
      'session_id': sessionId,
      'user_uid': uid,
    });

    if (response['paid'] != true) return false;

    final courseId = (response['course_id'] as String?)?.isNotEmpty == true
        ? response['course_id'] as String
        : fallbackCourseId;
    final amount = ((response['amount'] as num?)?.toDouble() ?? 0) / 100;

    if (courseId != null && courseId.isNotEmpty) {
      await enrollCourse(
        courseId: courseId,
        amount: amount,
        method: 'Stripe',
        userUid: uid,
      );
    }

    return true;
  }
}

final paymentActionsProvider = Provider((ref) => PaymentActions(ref));

final paymentMethodsProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final user = ref.watch(authProvider);
  if (user == null) return const Stream.empty();

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('paymentMethods')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList());
});

final enrolledCourseIdsStreamProvider = StreamProvider<Set<String>>((ref) {
  final user = ref.watch(authProvider);
  if (user == null) return const Stream.empty();

  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('enrollments')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.id).toSet());
});
