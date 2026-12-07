import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failures.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../academy/domain/academy_settings.dart';
import '../../academy/presentation/academy_providers.dart';
import '../../media/presentation/widgets/image_picker_field.dart';
import 'admin_providers.dart';
import 'widgets/admin_shell.dart';

class AdminSettingsPage extends ConsumerWidget {
  const AdminSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(academySettingsProvider);
    return AdminShell(
      current: AdminTab.settings,
      title: 'تنظیمات آموزشگاه',
      child: async.when(
        loading: () => const SizedBox(height: 300, child: LoadingView()),
        error: (_, __) => ErrorView(onRetry: () => ref.invalidate(academySettingsProvider)),
        data: (s) => _SettingsForm(settings: s),
      ),
    );
  }
}

class _SettingsForm extends ConsumerStatefulWidget {
  const _SettingsForm({required this.settings});
  final AcademySettings settings;

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _phone;
  late final TextEditingController _telegram;
  late final TextEditingController _card;
  late final TextEditingController _holder;
  late final TextEditingController _address;
  late final TextEditingController _instagram;
  late final TextEditingController _channel;
  late String _heroImage;
  late String _aboutImage;
  late String _instructorImage;
  late String _workshopImage;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final s = widget.settings;
    _name = TextEditingController(text: s.name);
    _description = TextEditingController(text: s.description);
    _phone = TextEditingController(text: s.phone);
    _telegram = TextEditingController(text: s.telegramUsername);
    _card = TextEditingController(text: s.isPaymentPlaceholder ? '' : s.bankCardNumber);
    _holder = TextEditingController(text: s.isPaymentPlaceholder ? '' : s.cardholderName);
    _address = TextEditingController(text: s.address);
    _instagram = TextEditingController(text: s.instagram);
    _channel = TextEditingController(text: s.telegramChannel);
    _heroImage = s.heroImage;
    _aboutImage = s.aboutImage;
    _instructorImage = s.instructorImage;
    _workshopImage = s.workshopImage;
  }

  @override
  void dispose() {
    for (final c in [_name, _description, _phone, _telegram, _card, _holder, _address, _instagram, _channel]) {
      c.dispose();
    }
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
      final tg = _telegram.text.trim();
      final updated = widget.settings.copyWith(
        name: _name.text.trim(),
        description: _description.text.trim(),
        phone: Formatters.normalizeMobile(_phone.text),
        telegramUsername: tg.startsWith('@') ? tg : '@$tg',
        bankCardNumber: Formatters.cardNumber(_card.text),
        cardholderName: _holder.text.trim(),
        address: _address.text.trim(),
        instagram: _instagram.text.trim(),
        telegramChannel: _channel.text.trim(),
        heroImage: _heroImage,
        aboutImage: _aboutImage,
        instructorImage: _instructorImage,
        workshopImage: _workshopImage,
      );
      await ref.read(settingsRepositoryProvider).updateSettings(updated);
      refreshAdminData(ref);
      messenger.showSnackBar(const SnackBar(content: Text('تنظیمات ذخیره شد.')));
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'متأسفانه تنظیمات ذخیره نشد. لطفاً دوباره تلاش کنید.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const gap = SizedBox(height: 16);
    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 12),
          child: Text(title, style: t.titleLarge),
        );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ErrorBanner(_error!),
          section('اطلاعات کیک سروه'),
          TextFormField(
            key: const Key('settings-name'),
            controller: _name,
            validator: (v) => Validators.required(v, 'نام کیک سروه'),
            decoration: const InputDecoration(labelText: 'نام کیک سروه'),
          ),
          gap,
          TextFormField(
            controller: _description,
            validator: (v) => Validators.required(v, 'توضیحات'),
            minLines: 2,
            maxLines: 5,
            decoration: const InputDecoration(labelText: 'توضیحات'),
          ),
          gap,
          TextFormField(
            controller: _address,
            validator: (v) => Validators.required(v, 'نشانی'),
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'نشانی'),
          ),
          section('راه‌های ارتباطی من'),
          TextFormField(
            controller: _phone,
            validator: Validators.mobile,
            keyboardType: TextInputType.phone,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            decoration: const InputDecoration(labelText: 'تلفن تماس من (موبایل)'),
          ),
          gap,
          TextFormField(
            key: const Key('settings-telegram'),
            controller: _telegram,
            validator: Validators.telegramUsername,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            decoration: const InputDecoration(labelText: 'آیدی تلگرام من', hintText: '@username'),
          ),
          section('اطلاعات پرداخت من'),
          TextFormField(
            key: const Key('settings-card'),
            controller: _card,
            validator: Validators.cardNumber,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            decoration: const InputDecoration(
              labelText: 'شماره کارت من (۱۶ رقم)',
              helperText: 'برای هنرجو برای واریز نمایش داده می‌شود',
            ),
          ),
          gap,
          TextFormField(
            key: const Key('settings-holder'),
            controller: _holder,
            validator: (v) => Validators.required(v, 'نام من'),
            decoration: const InputDecoration(labelText: 'نام من'),
          ),
          section('شبکه‌های اجتماعی من'),
          TextFormField(
            controller: _instagram,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            decoration: const InputDecoration(labelText: 'اینستاگرام (اختیاری)'),
          ),
          gap,
          TextFormField(
            controller: _channel,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            decoration: const InputDecoration(labelText: 'لینک کانال تلگرام (اختیاری)'),
          ),
          section('تصاویر سایت من'),
          Text(
            'تصاویر را از گالری گوشی انتخاب کنید. بعد از انتخاب، با «ذخیره تنظیمات» در سایت اعمال می‌شوند.',
            style: t.bodySmall,
          ),
          gap,
          ImagePickerField(
            pickKey: const Key('settings-hero-pick'),
            label: 'تصویر اصلی صفحه نخست',
            value: _heroImage,
            aspectRatio: 4 / 3,
            onChanged: (v) => setState(() => _heroImage = v),
            resetLabel: 'بازگشت به تصویر پیش‌فرض',
            onReset: () => setState(() => _heroImage = AcademySettings.placeholder().heroImage),
          ),
          gap,
          ImagePickerField(
            pickKey: const Key('settings-about-pick'),
            label: 'تصویر معرفی آموزشگاه (صفحه نخست)',
            value: _aboutImage,
            aspectRatio: 4 / 3,
            onChanged: (v) => setState(() => _aboutImage = v),
            resetLabel: 'بازگشت به تصویر پیش‌فرض',
            onReset: () => setState(() => _aboutImage = AcademySettings.placeholder().aboutImage),
          ),
          gap,
          ImagePickerField(
            pickKey: const Key('settings-instructor-pick'),
            label: 'تصویر مربی',
            value: _instructorImage,
            aspectRatio: 4 / 5,
            onChanged: (v) => setState(() => _instructorImage = v),
            resetLabel: 'بازگشت به تصویر پیش‌فرض',
            onReset: () => setState(() => _instructorImage = AcademySettings.placeholder().instructorImage),
          ),
          gap,
          ImagePickerField(
            pickKey: const Key('settings-workshop-pick'),
            label: 'تصویر کارگاه (صفحه درباره ما)',
            value: _workshopImage,
            aspectRatio: 4 / 3,
            onChanged: (v) => setState(() => _workshopImage = v),
            resetLabel: 'بازگشت به تصویر پیش‌فرض',
            onReset: () => setState(() => _workshopImage = AcademySettings.placeholder().workshopImage),
          ),
          const SizedBox(height: 24),
          AppButton(
            key: const Key('settings-save'),
            label: 'ذخیره تنظیمات',
            expand: true,
            isLoading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
