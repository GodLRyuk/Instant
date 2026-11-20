import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:instant_delivery/pages/auth/login_page.dart';
import 'package:instant_delivery/services/api_service.dart';

class OtpPage extends StatefulWidget {
  final String email;
  final String phone;

  const OtpPage({super.key, required this.email, required this.phone});

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final TextEditingController otpController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ApiService _apiService = ApiService();
  String? _verificationId;
  int? _resendToken;
  bool _isVerifying = false;
  bool _verificationComplete = false;

  String get _phoneNumber {
    final digits = widget.phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) return '+91$digits';
    if (digits.length == 11 && digits.startsWith('0')) {
      return '+91${digits.substring(1)}';
    }
    if (digits.length >= 11 && digits.length <= 15) return '+$digits';
    return widget.phone.trim();
  }

  bool isLoading = false;
  bool otpSent = false;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sendOtp());
  }

  @override
  void dispose() {
    otpController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!mounted || isLoading || _isVerifying || _verificationComplete) return;
    setState(() {
      isLoading = true;
      errorMessage = '';
    });
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: _phoneNumber,
        forceResendingToken: _resendToken,
        verificationCompleted: (credential) async {
          await _signIn(credential);
        },
        verificationFailed: (error) {
          if (!mounted || _verificationComplete || _isVerifying) return;
          setState(() {
            isLoading = false;
            errorMessage = _cleanError(error);
          });
        },
        codeSent: (verificationId, resendToken) {
          if (!mounted || _verificationComplete) return;
          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            otpSent = true;
            isLoading = _isVerifying;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('A verification code was sent by SMS.'),
            ),
          );
        },
        codeAutoRetrievalTimeout: (verificationId) {
          if (!mounted || _verificationComplete || _isVerifying) return;
          setState(() {
            _verificationId = verificationId;
            isLoading = false;
          });
        },
      );
    } catch (e) {
      if (!mounted || _verificationComplete || _isVerifying) return;
      setState(() {
        errorMessage = _cleanError(e);
        isLoading = false;
      });
    }
  }

  Future<void> _verifyOtp() async {
    final otp = otpController.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      setState(
        () => errorMessage = 'Enter the 6-digit code sent to your phone.',
      );
      return;
    }
    final verificationId = _verificationId;
    if (verificationId == null) {
      setState(() => errorMessage = 'Request a verification code first.');
      return;
    }
    await _signIn(
      PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otp,
      ),
    );
  }

  Future<void> _signIn(PhoneAuthCredential credential) async {
    if (!mounted || _isVerifying || _verificationComplete) return;
    _isVerifying = true;
    setState(() {
      isLoading = true;
      errorMessage = '';
    });
    try {
      final userCredential = await _auth.signInWithCredential(credential);
      final firebaseUser = userCredential.user;
      final idToken = await firebaseUser?.getIdToken(true);
      if (firebaseUser == null || idToken == null || idToken.isEmpty) {
        throw Exception('Firebase did not return a verification token.');
      }
      await _apiService.verifyRegistrationFirebaseToken(
        email: widget.email,
        idToken: idToken,
      );
      _verificationComplete = true;
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => LoginPage()),
        (route) => false,
      );
    } catch (e) {
      if (mounted) setState(() => errorMessage = _cleanError(e));
    } finally {
      _isVerifying = false;
      if (mounted) setState(() => isLoading = false);
    }
  }

  String _cleanError(Object error) {
    if (error is PlatformException &&
        (error.code == 'channel-error' || error.code == 'channel_error')) {
      debugPrint('Firebase phone verification platform error: $error');
      return 'Phone verification could not start. Please close the app and '
          'install the latest build, then try again.';
    }
    if (error is FirebaseAuthException) {
      if (error.code == 'channel-error' || error.code == 'channel_error') {
        debugPrint('Firebase phone verification plugin error: $error');
        return 'Phone verification could not start. Please close the app and '
            'install the latest build, then try again.';
      }
      return error.message ?? 'Phone verification failed (${error.code}).';
    }
    return error.toString().replaceFirst('Exception: ', '');
  }

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final w = MediaQuery.of(context).size.width;
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF53D288), Color(0xFF88C641)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: w * 0.08),
              child: Column(
                children: [
                  SizedBox(height: h * 0.08),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.lock_outline,
                      size: 50,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: h * 0.06),
                  const Text(
                    'OTP Verification',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    otpSent
                        ? 'Enter the code sent to $_phoneNumber'
                        : 'Verify your phone number $_phoneNumber',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                  SizedBox(height: h * 0.07),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: TextField(
                      controller: otpController,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        letterSpacing: 8,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: const InputDecoration(
                        counterText: '',
                        border: InputBorder.none,
                        hintText: '------',
                      ),
                    ),
                  ),
                  if (errorMessage.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        errorMessage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  SizedBox(height: h * 0.04),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: isLoading || !otpSent ? null : _verifyOtp,
                      child: isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Verify OTP',
                              style: TextStyle(color: Colors.white),
                            ),
                    ),
                  ),
                  TextButton(
                    onPressed: isLoading ? null : _sendOtp,
                    child: Text(
                      otpSent ? "Didn't receive OTP? Resend" : 'Send OTP',
                      style: const TextStyle(color: Colors.white),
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
}
