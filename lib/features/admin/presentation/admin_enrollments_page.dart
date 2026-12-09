import 'package:cake_academy/core/refresh/refreshable_scroll.dart';
import 'package:cake_academy/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/widgets/ltr_text.dart';
import '../../../core/widgets/state_views.dart';
import '../../enrollment/domain/enrollment.dart';
import '../../enrollment/presentation/widgets/status_chip.dart';
import 'admin_providers.dart';
import 'widgets/admin_shell.dart';

class AdminEnrollmentsPage extends ConsumerStatefulWidget {
  const AdminEnrollmentsPage({super.key, this.initialStatus});

  /// EnrollmentStatus.name from the URL (?status=pendingReview).
  final String? initialStatus;

  @override
  ConsumerState<AdminEnrollmentsPage> createState() => _State();
}

class _State extends ConsumerState<AdminEnrollmentsPage> {
  EnrollmentStatus? _status;
  String _query = '';

  EnrollmentStatus? _parse(String? name) {
    for (final s in EnrollmentStatus.values) {
      if (s.name == name) return s;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _status = _parse(widget.initialStatus);
  }

  @override
  void didUpdateWidget(covariant AdminEnrollmentsPage old) {
    super.didUpdateWidget(old);
    if (old.initialStatus != widget.initialStatus) {
      _status = _parse(widget.initialStatus);
    }
  }

  bool _match(Enrollment e) {
    if (_status != null && e.status != _status) return false;
    final q = Formatters.toLatinDigits(_query).trim().toLowerCase();
    if (q.isEmpty) return true;
    final hay =
        '${e.studentName} ${e.studentMobile} ${e.trackingCode} ${e.courseTitle}'
            .toLowerCase();
    return hay.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminEnrollmentsProvider);
    return AdminShell(
      current: AdminTab.enrollments,
      title: 'مدیریت ثبت‌نام‌ها',
      onRefresh: () => ref.reload(adminEnrollmentsProvider),
      skeleton: (_) => const AdminEnrollmentsSkeleton(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'جستجو: نام، موبایل، کد پیگیری یا دوره',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('همه'),
                selected: _status == null,
                selectedColor: AppColors.pink.withValues(alpha: 0.5),
                onSelected: (_) => setState(() => _status = null),
              ),
              for (final s in EnrollmentStatus.values)
                ChoiceChip(
                  label: Text(s.label),
                  selected: _status == s,
                  selectedColor: AppColors.pink.withValues(alpha: 0.5),
                  onSelected: (_) => setState(() => _status = s),
                ),
            ],
          ),
          const SizedBox(height: 16),
          async.when(
            loading: () => const SizedBox(height: 260, child: LoadingView()),
            error: (_, __) => ErrorView(
                onRetry: () => ref.invalidate(adminEnrollmentsProvider)),
            data: (all) {
              final list = all.where(_match).toList();
              if (list.isEmpty) {
                return EmptyView(
                  icon: Icons.inbox_outlined,
                  title: all.isEmpty
                      ? 'هنوز ثبت‌جانی انجام نشده'
                      : 'موردی پیدا نشد',
                  message: all.isEmpty ? null : 'جستجو یا فیلتر را تغییر دهید.',
                );
              }
              return Column(
                children: [
                  for (final e in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _EnrollmentTile(enrollment: e),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EnrollmentTile extends StatelessWidget {
  const _EnrollmentTile({required this.enrollment});
  final Enrollment enrollment;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = enrollment;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => context.go(AppRoutes.adminEnrollment(e.id)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(e.studentName, style: t.titleMedium)),
                  StatusChip(e.status, payment: true),
                ],
              ),
              const SizedBox(height: 4),
              LtrText(e.studentMobile, style: t.bodySmall),
              const SizedBox(height: 6),
              Text('${e.courseTitle} - ${e.sessionTitle}', style: t.bodyMedium),
              const SizedBox(height: 6),
              Row(
                children: [
                  LtrText(e.trackingCode,
                      style:
                          t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text(DateFormatters.date(e.createdAt), style: t.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
