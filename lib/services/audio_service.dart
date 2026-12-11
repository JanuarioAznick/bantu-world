import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Cross-platform audio service handling Text-to-Speech (TTS) playback and
/// Speech-to-Text (STT) live voice transcription with automatic locale
/// resolution, reliable finalization, and safe platform fallbacks.
class BantuAudioService {
  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _stt = stt.SpeechToText();

  bool _ttsInitialized = false;
  bool _sttAvailable = false;
  bool _isSpeaking = false;
  bool _isListening = false;
  List<stt.LocaleName> _availableLocales = const [];

  VoidCallback? _activeOnStopped;
  ValueChanged<String>? _activeOnError;

  bool get isSpeaking => _isSpeaking;
  bool get isListening => _isListening;
  bool get isSpeechRecognitionAvailable => _sttAvailable;

  Future<void> initTts() async {
    if (_ttsInitialized) return;
    try {
      _tts.setStartHandler(() => _isSpeaking = true);
      _tts.setCompletionHandler(() => _isSpeaking = false);
      _tts.setCancelHandler(() => _isSpeaking = false);
      _tts.setErrorHandler((_) => _isSpeaking = false);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      _ttsInitialized = true;
    } catch (e) {
      debugPrint('BantuAudioService TTS fallback: $e');
    }
  }

  Future<bool> speak({
    required String text,
    required String localeCode,
    double speechRate = 0.5,
  }) async {
    if (text.trim().isEmpty) return false;
    await initTts();
    try {
      await _tts.stop();
      await _tts.setLanguage(localeCode);
      await _tts.setSpeechRate(speechRate.clamp(0.25, 1.0));
      _isSpeaking = true;
      await _tts.speak(text);
      return true;
    } catch (e) {
      _isSpeaking = false;
      debugPrint('TTS unavailable on this platform: $e');
      return false;
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
    _isSpeaking = false;
  }

  Future<bool> initSpeechRecognition() async {
    if (_sttAvailable) return true;
    try {
      _sttAvailable = await _stt.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            final wasListening = _isListening;
            _isListening = false;
            if (wasListening) {
              _activeOnStopped?.call();
            }
          }
        },
        onError: (error) {
          _isListening = false;
          _activeOnError?.call(error.errorMsg);
        },
      );
      if (_sttAvailable) {
        try {
          _availableLocales = await _stt.locales();
        } catch (_) {}
      }
      return _sttAvailable;
    } catch (e) {
      debugPrint('Speech recognition unavailable on this platform: $e');
      _sttAvailable = false;
      return false;
    }
  }

  /// Resolves the best installed STT locale matching the desired language prefix
  /// (e.g. prefers pt_MZ / pt_PT / pt_BR when 'pt' is requested, or en_US / en_GB).
  String? _resolveBestLocale(String preferredPrefix) {
    if (_availableLocales.isEmpty) return null;
    final lowerPref = preferredPrefix.toLowerCase();

    // Exact match first
    for (final loc in _availableLocales) {
      if (loc.localeId.toLowerCase().replaceAll('-', '_') ==
          lowerPref.replaceAll('-', '_')) {
        return loc.localeId;
      }
    }
    // Language prefix match (e.g., pt_MZ, pt_PT, pt_BR)
    final langOnly = lowerPref.split(RegExp(r'[-_]')).first;
    for (final loc in _availableLocales) {
      if (loc.localeId.toLowerCase().startsWith(langOnly)) {
        return loc.localeId;
      }
    }
    return null;
  }

  Future<bool> startListening({
    required String localeId,
    required ValueChanged<String> onResult,
    VoidCallback? onStatusStopped,
    ValueChanged<String>? onError,
  }) async {
    final available = await initSpeechRecognition();
    if (!available) return false;

    _activeOnStopped = onStatusStopped;
    _activeOnError = onError;

    try {
      final resolvedLocale = _resolveBestLocale(localeId);
      _isListening = true;
      await _stt.listen(
        listenOptions: stt.SpeechListenOptions(
          localeId: resolvedLocale,
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 4),
          partialResults: true,
          cancelOnError: false,
          listenMode: stt.ListenMode.dictation,
        ),
        onResult: (result) {
          if (result.recognizedWords.trim().isNotEmpty) {
            onResult(result.recognizedWords);
          }
          if (result.finalResult) {
            _isListening = false;
            _activeOnStopped?.call();
          }
        },
      );
      return true;
    } catch (e) {
      _isListening = false;
      debugPrint('Failed to start listening: $e');
      return false;
    }
  }

  Future<void> stopListening() async {
    _activeOnStopped = null;
    _activeOnError = null;
    try {
      await _stt.stop();
    } catch (_) {}
    _isListening = false;
  }

  void dispose() {
    stopSpeaking();
    stopListening();
  }
}
