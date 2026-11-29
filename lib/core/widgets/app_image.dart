import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../media/uploaded_images.dart';

/// Shows an image from an asset path, an http(s) URL (server uploads), or a
/// mock upload (`mock-upload://id`). Falls back to a branded placeholder.
class AppImage extends ConsumerWidget {
  const AppImage(
    this.source, {
    super.key,
    this.fit = BoxFit.cover,
    this.semanticLabel,
    this.borderRadius,
  });

  final String source;
  final BoxFit fit;
  final String? semanticLabel;
  final BorderRadius? borderRadius;

  Widget _fallback() => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [AppColors.cream, AppColors.lavender],
          ),
        ),
        child: Center(
          child: Icon(Icons.cake_outlined, size: 48, color: AppColors.charcoal),
        ),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget image;
    final uploadId = mockUploadId(source);

    if (source.isEmpty) {
      image = _fallback();
    } else if (uploadId != null) {
      final bytes = ref.watch(uploadedImageProvider(uploadId));
      image = bytes == null
          ? _fallback()
          : Image.memory(
              bytes,
              fit: fit,
              width: double.infinity,
              height: double.infinity,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => _fallback(),
            );
    } else if (source.startsWith('http')) {
      image = Image.network(
        source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _fallback(),
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : const ColoredBox(color: AppColors.cream),
      );
    } else {
      image = Image.asset(
        source,
        fit: fit,
        width: double.infinity,
        height: double.infinity,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }

    final Widget clipped = borderRadius == null
        ? image
        : ClipRRect(borderRadius: borderRadius!, child: image);

    return semanticLabel == null
        ? ExcludeSemantics(child: clipped)
        : Semantics(image: true, label: semanticLabel, child: clipped);
  }
}
