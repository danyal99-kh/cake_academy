import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/error_banner.dart';
import '../errors/failures.dart';
import '../widgets/app_button.dart';
import '../widgets/skeleton.dart';

/// چند loader را موازی اجرا می‌کند. همه تا آخر اجرا می‌شوند؛ اگر هرکدام
/// خطا داشت، بعد از پایان همه، اولین خطا throw می‌شود.
Future<void> reloadAll(List<Future<void> Function()> loaders) async {
  final results = await Future.wait(loaders.map(
    (l) =>
        l().then<Object?>((_) => null, onError: (Object e, StackTrace _) => e),
  ));
  final err = results.whereType<Object>().firstOrNull;
  if (err != null) throw err;
}

extension ReloadRef on WidgetRef {
  /// Provider را invalidate می‌کند و منتظر مقدار تازه می‌ماند.
  Future<void> reload<T>(FutureProvider<T> p) {
    invalidate(p);
    return read(p.future);
  }
}

/// اسکرول با Pull-to-Refresh. اگر [onRefresh] یا [skeleton] null باشد،
/// فقط یک اسکرول ساده است (صفحات استاتیک دست‌نخورده می‌مانند).
///
/// جریان: کشیدن (محتوا سر جایش) ← رها کردن ← محتوا با Skeleton جایگزین
/// می‌شود (Shimmer) ← دریافت داده ← محتوای جدید fade-in.
/// در خطا: محتوای قبلی برمی‌گردد + بنر خطا با «تلاش دوباره».
class RefreshableScroll extends StatefulWidget {
  const RefreshableScroll({
    super.key,
    required this.child,
    this.skeleton,
    this.onRefresh,
    this.footer,
    this.padding = EdgeInsets.zero,
    this.edgeOffset = 0,
  });

  final Widget child;
  final WidgetBuilder? skeleton;
  final Future<void> Function()? onRefresh;
  final Widget? footer;
  final EdgeInsets padding;
  final double edgeOffset;

  @override
  State<RefreshableScroll> createState() => _RefreshableScrollState();
}

class _RefreshableScrollState extends State<RefreshableScroll> {
  static const _minSkeleton = Duration(milliseconds: 450);
  static const _timeout = Duration(seconds: 20);

  bool _loading = false;
  String? _error;
  int _gen = 0;

  Future<void> _run() async {
    final load = widget.onRefresh;
    if (load == null || _loading) return; // درخواست تکراری نادیده گرفته می‌شود
    final gen = ++_gen;
    setState(() {
      _loading = true;
      _error = null;
    });
    String? err;
    try {
      await Future.wait<void>([
        load().timeout(_timeout),
        Future<void>.delayed(_minSkeleton),
      ]);
    } on TimeoutException {
      err = 'پاسخ سرور طول کشید. دوباره تلاش کنید.';
    } on AppFailure catch (e) {
      err = e.message;
    } catch (_) {
      err = 'خطای غیرمنتظره‌ای رخ داد. دوباره تلاش کنید.';
    }
    if (!mounted || gen != _gen) return;
    setState(() {
      _loading = false;
      _error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    final refreshable = widget.onRefresh != null && widget.skeleton != null;

    Widget body = widget.child;
    if (refreshable) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: ErrorBanner(
                _error!,
                action: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    label: 'تلاش دوباره',
                    variant: AppButtonVariant.secondary,
                    onPressed: _run,
                  ),
                ),
              ),
            ),
          // محتوای واقعی در درخت می‌ماند (State فرم‌ها/انتخاب‌ها حفظ می‌شود)
          // ولی هنگام Loading دیده نمی‌شود و فضا نمی‌گیرد.
          Visibility(
            visible: !_loading,
            maintainState: true,
            child: AnimatedOpacity(
              opacity: _loading ? 0 : 1,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              child: widget.child,
            ),
          ),
          if (_loading) Shimmer(child: widget.skeleton!(context)),
        ],
      );
    }

    Widget scroll = SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [body, if (widget.footer != null) widget.footer!],
      ),
    );
    if (!refreshable) return scroll;

    // ماوس/تاچ‌پد/قلم هم بتوانند صفحه را بکشند (دسکتاپ).
    scroll = ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(
        dragDevices: {
          PointerDeviceKind.touch,
          PointerDeviceKind.mouse,
          PointerDeviceKind.stylus,
          PointerDeviceKind.trackpad,
        },
      ),
      child: scroll,
    );

    return RefreshIndicator(
      edgeOffset: widget.edgeOffset,
      color: AppColors.charcoal,
      backgroundColor: AppColors.white,
      // با رها کردن اجرا می‌شود؛ Skeleton فوراً جایگزین می‌شود و
      // Indicator بلافاصله جمع می‌شود.
      onRefresh: () {
        _run();
        return Future<void>.value();
      },
      child: scroll,
    );
  }
}
