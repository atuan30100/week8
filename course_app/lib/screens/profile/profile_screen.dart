import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_theme.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../providers/payment_provider.dart';
import '../../services/admin_course_api.dart';
import '../admin/admin_dashboard_screen.dart';
import '../auth/onboarding_screen.dart';
import 'my_learning_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Uint8List? avatarBytes;
  bool notificationsEnabled = true;
  bool privateProfile = false;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      notificationsEnabled = prefs.getBool('notificationsEnabled') ?? true;
      privateProfile = prefs.getBool('privateProfile') ?? false;
    });
  }

  Future<void> pickAvatar() async {
    await _showImageSourceSheet((bytes, mimeType) async {
      if (!mounted) return;
      try {
        await ref.read(authActionsProvider).updateAvatarBytes(bytes, mimeType);
        if (!mounted) return;
        setState(() => avatarBytes = bytes);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Đã lưu ảnh đại diện')),
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Không thể lưu ảnh đại diện: $error')),
        );
      }
    });
  }

  Future<void> _showImageSourceSheet(
    Future<void> Function(Uint8List bytes, String mimeType) onSelected,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => SafeArea(
        child: Container(
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFE3E4EC),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 12),
              const Text('Choose profile photo',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: AppColors.primary),
                title: const Text('Choose from gallery'),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final file = await ImagePicker().pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 85,
                    maxWidth: 800,
                  );
                  if (file == null) return;
                  final bytes = await file.readAsBytes();
                  await onSelected(bytes, file.mimeType ?? 'image/jpeg');
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined,
                    color: AppColors.primary),
                title: const Text('Take a photo'),
                onTap: () async {
                  Navigator.pop(sheetContext);
                  final file = await ImagePicker().pickImage(
                    source: ImageSource.camera,
                    imageQuality: 85,
                    maxWidth: 800,
                  );
                  if (file == null) return;
                  final bytes = await file.readAsBytes();
                  await onSelected(bytes, file.mimeType ?? 'image/jpeg');
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void editProfile(AppUser? user) {
    final controller = TextEditingController(text: user?.name ?? 'Learner');
    bool saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3E4EC),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Edit profile',
                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.person_outline),
                      hintText: 'Enter your name',
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              final name = controller.text.trim();
                              if (name.isEmpty) return;
                              setSheetState(() => saving = true);
                              try {
                                await ref
                                    .read(authActionsProvider)
                                    .updateName(name);
                                if (!sheetContext.mounted) return;
                                Navigator.pop(sheetContext);
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Đã cập nhật hồ sơ')),
                                );
                              } catch (error) {
                                setSheetState(() => saving = false);
                                if (!sheetContext.mounted) return;
                                ScaffoldMessenger.of(sheetContext).showSnackBar(
                                  SnackBar(
                                      content:
                                          Text('Cập nhật thất bại: $error')),
                                );
                              }
                            },
                      child: saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Save changes'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void showPaymentMethods() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Consumer(
        builder: (_, sheetRef, __) {
          final methods = sheetRef.watch(paymentMethodsProvider);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Payment methods',
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 14),
                  methods.when(
                    loading: () => const Center(
                        child: Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator())),
                    error: (error, _) => Text('Không thể tải thẻ: $error'),
                    data: (items) => items.isEmpty
                        ? const ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(Icons.credit_card_off_outlined,
                                color: AppColors.primary),
                            title: Text('No saved payment methods'),
                            subtitle: Text('Add a card to use for payments'),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: items
                                .map((method) => ListTile(
                                      contentPadding: EdgeInsets.zero,
                                      leading: const Icon(Icons.credit_card,
                                          color: AppColors.primary),
                                      title: Text(
                                          '${method['brand'] ?? 'Card'} •••• ${method['last4'] ?? ''}'),
                                      subtitle: const Text('Saved card'),
                                      trailing: PopupMenuButton<String>(
                                        onSelected: (value) async {
                                          if (value == 'delete') {
                                            await sheetRef
                                                .read(paymentActionsProvider)
                                                .deletePaymentMethod(
                                                    method['id']);
                                            if (!sheetContext.mounted) return;
                                            ScaffoldMessenger.of(sheetContext)
                                                .showSnackBar(const SnackBar(
                                                    content: Text(
                                                        'Đã xóa phương thức thanh toán')));
                                          }
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Remove card'),
                                          ),
                                        ],
                                      ),
                                    ))
                                .toList(),
                          ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () => _showAddCardDialog(sheetContext),
                      child: const Text('Add payment method'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showAddCardDialog(BuildContext sheetContext) async {
    final cardHolder = TextEditingController();
    final cardNumber = TextEditingController();
    final expiry = TextEditingController();
    final cvv = TextEditingController();

    await showDialog<void>(
      context: sheetContext,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Add card'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: cardHolder,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Cardholder name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: cardNumber,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Card number'),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: expiry,
                  decoration:
                      const InputDecoration(labelText: 'Expiry (MM/YY)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: cvv,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'CVV'),
                ),
              ),
            ]),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final digits = cardNumber.text.replaceAll(RegExp(r'[^0-9]'), '');
              if (cardHolder.text.trim().isEmpty ||
                  digits.length < 13 ||
                  !expiry.text.contains('/') ||
                  cvv.text.length < 3) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                      content: Text('Vui lòng nhập thông tin thẻ hợp lệ')),
                );
                return;
              }
              try {
                await ref.read(paymentActionsProvider).addPaymentMethod(
                      brand: 'Card',
                      last4: digits.substring(digits.length - 4),
                      cardHolder: cardHolder.text,
                    );
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Đã lưu phương thức thanh toán')),
                );
              } catch (error) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  SnackBar(content: Text('Không thể lưu thẻ: $error')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void showSettings() {
    final user = ref.read(authProvider);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              18,
              20,
              20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Settings',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Name'),
                  subtitle: Text(user?.name ?? 'Learner'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    // editProfile(user);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('Email'),
                  subtitle: Text(user?.email ?? 'Chưa có email'),
                  trailing: user?.email.isNotEmpty == true
                      ? TextButton(
                          onPressed: () async {
                            try {
                              final verified = await ref.read(authActionsProvider).verifyEmailForChat();
                              if (!sheetContext.mounted) return;
                              ScaffoldMessenger.of(sheetContext).showSnackBar(SnackBar(
                                content: Text(verified
                                    ? 'Email đã được xác minh.'
                                    : 'Đã gửi email xác minh. Mở liên kết trong email rồi bấm Verify email lần nữa.'),
                              ));
                            } catch (_) {
                              if (!sheetContext.mounted) return;
                              ScaffoldMessenger.of(sheetContext).showSnackBar(const SnackBar(
                                content: Text('Không thể xác minh email. Vui lòng thử lại.'),
                              ));
                            }
                          },
                          child: const Text('Verify email'),
                        )
                      : null,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('Change password'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _showChangePasswordDialog(user?.email);
                  },
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Notifications'),
                  subtitle: const Text('Receive course and message updates'),
                  value: notificationsEnabled,
                  onChanged: (value) async {
                    setSheetState(() => notificationsEnabled = value);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('notificationsEnabled', value);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Private profile'),
                  subtitle: const Text('Hide profile details from other users'),
                  value: privateProfile,
                  onChanged: (value) async {
                    setSheetState(() => privateProfile = value);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('privateProfile', value);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showChangePasswordDialog(String? email) {
    if (email == null || email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không tìm thấy email tài khoản')),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Change password'),
        content: Text(
          'We will send a password reset link to $email.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await ref
                    .read(authActionsProvider)
                    .sendPasswordResetEmail(email);
                if (!dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Đã gửi email đặt lại mật khẩu'),
                  ),
                );
              } catch (_) {
                if (!dialogContext.mounted) return;
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Không thể gửi email đặt lại mật khẩu'),
                  ),
                );
              }
            },
            child: const Text('Send link'),
          ),
        ],
      ),
    );
  }

  void showHelp() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Help & Support',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                const ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('How do I buy a course?',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Open a course, select Enroll now, confirm payment, and wait for the Stripe payment result.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
                const ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('Where can I see my courses?',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Open My Courses from the Profile tab to continue every enrolled course.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
                const ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('How do I talk to the teacher?',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Use the Chat tab to send a message to an instructor or another learner.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
                const ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('I forgot my password',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                  children: [
                    Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Open Settings, choose Change password, and use the reset link sent to your email.',
                        style: TextStyle(color: AppColors.muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.email_outlined,
                      color: AppColors.primary),
                  title: const Text('Contact us'),
                  subtitle: const Text('support@learnify.app'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final uri = Uri(
                      scheme: 'mailto',
                      path: 'support@learnify.app',
                      queryParameters: {
                        'subject': 'Learnify support request',
                      },
                    );
                    await launchUrl(uri);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> logout() async {
    ref.read(authProvider.notifier).state = null;

    try {
      await ref.read(authActionsProvider).signOut();
    } catch (_) {
      // Continue with local navigation even if sign-out encounters an error.
    }

    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final courseManagement = ref.watch(adminCoursesProvider).valueOrNull;

    ImageProvider<Object>? backgroundImage;
    if (avatarBytes != null) {
      backgroundImage = MemoryImage(avatarBytes!);
    } else if (user?.avatarUrl != null && user!.avatarUrl!.startsWith('http')) {
      backgroundImage = NetworkImage(user.avatarUrl!);
    } else if (user?.avatarUrl?.startsWith('data:image') == true) {
      try {
        backgroundImage =
            MemoryImage(base64Decode(user!.avatarUrl!.split(',').last));
      } catch (_) {}
    } else if (user?.avatarUrl != null && !kIsWeb) {
      backgroundImage = FileImage(File(user!.avatarUrl!));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F8FC),
        title: const Text('Profile',
            style: TextStyle(fontWeight: FontWeight.w800)),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFF4F2FF), Colors.white],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFFEAE8F8)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0D000000),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      GestureDetector(
                        onTap: pickAvatar,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.16),
                              width: 3,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 54,
                            backgroundColor: const Color(0xFFECEAFF),
                            backgroundImage: backgroundImage,
                            child: backgroundImage == null
                                ? const Icon(Icons.person,
                                    size: 58, color: AppColors.primary)
                                : null,
                          ),
                        ),
                      ),
                      Positioned(
                        right: -2,
                        bottom: 2,
                        child: GestureDetector(
                          onTap: pickAvatar,
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                    color: Color(0x33000000), blurRadius: 8),
                              ],
                            ),
                            child: const Icon(Icons.camera_alt_outlined,
                                color: Colors.white, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user?.name ?? 'Learner',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    user?.email ?? '',
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 44,
                    child: FilledButton.icon(
                      onPressed: () => editProfile(user),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit profile'),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            _ProfileMenuCard(
              icon: Icons.bookmark_border,
              title: 'My Courses',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MyLearningScreen()),
              ),
            ),
            _ProfileMenuCard(
              icon: Icons.credit_card_outlined,
              title: 'Payment Methods',
              onTap: showPaymentMethods,
            ),
            _ProfileMenuCard(
              icon: Icons.settings_outlined,
              title: 'Settings',
              onTap: showSettings,
            ),
            _ProfileMenuCard(
              icon: Icons.help_outline,
              title: 'Help & Support',
              onTap: showHelp,
            ),
            if (user?.role == UserRole.instructor ||
                user?.role == UserRole.admin ||
                courseManagement != null)
              _ProfileMenuCard(
                icon: Icons.dashboard_outlined,
                title: courseManagement?.isAdmin == true || user?.role == UserRole.admin
                    ? 'Admin dashboard'
                    : 'Instructor dashboard',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const AdminDashboardScreen()),
                ),
              ),
            const SizedBox(height: 10),
            SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: logout,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFE05A67),
                  side: const BorderSide(color: Color(0xFFE05A67)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Log Out',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileMenuCard extends StatelessWidget {
  const _ProfileMenuCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6E7EB)),
        boxShadow: const [
          BoxShadow(color: Color(0x08000000), blurRadius: 8),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: AppColors.primary, size: 28),
        title: Text(title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_right, color: Color(0xFFA7A7B0)),
        minVerticalPadding: 14,
      ),
    );
  }
}
