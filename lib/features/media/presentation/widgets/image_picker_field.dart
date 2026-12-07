import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_image.dart';
import '../media_providers.dart';
import '../image_editor_page.dart';

/// Single image chosen from the device gallery and uploaded immediately.
/// [onChanged] receives the stored reference (URL / mock-upload id).
class ImagePickerField extends ConsumerStatefulWidget {
  const ImagePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onReset,
    this.resetLabel = 'حذف تصویر',
    this.helper,
    this.errorText,
    this.pickKey,
    this.aspectRatio = 16 / 10,
  });

  final String label;

  /// Current reference ('' when nothing is chosen yet).
  final String value;
  final ValueChanged<String> onChanged;

  /// Optional: shows a reset/remove button when [value] is not empty.
  final VoidCallback? onReset;
  final String resetLabel;
  final String? helper;
  final String? errorText;
  final Key? pickKey;
  final double aspectRatio;

  @override
  ConsumerState<ImagePickerField> createState() => _ImagePickerFieldState();
}

class _ImagePickerFieldState extends ConsumerState<ImagePickerField> {
  bool _busy = false;
  String? _error;

  Future<void> _pick() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final picked = await ref.read(imagePickerServiceProvider).pickOne();
      if (picked == null) return; // user cancelled
      if (!mounted) return;
      final cropped = await openImageEditor(
        context,
        picked.bytes,
        suggestedRatio: widget.aspectRatio,
      );
      if (cropped == null) return; // cancelled in editor: nothing is uploaded
      final ref0 = await ref
          .read(imageUploadRepositoryProvider)
          .uploadImage(bytes: cropped, fileName: picked.name);
      if (mounted) widget.onChanged(ref0);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted)
        setState(() =>
            _error = 'متأسفانه انتخاب یا آپلود تصویر انجام نشد. لطفاً دوباره تلاش کنید.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final hasImage = widget.value.isNotEmpty;
    final error = _error ?? widget.errorText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: t.titleSmall),
        if (widget.helper != null) Text(widget.helper!, style: t.bodySmall),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: AspectRatio(
            aspectRatio: widget.aspectRatio,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (hasImage)
                  AppImage(
                    widget.value,
                    semanticLabel: widget.label,
                    borderRadius: BorderRadius.circular(16),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: error == null
                              ? AppColors.border
                              : AppColors.error),
                    ),
                    child: const Center(
                      child: Icon(Icons.add_photo_alternate_outlined,
                          size: 40, color: AppColors.muted),
                    ),
                  ),
                if (_busy)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            AppButton(
              key: widget.pickKey,
              label: hasImage ? 'تغییر تصویر از گالری' : 'انتخاب از گالری',
              icon: Icons.photo_library_outlined,
              variant: AppButtonVariant.secondary,
              isLoading: _busy,
              onPressed: _pick,
            ),
            if (hasImage && widget.onReset != null)
              AppButton(
                label: widget.resetLabel,
                icon: Icons.delete_outline_rounded,
                variant: AppButtonVariant.ghost,
                onPressed: _busy ? null : widget.onReset,
              ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(error,
                style: t.bodySmall?.copyWith(color: AppColors.error)),
          ),
        ],
      ],
    );
  }
}
