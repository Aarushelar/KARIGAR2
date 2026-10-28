import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class NativeDeviceService {
  static final NativeDeviceService instance = NativeDeviceService._init();
  NativeDeviceService._init();

  static const MethodChannel _channel = MethodChannel('com.sitemanager.app/native');

  /// Starts native Android speech recognizer (Google Speech) in Hindi/Hinglish/English.
  /// Returns the transcribed text.
  Future<String?> startSpeechToText({
    String language = 'hi-IN',
    String prompt = 'Bolye: e.g. "Aaj 6 mistri 4 helper aaye, 20 bag cement aaya"',
  }) async {
    try {
      final String? result = await _channel.invokeMethod<String>('startSpeechToText', {
        'language': language,
        'prompt': prompt,
      });
      return result;
    } catch (e) {
      debugPrint('[Native] startSpeechToText error or unavailable: $e');
      return null;
    }
  }

  /// Opens the device camera to take a real photo, saves it, and returns the local file path.
  Future<String?> openCamera() async {
    try {
      final String? filePath = await _channel.invokeMethod<String>('openCamera');
      return filePath;
    } catch (e) {
      debugPrint('[Native] openCamera error: $e');
      return null;
    }
  }

  /// Opens native file picker to select site documents (PDFs), drawings, photos, or videos.
  Future<String?> pickFile({String mimeType = '*/*'}) async {
    try {
      final String? filePath = await _channel.invokeMethod<String>('pickFile', {
        'mimeType': mimeType,
      });
      return filePath;
    } catch (e) {
      debugPrint('[Native] pickFile error: $e');
      return null;
    }
  }

  /// Opens device phone dialer with number pre-filled.
  Future<bool> makePhoneCall(String phoneNumber) async {
    try {
      final bool? success = await _channel.invokeMethod<bool>('makePhoneCall', {
        'phone': phoneNumber,
      });
      return success ?? false;
    } catch (e) {
      debugPrint('[Native] makePhoneCall error: $e');
      return false;
    }
  }

  /// Opens Google Maps with coordinates.
  Future<bool> openMap(double lat, double lng, String siteName) async {
    try {
      final bool? success = await _channel.invokeMethod<bool>('openMap', {
        'lat': lat,
        'lng': lng,
        'name': siteName,
      });
      return success ?? false;
    } catch (e) {
      debugPrint('[Native] openMap error: $e');
      return false;
    }
  }
}
