import 'package:cake_academy/core/refresh/refreshable_scroll.dart';
import 'package:cake_academy/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/failures.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/info_chip.dart';
import '../../../shared/widgets/page_section.dart';
import '../../../shared/widgets/public_scaffold.dart';
import '../domain/course.dart';
import '../domain/course_overview.dart';
import '../domain/course_session.dart';
import 'providers/course_providers.dart';
import 'widgets/course_card.dart' show availabilityColor;

class CourseDetailsPage extends ConsumerWidget {
  const CourseDetailsPage(
      {super.key, required this.slug, this.initialSessionId});

  final String slug;
  final String? initialSessionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(courseOverviewProvider(slug));
    return PublicScaffold(
      onRefresh: () => ref.reload(courseOverviewProvider(slug)),
      skeleton: (_) => const CourseDetailsSkeleton(),
      child: async.when(
        skipError: true,
        loading: () => const SizedBox(height: 480, child: LoadingView()),
        error: (e, _) => e is NotFoundFailure
            ? SizedBox(
                height: 480,
                child: EmptyView(
                  icon: Icons.search_off_rounded,
                  title: 'دوره پیدا نشد',
                  message: e.message,
                  actionLabel: 'مشاهده همه دوره‌ها',
                  onAction: () => context.go(AppRoutes.courses),
                ),
              )
            : SizedBox(
                height: 480,
                child: ErrorView(
                  onRetry: () => ref.invalidate(courseOverviewProvider(slug)),
                ),
              ),
        data: (overview) => _CourseDetailsBody(
          overview: overview,
          initialSessionId: initialSessionId,
        ),
      ),
    );
  }
}

class _CourseDetailsBody extends StatefulWidget {
  const _CourseDetailsBody({required this.overview, this.initialSessionId});
  final CourseOverview overview;
  final String? initialSessionId;

  @override
  State<_CourseDetailsBody> createState() => _CourseDetailsBodyState();
}

class _CourseDetailsBodyState extends State<_CourseDetailsBody> {
  String? _selectedSessionId;
  int _imageIndex = 0;

  @override
  void initState() {
    super.initState();
    final registrable = widget.overview.registrableSessions(DateTime.now());
    final wanted = widget.initialSessionId;
    if (wanted != null && registrable.any((s) => s.id == wanted)) {
      _selectedSessionId = wanted;
    } else if (registrable.isNotEmpty) {
      _selectedSessionId = registrable.first.id;
    }
  }

  void _enroll() {
    // Guests are redirected to login and returned here with course/session kept.
    context.go(AppRoutes.enroll(
      widget.overview.course.slug,
      sessionId: _selectedSessionId,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final overview = widget.overview;
    final c = overview.course;
    final t = Theme.of(context).textTheme;
    final now = DateTime.now();
    final desktop = context.isDesktop;

    final main = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Gallery(
          images: c.gallery,
          index: _imageIndex,
          title: c.title,
          onSelect: (i) => setState(() => _imageIndex = i),
        ),
        const SizedBox(height: 32),
        Text('درباره این دوره', style: t.headlineSmall),
        const SizedBox(height: 12),
        Text(c.description, style: t.bodyLarge),
        const SizedBox(height: 32),
        _BulletBlock(
          title: 'در این دوره می‌بینید',
          items: c.objectives,
          icon: Icons.check_circle_rounded,
          color: AppColors.success,
        ),
        const SizedBox(height: 32),
        _BulletBlock(
          title: 'چه چیزهایی لازم دارید',
          items: c.equipment,
          icon: Icons.circle,
          color: AppColors.pink,
          small: true,
        ),
        const SizedBox(height: 32),
        Text('مربی این دوره', style: t.headlineSmall),
        const SizedBox(height: 8),
        Row(
          children: [
            const CircleAvatar(
              backgroundColor: AppColors.lavender,
              child:
                  Icon(Icons.person_outline_rounded, color: AppColors.charcoal),
            ),
            const SizedBox(width: 12),
            Text(c.instructorName, style: t.titleMedium),
          ],
        ),
        const SizedBox(height: 32),
        Text('برنامه و گروه‌ها', style: t.headlineSmall),
        const SizedBox(height: 12),
        if (c.type == CourseType.online) const _TelegramNote(),
        if (c.type == CourseType.online) const SizedBox(height: 12),
        if (overview.sessions.isEmpty)
          const EmptyView(
            title: 'هنوز گروهی برای این دوره تعریف نشده است',
            message: 'به‌زودی برنامه این دوره اعلام می‌شود.',
          )
        else
          for (final s in overview.sessions)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _SessionTile(
                session: s,
                type: c.type,
                now: now,
                selected: s.id == _selectedSessionId,
                onSelect: s.isRegistrable(now)
                    ? () => setState(() => _selectedSessionId = s.id)
                    : null,
              ),
            ),
      ],
    );

    final side = _SummaryCard(
      overview: overview,
      now: now,
      canEnroll: _selectedSessionId != null,
      onEnroll: _enroll,
    );

    return PageSection(
      verticalPadding: 40,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              InfoChip(label: c.category.label, color: AppColors.lavender),
              InfoChip(
                label: c.type.label,
                color: c.type == CourseType.online
                    ? AppColors.lavender
                    : AppColors.butter,
              ),
              InfoChip(label: c.level.label),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            header: true,
            child: Text(c.title,
                style: desktop ? t.displayMedium : t.headlineLarge),
          ),
          const SizedBox(height: 8),
          Text(c.summary, style: t.bodyLarge),
          const SizedBox(height: 28),
          if (desktop)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: main),
                const SizedBox(width: 40),
                SizedBox(width: 360, child: side),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [side, const SizedBox(height: 28), main],
            ),
        ],
      ),
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({
    required this.images,
    required this.index,
    required this.title,
    required this.onSelect,
  });

  final List<String> images;
  final int index;
  final String title;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 16 / 10,
          child: AppImage(
            images[index],
            semanticLabel: '$title - تصویر ${index + 1}',
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < images.length; i++)
                Semantics(
                  button: true,
                  selected: i == index,
                  label: 'نمایش تصویر ${i + 1}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onSelect(i),
                    child: Container(
                      width: 96,
                      height: 62,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: i == index
                              ? AppColors.charcoal
                              : AppColors.border,
                          width: i == index ? 2 : 1,
                        ),
                      ),
                      padding: const EdgeInsets.all(3),
                      child: AppImage(
                        images[i],
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BulletBlock extends StatelessWidget {
  const _BulletBlock({
    required this.title,
    required this.items,
    required this.icon,
    required this.color,
    this.small = false,
  });

  final String title;
  final List<String> items;
  final IconData icon;
  final Color color;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: t.headlineSmall),
        const SizedBox(height: 12),
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Icon(icon, size: small ? 8 : 20, color: color),
                ),
                SizedBox(width: small ? 12 : 10),
                Expanded(child: Text(item, style: t.bodyLarge)),
              ],
            ),
          ),
      ],
    );
  }
}

class _TelegramNote extends StatelessWidget {
  const _TelegramNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.lavender.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.send_rounded, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'دروس ضبط‌شده این دوره از طریق کانال خصوصی تلگرام ارائه می‌شود. دسترسی شما پس از تایید پرداخت توسط من فعال خواهد شد.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.session,
    required this.type,
    required this.now,
    required this.selected,
    required this.onSelect,
  });

  final CourseSession session;
  final CourseType type;
  final DateTime now;
  final bool selected;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = session;
    final EnrollmentAvailability status = !s.isRegistrationWindowOpen(now)
        ? EnrollmentAvailability.closed
        : (s.remaining > 0
            ? EnrollmentAvailability.open
            : EnrollmentAvailability.full);

    return Semantics(
      container: true,
      selected: selected,
      child: Material(
        color: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? AppColors.charcoal : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      onSelect == null
                          ? Icons.block_rounded
                          : (selected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_unchecked_rounded),
                      color: onSelect == null
                          ? AppColors.muted
                          : AppColors.charcoal,
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s.title, style: t.titleMedium)),
                    InfoChip(
                        label: status.label, color: availabilityColor(status)),
                  ],
                ),
                const SizedBox(height: 12),
                _Line(Icons.event_outlined,
                    'شروع: ${DateFormatters.weekdayDate(s.startDate)}'),
                _Line(Icons.event_available_outlined,
                    'پایان: ${DateFormatters.date(s.endDate)}'),
                _Line(
                  Icons.event_seat_outlined,
                  'ظرفیت: ${s.remaining} از ${s.capacity} نفر باقی‌مانده',
                ),
                _Line(
                  Icons.how_to_reg_outlined,
                  'زمان ثبت‌جان: ${DateFormatters.date(s.registrationOpensAt)} تا ${DateFormatters.date(s.registrationClosesAt)}',
                ),
                if (type == CourseType.inPerson && s.location != null)
                  _Line(Icons.place_outlined, 'مکان: ${s.location}'),
                if (type == CourseType.inPerson && s.meetings.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('جلسات', style: t.titleSmall),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (var i = 0; i < s.meetings.length; i++)
                        InfoChip(
                          label:
                              '${i + 1}. ${DateFormatters.weekday(s.meetings[i].start)} ${DateFormatters.date(s.meetings[i].start)} | ${DateFormatters.time(s.meetings[i].start)} تا ${DateFormatters.time(s.meetings[i].end)}',
                          color: AppColors.cream,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: AppColors.muted),
            const SizedBox(width: 8),
            Expanded(
                child:
                    Text(text, style: Theme.of(context).textTheme.bodyMedium)),
          ],
        ),
      );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.overview,
    required this.now,
    required this.canEnroll,
    required this.onEnroll,
  });

  final CourseOverview overview;
  final DateTime now;
  final bool canEnroll;
  final VoidCallback onEnroll;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = overview.course;
    final availability = overview.availability(now);

    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                  child: Text(k,
                      style: t.bodyMedium?.copyWith(color: AppColors.muted))),
              Flexible(
                  child:
                      Text(v, style: t.bodyMedium, textAlign: TextAlign.end)),
            ],
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('شهریه', style: t.bodySmall),
            Text(Formatters.toman(c.price), style: t.headlineSmall),
            const Divider(height: 28),
            row('نوع دوره', c.type.label),
            row('سطح', c.level.label),
            row('مدت', c.durationLabel),
            row(
              'ظرفیت باقی‌مانده',
              availability == EnrollmentAvailability.closed
                  ? '-'
                  : '${overview.remainingCapacity(now)} نفر',
            ),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: InfoChip(
                label: availability.label,
                color: availabilityColor(availability),
              ),
            ),
            const SizedBox(height: 20),
            AppButton(
              label: canEnroll ? 'ثبت‌جان در این دوره' : availability.label,
              expand: true,
              onPressed: canEnroll ? onEnroll : null,
            ),
            if (canEnroll) ...[
              const SizedBox(height: 10),
              Text(
                ' ثبت‌جان خود را در گروه ثبت کنید و فیش پرداخت را در تلگرام بفرستید.',
                style: t.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
