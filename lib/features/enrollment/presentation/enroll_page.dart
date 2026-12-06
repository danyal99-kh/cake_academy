import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/info_chip.dart';
import '../../../shared/widgets/page_section.dart';
import '../../../shared/widgets/public_scaffold.dart';
import '../../../shared/widgets/section_heading.dart';
import '../../authentication/presentation/auth_providers.dart';
import '../../courses/domain/course.dart';
import '../../courses/domain/course_overview.dart';
import '../../courses/domain/course_session.dart';
import '../../courses/presentation/providers/course_providers.dart';
import 'enrollment_providers.dart';

class EnrollPage extends ConsumerStatefulWidget {
  const EnrollPage({super.key, required this.slug, this.initialSessionId});
  final String slug;
  final String? initialSessionId;

  @override
  ConsumerState<EnrollPage> createState() => _EnrollPageState();
}

class _EnrollPageState extends ConsumerState<EnrollPage> {
  String? _sessionId;
  bool _initialized = false;
  bool _submitting = false;
  String? _error;
  String? _duplicateId;

  void _initSelection(CourseOverview o) {
    if (_initialized) return;
    _initialized = true;
    final reg = o.registrableSessions(DateTime.now());
    final wanted = widget.initialSessionId;
    if (wanted != null && reg.any((s) => s.id == wanted)) {
      _sessionId = wanted;
    } else if (reg.isNotEmpty) {
      _sessionId = reg.first.id;
    }
  }

  Future<void> _submit() async {
    final user = ref.read(currentUserProvider);
    final sessionId = _sessionId;
    if (user == null || sessionId == null || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
      _duplicateId = null;
    });
    try {
      final enrollment =
          await ref.read(enrollmentRepositoryProvider).createEnrollment(
                student: user,
                courseSlug: widget.slug,
                sessionId: sessionId,
              );
      refreshEnrollmentData(ref);
      if (mounted) context.go(AppRoutes.enrollmentSuccess(enrollment.id));
    } on DuplicateEnrollmentFailure catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _duplicateId = e.existingEnrollmentId;
        });
      }
    } on AppFailure catch (e) {
      refreshEnrollmentData(ref); // capacity may have changed
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'خطای غیرمنتظره‌ای رخ داد. دوباره تلاش کنید.');
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final async = ref.watch(courseOverviewProvider(widget.slug));
    final t = Theme.of(context).textTheme;

    return PublicScaffold(
      child: PageSection(
        verticalPadding: 40,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: async.when(
              loading: () => const SizedBox(height: 360, child: LoadingView()),
              error: (e, _) => e is NotFoundFailure
                  ? EmptyView(
                      icon: Icons.search_off_rounded,
                      title: 'دوره پیدا نشد',
                      message: e.message,
                      actionLabel: 'مشاهده دوره‌ها',
                      onAction: () => context.go(AppRoutes.courses),
                    )
                  : ErrorView(
                      onRetry: () =>
                          ref.invalidate(courseOverviewProvider(widget.slug)),
                    ),
              data: (o) {
                if (user != null && user.isAdmin) {
                  return EmptyView(
                    title: 'ثبت‌نام برای هنرجویان است',
                    message: 'با حساب مدیر نمی‌توان در دوره ثبت‌نام کرد.',
                    actionLabel: 'بازگشت به پنل مدیریت',
                    onAction: () => context.go(AppRoutes.adminDashboard),
                  );
                }
                _initSelection(o);
                return _buildBody(context, o, t);
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, CourseOverview o, TextTheme t) {
    final c = o.course;
    final now = DateTime.now();
    final registrable = o.registrableSessions(now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeading(
          eyebrow: 'ثبت‌نام',
          title: 'ثبت‌نام در دوره',
          subtitle: 'گروه مورد نظر را انتخاب و درخواست خود را ثبت کنید.',
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SizedBox(
                  width: 96,
                  height: 60,
                  child: AppImage(c.coverImage,
                      borderRadius: BorderRadius.circular(14)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(c.title, style: t.titleMedium),
                      const SizedBox(height: 4),
                      Wrap(spacing: 8, runSpacing: 4, children: [
                        InfoChip(label: c.type.label),
                        InfoChip(label: c.level.label),
                      ]),
                      const SizedBox(height: 4),
                      Text(Formatters.toman(c.price),
                          style: t.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text('انتخاب گروه', style: t.headlineSmall),
        const SizedBox(height: 12),
        if (o.sessions.isEmpty)
          const EmptyView(title: 'گروهی برای این دوره تعریف نشده است')
        else
          for (final s in o.sessions)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _SessionChoice(
                session: s,
                type: c.type,
                now: now,
                selected: s.id == _sessionId,
                onTap: s.isRegistrable(now)
                    ? () => setState(() => _sessionId = s.id)
                    : null,
              ),
            ),
        const SizedBox(height: 12),
        const InfoBanner(
          'پس از ثبت درخواست، ظرفیت به‌مدت ۶ ساعت برای شما رزرو می‌شود. در این مدت مبلغ را واریز و فیش را در تلگرام ارسال کنید، سپس دکمه «فیش را ارسال کردم» را بزنید. در غیر این صورت رزرو لغو می‌شود.',
          icon: Icons.timer_outlined,
        ),
        const SizedBox(height: 20),
        if (_error != null)
          ErrorBanner(
            _error!,
            action: _duplicateId == null
                ? null
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppButton(
                      label: 'مشاهده ثبت‌نام قبلی',
                      variant: AppButtonVariant.secondary,
                      onPressed: () => context
                          .go(AppRoutes.studentEnrollment(_duplicateId!)),
                    ),
                  ),
          ),
        AppButton(
          key: const Key('enroll-submit'),
          label: registrable.isEmpty
              ? 'ظرفیت یا ثبت‌نام در دسترس نیست'
              : 'ثبت درخواست ثبت‌نام',
          expand: true,
          isLoading: _submitting,
          onPressed: _sessionId == null ? null : _submit,
        ),
        const SizedBox(height: 8),
        AppButton(
          label: 'بازگشت به صفحه دوره',
          variant: AppButtonVariant.ghost,
          expand: true,
          onPressed: () => context.go(AppRoutes.courseDetails(widget.slug)),
        ),
      ],
    );
  }
}

class _SessionChoice extends StatelessWidget {
  const _SessionChoice({
    required this.session,
    required this.type,
    required this.now,
    required this.selected,
    required this.onTap,
  });

  final CourseSession session;
  final CourseType type;
  final DateTime now;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = session;
    final status = !s.isRegistrationWindowOpen(now)
        ? EnrollmentAvailability.closed
        : (s.remaining > 0
            ? EnrollmentAvailability.open
            : EnrollmentAvailability.full);

    return Semantics(
      selected: selected,
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? AppColors.charcoal : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  onTap == null
                      ? Icons.block_rounded
                      : (selected
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded),
                  color: onTap == null ? AppColors.muted : AppColors.charcoal,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.title, style: t.titleSmall),
                      Text('شروع: ${DateFormatters.weekdayDate(s.startDate)}',
                          style: t.bodySmall),
                      Text('ظرفیت باقی‌مانده: ${s.remaining} از ${s.capacity}',
                          style: t.bodySmall),
                      if (type == CourseType.inPerson && s.location != null)
                        Text('مکان: ${s.location}', style: t.bodySmall),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                InfoChip(label: status.label, color: _color(status)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color _color(EnrollmentAvailability a) => switch (a) {
        EnrollmentAvailability.open => const Color(0xFFCDE8D8),
        EnrollmentAvailability.full => AppColors.butter,
        EnrollmentAvailability.closed => const Color(0xFFE3DEE3),
      };
}
