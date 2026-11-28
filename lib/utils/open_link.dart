import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens web links, CVs, email and phone apps. Shows a message if nothing
/// on the phone can open it.
abstract final class OpenLink {
  static Future<void> web(String url) {
    final v = url.trim();
    final full = v.startsWith('http') ? v : 'https://$v';
    return _open(Uri.parse(full));
  }

  static Future<void> email(String address, {String? subject}) => _open(
    Uri(
      scheme: 'mailto',
      path: address.trim(),
      query: subject == null ? null : 'subject=${Uri.encodeComponent(subject)}',
    ),
  );

  static Future<void> phone(String number) =>
      _open(Uri(scheme: 'tel', path: number.replaceAll(RegExp(r'[\s-]'), '')));

  static Future<void> _open(Uri uri) async {
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened) throw Exception();
    } catch (_) {
      Get.snackbar('Could not open', uri.toString());
    }
  }
}
