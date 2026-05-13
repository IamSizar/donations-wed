import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:get/get.dart';

import 'package:flutter_application_1/core/auth_navigation.dart';

import '../../../widgets/auth_ui.dart';
import '../../../controllers/login.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final titleStyle = Theme.of(context).textTheme.headlineMedium?.copyWith(
      color: Colors.white,
      fontWeight: FontWeight.w800,
      height: 1.1,
    );

    final subtitleStyle = Theme.of(context).textTheme.bodyLarge?.copyWith(
      color: Colors.white.withValues(alpha: 0.78),
      height: 1.5,
    );

    return AuthScaffold(
      child: AuthGlassCard(
        padding: const EdgeInsets.fromLTRB(28, 28, 28, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: AuthBadge(
                icon: Icons.lock_rounded,
                label: 'Secure sign in',
              ),
            ),
            const SizedBox(height: 28),
            Text('Welcome back'.tr, style: titleStyle),
            const SizedBox(height: 10),
            Text(
              'Sign in to manage your impact, stay connected, and continue your humanitarian journey.'
                  .tr,
              style: subtitleStyle,
            ),
            const SizedBox(height: 28),
            const _LoginForm(),
            const SizedBox(height: 14),
            Center(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.center,
                spacing: 4,
                children: [
                  Text(
                    "Don't have an account?".tr,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  TextButton(
                    onPressed: () => Get.toNamed('/register'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    child: Text('Create one'.tr),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoginForm extends StatefulWidget {
  const _LoginForm();

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final LoginController _loginController = Get.isRegistered<LoginController>()
      ? Get.find<LoginController>()
      : Get.put(LoginController());

  final TextEditingController _phoneController = TextEditingController();
  bool _useDemoOtp = false;

  void _completeLogin(Map<String, dynamic> user) {
    sharedPreferences.setString('id_user', user['id'].toString());
    sharedPreferences.setString('phone_user', (user['phone'] ?? '').toString());
    sharedPreferences.setString('name_user', user['name'].toString());
    goToPostLoginDestination();
  }

  @override
  void initState() {
    super.initState();
    final pending = _loginController.pendingPhone.value;
    final saved = sharedPreferences.getString('phone_user') ?? '';
    _phoneController.text = _iraqiLocalDigitsFrom(
      pending.isNotEmpty ? pending : saved,
    );
  }

  Future<void> _handleSendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    final phone = '+964${_phoneController.text.trim()}';
    // Print the phone number in the debug console when logging in
    debugPrint('Logging in with phone number: $phone');

    final sent = await _loginController.sendOtp(phone, useDemoOtp: _useDemoOtp);
    if (sent) {
      Get.toNamed('/verify');
    }
  }

  Future<void> _handleGoogleLogin() async {
    final result = await _loginController.signInWithGoogle();
    if (result != null) {
      _completeLogin(result);
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  String _iraqiLocalDigitsFrom(String raw) {
    var digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('964') && digits.length >= 13) {
      digits = digits.substring(3);
    } else if (digits.startsWith('0') && digits.length == 11) {
      digits = digits.substring(1);
    }
    if (digits.length > 10) {
      digits = digits.substring(0, 10);
    }
    return digits;
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(
            () => _loginController.errorMessage.value.isNotEmpty
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _loginController.errorMessage.value,
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Text(
            'Phone number'.tr,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _OtpModeButton(
                  label: 'Real OTP',
                  subtitle: 'WhatsApp or SMS',
                  selected: !_useDemoOtp,
                  onTap: () => setState(() => _useDemoOtp = false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _OtpModeButton(
                  label: 'Demo OTP',
                  subtitle: 'Test only',
                  selected: _useDemoOtp,
                  onTap: () => setState(() => _useDemoOtp = true),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _phoneController,
            style: const TextStyle(color: Colors.white),
            cursorColor: Colors.white,
            decoration:
                authInputDecoration(
                  label: 'Phone',
                  hintText: '7501234567',
                  icon: Icons.phone_outlined,
                ).copyWith(
                  prefixText: '+964 ',
                  prefixStyle: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                  helperText:
                      'Type the Iraqi mobile number only. We add +964 automatically.'
                          .tr,
                  helperStyle: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                  ),
                ),
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            inputFormatters: const [_IraqiPhoneInputFormatter()],
            validator: (value) {
              final digits = (value ?? '').replaceAll(RegExp(r'\D'), '');
              if (digits.isEmpty) {
                return 'Please enter your phone number'.tr;
              }
              if (!RegExp(r'^7\d{9}$').hasMatch(digits)) {
                return 'Enter a valid phone number'.tr;
              }
              return null;
            },
            onFieldSubmitted: (_) => _handleSendOtp(),
          ),
          const SizedBox(height: 18),
          Text(
            _useDemoOtp
                ? 'Demo mode uses a local test code but finishes the same login flow.'
                      .tr
                : 'We will send a 6-digit code to verify your number.'.tr,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.78),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          Obx(
            () => SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loginController.isLoading.value
                    ? null
                    : _handleSendOtp,
                icon: _loginController.isLoading.value
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Color(0xFF0B385D),
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.sms_rounded),
                label: Text(
                  'Send OTP'.tr,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF0B385D),
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Divider(
                  color: Colors.white.withValues(alpha: 0.22),
                  thickness: 1,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'or continue with',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                child: Divider(
                  color: Colors.white.withValues(alpha: 0.22),
                  thickness: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Obx(
            () => SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _loginController.isLoading.value
                    ? null
                    : _handleGoogleLogin,
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.28)),
                  backgroundColor: Colors.white.withValues(alpha: 0.08),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: _loginController.isLoading.value
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Text(
                              'G',
                              style: TextStyle(
                                color: Color(0xFF0B385D),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Continue with Google'.tr,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _IraqiPhoneInputFormatter extends TextInputFormatter {
  const _IraqiPhoneInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var digits = newValue.text.replaceAll(RegExp(r'\D'), '');

    if (digits.startsWith('964') && digits.length >= 13) {
      digits = digits.substring(3);
    } else if (digits.startsWith('0') && digits.length == 11) {
      digits = digits.substring(1);
    }

    if (digits.length > 10) {
      digits = digits.substring(0, 10);
    }

    return TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
  }
}

class _OtpModeButton extends StatelessWidget {
  const _OtpModeButton({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? Colors.white.withValues(alpha: 0.18)
              : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.65)
                : Colors.white.withValues(alpha: 0.20),
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.tr,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle.tr,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
