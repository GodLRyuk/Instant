import 'package:flutter/material.dart';
import 'package:instant_delivery/models/registration_model.dart';
import 'package:instant_delivery/pages/auth/otp_page.dart';
import 'package:instant_delivery/services/api_service.dart';
import 'auth_page_layout.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _apiService = ApiService();
  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _username = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _zipCode = TextEditingController();
  final Map<String, String> _fieldErrors = {};

  bool _hidePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _email.dispose();
    _password.dispose();
    _username.dispose();
    _phone.dispose();
    _address.dispose();
    _zipCode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthPageLayout(
      title: 'Create Account',
      subtitle: 'Step into a place where taste meets comfort and joy.',
      child: _buildForm(),
    );
  }

  Widget _buildForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _field(
          'First Name',
          _firstName,
          Icons.person_outline,
          keyboard: TextInputType.name,
        ),
        _field(
          'Last Name',
          _lastName,
          Icons.person_outline,
          keyboard: TextInputType.name,
        ),
        _field('Username', _username, Icons.alternate_email),
        _field(
          'Email Address',
          _email,
          Icons.mail_outline,
          keyboard: TextInputType.emailAddress,
        ),
        _field('Enter Password', _password, Icons.lock_outline, password: true),
        _field(
          'Phone',
          _phone,
          Icons.phone_outlined,
          keyboard: TextInputType.phone,
        ),
        _field(
          'Address',
          _address,
          Icons.location_on_outlined,
          keyboard: TextInputType.streetAddress,
        ),
        _field(
          'Zip Code',
          _zipCode,
          Icons.pin_outlined,
          keyboard: TextInputType.number,
        ),
        const SizedBox(height: 12),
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
          onPressed: _isLoading ? null : _submitRegistration,
          child: _isLoading
              ? const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text(
                  'Create Account',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          style: TextButton.styleFrom(foregroundColor: AuthPageLayout.ink),
          child: const Text.rich(
            TextSpan(
              text: 'Already have an account? ',
              children: [
                TextSpan(
                  text: 'Log In',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType? keyboard,
    bool password = false,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(30),
      borderSide: const BorderSide(color: Color(0xFFE6E8E9)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              label,
              style: const TextStyle(color: AuthPageLayout.ink, fontSize: 14),
            ),
          ),
          Semantics(
            label: label,
            child: TextField(
              controller: controller,
              keyboardType: keyboard,
              obscureText: password && _hidePassword,
              autocorrect: !password,
              enableSuggestions: !password,
              onChanged: (value) => _updateFieldError(label, value),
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
                errorText: _fieldErrors[label],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submitRegistration() async {
    if (_isLoading) return;
    final fields = {
      'First Name': _firstName,
      'Last Name': _lastName,
      'Username': _username,
      'Email Address': _email,
      'Enter Password': _password,
      'Phone': _phone,
      'Address': _address,
      'Zip Code': _zipCode,
    };
    setState(() {
      _fieldErrors.clear();
      fields.forEach((label, controller) {
        final error = _fieldError(label, controller.text);
        if (error != null) _fieldErrors[label] = error;
      });
    });
    if (_fieldErrors.isNotEmpty) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);
    try {
      final model = RegisterModel(
        first_name: _firstName.text.trim(),
        last_name: _lastName.text.trim(),
        username: _username.text.trim(),
        email: _email.text.trim(),
        password: _password.text.trim(),
        phone: _phone.text.trim(),
        address: _address.text.trim(),
        role: 'CUSTOMER',
        zip_code: _zipCode.text.trim(),
      );
      final result = await _apiService.register(model);
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OtpPage(email: result.email, phone: model.phone),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _updateFieldError(String label, String value) {
    final error = _fieldError(label, value);
    if (error == _fieldErrors[label]) return;

    setState(() {
      if (error == null) {
        _fieldErrors.remove(label);
      } else {
        _fieldErrors[label] = error;
      }
    });
  }

  String? _fieldError(String label, String value) {
    final trimmedValue = value.trim();

    switch (label) {
      case 'First Name':
        return trimmedValue.isEmpty ? 'First name is required.' : null;
      case 'Last Name':
        return trimmedValue.isEmpty ? 'Last name is required.' : null;
      case 'Username':
        if (trimmedValue.isEmpty) return 'Username is required.';
        if (RegExp(r'\s').hasMatch(value)) {
          return 'Username cannot contain spaces.';
        }
        return null;
      case 'Email Address':
        if (trimmedValue.isEmpty) return 'Email is required.';
        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmedValue)) {
          return 'Enter a valid email address.';
        }
        return null;
      case 'Enter Password':
        if (trimmedValue.isEmpty) return 'Password is required.';
        if (trimmedValue.length < 8) {
          return 'Password must be at least 8 characters.';
        }
        return null;
      case 'Phone':
        if (trimmedValue.isEmpty) return 'Phone number is required.';
        if (!RegExp(r'^\d{10}$').hasMatch(trimmedValue)) {
          return 'Enter a valid 10-digit phone number.';
        }
        return null;
      case 'Address':
        return trimmedValue.isEmpty ? 'Address is required.' : null;
      case 'Zip Code':
        if (trimmedValue.isEmpty) return 'PIN code is required.';
        if (!RegExp(r'^\d{6}$').hasMatch(trimmedValue)) {
          return 'Enter a valid 6-digit PIN code.';
        }
        return null;
      default:
        return null;
    }
  }
}
