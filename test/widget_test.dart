import 'package:bantuworld/data/mozambican_corpus.dart';
import 'package:bantuworld/main.dart';
import 'package:bantuworld/services/app_controller.dart';
import 'package:bantuworld/services/translation_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ParallelTranslationEngine & Voice Learning', () {
    test('translates Xichangana John 3:16 via parallel Bible comparison to PT & EN', () {
      final result = ParallelTranslationEngine.translate(
        input: 'Hikuva Xikwembu xi rhandzile misava swonghasi',
        languageCode: 'tso',
        allPassages: MozambicanCorpus.initialPassages,
      );

      expect(result.matchedPassage?.reference, 'João 3:16');
      expect(result.portugueseTranslation, contains('Porque Deus amou o mundo'));
      expect(result.englishTranslation, contains('For God so loved the world'));
      expect(result.confidence, greaterThanOrEqualTo(0.8));
      expect(result.phoneticTranscription, isNotEmpty);
    });

    test('translates Emakhuwa Psalm 23:1 to Portuguese and English', () {
      final result = ParallelTranslationEngine.translate(
        input: 'Apwiya ti mukukhuli aka, nkinthowa etthu',
        languageCode: 'vmw',
        allPassages: MozambicanCorpus.initialPassages,
      );

      expect(result.matchedPassage?.reference, 'Salmos 23:1');
      expect(result.portugueseTranslation, contains('Senhor é o meu pastor'));
      expect(result.englishTranslation, contains('Lord is my shepherd'));
    });

    test('learns immediately from user-added parallel book passages', () {
      final controller = AppController();
      controller.addCustomPassage(
        bookName: 'Provérbios',
        chapter: 3,
        verse: 5,
        reference: 'Provérbios 3:5',
        languageCode: 'tso',
        localText: 'Tshemba Yehovha hi mbilu ya wena hinkwayo',
        portugueseText: 'Confia no Senhor de todo o teu coração',
        englishText: 'Trust in the Lord with all your heart',
      );

      final result = controller.runTranslation(
        'Tshemba Yehovha hi mbilu ya wena hinkwayo',
      );
      expect(result.portugueseTranslation, 'Confia no Senhor de todo o teu coração');
      expect(result.englishTranslation, 'Trust in the Lord with all your heart');
      expect(result.matchedPassage?.reference, 'Provérbios 3:5');
      controller.dispose();
    });

    test('auto-detects spoken Portuguese and English words accurately', () {
      final ptRes = ParallelTranslationEngine.translateAuto(
        input: 'ola bom dia muito obrigado pelo amor e paz',
        preferredLanguageCode: 'tso',
        allPassages: MozambicanCorpus.initialPassages,
      );
      expect(ptRes.sourceLanguageName, 'Português');
      expect(ptRes.localTranslation.toLowerCase(), contains('xewani'));
      expect(ptRes.localTranslation.toLowerCase(), contains('avuxeni'));

      final enRes = ParallelTranslationEngine.translateAuto(
        input: 'hello thank you for peace and water',
        preferredLanguageCode: 'tso',
        allPassages: MozambicanCorpus.initialPassages,
      );
      expect(enRes.sourceLanguageName, 'English');
      expect(enRes.localTranslation.toLowerCase(), contains('mati'));
    });

    test('learns user voice patterns and composes multiple trained words', () {
      final controller = AppController();
      controller.saveVoiceReadingPattern(
        languageCode: 'tso',
        localText: 'Ndzi lava mati',
        portugueseText: 'Quero água',
        englishText: 'I want water',
        heardByMic: 'zi lava mate',
      );
      final phraseResult = controller.addTranscriptFromVoice(
        spokenText: 'zi lava mate',
        languageCode: 'tso',
      );
      expect(phraseResult.usedTrainedPattern, isTrue);
      expect(phraseResult.localTranslation, 'Ndzi lava mati');
      expect(phraseResult.portugueseTranslation, 'Quero água');

      controller.saveVoiceReadingPattern(
        languageCode: 'tso',
        localText: 'Xewani',
        portugueseText: 'Olá',
        englishText: 'Hello',
        heardByMic: 'chevane',
      );
      controller.saveVoiceReadingPattern(
        languageCode: 'tso',
        localText: 'manana',
        portugueseText: 'mãe',
        englishText: 'mother',
        heardByMic: 'banana',
      );
      final composed = controller.addTranscriptFromVoice(
        spokenText: 'chevane banana',
        languageCode: 'tso',
      );
      expect(composed.usedTrainedPattern, isTrue);
      expect(composed.localTranslation.toLowerCase(), contains('xewani'));
      expect(composed.portugueseTranslation.toLowerCase(), contains('mãe'));
      controller.dispose();
    });

    test('detects spoken language across Mozambican languages, Portuguese, and English', () {
      final vmw = ParallelTranslationEngine.detectLanguage(
        input: 'Muluku oophenta olumwenku',
        allPassages: MozambicanCorpus.initialPassages,
      );
      expect(vmw.detectedCode, 'vmw');
      expect(vmw.isLocalMozambican, isTrue);

      final seh = ParallelTranslationEngine.detectLanguage(
        input: 'Moni takhuta kakamwe',
        allPassages: MozambicanCorpus.initialPassages,
      );
      expect(seh.detectedCode, 'seh');

      final pt = ParallelTranslationEngine.detectLanguage(
        input: 'Bom dia muito obrigado pela paz',
        allPassages: MozambicanCorpus.initialPassages,
      );
      expect(pt.detectedCode, 'pt');

      final en = ParallelTranslationEngine.detectLanguage(
        input: 'Hello thank you for peace and water',
        allPassages: MozambicanCorpus.initialPassages,
      );
      expect(en.detectedCode, 'en');
    });

    test('interprets in real time to any target including Local-to-Local bridging', () {
      final result = ParallelTranslationEngine.interpretRealtime(
        input: 'Salama kooshukhuru',
        targetCode: 'tso',
        fallbackLocalCode: 'tso',
        allPassages: MozambicanCorpus.initialPassages,
      );
      expect(result.perceivedLanguage?.detectedCode, 'vmw');
      expect(result.portugueseTranslation.toLowerCase(), contains('obrigado'));
      expect(
        result.localTranslation.toLowerCase(),
        anyOf(contains('khensa'), contains('kanimambo')),
      );
    });

    test('provides typo-tolerant autocomplete and "Será que queria dizer" with instant translation', () {
      final prefixSuggestions =
          ParallelTranslationEngine.getAutocompleteSuggestions(
        input: 'xikw',
        languageCode: 'tso',
        allPassages: MozambicanCorpus.initialPassages,
      );
      expect(
        prefixSuggestions.any((s) => s.word.toLowerCase() == 'xikwembu'),
        isTrue,
      );

      final fuzzySuggestions =
          ParallelTranslationEngine.getAutocompleteSuggestions(
        input: 'xikuembo',
        languageCode: 'tso',
        allPassages: MozambicanCorpus.initialPassages,
      );
      expect(
        fuzzySuggestions.any((s) => s.word.toLowerCase() == 'xikwembu'),
        isTrue,
      );

      // Misspelled Changana sentence triggers "Será que queria dizer" AND translates immediately!
      final typoResult = ParallelTranslationEngine.translate(
        input: 'xevani xikuembo rirando',
        languageCode: 'tso',
        allPassages: MozambicanCorpus.initialPassages,
      );
      expect(typoResult.didYouMeanText, isNotNull);
      expect(typoResult.spellingCorrections.length, greaterThanOrEqualTo(2));
      expect(typoResult.didYouMeanText!.toLowerCase(), contains('xikwembu'));
      expect(typoResult.portugueseTranslation.toLowerCase(), contains('olá'));
      expect(typoResult.portugueseTranslation.toLowerCase(), contains('deus'));
      expect(typoResult.portugueseTranslation.toLowerCase(), contains('amor'));
      expect(typoResult.englishTranslation.toLowerCase(), contains('god'));
    });

    test('exports timestamped bilingual seminar minutes cleanly', () {
      final controller = AppController();
      controller.setSeminarTitle('Conferência de Maputo');
      controller.addTranscriptFromVoice(
        spokenText: 'Muluku oophenta olumwenku vanceene',
        languageCode: 'tso',
        realtimeTargetOverride: 'pt_en',
        elapsedLabel: '00:01:15',
        speakerTag: 'Oradora 1',
      );
      final minutes = controller.exportSeminarMinutes();
      expect(minutes, contains('Conferência de Maputo'));
      expect(minutes, contains('00:01:15'));
      expect(minutes, contains('Oradora 1'));
      expect(minutes, contains('Emakhuwa'));
      expect(minutes, contains('PT:'));
      expect(minutes, contains('EN:'));
      controller.dispose();
    });

    test('supports manual speaker lock, auto-detect, listener channel switching, and Q&A swap', () {
      final controller = AppController();

      // 1. Speaker locks to Portuguese, Listener selects Xichangana
      controller.setRealtimeSpeakerCode('pt');
      controller.setRealtimeTargetCode('tso');
      final ptToTso = controller.previewRealtimeInterpretation('Bom dia obrigado');
      expect(ptToTso.perceivedLanguage?.detectedCode, 'pt');
      expect(ptToTso.localTranslation.toLowerCase(), contains('avuxeni'));

      // 2. 1-Tap Swap for Q&A (now Speaker = Xichangana, Listener = Português)
      controller.swapRealtimeChannels();
      expect(controller.realtimeSpeakerCode, 'tso');
      expect(controller.realtimeTargetCode, 'pt');

      // 3. Switch back to Auto-Detect and dynamically change listener channel
      controller.setRealtimeSpeakerCode('auto');
      controller.setRealtimeTargetCode('en');
      final autoToEn = controller.previewRealtimeInterpretation(
        'Muluku oophenta olumwenku vanceene',
      );
      expect(autoToEn.perceivedLanguage?.detectedCode, 'vmw');
      expect(autoToEn.englishTranslation.toLowerCase(), contains('god'));
      controller.dispose();
    });
  });

  group('User Registration, Profile & Dictionary', () {
    test('registers user, syncs preferred language, validates login, and manages dictionary', () {
      final controller = AppController();
      expect(controller.isAuthenticated, isFalse);

      final regErr = controller.registerUser(
        fullName: 'Januário Mabjaia',
        emailOrPhone: 'januario@bantuworld.mz',
        password: 'segredo123',
        province: 'Maputo Cidade',
        preferredLanguageCode: 'vmw',
        role: 'Tradutor / Investigador',
      );
      expect(regErr, isNull);
      expect(controller.isAuthenticated, isTrue);
      expect(controller.currentUser?.initials, 'JM');
      expect(controller.selectedLanguageCode, 'vmw');

      // Duplicate contact rejected
      final dupErr = controller.registerUser(
        fullName: 'Outro Nome',
        emailOrPhone: 'januario@bantuworld.mz',
        password: 'abcd',
        province: 'Gaza',
        preferredLanguageCode: 'tso',
        role: 'Estudante',
      );
      expect(dupErr, isNotNull);

      // Logout & login validation
      controller.logoutUser();
      expect(controller.isAuthenticated, isFalse);
      expect(
        controller.loginUser(
          emailOrPhone: 'januario@bantuworld.mz',
          password: 'wrong',
        ),
        isNotNull,
      );
      expect(
        controller.loginUser(
          emailOrPhone: 'januario@bantuworld.mz',
          password: 'segredo123',
        ),
        isNull,
      );
      expect(controller.isAuthenticated, isTrue);

      // Dictionary custom word & favorite
      controller.addCustomDictionaryWord(
        languageCode: 'tso',
        localWord: 'Moya',
        portugueseWord: 'Espírito / Vento',
        englishWord: 'Spirit / Wind',
      );
      controller.toggleFavoriteWord('tso', 'Moya');
      expect(controller.isWordFavorite('tso', 'Moya'), isTrue);
      expect(
        controller
            .dictionaryEntriesForLanguage('tso')
            .any((w) => w.localWord == 'Moya'),
        isTrue,
      );

      controller.dispose();
    });
  });

  group('BantuWorldApp Multi-Viewport Responsiveness & Services Hub', () {
    Future<void> verifyAllServicesWithoutOverflow(
      WidgetTester tester, {
      required Size size,
      double textScale = 1.0,
      bool highContrast = false,
      bool openModals = false,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final List<FlutterErrorDetails> layoutErrors = [];
      final prevOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        layoutErrors.add(details);
        prevOnError?.call(details);
      };
      addTearDown(() => FlutterError.onError = prevOnError);

      final controller = AppController();
      controller.setTextScale(textScale);
      controller.setHighContrast(highContrast);

      await tester.pumpWidget(BantuWorldApp(controller: controller));
      await tester.pumpAndSettle();

      // Tab 0: Separador de Serviços (Hub)
      expect(find.textContaining('Separador de Serviços'), findsOneWidget);
      expect(layoutErrors, isEmpty, reason: 'Overflow on Services Hub ($size, scale=$textScale)');

      if (openModals) {
        // Open User Registration modal
        final createBtn = find.text('Criar Conta').first;
        await tester.ensureVisible(createBtn);
        await tester.pumpAndSettle();
        await tester.tap(createBtn);
        await tester.pumpAndSettle();
        expect(find.text('Concluir Cadastro'), findsOneWidget);
        expect(layoutErrors, isEmpty, reason: 'Overflow on Auth modal ($size)');
        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pumpAndSettle();
      }

      // Tab 1: Dicionário
      controller.setTab(1);
      await tester.pumpAndSettle();
      expect(find.textContaining('DICIONÁRIO MOÇAMBICANO'), findsOneWidget);
      expect(layoutErrors, isEmpty, reason: 'Overflow on Dictionary ($size, scale=$textScale)');

      // Tab 2: Bíblia Paralela
      controller.setTab(2);
      await tester.pumpAndSettle();
      expect(find.textContaining('BÍBLIA & LIVROS PARALELOS'), findsOneWidget);
      expect(layoutErrors, isEmpty, reason: 'Overflow on Bible ($size, scale=$textScale)');

      if (openModals) {
        final addBtn = find.byIcon(Icons.add_circle_outline_rounded).first;
        await tester.ensureVisible(addBtn);
        await tester.pumpAndSettle();
        await tester.tap(addBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('Referência seleccionada:'), findsOneWidget);
        expect(layoutErrors, isEmpty, reason: 'Overflow on Add Passage modal ($size)');
        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pumpAndSettle();
      }

      // Tab 3: Tradutor (test also with typo banner active!)
      controller.setTab(3);
      controller.runTranslation('xevani xikuembo rirando');
      await tester.pumpAndSettle();
      expect(find.textContaining('FLUXO DE TRADUÇÃO'), findsOneWidget);
      expect(find.textContaining('Será que queria dizer:'), findsOneWidget);
      expect(layoutErrors, isEmpty, reason: 'Overflow on Translator ($size, scale=$textScale)');

      // Tab 4: Outros Serviços (Seminários Ao Vivo -> Treinar -> Línguas)
      controller.openOtherService(0);
      await tester.pumpAndSettle();
      expect(find.textContaining('SEMINÁRIOS & REUNIÕES AO VIVO'), findsOneWidget);
      expect(find.textContaining('Sala BW-2580'), findsOneWidget);
      expect(layoutErrors, isEmpty, reason: 'Overflow on Seminar Interpreter ($size, scale=$textScale)');

      controller.openOtherService(1);
      await tester.pumpAndSettle();
      expect(find.textContaining('TREINO DE LEITURA'), findsOneWidget);
      expect(layoutErrors, isEmpty, reason: 'Overflow on Voice Trainer ($size, scale=$textScale)');

      controller.openOtherService(2);
      await tester.pumpAndSettle();
      expect(find.textContaining('Da mensagem à compreensão'), findsOneWidget);
      expect(layoutErrors, isEmpty, reason: 'Overflow on Explore ($size, scale=$textScale)');

      if (openModals) {
        final adjustBtn = find.text('Ajustar').first;
        await tester.ensureVisible(adjustBtn);
        await tester.pumpAndSettle();
        await tester.tap(adjustBtn);
        await tester.pumpAndSettle();
        expect(find.text('Acessibilidade Inclusiva'), findsOneWidget);
        expect(layoutErrors, isEmpty, reason: 'Overflow on Accessibility modal ($size)');
        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pumpAndSettle();
      }

      controller.dispose();
    }

    testWidgets('ultra-compact phone (320x568) with 150% accessibility text scale has zero overflow', (
      WidgetTester tester,
    ) async {
      await verifyAllServicesWithoutOverflow(
        tester,
        size: const Size(320, 568),
        textScale: 1.50,
        openModals: true,
      );
    });

    testWidgets('standard mobile portrait (390x844) renders all services and modals cleanly', (
      WidgetTester tester,
    ) async {
      await verifyAllServicesWithoutOverflow(
        tester,
        size: const Size(390, 844),
        openModals: true,
      );
    });

    testWidgets('mobile landscape (844x390) adapts layout cleanly without overflow', (
      WidgetTester tester,
    ) async {
      await verifyAllServicesWithoutOverflow(
        tester,
        size: const Size(844, 390),
        openModals: true,
      );
    });

    testWidgets('tablet portrait (820x1180) with High Contrast renders cleanly', (
      WidgetTester tester,
    ) async {
      await verifyAllServicesWithoutOverflow(
        tester,
        size: const Size(820, 1180),
        highContrast: true,
        openModals: true,
      );
    });

    testWidgets('desktop widescreen (1440x900) displays extended rail & 4-card service hub', (
      WidgetTester tester,
    ) async {
      await verifyAllServicesWithoutOverflow(
        tester,
        size: const Size(1440, 900),
        openModals: true,
      );
    });

    testWidgets('Bible Navigator filters cleanly by Book, Chapter, and Verse', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1024, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final controller = AppController();
      await tester.pumpWidget(BantuWorldApp(controller: controller));
      await tester.pumpAndSettle();

      controller.setTab(2);
      await tester.pumpAndSettle();

      final salmosChip = find.text('Salmos (3)');
      await tester.ensureVisible(salmosChip);
      await tester.tap(salmosChip);
      await tester.pumpAndSettle();

      expect(find.text('Cap. 23'), findsOneWidget);
      await tester.tap(find.text('Cap. 23'));
      await tester.pumpAndSettle();

      expect(find.text('v. 1'), findsOneWidget);
      await tester.tap(find.text('v. 1'));
      await tester.pumpAndSettle();

      expect(find.text('Salmos 23:1'), findsOneWidget);
      expect(find.text('João 3:16'), findsNothing);

      controller.dispose();
    });
  });
}
