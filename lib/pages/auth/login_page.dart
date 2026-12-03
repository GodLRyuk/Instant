import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:instant_delivery/route/app_routes.dart';
import 'package:instant_delivery/services/biometric_service.dart';
import 'package:instant_delivery/services/secure_storage.dart';
import 'auth_page_layout.dart';
import '../../controllers/auth_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final AuthController authController = AuthController.instance;
  final SecureStorage _secureStorage = SecureStorage();
  bool _hidePassword = true;
  bool _biometricInProgress = false;
  late final Future<bool> _showBiometricLogin = _canUseBiometricLogin();

  final TextEditingController userNameController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  Future<bool> _canUseBiometricLogin() async {
    final email = await _secureStorage.read('saved_email');
    final password = await _secureStorage.read('saved_password');
    if (email == null ||
        email.isEmpty ||
        password == null ||
        password.isEmpty) {
      return false;
    }
    return BiometricService().isAvailable();
  }

  @override
  void dispose() {
    userNameController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthPageLayout(
      title: 'Log In',
      subtitle: 'Sign in to your Instant Delivery account.',
      child: Obx(() {
        final isLoading = authController.isLoading.value;
        final canSignIn = !isLoading && !_biometricInProgress;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 34),
            _field('Username', userNameController, Icons.person_outline),
            const SizedBox(height: 15),
            _field(
              'Password',
              passwordController,
              Icons.lock_outline,
              password: true,
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AuthPageLayout.brandGreen,
                foregroundColor: AuthPageLayout.ink,
                minimumSize: const Size.fromHeight(56),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                ),
                shape: const StadiumBorder(),
              ),
              onPressed: canSignIn
                  ? () {
                      FocusScope.of(context).unfocus();
                      authController.login(
                        userNameController.text,
                        passwordController.text,
                      );
                    }
                  : null,
              child: isLoading
                  ? const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text(
                      'Log In',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: canSignIn
                  ? () => Get.toNamed(AppRoutes.registerPage)
                  : null,
              style: TextButton.styleFrom(foregroundColor: AuthPageLayout.ink),
              child: const Text.rich(
                TextSpan(
                  text: "Don't have an account? ",
                  children: [
                    TextSpan(
                      text: 'Register',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            TextButton(
              onPressed: canSignIn ? authController.continueAsGuest : null,
              style: TextButton.styleFrom(foregroundColor: AuthPageLayout.ink),
              child: const Text('Continue as Guest'),
            ),
            FutureBuilder<bool>(
              future: _showBiometricLogin,
              builder: (context, snapshot) {
                if (snapshot.data != true) return const SizedBox.shrink();
                return Center(
                  child: IconButton(
                    tooltip: 'Sign in with fingerprint',
                    icon: const Icon(Icons.fingerprint, size: 32),
                    color: const Color(0xFF206743),
                    onPressed: canSignIn ? _loginWithBiometrics : null,
                  ),
                );
              },
            ),
          ],
        );
      }),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    IconData icon, {
    bool password = false,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(30),
      borderSide: const BorderSide(color: Color(0xFFE6E8E9)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AuthPageLayout.ink, fontSize: 14),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            obscureText: password && _hidePassword,
            autocorrect: false,
            enableSuggestions: !password,
            style: const TextStyle(color: AuthPageLayout.ink),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              prefixIcon: Icon(icon, size: 20),
              prefixIconColor: const Color(0xFF565656),
              suffixIcon: password
                  ? IconButton(
                      tooltip: _hidePassword
                          ? 'Show password'
                          : 'Hide password',
                      icon: Icon(
                        _hidePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _hidePassword = !_hidePassword),
                    )
                  : null,
              border: border,
              enabledBorder: border,
              focusedBorder: border.copyWith(
                borderSide: const BorderSide(
                  color: AuthPageLayout.brandGreen,
                  width: 2,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 15,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _loginWithBiometrics() async {
    if (_biometricInProgress || authController.isLoading.value) return;
    setState(() => _biometricInProgress = true);
    try {
      final email = await _secureStorage.read('saved_email');
      final password = await _secureStorage.read('saved_password');
      if (email == null ||
          email.isEmpty ||
          password == null ||
          password.isEmpty) {
        return;
      }
      if (!mounted) return;
      final authenticated = await BiometricService().authenticate();
      if (!mounted || !authenticated) return;
      await authController.login(email, password);
    } finally {
      if (mounted) setState(() => _biometricInProgress = false);
    }
  }
}
