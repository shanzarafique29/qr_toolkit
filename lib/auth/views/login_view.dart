import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../app/routes/app_routes.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/auth_controller.dart';
import 'widgets/auth_widgets.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true;

  AuthController get c => Get.find<AuthController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => c.clear());
  }

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    c.signIn(_email.text, _pass.text);
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Welcome back',
      subtitle: 'Sign in to keep your scans, folders and vault with you.',
      children: [
        GlassCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AutofillGroup(
            child: Form(
              key: _form,
              child: Column(
                children: [
                  AuthTextField(
                    controller: _email,
                    label: 'Email',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: AuthValidators.email,
                  ),
                  const SizedBox(height: 14),
                  AuthTextField(
                    controller: _pass,
                    label: 'Password',
                    icon: Icons.lock_outline_rounded,
                    obscure: _hide,
                    onToggleObscure: () => setState(() => _hide = !_hide),
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    validator: AuthValidators.password,
                    onSubmitted: (_) => _submit(),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => Get.toNamed(AppRoutes.forgot),
                      child: const Text(
                        'Forgot password?',
                        style: TextStyle(
                          color: AppColors.violet,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  Obx(() => AuthErrorBanner(message: c.error.value)),
                  const SizedBox(height: AppSpacing.md),
                  Obx(() => AuthButton(
                        label: 'Sign in',
                        loading: c.loading.value,
                        onPressed: _submit,
                      )),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AuthFooter(
          text: 'New here?',
          action: 'Create account',
          onTap: () => Get.toNamed(AppRoutes.signup),
        ),
      ],
    );
  }
}