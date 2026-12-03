import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models.dart';
import '../utils/form_validators.dart';
import '../widgets/auth_brand_header.dart';
import 'registration_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onAuthenticated, this.signIn});

  final ValueChanged<UserAccount> onAuthenticated;
  final Future<UserAccount?> Function(String email, String password)? signIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;
  String? _authError;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _authError = null;
    });
    try {
      final authenticate =
          widget.signIn ??
          (String email, String password) =>
              AppDatabase.instance.signIn(email: email, password: password);
      final user = await authenticate(_email.text.trim(), _password.text);
      if (!mounted) return;
      if (user == null) {
        setState(() => _authError = 'Email hoặc mật khẩu chưa chính xác.');
      } else {
        widget.onAuthenticated(user);
      }
    } catch (error) {
      if (mounted) _showMessage('Không thể đăng nhập: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openRegistration() async {
    final user = await Navigator.of(context).push<UserAccount>(
      MaterialPageRoute(builder: (_) => const RegistrationScreen()),
    );
    if (user != null && mounted) widget.onAuthenticated(user);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _clearAuthError() {
    if (_authError != null) setState(() => _authError = null);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AuthBrandHeader(),
                    const SizedBox(height: 32),
                    Text(
                      'Đăng nhập',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Đăng nhập để khám phá món ngon từ tủ lạnh của bạn.',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      onChanged: (_) => _clearAuthError(),
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.mail_outline, size: 19),
                      ),
                      validator: validateEmail,
                    ),
                    const SizedBox(height: 11),
                    TextFormField(
                      controller: _password,
                      obscureText: !_showPassword,
                      onChanged: (_) => _clearAuthError(),
                      onFieldSubmitted: (_) => _signIn(),
                      decoration: InputDecoration(
                        labelText: 'Mật khẩu',
                        prefixIcon: const Icon(Icons.lock_outline, size: 19),
                        suffixIcon: IconButton(
                          onPressed: () =>
                              setState(() => _showPassword = !_showPassword),
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 19,
                          ),
                        ),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? 'Vui lòng nhập mật khẩu.'
                          : null,
                    ),
                    const SizedBox(height: 17),
                    FilledButton(
                      onPressed: _busy ? null : _signIn,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text(
                              'Đăng nhập',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                    ),
                    TextButton(
                      onPressed: _busy ? null : _openRegistration,
                      child: const Text(
                        'Chưa có tài khoản? Đăng ký',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (_authError != null) ...[
                      const SizedBox(height: 4),
                      _LoginErrorBanner(message: _authError!),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginErrorBanner extends StatelessWidget {
  const _LoginErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1EF),
        border: Border.all(color: const Color(0xFFF2D4CF)),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Text(
        message,
        style: const TextStyle(color: Color(0xFF9E3D35), fontSize: 12),
      ),
    );
  }
}
