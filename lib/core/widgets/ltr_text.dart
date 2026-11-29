import 'package:flutter/material.dart';

/// For URLs, usernames, card numbers, tracking codes inside RTL screens.
class LtrText extends StatelessWidget {
  const LtrText(this.text, {super.key, this.style, this.selectable = false});

  final String text;
  final TextStyle? style;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    if (selectable) {
      return SelectableText(text,
          style: style, textDirection: TextDirection.ltr);
    }
    return Text(text, style: style, textDirection: TextDirection.ltr);
  }
}
