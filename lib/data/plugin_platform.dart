import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'platform.dart';

class PluginPlatform implements PlatformServices {
  const PluginPlatform();

  @override
  Future<void> shareFile({required String filename, required String content, required String mimeType}) async {
    final file = File('${Directory.systemTemp.path}/$filename');
    await file.writeAsString(content, flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: mimeType)], subject: filename));
  }

  @override
  Future<bool> sendWhatsApp(String text) async {
    try {
      final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> pickTextFile() async {
    final XFile? f = await openFile();
    if (f == null) return null;
    return f.readAsString();
  }

  @override
  Future<String?> pickImageBase64() async {
    final XFile? f = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'images', extensions: ['png', 'jpg', 'jpeg', 'webp']),
      ],
    );
    if (f == null) return null;
    final bytes = await f.readAsBytes();
    if (bytes.length > 300 * 1024) {
      throw const FormatException('الصورة كبيرة، اختر صورة أصغر من 300 كيلوبايت');
    }
    return base64Encode(bytes);
  }

  @override
  Future<String> saveCopy(String filename, String content) async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/backups');
    await dir.create(recursive: true);
    final file = File('${dir.path}/$filename');
    await file.writeAsString(content, flush: true);
    return file.path;
  }
}
