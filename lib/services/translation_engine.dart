import 'dart:math' as math;

import '../data/mozambican_corpus.dart';
import '../models/language_models.dart';

/// Comparative Bible & Parallel Corpus Translation Engine with:
/// 1. Accent/diacritic-insensitive matching (Portuguese, English & Bantu)
/// 2. Phonetic + Levenshtein fuzzy matching for Speech-to-Text approximations
///    (e.g. STT hearing "chicuembo" -> "Xikwembu", "shewane" -> "xewani")
/// 3. Multi-word phrase recognition ("bom dia", "boa noite", "thank you")
/// 4. Smart Auto-Detection across Local Mozambican, Portuguese & English.
class ParallelTranslationEngine {
  static String _stripDiacritics(String input) {
    const Map<String, String> replacements = {
      'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
      'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
      'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
      'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
      'ç': 'c', 'ñ': 'n',
    };
    final buffer = StringBuffer();
    for (final rune in input.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(replacements[ch] ?? ch);
    }
    return buffer.toString();
  }

  static String _normalize(String text) {
    return _stripDiacritics(text)
        .replaceAll(RegExp(r"[’'`´]"), '')
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s-]', unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Phonetic normalizer designed for Bantu words transcribed by Portuguese/English
  /// speech recognizers (e.g. "chicuembo" == "xikwembu", "shewane" == "xewani").
  static String _phoneticKey(String word) {
    var s = _normalize(word).replaceAll('-', '');
    s = s
        .replaceAll('sh', 'x')
        .replaceAll('ch', 'x')
        .replaceAll('tx', 'x')
        .replaceAll('qu', 'k')
        .replaceAll('kw', 'ku')
        .replaceAll('cw', 'ku')
        .replaceAll('c', 'k')
        .replaceAll('kh', 'k')
        .replaceAll('ph', 'p')
        .replaceAll('th', 't')
        .replaceAll('rh', 'r')
        .replaceAll('vh', 'v')
        .replaceAll('gh', 'g')
        .replaceAll('dz', 'z')
        .replaceAll('pf', 'f')
        .replaceAll('w', 'v')
        .replaceAll('y', 'i')
        .replaceAll(RegExp(r'(.)\1+'), r'$1'); // collapse double letters
    return s;
  }

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    List<int> prev = List<int>.generate(b.length + 1, (i) => i);
    List<int> curr = List<int>.filled(b.length + 1, 0);

    for (int i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (int j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        curr[j] = math.min(
          math.min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[b.length];
  }

  static double _wordSimilarity(String a, String b) {
    if (a.isEmpty || b.isEmpty) return 0;
    if (a == b) return 1.0;
    final pa = _phoneticKey(a);
    final pb = _phoneticKey(b);
    if (pa == pb) return 0.96;
    final maxLen = math.max(pa.length, pb.length);
    if (maxLen == 0) return 0;
    final dist = _levenshtein(pa, pb);
    return (1.0 - (dist / maxLen)).clamp(0.0, 1.0);
  }

  static List<String> _tokens(String text) {
    final normalized = _normalize(text);
    if (normalized.isEmpty) return const [];
    return normalized.split(' ').where((t) => t.isNotEmpty).toList();
  }

  static double _tokenOverlap(List<String> a, List<String> b) {
    if (a.isEmpty || b.isEmpty) return 0;
    int matched = 0;
    for (final tokA in a) {
      bool found = false;
      for (final tokB in b) {
        if (tokA == tokB ||
            (tokA.length >= 4 && tokB.length >= 4 && _wordSimilarity(tokA, tokB) >= 0.78)) {
          found = true;
          break;
        }
      }
      if (found) matched++;
    }
    final minSize = math.min(a.length, b.length);
    final unionSize = (a.length + b.length - matched).clamp(1, 9999);
    final jaccard = matched / unionSize;
    final containment = matched / minSize;
    return (jaccard * 0.5) + (containment * 0.5);
  }

  /// Combines base lexicon, alignments extracted from parallel Bible passages,
  /// and user-trained voice patterns for the given language.
  static List<WordAlignment> buildLexiconForLanguage(
    String languageCode,
    List<ParallelBookPassage> allPassages, {
    List<VoiceReadingPattern> trainedPatterns = const [],
  }) {
    final Map<String, WordAlignment> map = {};
    final base = MozambicanCorpus.baseLexicon[languageCode] ?? const [];
    for (final entry in base) {
      map[_normalize(entry.localWord)] = entry;
    }
    for (final passage
        in allPassages.where((p) => p.languageCode == languageCode)) {
      for (final alignment in passage.alignments) {
        map[_normalize(alignment.localWord)] = alignment;
      }
      if (passage.alignments.isEmpty && passage.isUserContributed) {
        final localToks = _tokens(passage.localText);
        final ptToks = _tokens(passage.portugueseText);
        final enToks = _tokens(passage.englishText);
        if (localToks.length == 1 && ptToks.isNotEmpty) {
          map[localToks.first] = WordAlignment(
            localWord: passage.localText.trim(),
            portugueseWord: passage.portugueseText.trim(),
            englishWord: enToks.isNotEmpty
                ? passage.englishText.trim()
                : _pivotPortugueseToEnglish(passage.portugueseText.trim()),
            sourceNote: passage.reference,
          );
        }
      }
    }
    for (final pattern
        in trainedPatterns.where((p) => p.languageCode == languageCode)) {
      final normLocal = _normalize(pattern.localText);
      if (normLocal.isNotEmpty && _tokens(pattern.localText).length <= 2) {
        map[normLocal] = WordAlignment(
          localWord: pattern.localText.trim(),
          portugueseWord: pattern.portugueseText.trim(),
          englishWord: pattern.englishText.trim().isNotEmpty
              ? pattern.englishText.trim()
              : _pivotPortugueseToEnglish(pattern.portugueseText.trim()),
          sourceNote: 'Padrão Treinado',
        );
      }
    }
    return map.values.toList();
  }

  /// Checks whether raw speech-to-text output matches any user-trained
  /// VoiceReadingPattern (exact phrase match OR compositional word decoding).
  static TranslationResult? _matchTrainedVoicePatterns({
    required String input,
    required String preferredLanguageCode,
    required List<ParallelBookPassage> allPassages,
    required List<VoiceReadingPattern> trainedPatterns,
  }) {
    if (trainedPatterns.isEmpty) return null;
    final normInput = _normalize(input);
    final inputTokens = _tokens(input);
    if (normInput.isEmpty || inputTokens.isEmpty) return null;

    // Prioritize patterns of the selected language, then other languages
    final ordered = [
      ...trainedPatterns.where((p) => p.languageCode == preferredLanguageCode),
      ...trainedPatterns.where((p) => p.languageCode != preferredLanguageCode),
    ];

    // Stage 0A: Direct / fuzzy full-phrase match against recorded STT variants
    VoiceReadingPattern? bestPattern;
    double bestScore = 0.0;

    for (final pattern in ordered) {
      final langBonus =
          pattern.languageCode == preferredLanguageCode ? 0.05 : 0.0;
      for (final variant in pattern.heardVariants) {
        final normVar = _normalize(variant);
        if (normVar.isEmpty) continue;

        double score = 0.0;
        if (normVar == normInput) {
          score = 1.0;
        } else {
          final varTokens = _tokens(variant);
          // Avoid letting a single-word pattern swallow a multi-word sentence;
          // let Stage 0B compose multiple single-word patterns instead!
          if (varTokens.length == 1 && inputTokens.length > 1) {
            continue;
          }
          final overlap = _tokenOverlap(inputTokens, varTokens);
          final wholeSim = _wordSimilarity(
            normInput.replaceAll(' ', ''),
            normVar.replaceAll(' ', ''),
          );
          score = math.max(overlap, wholeSim);
          if (normVar.contains(normInput) && inputTokens.length >= 2) {
            score = math.max(score, 0.80);
          } else if (normInput.contains(normVar) && varTokens.length >= 2) {
            score = math.max(score, 0.78);
          }
        }

        final weighted = (score + langBonus).clamp(0.0, 1.0);
        if (weighted > bestScore) {
          bestScore = weighted;
          bestPattern = pattern;
        }
      }
    }

    if (bestPattern != null && bestScore >= 0.65) {
      final lang = MozambicanCorpus.byCode(bestPattern.languageCode);
      final enText = bestPattern.englishText.trim().isNotEmpty
          ? bestPattern.englishText.trim()
          : _pivotPortugueseToEnglish(bestPattern.portugueseText);
      return TranslationResult(
        sourceText: bestPattern.localText,
        sourceLanguageName: '${lang.name} (Sua Voz)',
        languageCode: bestPattern.languageCode,
        portugueseTranslation: bestPattern.portugueseText,
        englishTranslation: enText,
        localTranslation: bestPattern.localText,
        phoneticTranscription: buildPhoneticGuide(bestPattern.localText),
        confidence: bestScore.clamp(0.78, 0.99),
        methodLabel:
            'Padrão Treinado pela Sua Leitura (${lang.name} → PT → EN)',
        matchedWords: [
          WordAlignment(
            localWord: bestPattern.localText,
            portugueseWord: bestPattern.portugueseText,
            englishWord: enText,
            sourceNote: 'Treino de Voz',
          ),
        ],
        timestamp: DateTime.now(),
        direction: TranslationDirection.localToGlobal,
        usedTrainedPattern: true,
      );
    }

    // Stage 0B: Compositional decoding — rewrite individual trained STT chunks
    // inside a longer spoken sentence back into real Mozambican words!
    final langPatterns = trainedPatterns
        .where((p) => p.languageCode == preferredLanguageCode)
        .toList();
    if (langPatterns.isEmpty) return null;

    final List<String> decodedTokens = [];
    int decodedCount = 0;

    int i = 0;
    while (i < inputTokens.length) {
      String? replacement;
      int advance = 1;

      // Check 2-word STT variant match first
      if (i + 1 < inputTokens.length) {
        final bigram = '${inputTokens[i]} ${inputTokens[i + 1]}';
        for (final p in langPatterns) {
          for (final v in p.heardVariants) {
            final nv = _normalize(v);
            if (nv == bigram ||
                (nv.length >= 5 && _wordSimilarity(bigram, nv) >= 0.82)) {
              replacement = p.localText.trim();
              advance = 2;
              break;
            }
          }
          if (replacement != null) break;
        }
      }

      // Check single-word STT variant match
      if (replacement == null) {
        final tok = inputTokens[i];
        double bestSim = 0.0;
        for (final p in langPatterns) {
          for (final v in p.heardVariants) {
            final vToks = _tokens(v);
            if (vToks.length == 1) {
              final sim = _wordSimilarity(tok, vToks.first);
              if (sim >= 0.78 && sim > bestSim) {
                bestSim = sim;
                replacement = p.localText.trim();
              }
            }
          }
        }
      }

      if (replacement != null) {
        decodedTokens.add(replacement);
        decodedCount++;
      } else {
        decodedTokens.add(inputTokens[i]);
      }
      i += advance;
    }

    if (decodedCount > 0) {
      final decodedLocalSentence = decodedTokens.join(' ');
      final translated = translate(
        input: decodedLocalSentence,
        languageCode: preferredLanguageCode,
        allPassages: allPassages,
        trainedPatterns: trainedPatterns,
        direction: TranslationDirection.localToGlobal,
      );
      final lang = MozambicanCorpus.byCode(preferredLanguageCode);
      return TranslationResult(
        sourceText: decodedLocalSentence,
        sourceLanguageName: '${lang.name} (Sua Voz)',
        languageCode: preferredLanguageCode,
        portugueseTranslation: translated.portugueseTranslation,
        englishTranslation: translated.englishTranslation,
        localTranslation: decodedLocalSentence,
        phoneticTranscription: translated.phoneticTranscription,
        confidence: (translated.confidence + 0.08).clamp(0.70, 0.96),
        methodLabel:
            'Decodificado por $decodedCount padrões da sua leitura (${lang.name} → PT → EN)',
        matchedPassage: translated.matchedPassage,
        matchedWords: translated.matchedWords,
        timestamp: DateTime.now(),
        direction: TranslationDirection.localToGlobal,
        usedTrainedPattern: true,
      );
    }

    return null;
  }

  /// Real-time language perception across all 10 Mozambican languages,
  /// Portuguese, English, and user-trained voice patterns.
  static LanguagePerceptionResult detectLanguage({
    required String input,
    required List<ParallelBookPassage> allPassages,
    List<VoiceReadingPattern> trainedPatterns = const [],
    String? preferredLanguageCode,
  }) {
    final trimmed = input.trim();
    final tokens = _tokens(trimmed);
    if (tokens.isEmpty) {
      return const LanguagePerceptionResult(
        detectedCode: 'auto',
        detectedName: 'A aguardar voz ou texto',
        confidence: 0,
        isLocalMozambican: false,
      );
    }

    final normInput = _normalize(trimmed);
    final List<LanguageDetectionCandidate> candidates = [];

    // 1. Score every Mozambican language
    for (final lang in MozambicanCorpus.languages) {
      double score = 0;
      final List<String> matched = [];
      final lexicon = buildLexiconForLanguage(
        lang.code,
        allPassages,
        trainedPatterns: trainedPatterns,
      );

      // Check user-trained voice patterns for this language (strong signal!)
      for (final pattern
          in trainedPatterns.where((p) => p.languageCode == lang.code)) {
        for (final variant in pattern.heardVariants) {
          final nv = _normalize(variant);
          if (nv.isEmpty) continue;
          if (nv == normInput) {
            score += tokens.length * 1.45;
            matched.add(pattern.localText);
          } else {
            final ov = _tokenOverlap(tokens, _tokens(variant));
            if (ov >= 0.65) {
              score += ov * tokens.length * 1.25;
              matched.add(pattern.localText);
            }
          }
        }
      }

      // Check parallel Bible & book passages
      for (final p in allPassages.where((p) => p.languageCode == lang.code)) {
        final ov = _tokenOverlap(tokens, _tokens(p.localText));
        if (ov >= 0.55) {
          score += ov * 1.3;
        }
      }

      // Check lexicon words (exact + phonetic/fuzzy)
      for (final tok in tokens) {
        if (tok.length <= 1) continue;
        final match = _findLocalMatch(tok, lexicon);
        if (match != null) {
          final exact = _normalize(match.localWord) == tok;
          score += exact ? 1.0 : 0.78;
          matched.add(match.localWord);
        }
      }

      // Small tie-breaker for user's currently selected Mozambican language
      if (preferredLanguageCode == lang.code && score > 0) {
        score += 0.12;
      }

      if (score > 0) {
        final conf = (score / (tokens.length + 0.45)).clamp(0.25, 0.99);
        candidates.add(
          LanguageDetectionCandidate(
            languageCode: lang.code,
            languageName: lang.name,
            confidence: conf,
            matchedTokens: matched.toSet().toList(),
          ),
        );
      }
    }

    // 2. Score Portuguese
    {
      const ptFunctionWords = {
        'ola', 'oi', 'bom', 'boa', 'dia', 'tarde', 'noite', 'como', 'esta',
        'estas', 'obrigado', 'obrigada', 'muito', 'por', 'favor', 'pelo',
        'pela', 'para', 'com', 'sem', 'que', 'nao', 'sim', 'deus', 'senhor',
        'amor', 'amou', 'mundo', 'vida', 'paz', 'agua', 'familia', 'amigo',
        'casa', 'pastor', 'coracao', 'biblia', 'livro', 'hoje', 'amanha',
        'meu', 'teu', 'nosso', 'porque', 'todo', 'tudo', 'quero', 'preciso',
      };
      final ptLexicon = buildLexiconForLanguage(
        preferredLanguageCode ?? 'tso',
        allPassages,
        trainedPatterns: trainedPatterns,
      );
      double ptScore = 0;
      final List<String> ptMatched = [];
      for (final tok in tokens) {
        if (ptFunctionWords.contains(tok)) {
          ptScore += 1.0;
          ptMatched.add(tok);
        } else if (_findGlobalMatch(tok, ptLexicon, false) != null) {
          ptScore += 0.85;
          ptMatched.add(tok);
        }
      }
      if (ptScore > 0) {
        candidates.add(
          LanguageDetectionCandidate(
            languageCode: 'pt',
            languageName: 'Português',
            confidence: (ptScore / (tokens.length + 0.45)).clamp(0.25, 0.99),
            matchedTokens: ptMatched.toSet().toList(),
          ),
        );
      }
    }

    // 3. Score English
    {
      const enFunctionWords = {
        'hello', 'hi', 'good', 'morning', 'afternoon', 'evening', 'night',
        'how', 'are', 'you', 'thank', 'thanks', 'very', 'much', 'please',
        'for', 'the', 'and', 'with', 'god', 'lord', 'love', 'loved', 'world',
        'life', 'peace', 'water', 'family', 'friend', 'home', 'house',
        'shepherd', 'heart', 'bible', 'book', 'today', 'tomorrow', 'my',
        'your', 'our', 'because', 'want', 'need', 'help', 'yes', 'no',
      };
      final enLexicon = buildLexiconForLanguage(
        preferredLanguageCode ?? 'tso',
        allPassages,
        trainedPatterns: trainedPatterns,
      );
      double enScore = 0;
      final List<String> enMatched = [];
      for (final tok in tokens) {
        if (enFunctionWords.contains(tok)) {
          enScore += 1.0;
          enMatched.add(tok);
        } else if (_findGlobalMatch(tok, enLexicon, true) != null) {
          enScore += 0.85;
          enMatched.add(tok);
        }
      }
      if (enScore > 0) {
        candidates.add(
          LanguageDetectionCandidate(
            languageCode: 'en',
            languageName: 'English',
            confidence: (enScore / (tokens.length + 0.45)).clamp(0.25, 0.99),
            matchedTokens: enMatched.toSet().toList(),
          ),
        );
      }
    }

    candidates.sort((a, b) => b.confidence.compareTo(a.confidence));

    if (candidates.isEmpty) {
      final fallbackCode = preferredLanguageCode ?? 'tso';
      final fallbackLang = MozambicanCorpus.byCode(fallbackCode);
      return LanguagePerceptionResult(
        detectedCode: fallbackCode,
        detectedName: fallbackLang.name,
        confidence: 0.30,
        isLocalMozambican: true,
        topCandidates: const [],
      );
    }

    final best = candidates.first;
    final isLocal = best.languageCode != 'pt' && best.languageCode != 'en';
    return LanguagePerceptionResult(
      detectedCode: best.languageCode,
      detectedName: best.languageName,
      confidence: best.confidence,
      isLocalMozambican: isLocal,
      topCandidates: candidates.take(3).toList(),
    );
  }

  /// Typo-tolerant real-time autocomplete suggestions for the word currently
  /// being typed. Works even when users misspell Bantu or Portuguese words!
  static List<AutocompleteSuggestion> getAutocompleteSuggestions({
    required String input,
    required String languageCode,
    required List<ParallelBookPassage> allPassages,
    List<VoiceReadingPattern> trainedPatterns = const [],
    TranslationDirection direction = TranslationDirection.localToGlobal,
    int limit = 6,
  }) {
    final trimmedRight = input.trimLeft();
    if (trimmedRight.isEmpty || trimmedRight.endsWith(' ')) return const [];
    final rawParts = trimmedRight.split(RegExp(r'\s+'));
    if (rawParts.isEmpty) return const [];
    final currentRaw = rawParts.last;
    final normQuery = _normalize(currentRaw);
    if (normQuery.length < 2) return const [];

    final lang = MozambicanCorpus.byCode(languageCode);
    final lexicon = buildLexiconForLanguage(
      languageCode,
      allPassages,
      trainedPatterns: trainedPatterns,
    );
    final phoneticQuery = _phoneticKey(normQuery);

    final List<AutocompleteSuggestion> results = [];
    final Set<String> seenWords = {};

    for (final entry in lexicon) {
      final String candidateWord;
      final String ptMeaning = entry.portugueseWord.split('/').first.trim();
      final String enMeaning = entry.englishWord.split('/').first.trim();

      if (direction == TranslationDirection.localToGlobal) {
        candidateWord = entry.localWord.trim();
      } else if (direction == TranslationDirection.portugueseToLocal) {
        candidateWord = ptMeaning;
      } else {
        candidateWord = enMeaning;
      }

      final normCand = _normalize(candidateWord);
      if (normCand.isEmpty || seenWords.contains(normCand)) continue;

      double score = 0.0;
      bool isFuzzy = false;

      if (normCand == normQuery) {
        // Already typed accurately — lower priority than completions, still useful if casing differs
        score = 0.62;
      } else if (normCand.startsWith(normQuery)) {
        score = 0.98 - ((normCand.length - normQuery.length) * 0.01);
      } else {
        final phoneticCand = _phoneticKey(normCand);
        if (phoneticCand.startsWith(phoneticQuery) && phoneticQuery.length >= 2) {
          score = 0.90;
          isFuzzy = true;
        } else if (normCand.contains(normQuery) && normQuery.length >= 3) {
          score = 0.80;
        } else if (normQuery.length >= 3) {
          final sim = _wordSimilarity(normQuery, normCand);
          if (sim >= 0.62) {
            score = sim * 0.92;
            isFuzzy = true;
          }
        }
      }

      if (score > 0.55) {
        seenWords.add(normCand);
        results.add(
          AutocompleteSuggestion(
            word: candidateWord,
            languageCode: direction == TranslationDirection.localToGlobal
                ? languageCode
                : (direction == TranslationDirection.portugueseToLocal
                    ? 'pt'
                    : 'en'),
            languageName: direction == TranslationDirection.localToGlobal
                ? lang.name
                : (direction == TranslationDirection.portugueseToLocal
                    ? 'Português'
                    : 'English'),
            portugueseMeaning: direction == TranslationDirection.localToGlobal
                ? ptMeaning
                : entry.localWord,
            englishMeaning: enMeaning,
            phoneticHint: entry.phoneticHint,
            score: score,
            isFuzzyCorrection: isFuzzy,
          ),
        );
      }
    }

    results.sort((a, b) => b.score.compareTo(a.score));
    return results.take(limit).toList();
  }

  /// Real-time Conference Interpreter:
  /// - When [speakerSourceCode] is `'auto'`, automatically perceives the spoken
  ///   language across all 10 Mozambican languages + PT + EN.
  /// - When [speakerSourceCode] is explicitly chosen by the speaker/operator
  ///   (e.g. `'tso'`, `'vmw'`, `'pt'`, `'en'`), locks to that source language.
  /// - Always translates live into the listener's chosen [targetCode]
  ///   (`'pt'`, `'en'`, `'pt_en'`, or ANY Mozambican language — bridging via PT
  ///   when translating between two different Mozambican languages!).
  static TranslationResult interpretRealtime({
    required String input,
    required String targetCode,
    required String fallbackLocalCode,
    required List<ParallelBookPassage> allPassages,
    List<VoiceReadingPattern> trainedPatterns = const [],
    String speakerSourceCode = 'auto',
  }) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return translate(
        input: '',
        languageCode: fallbackLocalCode,
        allPassages: allPassages,
        trainedPatterns: trainedPatterns,
      );
    }

    final detectedPerception = detectLanguage(
      input: trimmed,
      allPassages: allPassages,
      trainedPatterns: trainedPatterns,
      preferredLanguageCode:
          speakerSourceCode != 'auto' &&
                  speakerSourceCode != 'pt' &&
                  speakerSourceCode != 'en'
              ? speakerSourceCode
              : fallbackLocalCode,
    );

    final bool manualSource = speakerSourceCode != 'auto';
    final LanguagePerceptionResult perception = manualSource
        ? LanguagePerceptionResult(
            detectedCode: speakerSourceCode,
            detectedName: speakerSourceCode == 'pt'
                ? 'Português'
                : (speakerSourceCode == 'en'
                    ? 'English'
                    : MozambicanCorpus.byCode(speakerSourceCode).name),
            confidence: 0.99,
            isLocalMozambican:
                speakerSourceCode != 'pt' && speakerSourceCode != 'en',
            topCandidates: detectedPerception.topCandidates,
          )
        : detectedPerception;

    final bool targetIsLocal =
        targetCode != 'pt' && targetCode != 'en' && targetCode != 'pt_en';

    final String sourceLangForTranslate = perception.isLocalMozambican
        ? perception.detectedCode
        : (targetIsLocal ? targetCode : fallbackLocalCode);

    final VoiceInputLanguage modeFromPerception = switch (perception.detectedCode) {
      'pt' => VoiceInputLanguage.portuguese,
      'en' => VoiceInputLanguage.english,
      _ => manualSource
          ? VoiceInputLanguage.localLanguage
          : VoiceInputLanguage.autoDetect,
    };

    final baseResult = translateAuto(
      input: trimmed,
      preferredLanguageCode: sourceLangForTranslate,
      allPassages: allPassages,
      trainedPatterns: trainedPatterns,
      voiceMode: modeFromPerception,
    );

    // Bridge Local Language A -> Portuguese -> Local Language B when listener
    // selects a different Mozambican language than the speaker!
    if (targetIsLocal &&
        perception.isLocalMozambican &&
        perception.detectedCode != targetCode &&
        baseResult.portugueseTranslation.isNotEmpty) {
      final bridged = translate(
        input: baseResult.portugueseTranslation,
        languageCode: targetCode,
        allPassages: allPassages,
        trainedPatterns: trainedPatterns,
        direction: TranslationDirection.portugueseToLocal,
      );
      final targetLang = MozambicanCorpus.byCode(targetCode);
      return TranslationResult(
        sourceText: baseResult.sourceText,
        sourceLanguageName: perception.detectedName,
        languageCode: targetCode,
        portugueseTranslation: baseResult.portugueseTranslation,
        englishTranslation: baseResult.englishTranslation,
        localTranslation: bridged.localTranslation,
        phoneticTranscription: bridged.phoneticTranscription,
        confidence: ((baseResult.confidence + bridged.confidence) / 2)
            .clamp(0.55, 0.96),
        methodLabel:
            'Intérprete Simultâneo (${perception.detectedName} → PT → ${targetLang.name})',
        matchedPassage: baseResult.matchedPassage ?? bridged.matchedPassage,
        matchedWords: [...baseResult.matchedWords, ...bridged.matchedWords],
        timestamp: DateTime.now(),
        direction: TranslationDirection.portugueseToLocal,
        usedTrainedPattern: baseResult.usedTrainedPattern,
        didYouMeanText: baseResult.didYouMeanText,
        spellingCorrections: baseResult.spellingCorrections,
        perceivedLanguage: perception,
      );
    }

    return TranslationResult(
      sourceText: baseResult.sourceText,
      sourceLanguageName: baseResult.usedTrainedPattern
          ? baseResult.sourceLanguageName
          : perception.detectedName,
      languageCode: targetIsLocal ? targetCode : baseResult.languageCode,
      portugueseTranslation: baseResult.portugueseTranslation,
      englishTranslation: baseResult.englishTranslation,
      localTranslation: baseResult.localTranslation,
      phoneticTranscription: baseResult.phoneticTranscription,
      confidence: baseResult.confidence,
      methodLabel: baseResult.methodLabel,
      matchedPassage: baseResult.matchedPassage,
      matchedWords: baseResult.matchedWords,
      timestamp: baseResult.timestamp,
      direction: baseResult.direction,
      usedTrainedPattern: baseResult.usedTrainedPattern,
      didYouMeanText: baseResult.didYouMeanText,
      spellingCorrections: baseResult.spellingCorrections,
      perceivedLanguage: perception,
    );
  }

  /// Smart Auto-Detection translation — checks user-trained voice reading
  /// patterns FIRST so Mozambican speech transcribed as Portuguese by the OS
  /// is accurately decoded back into the real Mozambican language!
  static TranslationResult translateAuto({
    required String input,
    required String preferredLanguageCode,
    required List<ParallelBookPassage> allPassages,
    List<VoiceReadingPattern> trainedPatterns = const [],
    VoiceInputLanguage voiceMode = VoiceInputLanguage.autoDetect,
  }) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return translate(
        input: '',
        languageCode: preferredLanguageCode,
        allPassages: allPassages,
        trainedPatterns: trainedPatterns,
      );
    }

    // Priority 0: Check user's trained voice patterns (except when explicitly speaking PT/EN)
    if (voiceMode == VoiceInputLanguage.autoDetect ||
        voiceMode == VoiceInputLanguage.localLanguage) {
      final trainedMatch = _matchTrainedVoicePatterns(
        input: trimmed,
        preferredLanguageCode: preferredLanguageCode,
        allPassages: allPassages,
        trainedPatterns: trainedPatterns,
      );
      if (trainedMatch != null) {
        return trainedMatch;
      }
    }

    if (voiceMode == VoiceInputLanguage.portuguese) {
      return translate(
        input: trimmed,
        languageCode: preferredLanguageCode,
        allPassages: allPassages,
        trainedPatterns: trainedPatterns,
        direction: TranslationDirection.portugueseToLocal,
      );
    }
    if (voiceMode == VoiceInputLanguage.english) {
      return translate(
        input: trimmed,
        languageCode: preferredLanguageCode,
        allPassages: allPassages,
        trainedPatterns: trainedPatterns,
        direction: TranslationDirection.englishToLocal,
      );
    }
    if (voiceMode == VoiceInputLanguage.localLanguage) {
      return translate(
        input: trimmed,
        languageCode: preferredLanguageCode,
        allPassages: allPassages,
        trainedPatterns: trainedPatterns,
        direction: TranslationDirection.localToGlobal,
      );
    }

    // Auto-detect: evaluate Local, Portuguese, and English candidates and pick best!
    final localResult = translate(
      input: trimmed,
      languageCode: preferredLanguageCode,
      allPassages: allPassages,
      trainedPatterns: trainedPatterns,
      direction: TranslationDirection.localToGlobal,
    );
    final ptResult = translate(
      input: trimmed,
      languageCode: preferredLanguageCode,
      allPassages: allPassages,
      trainedPatterns: trainedPatterns,
      direction: TranslationDirection.portugueseToLocal,
    );
    final enResult = translate(
      input: trimmed,
      languageCode: preferredLanguageCode,
      allPassages: allPassages,
      trainedPatterns: trainedPatterns,
      direction: TranslationDirection.englishToLocal,
    );

    TranslationResult best = localResult;
    double bestScore = _rankResult(localResult, bonus: 0.04);

    final ptScore = _rankResult(ptResult);
    if (ptScore > bestScore) {
      best = ptResult;
      bestScore = ptScore;
    }

    final enScore = _rankResult(enResult);
    if (enScore > bestScore) {
      best = enResult;
      bestScore = enScore;
    }

    // If preferred local language still didn't match well, check other Mozambican languages!
    if (best.matchedWords.isEmpty && best.matchedPassage == null) {
      for (final lang in MozambicanCorpus.languages) {
        if (lang.code == preferredLanguageCode) continue;
        final other = translate(
          input: trimmed,
          languageCode: lang.code,
          allPassages: allPassages,
          trainedPatterns: trainedPatterns,
          direction: TranslationDirection.localToGlobal,
        );
        final otherScore = _rankResult(other);
        if (otherScore > bestScore &&
            (other.matchedWords.isNotEmpty || other.matchedPassage != null)) {
          best = other;
          bestScore = otherScore;
        }
      }
    }

    return best;
  }

  static double _rankResult(TranslationResult r, {double bonus = 0.0}) {
    if (r.matchedPassage != null && r.confidence >= 0.45) {
      return r.confidence + 0.35 + bonus;
    }
    if (r.matchedWords.isNotEmpty) {
      return r.confidence + (r.matchedWords.length * 0.05) + bonus;
    }
    return 0.0;
  }

  static TranslationResult translate({
    required String input,
    required String languageCode,
    required List<ParallelBookPassage> allPassages,
    List<VoiceReadingPattern> trainedPatterns = const [],
    TranslationDirection direction = TranslationDirection.localToGlobal,
  }) {
    final trimmed = input.trim();
    final lang = MozambicanCorpus.byCode(languageCode);
    if (trimmed.isEmpty) {
      return TranslationResult(
        sourceText: '',
        sourceLanguageName: lang.name,
        languageCode: languageCode,
        portugueseTranslation: '',
        englishTranslation: '',
        localTranslation: '',
        phoneticTranscription: '',
        confidence: 0,
        methodLabel: 'Aguardando texto ou áudio',
        timestamp: DateTime.now(),
        direction: direction,
      );
    }

    final langPassages =
        allPassages.where((p) => p.languageCode == languageCode).toList();
    final inputTokens = _tokens(trimmed);
    final normalizedInput = _normalize(trimmed);

    // 1. Search parallel Bible & book passages for direct / strong comparative match
    ParallelBookPassage? bestPassage;
    double bestScore = 0.0;

    for (final passage in langPassages) {
      final candidateText = switch (direction) {
        TranslationDirection.localToGlobal => passage.localText,
        TranslationDirection.portugueseToLocal => passage.portugueseText,
        TranslationDirection.englishToLocal => passage.englishText,
      };
      final normCandidate = _normalize(candidateText);
      double score = _tokenOverlap(inputTokens, _tokens(candidateText));

      if (normCandidate == normalizedInput) {
        score = 1.0;
      } else if (normCandidate.contains(normalizedInput) &&
          inputTokens.length >= 3) {
        score = score < 0.88 ? 0.88 : score;
      } else if (normalizedInput.contains(normCandidate) &&
          _tokens(candidateText).length >= 3) {
        score = score < 0.85 ? 0.85 : score;
      }

      if (score > bestScore) {
        bestScore = score;
        bestPassage = passage;
      }
    }

    if (bestPassage != null && bestScore >= 0.70) {
      final enText = bestPassage.englishText.isNotEmpty
          ? bestPassage.englishText
          : _pivotPortugueseToEnglish(bestPassage.portugueseText);
      return TranslationResult(
        sourceText: trimmed,
        sourceLanguageName: switch (direction) {
          TranslationDirection.localToGlobal => lang.name,
          TranslationDirection.portugueseToLocal => 'Português',
          TranslationDirection.englishToLocal => 'English',
        },
        languageCode: languageCode,
        portugueseTranslation: bestPassage.portugueseText,
        englishTranslation: enText,
        localTranslation: bestPassage.localText,
        phoneticTranscription: bestPassage.phoneticGuide.isNotEmpty
            ? bestPassage.phoneticGuide
            : buildPhoneticGuide(bestPassage.localText),
        confidence: bestScore.clamp(0.68, 0.99),
        methodLabel:
            'Comparação Bíblica Paralela (${bestPassage.reference} • ${lang.name} → PT → EN)',
        matchedPassage: bestPassage,
        matchedWords: bestPassage.alignments,
        timestamp: DateTime.now(),
        direction: direction,
      );
    }

    // 2. Comparative Lexical + Multi-word + Phonetic Fuzzy Alignment
    //    with built-in typo tolerance ("Será que queria dizer...?")
    final lexicon = buildLexiconForLanguage(
      languageCode,
      allPassages,
      trainedPatterns: trainedPatterns,
    );
    final List<WordAlignment> hits = [];
    final List<WordCorrection> corrections = [];
    final List<String> correctedSentenceParts = [];
    final perception = detectLanguage(
      input: trimmed,
      allPassages: allPassages,
      trainedPatterns: trainedPatterns,
      preferredLanguageCode: languageCode,
    );

    if (direction == TranslationDirection.localToGlobal) {
      final List<String> ptParts = [];
      final List<String> enParts = [];

      int i = 0;
      while (i < inputTokens.length) {
        // Try 2-word phrase first (e.g., "ku rhula", "ndzi kombela", "cani mambo")
        WordAlignment? phraseMatch;
        if (i + 1 < inputTokens.length) {
          final bigram = '${inputTokens[i]} ${inputTokens[i + 1]}';
          final joined = '${inputTokens[i]}${inputTokens[i + 1]}';
          phraseMatch = _findLocalPhraseMatch(bigram, lexicon) ??
              _findLocalPhraseMatch(joined, lexicon);
        }

        if (phraseMatch != null) {
          final typedBigram = '${inputTokens[i]} ${inputTokens[i + 1]}';
          hits.add(phraseMatch);
          ptParts.add(phraseMatch.portugueseWord.split('/').first.trim());
          enParts.add(phraseMatch.englishWord.split('/').first.trim());
          correctedSentenceParts.add(phraseMatch.localWord);
          if (_normalize(phraseMatch.localWord) != _normalize(typedBigram)) {
            corrections.add(
              WordCorrection(
                typedWord: typedBigram,
                suggestedWord: phraseMatch.localWord,
                portugueseMeaning:
                    phraseMatch.portugueseWord.split('/').first.trim(),
                englishMeaning:
                    phraseMatch.englishWord.split('/').first.trim(),
                similarity: 0.88,
              ),
            );
          }
          i += 2;
          continue;
        }

        final token = inputTokens[i];
        final match = _findLocalMatch(token, lexicon);
        if (match != null) {
          hits.add(match);
          final ptWord = match.portugueseWord.split('/').first.trim();
          final enWord = match.englishWord.split('/').first.trim();
          ptParts.add(ptWord);
          enParts.add(enWord);
          correctedSentenceParts.add(match.localWord);

          final normMatched = _normalize(match.localWord);
          if (normMatched != token) {
            corrections.add(
              WordCorrection(
                typedWord: token,
                suggestedWord: match.localWord,
                portugueseMeaning: ptWord,
                englishMeaning: enWord,
                similarity: _wordSimilarity(token, normMatched),
              ),
            );
          }
        } else {
          correctedSentenceParts.add(token);
          if (token == 'ni' || token == 'na' || token == 'ndi') {
            ptParts.add('e');
            enParts.add('and');
          } else if (token == 'wa' ||
              token == 'ya' ||
              token == 'ra' ||
              token == 'za') {
            ptParts.add('de');
            enParts.add('of');
          } else if (token == 'i' || token == 'ti') {
            ptParts.add('é');
            enParts.add('is');
          } else if (token == 'hi' || token == 'kwa') {
            ptParts.add('por');
            enParts.add('for');
          } else if (token == 'u') {
            ptParts.add('tu');
            enParts.add('you');
          } else if (token == 'a' || token == 'xi') {
            // Bantu class agreement prefix
          } else {
            ptParts.add(token);
            enParts.add(token);
          }
        }
        i++;
      }

      if (hits.isNotEmpty) {
        final ptSentence = _capitalizeSentence(ptParts.join(' '));
        final enSentence = _capitalizeSentence(enParts.join(' '));
        final correctedLocal = corrections.isNotEmpty
            ? _capitalizeSentence(correctedSentenceParts.join(' '))
            : null;
        final ratio = (hits.length / inputTokens.length).clamp(0.50, 0.94);
        return TranslationResult(
          sourceText: trimmed,
          sourceLanguageName: lang.name,
          languageCode: languageCode,
          portugueseTranslation: ptSentence,
          englishTranslation: enSentence,
          localTranslation: correctedLocal ?? trimmed,
          phoneticTranscription: buildPhoneticGuide(correctedLocal ?? trimmed),
          confidence: ratio,
          methodLabel: corrections.isNotEmpty
              ? 'Tolerância Ortográfica (${corrections.length} correcção • ${lang.name} → PT → EN)'
              : 'Alinhamento Lexical & Fonético (${hits.length} termos • ${lang.name} → PT → EN)',
          matchedPassage: bestPassage,
          matchedWords: hits,
          timestamp: DateTime.now(),
          direction: direction,
          didYouMeanText: correctedLocal,
          spellingCorrections: corrections,
          perceivedLanguage: perception,
        );
      }

      return TranslationResult(
        sourceText: trimmed,
        sourceLanguageName: lang.name,
        languageCode: languageCode,
        portugueseTranslation:
            'Expressão em ${lang.name} ainda sem correspondência direta no corpus local. Adicione um versículo ou frase paralela na aba "Bíblia" para o motor aprender instantaneamente.',
        englishTranslation:
            'Expression in ${lang.name} not yet matched in the local parallel corpus. Add a parallel verse or phrase in the "Bíblia" tab so the engine learns it immediately.',
        localTranslation: trimmed,
        phoneticTranscription: buildPhoneticGuide(trimmed),
        confidence: 0.25,
        methodLabel: 'Sugestão de Expansão do Corpus (${lang.name})',
        matchedWords: const [],
        timestamp: DateTime.now(),
        direction: direction,
        perceivedLanguage: perception,
      );
    } else {
      // Reverse direction: PT or EN -> Local Mozambican Language (with typo tolerance!)
      final bool isFromEnglish = direction == TranslationDirection.englishToLocal;
      final List<String> localParts = [];

      int i = 0;
      while (i < inputTokens.length) {
        WordAlignment? phraseMatch;
        if (i + 1 < inputTokens.length) {
          final bigram = '${inputTokens[i]} ${inputTokens[i + 1]}';
          phraseMatch = _findGlobalPhraseMatch(bigram, lexicon, isFromEnglish);
        }

        if (phraseMatch != null) {
          hits.add(phraseMatch);
          localParts.add(phraseMatch.localWord);
          correctedSentenceParts.add(
            (isFromEnglish
                    ? phraseMatch.englishWord
                    : phraseMatch.portugueseWord)
                .split('/')
                .first
                .trim(),
          );
          i += 2;
          continue;
        }

        final token = inputTokens[i];
        final match = _findGlobalMatch(token, lexicon, isFromEnglish);
        if (match != null) {
          hits.add(match);
          localParts.add(match.localWord);
          final canonicalGlobal = (isFromEnglish
                  ? match.englishWord
                  : match.portugueseWord)
              .split('/')
              .first
              .trim();
          correctedSentenceParts.add(canonicalGlobal);
          final allVariants = (isFromEnglish
                  ? match.englishWord
                  : match.portugueseWord)
              .split('/')
              .map(_normalize)
              .toSet();
          if (!allVariants.contains(token)) {
            corrections.add(
              WordCorrection(
                typedWord: token,
                suggestedWord: canonicalGlobal,
                portugueseMeaning: match.localWord,
                englishMeaning: match.englishWord.split('/').first.trim(),
                similarity: _wordSimilarity(token, _normalize(canonicalGlobal)),
              ),
            );
          }
        } else {
          correctedSentenceParts.add(token);
          if (token == 'e' || token == 'and') {
            localParts.add(
              languageCode == 'tso' || languageCode == 'vmw' ? 'ni' : 'na',
            );
          } else if (token == 'de' ||
              token == 'do' ||
              token == 'da' ||
              token == 'of') {
            localParts.add('wa');
          } else if (token == 'pelo' ||
              token == 'pela' ||
              token == 'por' ||
              token == 'for') {
            localParts.add('hi');
          } else if (token == 'o' ||
              token == 'a' ||
              token == 'os' ||
              token == 'as' ||
              token == 'the' ||
              token == 'um' ||
              token == 'uma') {
            // Omit articles in Bantu languages
          } else {
            localParts.add(token);
          }
        }
        i++;
      }

      final localSentence = _capitalizeSentence(localParts.join(' '));
      final correctedSource = corrections.isNotEmpty
          ? _capitalizeSentence(correctedSentenceParts.join(' '))
          : null;
      final ptVersion = isFromEnglish
          ? _pivotEnglishToPortuguese(correctedSource ?? trimmed)
          : (correctedSource ?? trimmed);
      final enVersion = isFromEnglish
          ? (correctedSource ?? trimmed)
          : _pivotPortugueseToEnglish(correctedSource ?? trimmed);

      return TranslationResult(
        sourceText: trimmed,
        sourceLanguageName: isFromEnglish ? 'English' : 'Português',
        languageCode: languageCode,
        portugueseTranslation: ptVersion,
        englishTranslation: enVersion,
        localTranslation: hits.isNotEmpty
            ? localSentence
            : '${lang.greetingSample} ($trimmed)',
        phoneticTranscription: buildPhoneticGuide(
          hits.isNotEmpty ? localSentence : lang.greetingSample,
        ),
        confidence: hits.isNotEmpty
            ? (hits.length / inputTokens.length).clamp(0.55, 0.94)
            : 0.25,
        methodLabel: corrections.isNotEmpty
            ? 'Tolerância Ortográfica (${corrections.length} correcção • ${isFromEnglish ? "EN → " : "PT → "}${lang.name})'
            : (hits.isNotEmpty
                ? 'Tradução por Corpus Comparativo (${isFromEnglish ? "EN → PT → " : "PT → "}${lang.name})'
                : 'Sem correspondência directa — tente palavras comuns ou adicione na Bíblia'),
        matchedPassage: bestPassage,
        matchedWords: hits,
        timestamp: DateTime.now(),
        direction: direction,
        didYouMeanText: correctedSource,
        spellingCorrections: corrections,
        perceivedLanguage: perception,
      );
    }
  }

  static WordAlignment? _findLocalPhraseMatch(
    String phrase,
    List<WordAlignment> lexicon,
  ) {
    final normPhrase = _normalize(phrase);
    if (normPhrase.isEmpty) return null;
    for (final entry in lexicon) {
      final normEntry = _normalize(entry.localWord);
      if (normEntry == normPhrase) return entry;
      if (normEntry.length >= 6 &&
          normPhrase.length >= 6 &&
          _wordSimilarity(normPhrase, normEntry) >= 0.88) {
        return entry;
      }
    }
    return null;
  }

  static WordAlignment? _findLocalMatch(
    String token,
    List<WordAlignment> lexicon,
  ) {
    final normToken = _normalize(token);
    if (normToken.isEmpty) return null;

    // 1. Exact normalized match
    for (final entry in lexicon) {
      if (_normalize(entry.localWord) == normToken) return entry;
    }

    // 2. Phonetic & fuzzy similarity match (great for Voice STT approximations!)
    WordAlignment? best;
    double bestSim = 0.0;
    if (normToken.length >= 3) {
      for (final entry in lexicon) {
        final normEntry = _normalize(entry.localWord);
        final sim = _wordSimilarity(normToken, normEntry);
        if (sim > bestSim) {
          bestSim = sim;
          best = entry;
        }
        // Also compare against phoneticHint without hyphens
        if (entry.phoneticHint != null && entry.phoneticHint!.isNotEmpty) {
          final hintSim = _wordSimilarity(
            normToken,
            entry.phoneticHint!.replaceAll('-', ''),
          );
          if (hintSim > bestSim) {
            bestSim = hintSim;
            best = entry;
          }
        }
      }
    }
    if (best != null && bestSim >= 0.66) {
      return best;
    }

    // 3. Substring/stem match for longer Bantu words
    if (normToken.length >= 5) {
      for (final entry in lexicon) {
        final normEntry = _normalize(entry.localWord);
        if (normEntry.length >= 5 &&
            (normEntry.contains(normToken) || normToken.contains(normEntry))) {
          return entry;
        }
      }
    }
    return null;
  }

  static WordAlignment? _findGlobalPhraseMatch(
    String phrase,
    List<WordAlignment> lexicon,
    bool isEnglish,
  ) {
    final normPhrase = _normalize(phrase);
    for (final entry in lexicon) {
      final variants = (isEnglish ? entry.englishWord : entry.portugueseWord)
          .split('/')
          .map(_normalize);
      for (final variant in variants) {
        if (variant == normPhrase) return entry;
      }
    }
    return null;
  }

  static WordAlignment? _findGlobalMatch(
    String token,
    List<WordAlignment> lexicon,
    bool isEnglish,
  ) {
    final normToken = _normalize(token);
    if (normToken.isEmpty) return null;

    // 1. Exact single-word variant match
    for (final entry in lexicon) {
      final variants = (isEnglish ? entry.englishWord : entry.portugueseWord)
          .split('/')
          .map(_normalize);
      for (final variant in variants) {
        if (variant == normToken) return entry;
      }
    }

    // 2. Token inside variant or close fuzzy match (handles plurals/inflections/STT typos)
    WordAlignment? best;
    double bestSim = 0.0;
    for (final entry in lexicon) {
      final variants = (isEnglish ? entry.englishWord : entry.portugueseWord)
          .split('/')
          .map(_normalize);
      for (final variant in variants) {
        final parts = variant.split(' ');
        if (parts.length == 1 && parts.first.length >= 4 && normToken.length >= 4) {
          final sim = _wordSimilarity(normToken, parts.first);
          if (sim > bestSim) {
            bestSim = sim;
            best = entry;
          }
        }
      }
    }
    if (best != null && bestSim >= 0.72) return best;
    return null;
  }

  static String _pivotPortugueseToEnglish(String pt) {
    const Map<String, String> quickPivot = {
      'deus': 'God',
      'senhor': 'Lord',
      'jesus': 'Jesus',
      'amor': 'love',
      'amou': 'loved',
      'amar': 'love',
      'mundo': 'world',
      'vida': 'life',
      'paz': 'peace',
      'ola': 'hello',
      'oi': 'hi',
      'bom': 'good',
      'dia': 'day',
      'tarde': 'afternoon',
      'noite': 'night',
      'obrigado': 'thank you',
      'obrigada': 'thank you',
      'muito': 'very much',
      'sim': 'yes',
      'nao': 'no',
      'pastor': 'shepherd',
      'palavra': 'word',
      'luz': 'light',
      'caminho': 'path',
      'agua': 'water',
      'comida': 'food',
      'familia': 'family',
      'amigo': 'friend',
      'amiga': 'friend',
      'casa': 'home',
      'ceus': 'heavens',
      'terra': 'earth',
      'fe': 'faith',
      'esperanca': 'hope',
      'filho': 'Son',
      'mae': 'mother',
      'pai': 'father',
      'coracao': 'heart',
      'oracao': 'prayer',
      'ajuda': 'help',
      'ajudar': 'help',
      'biblia': 'Bible',
      'livro': 'book',
      'igreja': 'church',
      'escola': 'school',
      'hoje': 'today',
      'amanha': 'tomorrow',
      'bem': 'well',
      'e': 'and',
      'pelo': 'for',
      'pela': 'for',
      'com': 'with',
      'teu': 'your',
      'meu': 'my',
    };
    final words = pt.split(RegExp(r'\s+'));
    final mapped = words.map((w) {
      final clean = _normalize(w);
      return quickPivot[clean] ?? w;
    }).join(' ');
    return _capitalizeSentence(mapped);
  }

  static String _pivotEnglishToPortuguese(String en) {
    const Map<String, String> quickPivot = {
      'god': 'Deus',
      'lord': 'Senhor',
      'jesus': 'Jesus',
      'love': 'amor',
      'loved': 'amou',
      'world': 'mundo',
      'life': 'vida',
      'peace': 'paz',
      'hello': 'olá',
      'hi': 'olá',
      'good': 'bom',
      'morning': 'manhã',
      'thank': 'obrigado',
      'thanks': 'obrigado',
      'you': 'tu',
      'yes': 'sim',
      'no': 'não',
      'shepherd': 'pastor',
      'word': 'palavra',
      'light': 'luz',
      'path': 'caminho',
      'water': 'água',
      'food': 'comida',
      'family': 'família',
      'friend': 'amigo',
      'home': 'casa',
      'house': 'casa',
      'heavens': 'céus',
      'earth': 'terra',
      'faith': 'fé',
      'hope': 'esperança',
      'son': 'Filho',
      'mother': 'mãe',
      'father': 'pai',
      'heart': 'coração',
      'prayer': 'oração',
      'help': 'ajudar',
      'bible': 'Bíblia',
      'book': 'livro',
      'today': 'hoje',
      'tomorrow': 'amanhã',
      'and': 'e',
      'gave': 'deu',
      'the': 'o',
      'for': 'por',
    };
    final words = en.split(RegExp(r'\s+'));
    final mapped = words.map((w) {
      final clean = _normalize(w);
      return quickPivot[clean] ?? w;
    }).join(' ');
    return _capitalizeSentence(mapped);
  }

  /// Generates a friendly syllable-based phonetic reading transcription for
  /// Mozambican Bantu languages (predominantly open CV syllables).
  static String buildPhoneticGuide(String text) {
    if (text.trim().isEmpty) return '';
    final words = text.trim().split(RegExp(r'\s+'));
    final syllabified = words.map((word) {
      final clean = word.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
      if (clean.length <= 3) return word;
      final buffer = StringBuffer();
      const vowels = 'aeiouAEIOU';
      for (int i = 0; i < word.length; i++) {
        buffer.write(word[i]);
        if (vowels.contains(word[i]) &&
            i < word.length - 2 &&
            !vowels.contains(word[i + 1]) &&
            RegExp(r'\p{L}', unicode: true).hasMatch(word[i + 1])) {
          buffer.write('-');
        }
      }
      return buffer.toString().replaceAll('--', '-');
    });
    return syllabified.join(' ');
  }

  static String _capitalizeSentence(String s) {
    final trimmed = s.trim();
    if (trimmed.isEmpty) return '';
    return trimmed[0].toUpperCase() + trimmed.substring(1);
  }
}
