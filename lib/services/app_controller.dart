import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mozambican_corpus.dart';
import '../models/language_models.dart';
import 'audio_service.dart';
import 'translation_engine.dart';

class AppController extends ChangeNotifier {
  final BantuAudioService audioService = BantuAudioService();

  // Navigation
  int _selectedTab = 0;
  String? _highlightedPassageId;

  // Translator state
  String _selectedLanguageCode = 'tso';
  TargetLanguageMode _targetMode = TargetLanguageMode.both;
  TranslationDirection _direction = TranslationDirection.localToGlobal;
  VoiceInputLanguage _voiceInputLanguage = VoiceInputLanguage.autoDetect;
  TranslationResult? _currentResult;

  // Accessibility settings
  double _textScale = 1.0;
  bool _highContrast = false;
  bool _easyReading = false;
  double _speechRate = 0.5;
  bool _autoReadTranslations = false;
  bool _hapticFeedback = true;

  // Corpus, trained voice patterns, history & transcripts
  final List<ParallelBookPassage> _userPassages = [];
  final List<VoiceReadingPattern> _trainedPatterns = [];
  final List<TranslationResult> _history = [];
  final List<TranscriptEntry> _transcripts = [];
  final List<String> _communitySuggestions = [];

  static const _kTextScale = 'bw_text_scale';
  static const _kHighContrast = 'bw_high_contrast';
  static const _kEasyReading = 'bw_easy_reading';
  static const _kSpeechRate = 'bw_speech_rate';
  static const _kAutoRead = 'bw_auto_read';
  static const _kUserPassages = 'bw_user_passages';
  static const _kTrainedPatterns = 'bw_trained_voice_patterns';

  int get selectedTab => _selectedTab;
  String? get highlightedPassageId => _highlightedPassageId;
  String get selectedLanguageCode => _selectedLanguageCode;
  MozambicanLanguage get selectedLanguage =>
      MozambicanCorpus.byCode(_selectedLanguageCode);
  TargetLanguageMode get targetMode => _targetMode;
  TranslationDirection get direction => _direction;
  VoiceInputLanguage get voiceInputLanguage => _voiceInputLanguage;
  TranslationResult? get currentResult => _currentResult;

  double get textScale => _textScale;
  bool get highContrast => _highContrast;
  bool get easyReading => _easyReading;
  double get speechRate => _speechRate;
  bool get autoReadTranslations => _autoReadTranslations;
  bool get hapticFeedback => _hapticFeedback;

  List<ParallelBookPassage> get allPassages => [
        ..._userPassages,
        ...MozambicanCorpus.initialPassages,
      ];

  List<VoiceReadingPattern> get trainedPatterns =>
      List.unmodifiable(_trainedPatterns);

  List<VoiceReadingPattern> trainedPatternsForLanguage(String code) =>
      _trainedPatterns.where((p) => p.languageCode == code).toList();

  List<TranslationResult> get history => List.unmodifiable(_history);
  List<TranscriptEntry> get transcripts => List.unmodifiable(_transcripts);
  List<String> get communitySuggestions =>
      List.unmodifiable(_communitySuggestions);

  Future<void> loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _textScale = prefs.getDouble(_kTextScale) ?? 1.0;
      _highContrast = prefs.getBool(_kHighContrast) ?? false;
      _easyReading = prefs.getBool(_kEasyReading) ?? false;
      _speechRate = prefs.getDouble(_kSpeechRate) ?? 0.5;
      _autoReadTranslations = prefs.getBool(_kAutoRead) ?? false;

      final savedPassages = prefs.getStringList(_kUserPassages);
      if (savedPassages != null) {
        _userPassages
          ..clear()
          ..addAll(
            savedPassages.map(
              (raw) => ParallelBookPassage.fromJson(
                jsonDecode(raw) as Map<String, dynamic>,
              ),
            ),
          );
      }

      final savedPatterns = prefs.getStringList(_kTrainedPatterns);
      if (savedPatterns != null) {
        _trainedPatterns
          ..clear()
          ..addAll(
            savedPatterns.map(
              (raw) => VoiceReadingPattern.fromJson(
                jsonDecode(raw) as Map<String, dynamic>,
              ),
            ),
          );
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Preferences load skipped: $e');
    }
  }

  Future<void> _savePreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kTextScale, _textScale);
      await prefs.setBool(_kHighContrast, _highContrast);
      await prefs.setBool(_kEasyReading, _easyReading);
      await prefs.setDouble(_kSpeechRate, _speechRate);
      await prefs.setBool(_kAutoRead, _autoReadTranslations);
      await prefs.setStringList(
        _kUserPassages,
        _userPassages.map((p) => jsonEncode(p.toJson())).toList(),
      );
      await prefs.setStringList(
        _kTrainedPatterns,
        _trainedPatterns.map((p) => jsonEncode(p.toJson())).toList(),
      );
    } catch (_) {}
  }

  void triggerHaptic() {
    if (_hapticFeedback) {
      HapticFeedback.lightImpact();
    }
  }

  void setTab(int index) {
    triggerHaptic();
    _selectedTab = index;
    notifyListeners();
  }

  void openPassageInBible(ParallelBookPassage passage) {
    triggerHaptic();
    _selectedLanguageCode = passage.languageCode;
    _highlightedPassageId = passage.id;
    _selectedTab = 1;
    notifyListeners();
  }

  void setSelectedLanguage(String code) {
    triggerHaptic();
    _selectedLanguageCode = code;
    notifyListeners();
  }

  void setTargetMode(TargetLanguageMode mode) {
    triggerHaptic();
    _targetMode = mode;
    notifyListeners();
  }

  void setDirection(TranslationDirection dir) {
    triggerHaptic();
    _direction = dir;
    notifyListeners();
  }

  void setVoiceInputLanguage(VoiceInputLanguage mode) {
    triggerHaptic();
    _voiceInputLanguage = mode;
    notifyListeners();
  }

  TranslationResult runTranslation(String text, {bool fromVoice = false}) {
    triggerHaptic();
    final result = fromVoice
        ? ParallelTranslationEngine.translateAuto(
            input: text,
            preferredLanguageCode: _selectedLanguageCode,
            allPassages: allPassages,
            trainedPatterns: _trainedPatterns,
            voiceMode: _direction == TranslationDirection.localToGlobal
                ? VoiceInputLanguage.localLanguage
                : (_direction == TranslationDirection.englishToLocal
                    ? VoiceInputLanguage.english
                    : VoiceInputLanguage.portuguese),
          )
        : ParallelTranslationEngine.translate(
            input: text,
            languageCode: _selectedLanguageCode,
            allPassages: allPassages,
            trainedPatterns: _trainedPatterns,
            direction: _direction,
          );
    _currentResult = result;
    if (text.trim().isNotEmpty) {
      _history.insert(0, result);
      if (_history.length > 25) _history.removeLast();
      if (_autoReadTranslations) {
        speakTranslationResult(result);
      }
    }
    notifyListeners();
    return result;
  }

  Future<bool> speakTranslationResult(TranslationResult result) async {
    if (result.direction != TranslationDirection.localToGlobal) {
      return audioService.speak(
        text: result.localTranslation,
        localeCode: 'pt-PT',
        speechRate: _speechRate,
      );
    }
    switch (_targetMode) {
      case TargetLanguageMode.portuguese:
        return audioService.speak(
          text: result.portugueseTranslation,
          localeCode: 'pt-PT',
          speechRate: _speechRate,
        );
      case TargetLanguageMode.english:
        return audioService.speak(
          text: result.englishTranslation,
          localeCode: 'en-US',
          speechRate: _speechRate,
        );
      case TargetLanguageMode.both:
        return audioService.speak(
          text:
              'Em português: ${result.portugueseTranslation}. In English: ${result.englishTranslation}',
          localeCode: 'pt-PT',
          speechRate: _speechRate,
        );
    }
  }

  Future<bool> speakText(String text, {bool english = false}) {
    triggerHaptic();
    return audioService.speak(
      text: text,
      localeCode: english ? 'en-US' : 'pt-PT',
      speechRate: _speechRate,
    );
  }

  void addCustomPassage({
    required String bookName,
    int? chapter,
    int? verse,
    required String reference,
    required String languageCode,
    required String localText,
    required String portugueseText,
    required String englishText,
    List<WordAlignment> alignments = const [],
  }) {
    triggerHaptic();
    final cleanBook =
        bookName.trim().isEmpty ? 'Bíblia / Livro Paralelo' : bookName.trim();
    final formattedRef = reference.trim().isNotEmpty
        ? reference.trim()
        : (chapter != null && verse != null
            ? '$cleanBook $chapter:$verse'
            : (chapter != null ? '$cleanBook $chapter' : cleanBook));
    final passage = ParallelBookPassage(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      bookName: cleanBook,
      chapter: chapter,
      verse: verse,
      reference: formattedRef,
      category: chapter != null ? 'Bíblia' : 'Corpus Adicionado',
      languageCode: languageCode,
      localText: localText.trim(),
      portugueseText: portugueseText.trim(),
      englishText: englishText.trim(),
      phoneticGuide: ParallelTranslationEngine.buildPhoneticGuide(localText),
      alignments: alignments,
      isUserContributed: true,
    );
    _userPassages.insert(0, passage);
    _savePreferences();
    notifyListeners();
  }

  /// Saves a user's spoken reading pattern. If a pattern for the same
  /// language & local phrase already exists, appends the new heard variant so
  /// recognition becomes progressively stronger with every reading!
  void saveVoiceReadingPattern({
    required String languageCode,
    required String localText,
    required String portugueseText,
    required String englishText,
    required String heardByMic,
  }) {
    final cleanLocal = localText.trim();
    final cleanPt = portugueseText.trim();
    final cleanHeard = heardByMic.trim();
    if (cleanLocal.isEmpty || cleanHeard.isEmpty) return;

    triggerHaptic();
    final existingIdx = _trainedPatterns.indexWhere(
      (p) =>
          p.languageCode == languageCode &&
          p.localText.toLowerCase() == cleanLocal.toLowerCase(),
    );

    if (existingIdx >= 0) {
      final existing = _trainedPatterns[existingIdx];
      final alreadyHas = existing.heardVariants
          .any((v) => v.toLowerCase() == cleanHeard.toLowerCase());
      final updatedVariants = alreadyHas
          ? existing.heardVariants
          : [...existing.heardVariants, cleanHeard];
      _trainedPatterns[existingIdx] = existing.copyWith(
        portugueseText: cleanPt.isNotEmpty ? cleanPt : existing.portugueseText,
        englishText: englishText.trim().isNotEmpty
            ? englishText.trim()
            : existing.englishText,
        heardVariants: updatedVariants,
        updatedAt: DateTime.now(),
      );
    } else {
      _trainedPatterns.insert(
        0,
        VoiceReadingPattern(
          id: 'vp_${DateTime.now().millisecondsSinceEpoch}',
          languageCode: languageCode,
          localText: cleanLocal,
          portugueseText: cleanPt,
          englishText: englishText.trim(),
          heardVariants: [cleanHeard],
          updatedAt: DateTime.now(),
        ),
      );
    }
    _savePreferences();
    notifyListeners();
  }

  void removeVoiceReadingPattern(String patternId) {
    triggerHaptic();
    _trainedPatterns.removeWhere((p) => p.id == patternId);
    _savePreferences();
    notifyListeners();
  }

  void removeHeardVariant(String patternId, String variant) {
    triggerHaptic();
    final idx = _trainedPatterns.indexWhere((p) => p.id == patternId);
    if (idx < 0) return;
    final updated = _trainedPatterns[idx]
        .heardVariants
        .where((v) => v != variant)
        .toList();
    if (updated.isEmpty) {
      _trainedPatterns.removeAt(idx);
    } else {
      _trainedPatterns[idx] = _trainedPatterns[idx].copyWith(
        heardVariants: updated,
        updatedAt: DateTime.now(),
      );
    }
    _savePreferences();
    notifyListeners();
  }

  TranslationResult addTranscriptFromVoice({
    required String spokenText,
    required String languageCode,
    TranslationDirection? direction,
    VoiceInputLanguage? voiceMode,
    bool isDemo = false,
  }) {
    final result = direction != null
        ? ParallelTranslationEngine.translate(
            input: spokenText,
            languageCode: languageCode,
            allPassages: allPassages,
            trainedPatterns: _trainedPatterns,
            direction: direction,
          )
        : ParallelTranslationEngine.translateAuto(
            input: spokenText,
            preferredLanguageCode: languageCode,
            allPassages: allPassages,
            trainedPatterns: _trainedPatterns,
            voiceMode: voiceMode ?? _voiceInputLanguage,
          );
    final entry = TranscriptEntry(
      id: 'tr_${DateTime.now().millisecondsSinceEpoch}',
      spokenText: spokenText,
      decodedLocalText: result.usedTrainedPattern ? result.localTranslation : null,
      inputLanguageLabel: result.sourceLanguageName,
      portugueseText: result.portugueseTranslation,
      englishText: result.englishTranslation,
      localText: result.localTranslation,
      languageCode: result.languageCode,
      createdAt: DateTime.now(),
      isDemo: isDemo,
      usedTrainedPattern: result.usedTrainedPattern,
    );
    _transcripts.insert(0, entry);
    if (_autoReadTranslations) {
      speakTranslationResult(result);
    }
    notifyListeners();
    return result;
  }

  void clearTranscripts() {
    _transcripts.clear();
    notifyListeners();
  }

  void addCommunitySuggestion(String suggestion) {
    if (suggestion.trim().isEmpty) return;
    triggerHaptic();
    _communitySuggestions.insert(0, suggestion.trim());
    notifyListeners();
  }

  // Accessibility setters
  void setTextScale(double value) {
    _textScale = value.clamp(0.95, 1.55);
    _savePreferences();
    notifyListeners();
  }

  void setHighContrast(bool value) {
    triggerHaptic();
    _highContrast = value;
    _savePreferences();
    notifyListeners();
  }

  void setEasyReading(bool value) {
    triggerHaptic();
    _easyReading = value;
    _savePreferences();
    notifyListeners();
  }

  void setSpeechRate(double value) {
    _speechRate = value.clamp(0.25, 1.0);
    _savePreferences();
    notifyListeners();
  }

  void setAutoReadTranslations(bool value) {
    triggerHaptic();
    _autoReadTranslations = value;
    _savePreferences();
    notifyListeners();
  }

  void setHapticFeedback(bool value) {
    _hapticFeedback = value;
    notifyListeners();
  }

  @override
  void dispose() {
    audioService.dispose();
    super.dispose();
  }
}
