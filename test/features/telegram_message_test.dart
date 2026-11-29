import 'package:cake_academy/features/enrollment/domain/telegram_message.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('telegram message has student name, course title and tracking code', () {
    final m = buildTelegramMessage(
      studentName: 'سارا احمدی',
      courseTitle: 'کیک‌پزی از صفر تا صد',
      trackingCode: 'CK-7H3KQ9',
    );
    expect(m, contains('سارا احمدی'));
    expect(m, contains('کیک‌پزی از صفر تا صد'));
    expect(m, contains('CK-7H3KQ9'));
  });
}
