import 'package:flutter/material.dart';

/// Temporary typographic brand identity (not an official logo).
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 24});
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme;
    return Semantics(
      label: 'کیک سروه',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: size * 1.5,
              height: size * 1.5,
              decoration:
                  BoxDecoration(color: color.primary, shape: BoxShape.circle),
              child:
                  Icon(Icons.cake_rounded, size: size, color: color.onPrimary),
            ),
            SizedBox(width: size * 0.4),
            Text(
              'کیک سروه',
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w700,
                color: color.onSurface,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
