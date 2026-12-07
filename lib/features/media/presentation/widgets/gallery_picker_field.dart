import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/widgets/app_image.dart';
import '../media_providers.dart';
import '../image_editor_page.dart';

/// Several images from the device gallery (each uploaded on selection).
class GalleryPickerField extends ConsumerStatefulWidget {
  const GalleryPickerField({
    super.key,
    required this.label,
    required this.values,
    required this.onChanged,
    this.maxImages = 8,
    this.helper,
    this.pickKey,
  });

  final String label;
  final List<String> values;
  final ValueChanged<List<String>> onChanged;
  final int maxImages;
  final String? helper;
  final Key? pickKey;

  @override
  ConsumerState<GalleryPickerField> createState() => _GalleryPickerFieldState();
}

class _GalleryPickerFieldState extends ConsumerState<GalleryPickerField> {
  bool _busy = false;
  String? _error;

  Future<void> _add() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final room = widget.maxImages - widget.values.length;
      final picked = (await ref.read(imagePickerServiceProvider).pickMany())
          .take(room)
          .toList();
      if (picked.isEmpty) return;
      final repo = ref.read(imageUploadRepositoryProvider);
      final added = <String>[];
      String? firstError;
      for (final p in picked) {
        if (!mounted) return;
        final cropped =
            await openImageEditor(context, p.bytes, suggestedRatio: 16 / 10);
        if (cropped == null) continue; // skipped by admin
        try {
          added.add(await repo.uploadImage(bytes: cropped, fileName: p.name));
        } on AppFailure catch (e) {
          firstError ??= e.message; // keep the images that did upload
        }
      }
      if (mounted) {
        if (added.isNotEmpty) widget.onChanged([...widget.values, ...added]);
        if (firstError != null) setState(() => _error = firstError);
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted)
        setState(() =>
            _error = 'متأسفانه انتخاب یا آپلود تصاویر انجام نشد. لطفاً دوباره تلاش کنید.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _remove(int i) {
    final next = [...widget.values]..removeAt(i);
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final canAdd = widget.values.length < widget.maxImages;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: t.titleSmall),
        if (widget.helper != null) Text(widget.helper!, style: t.bodySmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (var i = 0; i < widget.values.length; i++)
              SizedBox(
                width: 104,
                height: 65,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppImage(
                      widget.values[i],
                      semanticLabel: '${widget.label} ${i + 1}',
                      borderRadius: BorderRadius.circular(12),
                    ),
                    PositionedDirectional(
                      top: 2,
                      end: 2,
                      child: Material(
                        color: Colors.black54,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => _remove(i),
                          child: const Padding(
                            padding: EdgeInsets.all(5),
                            child: Icon(Icons.close_rounded,
                                size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (canAdd)
              Semantics(
                button: true,
                label: 'افزودن تصویر از گالری',
                child: InkWell(
                  key: widget.pickKey,
                  borderRadius: BorderRadius.circular(12),
                  onTap: _busy ? null : _add,
                  child: Container(
                    width: 104,
                    height: 65,
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Center(
                      child: _busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.add_photo_alternate_outlined,
                              color: AppColors.muted),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text('${widget.values.length} از ${widget.maxImages} تصویر',
            style: t.bodySmall),
        if (_error != null) ...[
          const SizedBox(height: 4),
          Semantics(
            liveRegion: true,
            child: Text(_error!,
                style: t.bodySmall?.copyWith(color: AppColors.error)),
          ),
        ],
      ],
    );
  }
}
