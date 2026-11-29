String buildTelegramMessage({
  required String studentName,
  required String courseTitle,
  required String trackingCode,
}) =>
    'سلام، من $studentName هستم.\n'
    'فیش واریزی دوره «$courseTitle» را ارسال می‌کنم.\n'
    'کد پیگیری: $trackingCode';
