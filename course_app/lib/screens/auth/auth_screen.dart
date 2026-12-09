import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_theme.dart';
import '../../providers/auth_provider.dart';
import 'signup_screen.dart';
import '../home/app_shell.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenStateExact();
}

class _AuthScreenStateExact extends ConsumerState<AuthScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> _googleLogin() async {
    setState(() => loading = true);
    try {
      await ref.read(authActionsProvider).signInWithGoogle();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const AppShell()),
        (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_authError(error))),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _emailLogin() async {
    setState(() => loading = true);
    try {
      await ref.read(authActionsProvider).signIn(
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
        SnackBar(content: Text(_authError(error))),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String _authError(Object error) {
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'invalid-email':
          return 'Email không hợp lệ.';
        case 'user-not-found':
        case 'invalid-credential':
          return 'Email hoặc mật khẩu không đúng.';
        case 'wrong-password':
          return 'Mật khẩu không đúng.';
        case 'too-many-requests':
          return 'Vui lòng thử lại sau.';
      }
    }
    return 'Không thể đăng nhập: ${error.runtimeType} - $error';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_ios_new, size: 18)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 10, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            const Center(
                child: Text('8:11',
                    style: TextStyle(fontSize: 12, color: AppColors.ink))),
            const SizedBox(height: 12),
            const Text('Log in',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 28),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: loading ? null : _googleLogin,
                  icon: const Text('G', style: TextStyle(color: Color(0xFF4285F4), fontSize: 18, fontWeight: FontWeight.w800)),
                  label: Text(loading ? 'Đang đăng nhập...' : 'Continue with Google'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    side: const BorderSide(color: Color(0xFFE3E3E8)),
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 22),
            const Center(
                child: Text('Or log in with',
                    style: TextStyle(color: AppColors.muted, fontSize: 12))),
            const SizedBox(height: 18),
            TextField(
                controller: email,
                decoration: const InputDecoration(
                    hintText: 'Email',
                    prefixIcon: Icon(Icons.email_outlined, size: 18))),
            const SizedBox(height: 14),
            TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(
                    hintText: 'Password',
                    prefixIcon: Icon(Icons.lock_outline, size: 18))),
            const SizedBox(height: 8),
            Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                    onPressed: () {
                      final resetEmail = TextEditingController(text: email.text.trim());
                      showDialog<void>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Forgot password'),
                          content: TextField(
                            controller: resetEmail,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(hintText: 'Enter your email'),
                          ),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
                            FilledButton(
                              onPressed: () async {
                                try {
                                  await ref.read(authActionsProvider).sendPasswordResetEmail(resetEmail.text);
                                  if (!dialogContext.mounted) return;
                                  Navigator.pop(dialogContext);
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Đã gửi email đặt lại mật khẩu.')),
                                  );
                                } catch (_) {
                                  if (!dialogContext.mounted) return;
                                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                                    const SnackBar(content: Text('Không thể gửi email đặt lại mật khẩu.')),
                                  );
                                }
                              },
                              child: const Text('Send'),
                            ),
                          ],
                        ),
                      );
                    },
                    child: const Text('Forgot password?',
                        style: TextStyle(
                            color: AppColors.primary, fontSize: 12)))),
            const SizedBox(height: 8),
            SizedBox(
                height: 50,
                child: FilledButton(
                    onPressed: loading ? null : _emailLogin,
                    style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8))),
                    child: const Text('Log in'))),
            const SizedBox(height: 14),
            Center(
                child: TextButton(
                    onPressed: () => Navigator.push(context,
                        MaterialPageRoute(builder: (_) => const SignUpScreen())),
                    child: const Text('Sign up',
                        style: TextStyle(
                            color: AppColors.ink, fontWeight: FontWeight.w700)))),
          ],
        ),
      ),
    );
  }
}
