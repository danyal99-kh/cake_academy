import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/widgets/state_views.dart';

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: EmptyView(
          icon: Icons.search_off_rounded,
          title: 'صفحه پیدا نشد',
          message: 'آدرسی که وارد کرده‌اید وجود ندارد یا جابه‌جا شده است.',
          actionLabel: 'بازگشت به صفحه اصلی',
          onAction: () => context.go(AppRoutes.home),
        ),
      ),
    );
  }
}
