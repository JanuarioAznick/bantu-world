import 'package:bantuworld/data/mozambican_corpus.dart';
import 'package:bantuworld/main.dart';
import 'package:bantuworld/services/app_controller.dart';
import 'package:bantuworld/services/translation_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ParallelTranslationEngine', () {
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

    test('performs comparative lexical alignment for novel local phrases', () {
      final result = ParallelTranslationEngine.translate(
        input: 'Xewani munghana! Rirhandzu ni vutomi',
        languageCode: 'tso',
        allPassages: MozambicanCorpus.initialPassages,
      );

      expect(result.matchedWords, isNotEmpty);
      expect(result.portugueseTranslation.toLowerCase(), contains('olá'));
      expect(result.englishTranslation.toLowerCase(), contains('hello'));
    });

    test('auto-detects spoken Portuguese words and translates to local & English', () {
      final result = ParallelTranslationEngine.translateAuto(
        input: 'ola bom dia muito obrigado pelo amor e paz',
        preferredLanguageCode: 'tso',
        allPassages: MozambicanCorpus.initialPassages,
      );

      expect(result.sourceLanguageName, 'Português');
      expect(result.matchedWords, isNotEmpty);
      expect(result.localTranslation.toLowerCase(), contains('xewani'));
      expect(result.localTranslation.toLowerCase(), contains('avuxeni'));
      expect(result.localTranslation.toLowerCase(), contains('rirhandzu'));
    });

    test('auto-detects spoken English and translates to local & Portuguese', () {
      final result = ParallelTranslationEngine.translateAuto(
        input: 'hello thank you for peace and water',
        preferredLanguageCode: 'tso',
        allPassages: MozambicanCorpus.initialPassages,
      );

      expect(result.sourceLanguageName, 'English');
      expect(result.matchedWords, isNotEmpty);
      expect(result.localTranslation.toLowerCase(), contains('xewani'));
      expect(result.localTranslation.toLowerCase(), contains('mati'));
    });

    test('phonetically matches Bantu words approximated by Portuguese STT', () {
      final result = ParallelTranslationEngine.translateAuto(
        input: 'shewane chicuembo quensa',
        preferredLanguageCode: 'tso',
        allPassages: MozambicanCorpus.initialPassages,
      );

      expect(result.matchedWords.length, greaterThanOrEqualTo(2));
      expect(result.portugueseTranslation.toLowerCase(), contains('olá'));
      expect(result.portugueseTranslation.toLowerCase(), contains('deus'));
    });

    test('learns user voice reading pattern and decodes future Portuguese-STT output back to Changana', () {
      final controller = AppController();
      controller.saveVoiceReadingPattern(
        languageCode: 'tso',
        localText: 'Ndzi lava mati',
        portugueseText: 'Quero água',
        englishText: 'I want water',
        heardByMic: 'zi lava mate',
      );
      // Add a second reading variation of the same phrase
      controller.saveVoiceReadingPattern(
        languageCode: 'tso',
        localText: 'Ndzi lava mati',
        portugueseText: 'Quero água',
        englishText: 'I want water',
        heardByMic: 'di lava mato',
      );

      expect(controller.trainedPatternsForLanguage('tso').length, 1);
      expect(controller.trainedPatternsForLanguage('tso').first.heardVariants.length, 2);

      // Next time user speaks Changana and OS STT outputs "zi lava mate"
      final result = controller.addTranscriptFromVoice(
        spokenText: 'zi lava mate',
        languageCode: 'tso',
      );
      expect(result.usedTrainedPattern, isTrue);
      expect(result.localTranslation, 'Ndzi lava mati');
      expect(result.portugueseTranslation, 'Quero água');
      expect(result.englishTranslation, 'I want water');
      controller.dispose();
    });

    test('composes multiple trained single-word patterns inside a new spoken sentence', () {
      final controller = AppController();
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

      final result = controller.addTranscriptFromVoice(
        spokenText: 'chevane banana',
        languageCode: 'tso',
      );
      expect(result.usedTrainedPattern, isTrue);
      expect(result.localTranslation.toLowerCase(), contains('xewani'));
      expect(result.localTranslation.toLowerCase(), contains('manana'));
      expect(result.portugueseTranslation.toLowerCase(), contains('olá'));
      expect(result.portugueseTranslation.toLowerCase(), contains('mãe'));
      controller.dispose();
    });
  });

  group('BantuWorldApp Multi-Viewport Responsiveness & Accessibility', () {
    Future<void> verifyAllTabsWithoutOverflow(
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

      // Tab 0: Translator
      expect(find.textContaining('FLUXO DE TRADUÇÃO'), findsOneWidget);
      expect(layoutErrors, isEmpty, reason: 'Overflow on Translator ($size, scale=$textScale)');

      // Tab 1: Bíblia Paralela
      controller.setTab(1);
      await tester.pumpAndSettle();
      expect(find.textContaining('BÍBLIA & LIVROS PARALELOS'), findsOneWidget);
      expect(layoutErrors, isEmpty, reason: 'Overflow on Bible ($size, scale=$textScale)');

      if (openModals) {
        final addBtn = find.byIcon(Icons.add_circle_outline_rounded).first;
        await tester.ensureVisible(addBtn);
        await tester.pumpAndSettle();
        await tester.tap(addBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('Adicionar Versículo'), findsWidgets);
        expect(find.textContaining('Referência seleccionada:'), findsOneWidget);
        expect(layoutErrors, isEmpty, reason: 'Overflow on Add Passage modal ($size)');
        await tester.tap(find.byIcon(Icons.close_rounded).first);
        await tester.pumpAndSettle();
      }

      // Tab 2: Voz & Transcrição
      controller.setTab(2);
      await tester.pumpAndSettle();
      expect(find.textContaining('ESTÚDIO DE VOZ'), findsOneWidget);
      controller.addTranscriptFromVoice(
        spokenText: 'Hikuva Xikwembu xi rhandzile misava swonghasi',
        languageCode: 'tso',
        direction: controller.direction,
        isDemo: true,
      );
      await tester.pumpAndSettle();
      expect(layoutErrors, isEmpty, reason: 'Overflow on Voice Studio ($size, scale=$textScale)');

      // Tab 3: Treinar Voz & Leitura
      controller.setTab(3);
      await tester.pumpAndSettle();
      expect(find.textContaining('TREINO DE LEITURA'), findsOneWidget);
      controller.saveVoiceReadingPattern(
        languageCode: 'tso',
        localText: 'Xewani! U njhani?',
        portugueseText: 'Olá! Como estás?',
        englishText: 'Hello! How are you?',
        heardByMic: 'chevane u jane',
      );
      await tester.pumpAndSettle();
      expect(layoutErrors, isEmpty, reason: 'Overflow on Voice Trainer ($size, scale=$textScale)');

      // Tab 4: Explorar
      controller.setTab(4);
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
      await verifyAllTabsWithoutOverflow(
        tester,
        size: const Size(320, 568),
        textScale: 1.50,
        openModals: true,
      );
    });

    testWidgets('standard mobile portrait (390x844) renders all tabs and modals cleanly', (
      WidgetTester tester,
    ) async {
      await verifyAllTabsWithoutOverflow(
        tester,
        size: const Size(390, 844),
        openModals: true,
      );
    });

    testWidgets('mobile landscape (844x390) adapts layout cleanly without overflow', (
      WidgetTester tester,
    ) async {
      await verifyAllTabsWithoutOverflow(
        tester,
        size: const Size(844, 390),
        openModals: true,
      );
    });

    testWidgets('tablet portrait (820x1180) with High Contrast renders cleanly', (
      WidgetTester tester,
    ) async {
      await verifyAllTabsWithoutOverflow(
        tester,
        size: const Size(820, 1180),
        highContrast: true,
        openModals: true,
      );
    });

    testWidgets('desktop widescreen (1440x900) displays extended rail & multi-column studios', (
      WidgetTester tester,
    ) async {
      await verifyAllTabsWithoutOverflow(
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

      controller.setTab(1);
      await tester.pumpAndSettle();

      // Select Salmos book chip
      final salmosChip = find.text('Salmos (3)');
      await tester.ensureVisible(salmosChip);
      await tester.tap(salmosChip);
      await tester.pumpAndSettle();

      // Chapter chips appear for Salmos
      expect(find.text('Cap. 23'), findsOneWidget);
      await tester.tap(find.text('Cap. 23'));
      await tester.pumpAndSettle();

      // Verse chips appear for Salmos 23
      expect(find.text('v. 1'), findsOneWidget);
      await tester.tap(find.text('v. 1'));
      await tester.pumpAndSettle();

      // Only Salmos 23:1 passage is shown
      expect(find.text('Salmos 23:1'), findsOneWidget);
      expect(find.text('João 3:16'), findsNothing);

      controller.dispose();
    });
  });
}
