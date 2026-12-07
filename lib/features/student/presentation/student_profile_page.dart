import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failures.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/page_section.dart';
import '../../authentication/presentation/auth_providers.dart';
import '../../enrollment/presentation/enrollment_providers.dart';
import '../../authentication/presentation/widgets/auth_widgets.dart' show MobileField;
import 'student_shell.dart';

class StudentProfilePage extends ConsumerStatefulWidget {
  const StudentProfilePage({super.key});

  @override
  ConsumerState<StudentProfilePage> createState() => _State();
}

class _State extends ConsumerState<StudentProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _first;
  late final TextEditingController _last;
  late final TextEditingController _mobile;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final u = ref.read(currentUserProvider);
    _first = TextEditingController(text: u?.firstName ?? '');
    _last = TextEditingController(text: u?.lastName ?? '');
    _mobile = TextEditingController(text: u?.mobile ?? '');
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      final current = ref.read(currentUserProvider);
      if (current == null) return;
      final user = await ref.read(studentRepositoryProvider).updateProfile(
            userId: current.id,
            firstName: _first.text,
            lastName: _last.text,
            mobile: _mobile.text,
          );
      ref.read(authControllerProvider.notifier).setUser(user);
      final u = ref.read(currentUserProvider);
      if (u != null && mounted) _mobile.text = u.mobile; // normalized form
      messenger.showSnackBar(const SnackBar(content: Text('پروفایل ذخیره شد.')));
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'متأسفانه تغییرات پروفایل ذخیره نشد. لطفاً دوباره تلاش کنید.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return StudentShell(
      current: StudentTab.profile,
      child: PageSection(
        verticalPadding: 16,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text('پروفایل من', style: t.headlineMedium),
                  ),
                  const SizedBox(height: 4),
                  Text('اطلاعات خود را ویرایش کنید.', style: t.bodyLarge),
                  const SizedBox(height: 20),
                  if (_error != null) ErrorBanner(_error!),
                  TextFormField(
                    key: const Key('profile-first-name'),
                    controller: _first,
                    textInputAction: TextInputAction.next,
                    validator: (v) => Validators.name(v, 'نام'),
                    decoration: const InputDecoration(labelText: 'نام'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('profile-last-name'),
                    controller: _last,
                    textInputAction: TextInputAction.next,
                    validator: (v) => Validators.name(v, 'نام خانوادگی'),
                    decoration: const InputDecoration(labelText: 'نام خانوادگی'),
                  ),
                  const SizedBox(height: 16),
                  MobileField(
                    fieldKey: const Key('profile-mobile'),
                    controller: _mobile,
                    validator: Validators.mobile,
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 24),
                  AppButton(
                    key: const Key('profile-save'),
                    label: 'ذخیره تغییرات',
                    expand: true,
                    isLoading: _saving,
                    onPressed: _save,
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
