import 'package:flutter/services.dart';

class StorageService {
  static const MethodChannel _channel =
      MethodChannel('com.haselati.haselati_app/native');

  String? _memoryFallback;

  Future<String?> readRawData() async {
    try {
      return await _channel.invokeMethod<String>('readData');
    } on MissingPluginException {
      return _memoryFallback;
    } on PlatformException {
      return _memoryFallback;
    }
  }

  Future<bool> writeRawData(String content) async {
    _memoryFallback = content;
    try {
      final result = await _channel.invokeMethod<bool>(
        'writeData',
        {'content': content},
      );
      return result ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> shareText(String text, {String subject = 'تقرير حصيلتي'}) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'shareText',
        {'text': text, 'subject': subject},
      );
      return result ?? false;
    } on MissingPluginException {
      await Clipboard.setData(ClipboardData(text: text));
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<String?> saveExportFile({
    required String fileName,
    required String content,
    String mimeType = 'text/csv',
  }) async {
    try {
      return await _channel.invokeMethod<String>(
        'saveExportFile',
        {
          'fileName': fileName,
          'content': content,
          'mimeType': mimeType,
        },
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
