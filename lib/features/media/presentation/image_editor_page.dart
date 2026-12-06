import 'dart:typed_data';

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/app_button.dart';

/// Opens the full-screen editor. Returns cropped bytes, or null if cancelled.
Future<Uint8List?> openImageEditor(
  BuildContext context,
  Uint8List bytes, {
  double? suggestedRatio,
}) =>
    Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            ImageEditorPage(bytes: bytes, suggestedRatio: suggestedRatio),
      ),
    );

class _RatioOption {
  const _RatioOption(this.label, this.value);
  final String label;
  final double? value; // null = free
}

const _presets = [
  _RatioOption('آزاد', null),
  _RatioOption('1:1', 1),
  _RatioOption('4:3', 4 / 3),
  _RatioOption('16:9', 16 / 9),
  _RatioOption('عمودی', 4 / 5),
];

class ImageEditorPage extends StatefulWidget {
  const ImageEditorPage({super.key, required this.bytes, this.suggestedRatio});
  final Uint8List bytes;

  /// Ratio this image is displayed with on the site (shown as a chip).
  final double? suggestedRatio;

  @override
  State<ImageEditorPage> createState() => _ImageEditorPageState();
}

class _ImageEditorPageState extends State<ImageEditorPage> {
  var _controller = CropController();
  double? _ratio; // default: free
  int _cropKey = 0;
  bool _cropping = false;
  Uint8List? _preview;

  void _setRatio(double? r) {
    setState(() => _ratio = r);
    _controller.aspectRatio = r;
  }

  void _reset() => setState(() {
        _controller = CropController();
        _ratio = null;
        _cropKey++;
        _preview = null;
      });

  void _crop() {
    setState(() => _cropping = true);
    _controller.crop();
  }

  void _onCropped(CropResult result) {
    switch (result) {
      case CropSuccess(:final croppedImage):
        setState(() {
          _cropping = false;
          _preview = croppedImage;
        });
      case CropFailure():
        setState(() => _cropping = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('برش تصویر انجام نشد. دوباره تلاش کنید.')),
        );
    }
  }

  Widget _bottomBar(List<Widget> children) => Container(
        width: double.infinity,
        color: AppColors.cream,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      );

  @override
  Widget build(BuildContext context) {
    final options = [
      ..._presets,
      if (widget.suggestedRatio != null)
        _RatioOption('پیشنهاد سایت', widget.suggestedRatio),
    ];

    return Scaffold(
      backgroundColor: AppColors.charcoal,
      appBar: AppBar(
        backgroundColor: AppColors.charcoal,
        foregroundColor: Colors.white,
        title: Text(_preview == null ? 'ویرایش تصویر' : 'پیش‌نمایش نهایی'),
        leading: IconButton(
          tooltip: 'انصراف',
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (_preview == null)
            TextButton(
              onPressed: _cropping ? null : _reset,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('بازگشت به اولیه'),
            ),
        ],
      ),
      body: SafeArea(
        child: _preview == null
            ? Column(
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Crop(
                          key: ValueKey(_cropKey),
                          image: widget.bytes,
                          controller: _controller,
                          aspectRatio: _ratio,
                          baseColor: AppColors.charcoal,
                          maskColor: Colors.black.withValues(alpha: 0.55),
                          onCropped: _onCropped,
                        ),
                        if (_cropping)
                          const Center(child: CircularProgressIndicator()),
                      ],
                    ),
                  ),
                  _bottomBar([
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final o in options)
                            Padding(
                              padding: const EdgeInsetsDirectional.only(end: 8),
                              child: ChoiceChip(
                                label: Text(o.label),
                                selected: _ratio == o.value,
                                selectedColor:
                                    AppColors.pink.withValues(alpha: 0.5),
                                onSelected: (_) => _setRatio(o.value),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'انصراف',
                            variant: AppButtonVariant.secondary,
                            expand: true,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppButton(
                            key: const Key('crop-confirm'),
                            label: 'تأیید برش',
                            expand: true,
                            isLoading: _cropping,
                            onPressed: _crop,
                          ),
                        ),
                      ],
                    ),
                  ]),
                ],
              )
            : Column(
                children: [
                  Expanded(
                    child: Center(
                      child: InteractiveViewer(
                        child: Image.memory(_preview!, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                  _bottomBar([
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'ویرایش مجدد',
                            variant: AppButtonVariant.secondary,
                            expand: true,
                            onPressed: () => setState(() => _preview = null),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppButton(
                            key: const Key('crop-upload'),
                            label: 'تأیید و آپلود',
                            expand: true,
                            onPressed: () =>
                                Navigator.of(context).pop(_preview),
                          ),
                        ),
                      ],
                    ),
                  ]),
                ],
              ),
      ),
    );
  }
}
