import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/constants/academy_info.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/ltr_text.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../courses/domain/course.dart';
import '../../media/presentation/widgets/gallery_picker_field.dart';
import '../../media/presentation/widgets/image_picker_field.dart';
import 'admin_providers.dart';
import 'widgets/admin_shell.dart';

class AdminCourseFormPage extends ConsumerWidget {
  const AdminCourseFormPage({super.key, this.courseId});

  /// null => create mode.
  final String? courseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void back() => context.go(AppRoutes.adminCourses);
    final title = courseId == null ? 'دوره جدید' : 'ویرایش دوره';

    if (courseId == null) {
      return AdminShell(
        current: AdminTab.courses,
        title: title,
        onBack: back,
        child: const _CourseForm(),
      );
    }
    final async = ref.watch(adminCourseProvider(courseId!));
    return AdminShell(
      current: AdminTab.courses,
      title: title,
      onBack: back,
      child: async.when(
        loading: () => const SizedBox(height: 300, child: LoadingView()),
        error: (e, _) => e is NotFoundFailure
            ? EmptyView(
                title: 'دوره پیدا نشد',
                actionLabel: 'بازگشت به دوره‌ها',
                onAction: back,
              )
            : ErrorView(onRetry: () => ref.invalidate(adminCourseProvider(courseId!))),
        data: (c) => _CourseForm(course: c),
      ),
    );
  }
}

class _CourseForm extends ConsumerStatefulWidget {
  const _CourseForm({this.course});
  final Course? course;

  @override
  ConsumerState<_CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends ConsumerState<_CourseForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _slug;
  late final TextEditingController _summary;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _duration;
  late final TextEditingController _instructor;
  String _cover = '';
  List<String> _extraImages = [];
  late final TextEditingController _objectives;
  late final TextEditingController _equipment;
  late CourseType _type;
  late CourseLevel _level;
  late CourseCategory _category;
  late bool _published;
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.course != null;

  @override
  void initState() {
    super.initState();
    final c = widget.course;
    final slug = c?.slug ?? 'course-${DateTime.now().millisecondsSinceEpoch ~/ 1000}';
    _title = TextEditingController(text: c?.title ?? '');
    _slug = TextEditingController(text: slug);
    _summary = TextEditingController(text: c?.summary ?? '');
    _description = TextEditingController(text: c?.description ?? '');
    _price = TextEditingController(text: c == null ? '' : '${c.price}');
    _duration = TextEditingController(text: c?.durationLabel ?? '');
    _instructor = TextEditingController(text: c?.instructorName ?? AcademyInfo.instructorName);
    _cover = c?.coverImage ?? '';
    _extraImages = [
      for (final g in c?.gallery ?? const <String>[])
        if (g != c?.coverImage) g,
    ];
    _objectives = TextEditingController(text: (c?.objectives ?? const <String>[]).join('\n'));
    _equipment = TextEditingController(text: (c?.equipment ?? const <String>[]).join('\n'));
    _type = c?.type ?? CourseType.inPerson;
    _level = c?.level ?? CourseLevel.beginner;
    _category = c?.category ?? CourseCategory.baking;
    _published = c?.isPublished ?? false;
  }

  @override
  void dispose() {
    for (final c in [
      _title, _slug, _summary, _description, _price, _duration,
      _instructor, _objectives, _equipment,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _lines(TextEditingController c) => c.text
      .split('\n')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      final cover = _cover;
      final gallery = <String>[cover, ..._extraImages.where((g) => g != cover)];
      final base = widget.course;
      final course = Course(
        id: base?.id ?? '',
        slug: _slug.text.trim(),
        title: _title.text.trim(),
        summary: _summary.text.trim(),
        description: _description.text.trim(),
        coverImage: cover,
        gallery: gallery,
        type: _type,
        level: _level,
        category: _category,
        price: Formatters.parseInt(_price.text) ?? 0,
        durationLabel: _duration.text.trim(),
        instructorName: _instructor.text.trim(),
        objectives: _lines(_objectives),
        equipment: _lines(_equipment),
        createdAt: base?.createdAt ?? DateTime.now(),
        isPublished: base?.isArchived == true ? false : _published,
        isArchived: base?.isArchived ?? false,
      );
      await ref.read(adminRepositoryProvider).saveCourse(course);
      refreshAdminData(ref);
      messenger.showSnackBar(
        SnackBar(content: Text(_isEdit ? 'تغییرات دوره ذخیره شد.' : 'دوره ساخته شد.')),
      );
      if (mounted) context.go(AppRoutes.adminCourses);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'خطای غیرمنتظره‌ای رخ داد.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _dropdown<T>(String label, T value, List<T> values,
      String Function(T) text, ValueChanged<T> onChanged) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          isExpanded: true,
          value: value,
          items: [for (final v in values) DropdownMenuItem(value: v, child: Text(text(v)))],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const gap = SizedBox(height: 16);
    final archived = widget.course?.isArchived == true;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ErrorBanner(_error!),
          TextFormField(
            key: const Key('course-title'),
            controller: _title,
            validator: (v) => Validators.required(v, 'عنوان دوره'),
            decoration: const InputDecoration(labelText: 'عنوان دوره'),
          ),
          gap,
          TextFormField(
            key: const Key('course-slug'),
            controller: _slug,
            validator: Validators.slug,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            decoration: const InputDecoration(
              labelText: 'نشانی دوره (slug)',
              helperText: 'در آدرس صفحه دوره استفاده می‌شود',
            ),
          ),
          gap,
          TextFormField(
            key: const Key('course-summary'),
            controller: _summary,
            validator: (v) => Validators.required(v, 'خلاصه دوره'),
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'خلاصه (در کارت دوره)'),
          ),
          gap,
          TextFormField(
            key: const Key('course-description'),
            controller: _description,
            validator: (v) => Validators.required(v, 'توضیحات دوره'),
            minLines: 4,
            maxLines: 10,
            decoration: const InputDecoration(labelText: 'توضیحات کامل'),
          ),
          gap,
          _dropdown<CourseType>('نوع دوره', _type, CourseType.values,
              (v) => v.label, (v) => setState(() => _type = v)),
          gap,
          _dropdown<CourseLevel>('سطح', _level, CourseLevel.values,
              (v) => v.label, (v) => setState(() => _level = v)),
          gap,
          _dropdown<CourseCategory>('موضوع', _category, CourseCategory.values,
              (v) => v.label, (v) => setState(() => _category = v)),
          gap,
          TextFormField(
            key: const Key('course-price'),
            controller: _price,
            validator: (v) => Validators.integer(v, 'قیمت', min: 0),
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.left,
            decoration: const InputDecoration(labelText: 'قیمت (تومان)'),
          ),
          gap,
          TextFormField(
            key: const Key('course-duration'),
            controller: _duration,
            validator: (v) => Validators.required(v, 'مدت دوره'),
            decoration: const InputDecoration(
              labelText: 'مدت دوره',
              hintText: 'مثلاً: 8 جلسه، هر جلسه 3 ساعت',
            ),
          ),
          gap,
          TextFormField(
            controller: _instructor,
            validator: (v) => Validators.required(v, 'نام مربی'),
            decoration: const InputDecoration(labelText: 'مربی'),
          ),
          gap,
          FormField<String>(
            initialValue: _cover,
            validator: (_) => _cover.isEmpty ? 'تصویر کاور دوره را از گالری انتخاب کنید.' : null,
            builder: (state) => ImagePickerField(
              pickKey: const Key('cover-pick'),
              label: 'تصویر کاور دوره',
              helper: 'از گالری گوشی انتخاب کنید (JPG، PNG یا WebP).',
              value: _cover,
              errorText: state.errorText,
              onChanged: (v) {
                setState(() => _cover = v);
                state.didChange(v);
              },
            ),
          ),
          gap,
          GalleryPickerField(
            pickKey: const Key('gallery-pick'),
            label: 'گالری تصاویر دوره (اختیاری)',
            helper: 'تصاویر بیشتر برای صفحه دوره',
            values: _extraImages,
            onChanged: (v) => setState(() => _extraImages = v),
          ),
          gap,
          TextFormField(
            key: const Key('course-objectives'),
            controller: _objectives,
            validator: (v) => _lines(_objectives).isEmpty ? 'حداقل یک هدف آموزشی وارد کنید.' : null,
            minLines: 3,
            maxLines: 8,
            decoration: const InputDecoration(
              labelText: 'اهداف آموزشی (هر خط یک مورد)',
            ),
          ),
          gap,
          TextFormField(
            controller: _equipment,
            minLines: 2,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'تجهیزات موردنیاز (هر خط یک مورد)',
            ),
          ),
          gap,
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('انتشار در سایت'),
            subtitle: Text(
              archived ? 'دوره آرشیو است؛ ابتدا از آرشیو خارج کنید.' : 'دوره‌های منتشرنشده فقط برای مدیر دیده می‌شوند.',
              style: t.bodySmall,
            ),
            value: archived ? false : _published,
            onChanged: archived ? null : (v) => setState(() => _published = v),
          ),
          if (_isEdit) ...[
            const SizedBox(height: 4),
            Row(children: [
              Text('نشانی صفحه: ', style: t.bodySmall),
              LtrText('/courses/${_slug.text.trim()}', style: t.bodySmall),
            ]),
          ],
          const SizedBox(height: 20),
          AppButton(
            key: const Key('course-save'),
            label: _isEdit ? 'ذخیره تغییرات' : 'ساخت دوره',
            expand: true,
            isLoading: _saving,
            onPressed: _save,
          ),
          const SizedBox(height: 8),
          AppButton(
            label: 'انصراف',
            variant: AppButtonVariant.ghost,
            expand: true,
            onPressed: () => context.go(AppRoutes.adminCourses),
          ),
        ],
      ),
    );
  }
}
