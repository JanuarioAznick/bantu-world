enum TargetLanguageMode {
  portuguese,
  english,
  both,
}

enum TranslationDirection {
  localToGlobal,
  portugueseToLocal,
  englishToLocal,
}

enum VoiceInputLanguage {
  autoDetect,
  portuguese,
  english,
  localLanguage,
}

class BibleBookInfo {
  final String id;
  final String name;
  final String testament; // 'Antigo Testamento' | 'Novo Testamento'
  final int chaptersCount;

  const BibleBookInfo({
    required this.id,
    required this.name,
    required this.testament,
    required this.chaptersCount,
  });
}

class MozambicanLanguage {
  final String code;
  final String name;
  final String nativeName;
  final String region;
  final String provinces;
  final String speakersEstimate;
  final bool isFreeTier;
  final double corpusCoverage;
  final String greetingSample;
  final String greetingPt;
  final String greetingEn;
  final List<String> quickExamples;

  const MozambicanLanguage({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.region,
    required this.provinces,
    required this.speakersEstimate,
    required this.isFreeTier,
    required this.corpusCoverage,
    required this.greetingSample,
    required this.greetingPt,
    required this.greetingEn,
    required this.quickExamples,
  });
}

class WordAlignment {
  final String localWord;
  final String portugueseWord;
  final String englishWord;
  final String? phoneticHint;
  final String? sourceNote;

  const WordAlignment({
    required this.localWord,
    required this.portugueseWord,
    required this.englishWord,
    this.phoneticHint,
    this.sourceNote,
  });

  Map<String, dynamic> toJson() => {
        'localWord': localWord,
        'portugueseWord': portugueseWord,
        'englishWord': englishWord,
        'phoneticHint': phoneticHint,
        'sourceNote': sourceNote,
      };

  factory WordAlignment.fromJson(Map<String, dynamic> json) => WordAlignment(
        localWord: json['localWord'] as String? ?? '',
        portugueseWord: json['portugueseWord'] as String? ?? '',
        englishWord: json['englishWord'] as String? ?? '',
        phoneticHint: json['phoneticHint'] as String?,
        sourceNote: json['sourceNote'] as String?,
      );
}

class ParallelBookPassage {
  final String id;
  final String bookName;
  final int? chapter;
  final int? verse;
  final String reference;
  final String category; // e.g., 'Bíblia', 'Provérbios', 'Cotidiano'
  final String languageCode;
  final String localText;
  final String portugueseText;
  final String englishText;
  final String phoneticGuide;
  final List<WordAlignment> alignments;
  final bool isUserContributed;

  const ParallelBookPassage({
    required this.id,
    required this.bookName,
    this.chapter,
    this.verse,
    required this.reference,
    required this.category,
    required this.languageCode,
    required this.localText,
    required this.portugueseText,
    required this.englishText,
    required this.phoneticGuide,
    this.alignments = const [],
    this.isUserContributed = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookName': bookName,
        'chapter': chapter,
        'verse': verse,
        'reference': reference,
        'category': category,
        'languageCode': languageCode,
        'localText': localText,
        'portugueseText': portugueseText,
        'englishText': englishText,
        'phoneticGuide': phoneticGuide,
        'alignments': alignments.map((a) => a.toJson()).toList(),
        'isUserContributed': isUserContributed,
      };

  factory ParallelBookPassage.fromJson(Map<String, dynamic> json) =>
      ParallelBookPassage(
        id: json['id'] as String,
        bookName: json['bookName'] as String,
        chapter: json['chapter'] as int?,
        verse: json['verse'] as int?,
        reference: json['reference'] as String,
        category: json['category'] as String? ?? 'Corpus Comunitário',
        languageCode: json['languageCode'] as String,
        localText: json['localText'] as String,
        portugueseText: json['portugueseText'] as String,
        englishText: json['englishText'] as String,
        phoneticGuide: json['phoneticGuide'] as String? ?? '',
        alignments: (json['alignments'] as List<dynamic>? ?? const [])
            .map((e) => WordAlignment.fromJson(e as Map<String, dynamic>))
            .toList(),
        isUserContributed: json['isUserContributed'] as bool? ?? true,
      );
}

class TranslationResult {
  final String sourceText;
  final String sourceLanguageName;
  final String languageCode;
  final String portugueseTranslation;
  final String englishTranslation;
  final String localTranslation;
  final String phoneticTranscription;
  final double confidence;
  final String methodLabel;
  final ParallelBookPassage? matchedPassage;
  final List<WordAlignment> matchedWords;
  final DateTime timestamp;
  final TranslationDirection direction;
  final bool usedTrainedPattern;

  const TranslationResult({
    required this.sourceText,
    required this.sourceLanguageName,
    required this.languageCode,
    required this.portugueseTranslation,
    required this.englishTranslation,
    required this.localTranslation,
    required this.phoneticTranscription,
    required this.confidence,
    required this.methodLabel,
    this.matchedPassage,
    this.matchedWords = const [],
    required this.timestamp,
    required this.direction,
    this.usedTrainedPattern = false,
  });
}

class TranscriptEntry {
  final String id;
  final String spokenText;
  final String? decodedLocalText;
  final String inputLanguageLabel;
  final String portugueseText;
  final String englishText;
  final String localText;
  final String languageCode;
  final DateTime createdAt;
  final bool isDemo;
  final bool usedTrainedPattern;

  const TranscriptEntry({
    required this.id,
    required this.spokenText,
    this.decodedLocalText,
    required this.inputLanguageLabel,
    required this.portugueseText,
    required this.englishText,
    required this.localText,
    required this.languageCode,
    required this.createdAt,
    this.isDemo = false,
    this.usedTrainedPattern = false,
  });
}

/// A user-trained voice reading pattern mapping how the device's speech
/// recognizer hears a Mozambican phrase/word (raw STT acoustic approximations)
/// to the true local-language text and its Portuguese & English translations.
class VoiceReadingPattern {
  final String id;
  final String languageCode;
  final String localText;
  final String portugueseText;
  final String englishText;
  final List<String> heardVariants;
  final DateTime updatedAt;

  const VoiceReadingPattern({
    required this.id,
    required this.languageCode,
    required this.localText,
    required this.portugueseText,
    required this.englishText,
    required this.heardVariants,
    required this.updatedAt,
  });

  VoiceReadingPattern copyWith({
    String? localText,
    String? portugueseText,
    String? englishText,
    List<String>? heardVariants,
    DateTime? updatedAt,
  }) {
    return VoiceReadingPattern(
      id: id,
      languageCode: languageCode,
      localText: localText ?? this.localText,
      portugueseText: portugueseText ?? this.portugueseText,
      englishText: englishText ?? this.englishText,
      heardVariants: heardVariants ?? this.heardVariants,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'languageCode': languageCode,
        'localText': localText,
        'portugueseText': portugueseText,
        'englishText': englishText,
        'heardVariants': heardVariants,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory VoiceReadingPattern.fromJson(Map<String, dynamic> json) =>
      VoiceReadingPattern(
        id: json['id'] as String,
        languageCode: json['languageCode'] as String,
        localText: json['localText'] as String,
        portugueseText: json['portugueseText'] as String,
        englishText: json['englishText'] as String? ?? '',
        heardVariants: (json['heardVariants'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
