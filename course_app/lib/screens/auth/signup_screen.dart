import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';
import '../home/app_shell.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  bool agreed = false;
  bool loading = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final isValid = name.text.trim().isNotEmpty &&
        email.text.trim().contains('@') &&
        password.text.length >= 6 &&
        password.text == confirmPassword.text;

    if (!agreed || !isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng nhập đầy đủ thông tin, mật khẩu trùng khớp và đồng ý điều khoản.'),
        ),
      );
      return;
    }

    setState(() => loading = true);
    try {
      await ref.read(authActionsProvider).signUp(
        name.text,
        email.text.trim(),
        password.text,
      );
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AppShell()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_signupError(error))),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _signupError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'email-already-in-use':
          return 'Email này đã được sử dụng.';
        case 'invalid-email':
          return 'Email không hợp lệ.';
        case 'operation-not-allowed':
          return 'Đăng ký bằng email/password bị vô hiệu hóa.';
        case 'weak-password':
          return 'Mật khẩu quá yếu, vui lòng chọn mật khẩu khác.';
        default:
          return 'Lỗi Firebase ${error.code}: ${error.message ?? "Không rõ"}';
      }
    }
    return 'Không thể tạo tài khoản, vui lòng thử lại sau.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Sign Up', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 32),
            TextField(controller: name, decoration: const InputDecoration(hintText: 'Enter your name', prefixIcon: Icon(Icons.person_outline, size: 18))),
            const SizedBox(height: 14),
            TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(hintText: 'Enter your email', prefixIcon: Icon(Icons.email_outlined, size: 18))),
            const SizedBox(height: 14),
            TextField(controller: password, obscureText: true, decoration: const InputDecoration(hintText: 'Enter your password', prefixIcon: Icon(Icons.lock_outline, size: 18))),
            const SizedBox(height: 14),
            TextField(controller: confirmPassword, obscureText: true, decoration: const InputDecoration(hintText: 'Re-enter your password', prefixIcon: Icon(Icons.lock_outline, size: 18))),
            const SizedBox(height: 12),
            Row(children: [
              Checkbox(value: agreed, activeColor: AppColors.primary, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap, onChanged: (value) => setState(() => agreed = value ?? false)),
              const Expanded(child: Text('By creating an account you agree to our Terms and Conditions', style: TextStyle(fontSize: 11, color: AppColors.muted))),
            ]),
            const SizedBox(height: 14),
            SizedBox(
              height: 50,
              child: FilledButton(
                onPressed: submit,
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                child: Text(loading ? 'Đang tạo tài khoản...' : 'Sign Up'),
              ),
            ),
            const SizedBox(height: 14),
            const Text('By creating a free account', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
