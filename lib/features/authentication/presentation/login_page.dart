import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/config/app_config.dart';
import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../data/mock_authentication_repository.dart';
import 'auth_providers.dart';
import 'widgets/auth_widgets.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.redirect});

  /// Where to go after a successful login (validated by the router guard).
  final String? redirect;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _mobile = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _mobile.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(mobile: _mobile.text, password: _password.text);
      messenger.showSnackBar(const SnackBar(content: Text('خوش آمدید!')));

      if (mounted) context.go(AppRoutes.home);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'متأسفانه ورود انجام نشد. لطفاً شماره موبایل و رمز عبور را بررسی کنید و دوباره تلاش کنید.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _fill(String mobile, String password) {
    _mobile.text = mobile;
    _password.text = password;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AuthCard(
      title: 'ورود به حساب',
      subtitle: 'برای ثبت‌جان در دوره‌ها و پیگیری وضعیت خود وارد شوید.',
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) AuthErrorBanner(_error!),
              MobileField(
                fieldKey: const Key('login-mobile'),
                controller: _mobile,
                validator: Validators.mobile,
              ),
              const SizedBox(height: 16),
              PasswordField(
                fieldKey: const Key('login-password'),
                controller: _password,
                validator: (v) => Validators.required(v, 'رمز عبور'),
                textInputAction: TextInputAction.done,
                onSubmitted: _submit,
              ),
              const SizedBox(height: 24),
              AppButton(
                key: const Key('login-submit'),
                label: 'ورود',
                expand: true,
                isLoading: _submitting,
                onPressed: _submit,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('حساب کاربری ندارید؟', style: t.bodyMedium),
                  TextButton(
                    onPressed: () =>
                        context.go(AppRoutes.registerRedirect(widget.redirect)),
                    child: const Text('ثبت‌جان'),
                  ),
                ],
              ),
              if (AppConfig.isMock) ...[
                const Divider(height: 32),
                _MockHint(onFill: _fill),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MockHint extends StatelessWidget {
  const _MockHint({required this.onFill});
  final void Function(String mobile, String password) onFill;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.butter.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('حالت آزمایشی (Mock)', style: t.titleSmall),
          const SizedBox(height: 4),
          Text(
            'این نسخه به سرور وصل نیست. برای تست می‌توانید با حساب‌های نمونه وارد شوید.',
            style: t.bodySmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => onFill(
                  MockAuthSeed.studentMobile,
                  MockAuthSeed.studentPassword,
                ),
                child: const Text('پر کردن: هنرجو'),
              ),
              OutlinedButton(
                onPressed: () => onFill(
                  MockAuthSeed.adminMobile,
                  MockAuthSeed.adminPassword,
                ),
                child: const Text('پر کردن: مدیر'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
