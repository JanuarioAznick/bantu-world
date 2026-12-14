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

  // Navigation: 0=Serviços, 1=Dicionário, 2=Bíblia, 3=Tradutor, 4=Outros Serviços
  int _selectedTab = 0;
  int _otherServiceSubTab = 0; // 0=Voz, 1=Treinar, 2=Explorar
  String? _highlightedPassageId;

  // User Auth & Profile state
  final List<UserProfile> _registeredUsers = [];
  UserProfile? _currentUser;

  // Dictionary custom entries & favorites
  final Map<String, List<WordAlignment>> _customDictionaryWords = {};
  final Set<String> _favoriteWordKeys = {};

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
  static const _kRegisteredUsers = 'bw_registered_users';
  static const _kCurrentUserId = 'bw_current_user_id';
  static const _kFavoriteWords = 'bw_favorite_words';
  static const _kCustomDictWords = 'bw_custom_dict_words';

  int get selectedTab => _selectedTab;
  int get otherServiceSubTab => _otherServiceSubTab;
  String? get highlightedPassageId => _highlightedPassageId;
  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  List<UserProfile> get registeredUsers => List.unmodifiable(_registeredUsers);
  Set<String> get favoriteWordKeys => Set.unmodifiable(_favoriteWordKeys);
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

      final savedUsers = prefs.getStringList(_kRegisteredUsers);
      if (savedUsers != null) {
        _registeredUsers
          ..clear()
          ..addAll(
            savedUsers.map(
              (raw) => UserProfile.fromJson(
                jsonDecode(raw) as Map<String, dynamic>,
              ),
            ),
          );
      }

      final activeUid = prefs.getString(_kCurrentUserId);
      if (activeUid != null) {
        for (final u in _registeredUsers) {
          if (u.id == activeUid) {
            _currentUser = u;
            _selectedLanguageCode = u.preferredLanguageCode;
            break;
          }
        }
      }

      final savedFavs = prefs.getStringList(_kFavoriteWords);
      if (savedFavs != null) {
        _favoriteWordKeys
          ..clear()
          ..addAll(savedFavs);
      }

      final savedDictRaw = prefs.getString(_kCustomDictWords);
      if (savedDictRaw != null) {
        final decoded = jsonDecode(savedDictRaw) as Map<String, dynamic>;
        _customDictionaryWords.clear();
        decoded.forEach((langCode, list) {
          _customDictionaryWords[langCode] = (list as List<dynamic>)
              .map((e) => WordAlignment.fromJson(e as Map<String, dynamic>))
              .toList();
        });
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
      await prefs.setStringList(
        _kRegisteredUsers,
        _registeredUsers.map((u) => jsonEncode(u.toJson())).toList(),
      );
      if (_currentUser != null) {
        await prefs.setString(_kCurrentUserId, _currentUser!.id);
      } else {
        await prefs.remove(_kCurrentUserId);
      }
      await prefs.setStringList(_kFavoriteWords, _favoriteWordKeys.toList());
      await prefs.setString(
        _kCustomDictWords,
        jsonEncode(
          _customDictionaryWords.map(
            (k, v) => MapEntry(k, v.map((w) => w.toJson()).toList()),
          ),
        ),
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

  void openOtherService(int subTabIndex) {
    triggerHaptic();
    _otherServiceSubTab = subTabIndex;
    _selectedTab = 4;
    notifyListeners();
  }

  void openPassageInBible(ParallelBookPassage passage) {
    triggerHaptic();
    _selectedLanguageCode = passage.languageCode;
    _highlightedPassageId = passage.id;
    _selectedTab = 2;
    notifyListeners();
  }

  // ===== Dictionary Helpers =====
  List<WordAlignment> dictionaryEntriesForLanguage(String code) {
    final base = ParallelTranslationEngine.buildLexiconForLanguage(
      code,
      allPassages,
      trainedPatterns: _trainedPatterns,
    );
    final custom = _customDictionaryWords[code] ?? const [];
    final Map<String, WordAlignment> merged = {};
    for (final w in base) {
      merged[w.localWord.toLowerCase()] = w;
    }
    for (final w in custom) {
      merged[w.localWord.toLowerCase()] = w;
    }
    final list = merged.values.toList()
      ..sort(
        (a, b) => a.localWord.toLowerCase().compareTo(b.localWord.toLowerCase()),
      );
    return list;
  }

  void addCustomDictionaryWord({
    required String languageCode,
    required String localWord,
    required String portugueseWord,
    required String englishWord,
    String? phoneticHint,
  }) {
    if (localWord.trim().isEmpty || portugueseWord.trim().isEmpty) return;
    triggerHaptic();
    final entry = WordAlignment(
      localWord: localWord.trim(),
      portugueseWord: portugueseWord.trim(),
      englishWord: englishWord.trim().isNotEmpty
          ? englishWord.trim()
          : portugueseWord.trim(),
      phoneticHint: (phoneticHint != null && phoneticHint.trim().isNotEmpty)
          ? phoneticHint.trim()
          : ParallelTranslationEngine.buildPhoneticGuide(localWord.trim()),
      sourceNote: _currentUser != null
          ? 'Adicionado por ${_currentUser!.fullName}'
          : 'Dicionário Comunitário',
    );
    _customDictionaryWords.putIfAbsent(languageCode, () => []).insert(0, entry);
    // Also add as a short parallel entry so Translator learns it instantly
    addCustomPassage(
      bookName: 'Dicionário Comunitário',
      reference: 'Glossário ${MozambicanCorpus.byCode(languageCode).name}',
      languageCode: languageCode,
      localText: entry.localWord,
      portugueseText: entry.portugueseWord,
      englishText: entry.englishWord,
      alignments: [entry],
    );
  }

  String _wordFavKey(String langCode, String localWord) =>
      '${langCode.toLowerCase()}::${localWord.toLowerCase()}';

  bool isWordFavorite(String langCode, String localWord) =>
      _favoriteWordKeys.contains(_wordFavKey(langCode, localWord));

  void toggleFavoriteWord(String langCode, String localWord) {
    triggerHaptic();
    final key = _wordFavKey(langCode, localWord);
    if (_favoriteWordKeys.contains(key)) {
      _favoriteWordKeys.remove(key);
    } else {
      _favoriteWordKeys.add(key);
    }
    _savePreferences();
    notifyListeners();
  }

  // ===== User Registration & Authentication =====
  String _simpleHash(String password) {
    int hash = 5381;
    for (final rune in password.runes) {
      hash = ((hash << 5) + hash) + rune;
    }
    return hash.abs().toRadixString(16);
  }

  /// Registers a new user account and signs them in. Returns null on success
  /// or an error message if the email/phone is already registered.
  String? registerUser({
    required String fullName,
    required String emailOrPhone,
    required String password,
    required String province,
    required String preferredLanguageCode,
    required String role,
  }) {
    final cleanName = fullName.trim();
    final cleanContact = emailOrPhone.trim().toLowerCase();
    if (cleanName.length < 2) {
      return 'Por favor, indique o seu nome completo.';
    }
    if (cleanContact.length < 4) {
      return 'Indique um email ou número de telefone válido.';
    }
    if (password.length < 4) {
      return 'A palavra-passe deve ter pelo menos 4 caracteres.';
    }
    final exists = _registeredUsers.any(
      (u) => u.emailOrPhone.toLowerCase() == cleanContact,
    );
    if (exists) {
      return 'Já existe uma conta registada com este email ou telefone.';
    }

    triggerHaptic();
    final user = UserProfile(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      fullName: cleanName,
      emailOrPhone: emailOrPhone.trim(),
      passwordHash: _simpleHash(password),
      province: province,
      preferredLanguageCode: preferredLanguageCode,
      role: role,
      createdAt: DateTime.now(),
    );
    _registeredUsers.insert(0, user);
    _currentUser = user;
    _selectedLanguageCode = preferredLanguageCode;
    _savePreferences();
    notifyListeners();
    return null;
  }

  /// Logs in an existing user. Returns null on success or a friendly error.
  String? loginUser({
    required String emailOrPhone,
    required String password,
  }) {
    final cleanContact = emailOrPhone.trim().toLowerCase();
    final hashed = _simpleHash(password);
    for (final user in _registeredUsers) {
      if (user.emailOrPhone.toLowerCase() == cleanContact) {
        if (user.passwordHash == hashed) {
          triggerHaptic();
          _currentUser = user;
          _selectedLanguageCode = user.preferredLanguageCode;
          _savePreferences();
          notifyListeners();
          return null;
        }
        return 'Palavra-passe incorrecta. Tente novamente.';
      }
    }
    return 'Conta não encontrada. Crie uma conta nova em "Registar".';
  }

  void updateCurrentUserProfile({
    required String fullName,
    required String province,
    required String preferredLanguageCode,
    required String role,
  }) {
    if (_currentUser == null) return;
    triggerHaptic();
    final updated = _currentUser!.copyWith(
      fullName: fullName.trim().isEmpty ? _currentUser!.fullName : fullName.trim(),
      province: province,
      preferredLanguageCode: preferredLanguageCode,
      role: role,
    );
    _currentUser = updated;
    final idx = _registeredUsers.indexWhere((u) => u.id == updated.id);
    if (idx >= 0) _registeredUsers[idx] = updated;
    _selectedLanguageCode = preferredLanguageCode;
    _savePreferences();
    notifyListeners();
  }

  void logoutUser() {
    triggerHaptic();
    _currentUser = null;
    _savePreferences();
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

  String _realtimeSpeakerCode = 'auto'; // 'auto', 'pt', 'en', or any Mozambican code
  String _realtimeTargetCode = 'pt_en'; // 'pt', 'en', 'pt_en', or any Mozambican code
  String _seminarTitle = 'Seminário & Reunião BantuWorld';
  final String _seminarRoomCode = 'BW-2580';
  double _captionFontSize = 22.0;

  String get realtimeSpeakerCode => _realtimeSpeakerCode;
  String get realtimeTargetCode => _realtimeTargetCode;
  String get seminarTitle => _seminarTitle;
  String get seminarRoomCode => _seminarRoomCode;
  double get captionFontSize => _captionFontSize;

  void setRealtimeSpeakerCode(String code) {
    triggerHaptic();
    _realtimeSpeakerCode = code;
    notifyListeners();
  }

  void setRealtimeTargetCode(String code) {
    triggerHaptic();
    _realtimeTargetCode = code;
    notifyListeners();
  }

  /// Swaps Speaker and Listener channels cleanly (e.g., for interactive Q&A
  /// between an attendee and the main speaker during a seminar!).
  void swapRealtimeChannels({String? lastDetectedSpeakerCode}) {
    triggerHaptic();
    final currentSource = _realtimeSpeakerCode == 'auto'
        ? (lastDetectedSpeakerCode ?? _selectedLanguageCode)
        : _realtimeSpeakerCode;
    final currentTarget =
        _realtimeTargetCode == 'pt_en' ? 'pt' : _realtimeTargetCode;

    if (currentSource == currentTarget) {
      _realtimeSpeakerCode = currentTarget == 'pt' ? _selectedLanguageCode : 'pt';
      _realtimeTargetCode = currentTarget == 'pt' ? 'pt' : _selectedLanguageCode;
    } else {
      _realtimeSpeakerCode = currentTarget;
      _realtimeTargetCode = currentSource;
    }
    notifyListeners();
  }

  void setSeminarTitle(String title) {
    final clean = title.trim();
    if (clean.isEmpty) return;
    _seminarTitle = clean;
    notifyListeners();
  }

  void setCaptionFontSize(double size) {
    _captionFontSize = size.clamp(16.0, 34.0);
    notifyListeners();
  }

  /// Formats the full live seminar/meeting transcript with timestamps for
  /// 1-tap export or sharing as meeting minutes (Acta do Seminário).
  String exportSeminarMinutes() {
    final buffer = StringBuffer()
      ..writeln('=== $_seminarTitle (Sala $_seminarRoomCode) ===')
      ..writeln('BantuWorld — Interpretação Simultânea em Tempo Real')
      ..writeln('Registos: ${_transcripts.length}')
      ..writeln();

    for (final entry in _transcripts.reversed) {
      final ts = entry.elapsedLabel ??
          '${entry.createdAt.hour.toString().padLeft(2, '0')}:${entry.createdAt.minute.toString().padLeft(2, '0')}';
      final speaker = entry.speakerTag ?? 'Orador';
      final localLang = MozambicanCorpus.byCode(entry.languageCode).name;
      buffer
        ..writeln('[$ts] $speaker (${entry.inputLanguageLabel}): "${entry.spokenText}"')
        ..writeln('   PT: ${entry.portugueseText}')
        ..writeln('   EN: ${entry.englishText}')
        ..writeln('   $localLang: ${entry.localText}')
        ..writeln();
    }
    return buffer.toString().trim();
  }

  /// Real-time preview interpreter (does NOT spam history; updates live UI while speaking)
  TranslationResult previewRealtimeInterpretation(
    String liveText, {
    String? speakerOverride,
    String? targetOverride,
  }) {
    return ParallelTranslationEngine.interpretRealtime(
      input: liveText,
      targetCode: targetOverride ?? _realtimeTargetCode,
      fallbackLocalCode: _selectedLanguageCode,
      allPassages: allPassages,
      trainedPatterns: _trainedPatterns,
      speakerSourceCode: speakerOverride ?? _realtimeSpeakerCode,
    );
  }

  /// Real-time autocomplete suggestions for the text box
  List<AutocompleteSuggestion> getAutocomplete(String text) {
    return ParallelTranslationEngine.getAutocompleteSuggestions(
      input: text,
      languageCode: _selectedLanguageCode,
      allPassages: allPassages,
      trainedPatterns: _trainedPatterns,
      direction: _direction,
    );
  }

  TranslationResult addTranscriptFromVoice({
    required String spokenText,
    required String languageCode,
    TranslationDirection? direction,
    VoiceInputLanguage? voiceMode,
    String? realtimeTargetOverride,
    String? elapsedLabel,
    String? speakerTag,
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
        : (realtimeTargetOverride != null
            ? ParallelTranslationEngine.interpretRealtime(
                input: spokenText,
                targetCode: realtimeTargetOverride,
                fallbackLocalCode: languageCode,
                allPassages: allPassages,
                trainedPatterns: _trainedPatterns,
                speakerSourceCode: _realtimeSpeakerCode,
              )
            : ParallelTranslationEngine.translateAuto(
                input: spokenText,
                preferredLanguageCode: languageCode,
                allPassages: allPassages,
                trainedPatterns: _trainedPatterns,
                voiceMode: voiceMode ?? _voiceInputLanguage,
              ));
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
      elapsedLabel: elapsedLabel,
      speakerTag: speakerTag,
      isDemo: isDemo,
      usedTrainedPattern: result.usedTrainedPattern,
    );
    _transcripts.insert(0, entry);
    if (_autoReadTranslations) {
      final target = realtimeTargetOverride ?? _realtimeTargetCode;
      if (target == 'en') {
        speakText(result.englishTranslation, english: true);
      } else if (target == 'pt' || target == 'pt_en') {
        speakText(result.portugueseTranslation, english: false);
      } else {
        speakText(result.localTranslation, english: false);
      }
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
