import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/widgets/widgets.dart';
import '../controllers/auth_controller.dart';
import 'widgets/auth_widgets.dart';

class SignupView extends StatefulWidget {
  const SignupView({super.key});

  @override
  State<SignupView> createState() => _SignupViewState();
}

class _SignupViewState extends State<SignupView> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _hide = true;

  AuthController get c => Get.find<AuthController>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => c.clear());
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_form.currentState!.validate()) return;
    c.signUp(_name.text, _email.text, _pass.text);
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      title: 'Create your account',
      subtitle: 'It takes a few seconds. Your scans stay on your phone.',
      onBack: () => Get.back(),
      children: [
        GlassCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: AutofillGroup(
            child: Form(
              key: _form,
              child: Column(
                children: [
                  AuthTextField(
                    controller: _name,
                    label: 'Full name',
                    icon: Icons.person_outline_rounded,
                    keyboardType: TextInputType.name,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    validator: AuthValidators.name,
                  ),
                  const SizedBox(height: 14),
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
                    hint: 'At least 6 characters',
                    icon: Icons.lock_outline_rounded,
                    obscure: _hide,
                    onToggleObscure: () => setState(() => _hide = !_hide),
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: AuthValidators.password,
                  ),
                  const SizedBox(height: 14),
                  AuthTextField(
                    controller: _confirm,
                    label: 'Confirm password',
                    icon: Icons.lock_reset_rounded,
                    obscure: _hide,
                    textInputAction: TextInputAction.done,
                    validator: (v) =>
                        v != _pass.text ? 'Passwords do not match' : null,
                    onSubmitted: (_) => _submit(),
                  ),
                  Obx(() => AuthErrorBanner(message: c.error.value)),
                  const SizedBox(height: AppSpacing.lg),
                  Obx(() => AuthButton(
                        label: 'Create account',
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
          text: 'Already have an account?',
          action: 'Sign in',
          onTap: () => Get.back(),
        ),
      ],
    );
  }
}