/// Everything the app needs from the phone that is not the book itself. An interface so screens can be tested with a fake.
library;

abstract class PlatformServices {
  /// Opens the system share sheet with a text file (used for backups: pick Drive, Files, WhatsApp...).
  Future<void> shareFile({required String filename, required String content, required String mimeType});

  /// Opens WhatsApp with [text] ready to send (the user presses send). False when it could not be opened.
  Future<bool> sendWhatsApp(String text);

  /// Lets the user pick any file and returns its text, or null when cancelled.
  Future<String?> pickTextFile();

  /// Lets the user pick a picture (max ~300 KB) and returns it as base64, or null when cancelled.
  /// Throws [FormatException] with an Arabic message when the picture is too big.
  Future<String?> pickImageBase64();

  /// Keeps a copy of [content] in the app's own backups folder. Returns the path.
  Future<String> saveCopy(String filename, String content);
}
