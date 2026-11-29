import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

void showAppSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<void> copyText(
  BuildContext context,
  String text, {
  String label = 'متن',
}) async {
  await Clipboard.setData(ClipboardData(text: text));
  if (!context.mounted) return;
  showAppSnack(context, '$label کپی شد.');
}

Future<bool> openTelegram(String username, {String? message}) {
  final u = username.replaceFirst('@', '');
  final uri = Uri.https('t.me', '/$u', message == null ? null : {'text': message});
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Opens a Telegram chat by phone number (works if the user allows it).
Future<bool> openTelegramByPhone(String mobile) {
  final digits = mobile.replaceAll(RegExp(r'\D'), '');
  final intl = digits.startsWith('0') ? '98${digits.substring(1)}' : digits;
  return launchUrl(Uri.https('t.me', '/+$intl'),
      mode: LaunchMode.externalApplication);
}

Future<bool> openPhone(String phone) =>
    launchUrl(Uri(scheme: 'tel', path: phone));
