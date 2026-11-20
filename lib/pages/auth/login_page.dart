import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:instant_delivery/route/app_routes.dart';
import 'package:instant_delivery/services/biometric_service.dart';
import 'package:instant_delivery/services/secure_storage.dart';
import 'package:instant_delivery/widgets/buttons/custom_button.dart';
import '../../controllers/auth_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final AuthController authController = AuthController.instance;
  final SecureStorage _secureStorage = SecureStorage();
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
    // Get screen dimensions
    final double screenHeight = MediaQuery.of(context).size.height;
    final double screenWidth = MediaQuery.of(context).size.width;
    final double formWidth = screenWidth > 600 ? 520 : screenWidth;
    final double actionTextSize = (screenWidth * 0.04).clamp(14.0, 18.0);

    return Scaffold(
      body: Obx(
        () => authController.isLoading.value
            ? Center(child: CircularProgressIndicator())
            : Container(
                width: double.infinity,
                height: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF53D288),
                      Color.fromARGB(255, 136, 198, 65),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SingleChildScrollView(
                  child: Center(
                    child: SizedBox(
                      width: formWidth,
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: screenWidth > 600
                              ? 24
                              : screenWidth * 0.08,
                          vertical: screenHeight * 0.08,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(height: screenHeight * 0.10),
                            Image.asset(
                              'assets/images/logo_transperent.png',
                              width: screenWidth > 600
                                  ? 360
                                  : screenWidth * 0.84,
                              height: (screenHeight * 0.25).clamp(80.0, 180.0),
                              fit: BoxFit.contain,
                            ),
                            // SizedBox(height: screenHeight * 0.10),

                            // Username Field
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(
                                horizontal: screenWidth * 0.05,
                                vertical: screenHeight * 0.002,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 4, // softer shadow
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: TextField(
                                controller: userNameController,
                                decoration: InputDecoration(
                                  hintText: 'User Name',
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            SizedBox(height: screenHeight * 0.025),

                            // Password Field
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(
                                horizontal: screenWidth * 0.05,
                                vertical: screenHeight * 0.002,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: TextField(
                                controller: passwordController,
                                obscureText: true,
                                decoration: InputDecoration(
                                  hintText: 'Password',
                                  border: InputBorder.none,
                                ),
                              ),
                            ),
                            SizedBox(height: screenHeight * 0.05),

                            // Login Button
                            SizedBox(
                              width: double.infinity,
                              height: (screenHeight * 0.065).clamp(48.0, 56.0),
                              child: CustomButton(
                                text: 'Login',
                                color: const Color.fromARGB(
                                  255,
                                  42,
                                  42,
                                  42,
                                ), // lighter, brighter button
                                width: 200,
                                onPressed: () {
                                  authController.login(
                                    userNameController.text,
                                    passwordController.text,
                                  );
                                },
                              ),
                            ),
                            SizedBox(height: screenHeight * 0.02),

                            // Register Text
                            TextButton(
                              onPressed: () {
                                Get.toNamed(AppRoutes.registerPage);
                              },
                              child: Text(
                                "Don't have an account? Register",
                                style: TextStyle(
                                  color: Colors
                                      .white, // darker text for visibility
                                  fontSize: actionTextSize,
                                ),
                              ),
                            ),
                            SizedBox(height: 20),

                            TextButton(
                              onPressed: authController.continueAsGuest,
                              child: Text(
                                'Continue as Guest',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: actionTextSize,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),

                            FutureBuilder<bool>(
                              future: _showBiometricLogin,
                              builder: (context, snapshot) {
                                if (snapshot.data != true) {
                                  return const SizedBox.shrink();
                                }
                                return IconButton(
                                  tooltip: 'Sign in with fingerprint',
                                  icon: const Icon(
                                    Icons.fingerprint,
                                    size: 50,
                                    color: Colors.white,
                                  ),
                                  onPressed: _biometricInProgress
                                      ? null
                                      : () async {
                                          if (_biometricInProgress) return;
                                          setState(
                                            () => _biometricInProgress = true,
                                          );
                                          try {
                                            final email = await _secureStorage
                                                .read('saved_email');
                                            final password =
                                                await _secureStorage.read(
                                                  'saved_password',
                                                );
                                            if (email == null ||
                                                email.isEmpty ||
                                                password == null ||
                                                password.isEmpty) {
                                              return;
                                            }

                                            if (!await BiometricService()
                                                .authenticate()) {
                                              return;
                                            }
                                            if (!mounted) return;
                                            await authController.login(
                                              email,
                                              password,
                                            );
                                          } finally {
                                            if (mounted) {
                                              setState(
                                                () => _biometricInProgress =
                                                    false,
                                              );
                                            }
                                          }
                                        },
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
