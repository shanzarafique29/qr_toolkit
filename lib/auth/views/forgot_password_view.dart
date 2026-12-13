import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/auth_controller.dart';
import 'widgets/auth_widgets.dart';

class ForgotPasswordView extends StatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  State<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends State<ForgotPasswordView> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();

  AuthController get c => Get.find<AuthController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => c.clear());
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _send() {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    c.sendReset(_email.text);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = Theme.of(context).textTheme;

    return Obx(() {
      final sent = c.resetSent.value;

      return AuthShell(
        title: sent ? 'Check your email' : 'Forgot password?',
        subtitle: sent
            ? 'If an account exists for ${_email.text.trim()}, a reset link is on its way. It can take a minute, and please check spam too.'
            : 'Enter your email and we will send you a link to choose a new password.',
        onBack: () => Get.back(),
        logo: Container(
          width: 76,
          height: 76,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.violetTint,
            boxShadow: [
              BoxShadow(color: Color(0x1F7C5CFF), spreadRadius: 10),
              BoxShadow(color: Color(0x0F7C5CFF), spreadRadius: 22),
            ],
          ),
          child: Icon(
            sent ? Icons.mark_email_read_rounded : Icons.lock_reset_rounded,
            size: 34,
            color: p.isDark ? Colors.white : AppColors.violet,
          ),
        ),
        children: [
          if (sent) ...[
            AuthButton(
              label: 'Back to sign in',
              onPressed: () => Get.back(),
            ),
            const SizedBox(height: AppSpacing.md),
            Center(
              child: TextButton(
                onPressed: () => c.sendReset(_email.text),
                child: Text(
                  c.loading.value ? 'Sending...' : 'Send again',
                  style: t.bodySmall?.copyWith(
                    color: AppColors.violet,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ] else
            GlassCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Form(
                key: _form,
                child: Column(
                  children: [
                    AuthTextField(
                      controller: _email,
                      label: 'Email',
                      icon: Icons.mail_outline_rounded,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.email],
                      validator: AuthValidators.email,
                      onSubmitted: (_) => _send(),
                    ),
                    AuthErrorBanner(message: c.error.value),
                    const SizedBox(height: AppSpacing.lg),
                    AuthButton(
                      label: 'Send reset link',
                      loading: c.loading.value,
                      onPressed: _send,
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    });
  }
}