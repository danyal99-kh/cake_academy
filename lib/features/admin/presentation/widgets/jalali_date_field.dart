import 'package:flutter/material.dart';

import '../../../../core/utils/jalali.dart';

/// Jalali (Shamsi) date picker built from three dropdowns (no package).
/// Preserves the time-of-day of [value].
class JalaliDateField extends StatelessWidget {
  const JalaliDateField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  void _emit(int y, int m, int d) {
    final maxDay = Jalali.daysInMonth(y, m);
    final g = Jalali.toDateTime(y, m, d > maxDay ? maxDay : d);
    onChanged(DateTime(g.year, g.month, g.day, value.hour, value.minute));
  }

  Widget _drop<T>({
    required T current,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onSelected,
    required String semantic,
  }) =>
      Semantics(
        label: semantic,
        child: InputDecorator(
          decoration: const InputDecoration(
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              isExpanded: true,
              value: current,
              items: items,
              onChanged: onSelected,
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final j = Jalali.fromDateTime(value);
    final thisYear = Jalali.fromDateTime(DateTime.now()).year;
    final years = <int>{
      for (var y = thisYear - 1; y <= thisYear + 3; y++) y,
      j.year,
    }.toList()
      ..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: _drop<int>(
                semantic: '$label - روز',
                current: j.day,
                items: [
                  for (var d = 1; d <= 31; d++)
                    DropdownMenuItem(value: d, child: Text('$d')),
                ],
                onSelected: (v) => v == null ? null : _emit(j.year, j.month, v),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: _drop<int>(
                semantic: '$label - ماه',
                current: j.month,
                items: [
                  for (var m = 1; m <= 12; m++)
                    DropdownMenuItem(value: m, child: Text(Jalali.monthNames[m - 1])),
                ],
                onSelected: (v) => v == null ? null : _emit(j.year, v, j.day),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: _drop<int>(
                semantic: '$label - سال',
                current: j.year,
                items: [
                  for (final y in years)
                    DropdownMenuItem(value: y, child: Text('$y')),
                ],
                onSelected: (v) => v == null ? null : _emit(v, j.month, j.day),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Button that shows an HH:mm time and opens the time picker.
class TimeButton extends StatelessWidget {
  const TimeButton({super.key, required this.label, required this.value, required this.onChanged});
  final String label;
  final TimeOfDay value;
  final ValueChanged<TimeOfDay> onChanged;

  @override
  Widget build(BuildContext context) {
    final text =
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
    return OutlinedButton.icon(
      onPressed: () async {
        final picked = await showTimePicker(context: context, initialTime: value);
        if (picked != null) onChanged(picked);
      },
      icon: const Icon(Icons.schedule_rounded, size: 18),
      label: Text('$label $text', textDirection: TextDirection.ltr),
    );
  }
}
