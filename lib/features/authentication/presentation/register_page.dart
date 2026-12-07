import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import 'auth_providers.dart';
import 'widgets/auth_widgets.dart';

class RegisterPage extends ConsumerStatefulWidget {
  const RegisterPage({super.key, this.redirect});
  final String? redirect;

  @override
  ConsumerState<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends ConsumerState<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _first = TextEditingController();
  final _last = TextEditingController();
  final _mobile = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_first, _last, _mobile, _password, _confirm]) {
      c.dispose();
    }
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
      await ref.read(authControllerProvider.notifier).register(
            firstName: _first.text,
            lastName: _last.text,
            mobile: _mobile.text,
            password: _password.text,
          );
      messenger.showSnackBar(
        const SnackBar(content: Text('ثبت‌جان شما با موفقیت انجام شد.')),
      );
      if (mounted) context.go(AppRoutes.home);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'متأسفانه ثبت‌جان انجام نشد. لطفاً اطلاعات را بررسی کنید و دوباره تلاش کنید.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return AuthCard(
      title: 'ساخت حساب کاربری',
      subtitle: 'اطلاعات خود را وارد کنید تا ثبت‌جان شما انجام شود.',
      child: Form(
        key: _formKey,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) AuthErrorBanner(_error!),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('register-first-name'),
                      controller: _first,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.givenName],
                      validator: (v) => Validators.name(v, 'نام'),
                      decoration: const InputDecoration(labelText: 'نام'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      key: const Key('register-last-name'),
                      controller: _last,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.familyName],
                      validator: (v) => Validators.name(v, 'نام خانوادگی'),
                      decoration:
                          const InputDecoration(labelText: 'نام خانوادگی'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              MobileField(
                fieldKey: const Key('register-mobile'),
                controller: _mobile,
                validator: Validators.mobile,
              ),
              const SizedBox(height: 16),
              PasswordField(
                fieldKey: const Key('register-password'),
                controller: _password,
                validator: Validators.password,
                newPassword: true,
              ),
              const SizedBox(height: 16),
              PasswordField(
                fieldKey: const Key('register-confirm'),
                controller: _confirm,
                label: 'تکرار رمز عبور',
                validator: Validators.confirmPassword(() => _password.text),
                textInputAction: TextInputAction.done,
                newPassword: true,
                onSubmitted: _submit,
              ),
              const SizedBox(height: 24),
              AppButton(
                key: const Key('register-submit'),
                label: 'ثبت‌جان',
                expand: true,
                isLoading: _submitting,
                onPressed: _submit,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('قبلاً ثبت‌جان کرده‌اید؟', style: t.bodyMedium),
                  TextButton(
                    onPressed: () => context.go(
                      widget.redirect == null
                          ? AppRoutes.login
                          : AppRoutes.loginRedirect(widget.redirect!),
                    ),
                    child: const Text('ورود'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
