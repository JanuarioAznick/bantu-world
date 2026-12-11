import 'package:flutter/material.dart';

import '../data/mozambican_corpus.dart';
import '../models/language_models.dart';
import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import '../widgets/bantu_logo.dart';
import '../widgets/responsive_layout.dart';

/// Parallel Bible & Books Comparator with structured Book -> Chapter -> Verse
/// navigation and guided parallel verse contribution.
class ParallelBibleScreen extends StatefulWidget {
  final AppController controller;

  const ParallelBibleScreen({super.key, required this.controller});

  @override
  State<ParallelBibleScreen> createState() => _ParallelBibleScreenState();
}

class _ParallelBibleScreenState extends State<ParallelBibleScreen> {
  String _searchQuery = '';
  bool _showEnglishColumn = true;
  bool _showPhonetics = true;

  // Structured Bible Navigator state (null = show all)
  String _selectedTestament = 'Todos';
  String? _selectedBookName;
  int? _selectedChapter;
  int? _selectedVerse;

  void _selectBook(String? bookName) {
    setState(() {
      _selectedBookName = bookName;
      _selectedChapter = null;
      _selectedVerse = null;
    });
  }

  void _selectChapter(int? chapter) {
    setState(() {
      _selectedChapter = chapter;
      _selectedVerse = null;
    });
  }

  void _selectVerse(int? verse) {
    setState(() {
      _selectedVerse = verse;
    });
  }

  void _clearBibleFilter() {
    setState(() {
      _selectedBookName = null;
      _selectedChapter = null;
      _selectedVerse = null;
      _searchQuery = '';
    });
  }

  void _openAddParallelPassageSheet({
    String? prefillBook,
    int? prefillChapter,
    int? prefillVerse,
  }) {
    final initialBookName = prefillBook ?? _selectedBookName ?? 'João';
    final isKnownBibleBook =
        MozambicanCorpus.bibleBooks.any((b) => b.name == initialBookName);

    String selectedBook =
        isKnownBibleBook ? initialBookName : MozambicanCorpus.bibleBooks.first.name;
    bool isCustomBook = !isKnownBibleBook && prefillBook != null;
    final customBookCtrl = TextEditingController(
      text: isCustomBook ? initialBookName : '',
    );
    int selectedChapter = prefillChapter ?? _selectedChapter ?? 1;
    int selectedVerse = prefillVerse ?? _selectedVerse ?? 1;
    final localCtrl = TextEditingController();
    final ptCtrl = TextEditingController();
    final enCtrl = TextEditingController();
    String selectedCode = widget.controller.selectedLanguageCode;

    showResponsiveModal<void>(
      context: context,
      maxDialogWidth: 620,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final theme = Theme.of(ctx);
            final isDark = theme.brightness == Brightness.dark;
            final resp = BantuResponsive.of(ctx);

            final bookInfo = MozambicanCorpus.bibleBooks.firstWhere(
              (b) => b.name == selectedBook,
              orElse: () => MozambicanCorpus.bibleBooks.first,
            );
            final maxChapters = bookInfo.chaptersCount;
            if (selectedChapter > maxChapters) selectedChapter = 1;

            final effectiveBookName = isCustomBook
                ? (customBookCtrl.text.trim().isEmpty
                    ? 'Livro Paralelo'
                    : customBookCtrl.text.trim())
                : selectedBook;
            final autoReference = isCustomBook
                ? '$effectiveBookName $selectedChapter:$selectedVerse'
                : '$selectedBook $selectedChapter:$selectedVerse';

            final chapterField = DropdownButtonFormField<int>(
              initialValue: selectedChapter,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Capítulo',
                isDense: true,
              ),
              items: List.generate(
                maxChapters,
                (i) => DropdownMenuItem(
                  value: i + 1,
                  child: Text('Capítulo ${i + 1}'),
                ),
              ),
              onChanged: (v) {
                if (v != null) setModalState(() => selectedChapter = v);
              },
            );

            final verseField = DropdownButtonFormField<int>(
              initialValue: selectedVerse,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Versículo',
                isDense: true,
              ),
              items: List.generate(
                176,
                (i) => DropdownMenuItem(
                  value: i + 1,
                  child: Text('Versículo ${i + 1}'),
                ),
              ),
              onChanged: (v) {
                if (v != null) setModalState(() => selectedVerse = v);
              },
            );

            return Padding(
              padding: EdgeInsets.only(
                bottom: resp.isWide ? 0 : MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: resp.height * 0.9),
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: resp.isWide
                        ? BorderRadius.circular(28)
                        : const BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    resp.isCompact ? 16 : 22,
                    16,
                    resp.isCompact ? 16 : 22,
                    24,
                  ),
                  child: SafeArea(
                    top: false,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!resp.isWide)
                            Center(
                              child: Container(
                                width: 44,
                                height: 4,
                                margin: const EdgeInsets.only(bottom: 14),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.outline,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Adicionar Versículo / Texto Paralelo',
                                  style: theme.textTheme.titleLarge,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Fechar',
                                onPressed: () => Navigator.of(ctx).pop(),
                                icon: const Icon(Icons.close_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Escolha o livro, capítulo e versículo abaixo — a referência é formada automaticamente e o tradutor aprende imediatamente.',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 14),

                          // Automatic Reference Preview Chip
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? BantuColors.hcGreen.withValues(alpha: 0.16)
                                  : BantuColors.mintSoft,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.bookmark_rounded,
                                  size: 18,
                                  color: isDark
                                      ? BantuColors.hcGreen
                                      : BantuColors.forestDeep,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Referência seleccionada: $autoReference',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      color: isDark
                                          ? BantuColors.hcGreen
                                          : BantuColors.forestDeep,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          DropdownButtonFormField<String>(
                            initialValue: selectedCode,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Língua Moçambicana',
                            ),
                            items: MozambicanCorpus.languages
                                .map(
                                  (l) => DropdownMenuItem(
                                    value: l.code,
                                    child: Text(
                                      '${l.name} (${l.region})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setModalState(() => selectedCode = v);
                              }
                            },
                          ),
                          const SizedBox(height: 12),

                          // Book selector (Bible book OR custom book)
                          DropdownButtonFormField<String>(
                            initialValue:
                                isCustomBook ? '__custom__' : selectedBook,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Livro da Bíblia',
                            ),
                            items: [
                              ...MozambicanCorpus.bibleBooks.map(
                                (b) => DropdownMenuItem(
                                  value: b.name,
                                  child: Text(
                                    '${b.name} (${b.testament == "Antigo Testamento" ? "AT" : "NT"} • ${b.chaptersCount} cap.)',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const DropdownMenuItem(
                                value: '__custom__',
                                child: Text('Outro Livro / Obra Moçambicana'),
                              ),
                            ],
                            onChanged: (v) {
                              if (v == null) return;
                              setModalState(() {
                                if (v == '__custom__') {
                                  isCustomBook = true;
                                } else {
                                  isCustomBook = false;
                                  selectedBook = v;
                                  selectedChapter = 1;
                                  selectedVerse = 1;
                                }
                              });
                            },
                          ),
                          if (isCustomBook) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: customBookCtrl,
                              onChanged: (_) => setModalState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Nome do Livro / Obra',
                                hintText: 'Ex: Provérbios Moçambicanos',
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),

                          // Explicit Chapter & Verse dropdowns
                          if (resp.isTightLayout) ...[
                            chapterField,
                            const SizedBox(height: 12),
                            verseField,
                          ] else
                            Row(
                              children: [
                                Expanded(child: chapterField),
                                const SizedBox(width: 10),
                                Expanded(child: verseField),
                              ],
                            ),
                          const SizedBox(height: 12),

                          TextField(
                            controller: localCtrl,
                            minLines: 2,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Texto na Língua Local *',
                              hintText: 'Escreva o versículo na língua local...',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: ptCtrl,
                            minLines: 2,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Comparação em Português *',
                              hintText:
                                  'Versículo equivalente na Bíblia em Português...',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: enCtrl,
                            minLines: 2,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Tradução em Inglês (Opcional)',
                              hintText:
                                  'Se vazio, será traduzido automaticamente via Português...',
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                if (localCtrl.text.trim().isEmpty ||
                                    ptCtrl.text.trim().isEmpty) {
                                  return;
                                }
                                widget.controller.addCustomPassage(
                                  bookName: effectiveBookName,
                                  chapter: selectedChapter,
                                  verse: selectedVerse,
                                  reference: autoReference,
                                  languageCode: selectedCode,
                                  localText: localCtrl.text,
                                  portugueseText: ptCtrl.text,
                                  englishText: enCtrl.text,
                                );
                                widget.controller
                                    .setSelectedLanguage(selectedCode);
                                setState(() {
                                  _selectedBookName = effectiveBookName;
                                  _selectedChapter = selectedChapter;
                                  _selectedVerse = selectedVerse;
                                });
                                Navigator.of(ctx).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor: BantuColors.forestDeep,
                                    content: Text(
                                      '$autoReference guardado! O tradutor já aprendeu este versículo.',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.save_rounded),
                              label: Text(
                                'Guardar $autoReference',
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBibleNavigatorCard(
    ThemeData theme,
    bool isDark,
    BantuResponsive resp,
    List<ParallelBookPassage> langPassages,
  ) {
    // Count available passages per Bible book in the currently selected language
    final Map<String, int> countsByBook = {};
    for (final p in langPassages) {
      countsByBook[p.bookName] = (countsByBook[p.bookName] ?? 0) + 1;
    }

    final visibleBooks = MozambicanCorpus.bibleBooks.where((book) {
      if (_selectedTestament == 'Todos') return true;
      return book.testament == _selectedTestament;
    }).toList();

    final BibleBookInfo? selectedBookInfo = _selectedBookName == null
        ? null
        : MozambicanCorpus.findBibleBook(_selectedBookName!);

    // Available chapters & verses that already exist in corpus for the selected book
    final Set<int> availableChapters = {};
    final Set<int> availableVerses = {};
    if (_selectedBookName != null) {
      for (final p in langPassages.where((p) => p.bookName == _selectedBookName)) {
        if (p.chapter != null) availableChapters.add(p.chapter!);
        if (_selectedChapter != null &&
            p.chapter == _selectedChapter &&
            p.verse != null) {
          availableVerses.add(p.verse!);
        }
      }
    }

    final chapterCount = selectedBookInfo?.chaptersCount ?? 1;
    // Build a smart list of chapters to show as quick chips (available chapters first + chapters 1..10)
    final List<int> quickChapters = {
      ...availableChapters,
      for (int c = 1; c <= (chapterCount < 10 ? chapterCount : 10); c++) c,
    }.toList()
      ..sort();

    // Build quick verses list (available verses in selected chapter + 1..20)
    final List<int> quickVerses = {
      ...availableVerses,
      for (int v = 1; v <= 20; v++) v,
    }.toList()
      ..sort();

    return Container(
      padding: EdgeInsets.all(resp.isCompact ? 14 : 18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? BantuColors.hcAccent
              : BantuColors.emeraldVibrant.withValues(alpha: 0.35),
          width: isDark ? 1.5 : 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_stories_rounded,
                    size: 18,
                    color: isDark
                        ? BantuColors.hcAccent
                        : BantuColors.forestDeep,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'NAVEGADOR DA BÍBLIA',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: isDark
                            ? BantuColors.hcAccent
                            : BantuColors.forestDeep,
                      ),
                    ),
                  ),
                ],
              ),
              if (_selectedBookName != null || _searchQuery.isNotEmpty)
                TextButton.icon(
                  onPressed: _clearBibleFilter,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Ver todos'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Seleccione o Livro, Capítulo e Versículo que deseja comparar:',
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 12),

          // Step 1: Testament filter pills
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['Todos', 'Antigo Testamento', 'Novo Testamento'].map((t) {
              final active = _selectedTestament == t;
              return ChoiceChip(
                selected: active,
                selectedColor:
                    isDark ? BantuColors.hcGreen : BantuColors.mintSoft,
                label: Text(
                  t,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: active
                        ? (isDark ? Colors.black : BantuColors.forestDeep)
                        : theme.colorScheme.onSurface,
                  ),
                ),
                onSelected: (_) => setState(() => _selectedTestament = t),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Step 1B: Bible Books Selector (Dropdown + quick chips for books with verses)
          Text(
            '1. LIVRO DA BÍBLIA',
            style: theme.textTheme.labelSmall,
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            initialValue: visibleBooks.any((b) => b.name == _selectedBookName)
                ? _selectedBookName
                : null,
            isExpanded: true,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.menu_book_rounded),
              isDense: true,
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Todos os livros disponíveis'),
              ),
              ...visibleBooks.map((book) {
                final count = countsByBook[book.name] ?? 0;
                return DropdownMenuItem<String?>(
                  value: book.name,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${book.name} (${book.chaptersCount} cap.)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (count > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: BantuColors.mintSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$count vers.',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: BantuColors.forestDeep,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }),
            ],
            onChanged: _selectBook,
          ),
          const SizedBox(height: 10),

          // Quick book pills for books that already have passages in this language
          if (countsByBook.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MozambicanCorpus.bibleBooks
                  .where((b) => (countsByBook[b.name] ?? 0) > 0)
                  .map((b) {
                final selected = _selectedBookName == b.name;
                final count = countsByBook[b.name] ?? 0;
                return ChoiceChip(
                  selected: selected,
                  selectedColor:
                      isDark ? BantuColors.hcAccent : BantuColors.forestDeep,
                  label: Text(
                    '${b.name} ($count)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? (isDark ? Colors.black : Colors.white)
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                  onSelected: (_) => _selectBook(selected ? null : b.name),
                );
              }).toList(),
            ),
          ],

          // Step 2: Chapter Selector (appears as soon as a Book is selected!)
          if (_selectedBookName != null) ...[
            const Divider(height: 24),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(
                  '2. CAPÍTULO DE ${_selectedBookName!.toUpperCase()}',
                  style: theme.textTheme.labelSmall,
                ),
                if (availableChapters.isNotEmpty)
                  Text(
                    'Destaque verde = disponível no corpus',
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11.5),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int?>(
              initialValue: _selectedChapter,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.bookmark_outline_rounded),
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('Todos os capítulos'),
                ),
                ...List.generate(chapterCount, (i) {
                  final ch = i + 1;
                  final hasData = availableChapters.contains(ch);
                  return DropdownMenuItem<int?>(
                    value: ch,
                    child: Row(
                      children: [
                        Expanded(child: Text('Capítulo $ch')),
                        if (hasData)
                          const Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: BantuColors.emeraldVibrant,
                          ),
                      ],
                    ),
                  );
                }),
              ],
              onChanged: _selectChapter,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  selected: _selectedChapter == null,
                  label: const Text('Todos'),
                  onSelected: (_) => _selectChapter(null),
                ),
                ...quickChapters.map((ch) {
                  final selected = _selectedChapter == ch;
                  final hasData = availableChapters.contains(ch);
                  return ChoiceChip(
                    selected: selected,
                    selectedColor: isDark
                        ? BantuColors.hcAccent
                        : BantuColors.sunsetOrange,
                    backgroundColor:
                        hasData && !isDark ? BantuColors.mintSoft : null,
                    label: Text(
                      'Cap. $ch',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? (isDark ? Colors.black : Colors.white)
                            : (hasData && !isDark
                                ? BantuColors.forestDeep
                                : theme.colorScheme.onSurface),
                      ),
                    ),
                    onSelected: (_) => _selectChapter(selected ? null : ch),
                  );
                }),
              ],
            ),
          ],

          // Step 3: Verse Selector (appears when a Chapter is selected!)
          if (_selectedBookName != null && _selectedChapter != null) ...[
            const Divider(height: 24),
            Text(
              '3. VERSÍCULO ($_selectedBookName $_selectedChapter)',
              style: theme.textTheme.labelSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  selected: _selectedVerse == null,
                  label: const Text('Todos'),
                  onSelected: (_) => _selectVerse(null),
                ),
                ...quickVerses.map((v) {
                  final selected = _selectedVerse == v;
                  final hasData = availableVerses.contains(v);
                  return ChoiceChip(
                    selected: selected,
                    selectedColor: isDark
                        ? BantuColors.hcGreen
                        : BantuColors.forestDeep,
                    backgroundColor:
                        hasData && !isDark ? BantuColors.mintSoft : null,
                    label: Text(
                      'v. $v',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? (isDark ? Colors.black : Colors.white)
                            : (hasData && !isDark
                                ? BantuColors.forestDeep
                                : theme.colorScheme.onSurface),
                      ),
                    ),
                    onSelected: (_) => _selectVerse(selected ? null : v),
                  );
                }),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resp = BantuResponsive.of(context);
    final selectedCode = widget.controller.selectedLanguageCode;
    final selectedLang = widget.controller.selectedLanguage;

    final langPassages = widget.controller.allPassages
        .where((p) => p.languageCode == selectedCode)
        .toList();

    final filtered = langPassages.where((p) {
      if (_selectedBookName != null && p.bookName != _selectedBookName) {
        return false;
      }
      if (_selectedChapter != null && p.chapter != _selectedChapter) {
        return false;
      }
      if (_selectedVerse != null && p.verse != _selectedVerse) {
        return false;
      }
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return p.reference.toLowerCase().contains(q) ||
          p.bookName.toLowerCase().contains(q) ||
          p.localText.toLowerCase().contains(q) ||
          p.portugueseText.toLowerCase().contains(q) ||
          p.englishText.toLowerCase().contains(q);
    }).toList();

    return SingleChildScrollView(
      child: ResponsiveContentFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Editorial Section Header
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: BantuColors.emeraldVibrant,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '02 / BÍBLIA & LIVROS PARALELOS',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(letterSpacing: 1.2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Escolha o livro, capítulo e versículo para comparar.',
              style: theme.textTheme.displaySmall?.copyWith(
                fontSize: resp.isCompact ? 22 : 26,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Text(
                'Navegue pelos livros da Bíblia na língua moçambicana ao lado do Português e Inglês. Também pode adicionar qualquer capítulo e versículo em falta.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 16),

            // Language selector chips
            if (resp.isWide)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: MozambicanCorpus.languages.map((lang) {
                  final selected = lang.code == selectedCode;
                  return ChoiceChip(
                    selected: selected,
                    selectedColor:
                        isDark ? BantuColors.hcAccent : BantuColors.forestDeep,
                    label: Text(
                      lang.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? (isDark ? Colors.black : Colors.white)
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    onSelected: (_) =>
                        widget.controller.setSelectedLanguage(lang.code),
                  );
                }).toList(),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: MozambicanCorpus.languages.map((lang) {
                    final selected = lang.code == selectedCode;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: selected,
                        selectedColor: isDark
                            ? BantuColors.hcAccent
                            : BantuColors.forestDeep,
                        label: Text(
                          lang.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? (isDark ? Colors.black : Colors.white)
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        onSelected: (_) =>
                            widget.controller.setSelectedLanguage(lang.code),
                      ),
                    );
                  }).toList(),
                ),
              ),
            const SizedBox(height: 14),

            // Structured Bible Book -> Chapter -> Verse Navigator
            _buildBibleNavigatorCard(theme, isDark, resp, langPassages),
            const SizedBox(height: 14),

            // Search + Display options + Add Verse Toolbar
            Container(
              padding: EdgeInsets.all(resp.isCompact ? 12 : 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark ? BantuColors.hcAccent : BantuColors.borderSubtle,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (resp.isWide)
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            onChanged: (v) => setState(() => _searchQuery = v),
                            decoration: InputDecoration(
                              hintText:
                                  'Pesquisar palavra em ${selectedLang.name}, PT ou EN...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: () => _openAddParallelPassageSheet(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark
                                ? BantuColors.hcAccent
                                : BantuColors.sunsetOrange,
                            foregroundColor:
                                isDark ? Colors.black : Colors.white,
                          ),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          label: const Text('Adicionar Versículo'),
                        ),
                      ],
                    )
                  else
                    TextField(
                      onChanged: (v) => setState(() => _searchQuery = v),
                      decoration: InputDecoration(
                        hintText:
                            'Pesquisar palavra em ${selectedLang.name}, PT ou EN...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        isDense: true,
                      ),
                    ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterChip(
                        selected: _showEnglishColumn,
                        label: const Text('Incluir Inglês (EN)'),
                        onSelected: (v) =>
                            setState(() => _showEnglishColumn = v),
                      ),
                      FilterChip(
                        selected: _showPhonetics,
                        label: const Text('Guia Fonético'),
                        onSelected: (v) => setState(() => _showPhonetics = v),
                      ),
                    ],
                  ),
                  if (!resp.isWide) ...[
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: () => _openAddParallelPassageSheet(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark
                            ? BantuColors.hcAccent
                            : BantuColors.sunsetOrange,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                      ),
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: const Text(
                        'Adicionar Versículo / Livro Paralelo',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Passages list or contextual prompt to add the chosen Book/Chapter/Verse
            if (filtered.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: BantuColors.borderSubtle),
                ),
                child: Column(
                  children: [
                    const Icon(
                      Icons.menu_book_outlined,
                      size: 42,
                      color: BantuColors.sunsetOrange,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _selectedBookName != null
                          ? 'Ainda não temos ${_selectedBookName!}${_selectedChapter != null ? " $_selectedChapter" : ""}${_selectedVerse != null ? ":$_selectedVerse" : ""} em ${selectedLang.name}.'
                          : 'Nenhum versículo encontrado para "$_searchQuery".',
                      style: theme.textTheme.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pode adicionar este versículo agora mesmo em ${selectedLang.name} com a referência em Português (e Inglês opcional).',
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () => _openAddParallelPassageSheet(
                            prefillBook: _selectedBookName,
                            prefillChapter: _selectedChapter ?? 1,
                            prefillVerse: _selectedVerse ?? 1,
                          ),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(
                            _selectedBookName != null
                                ? 'Adicionar $_selectedBookName ${_selectedChapter ?? 1}:${_selectedVerse ?? 1}'
                                : 'Adicionar Versículo',
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _clearBibleFilter,
                          child: const Text('Ver versículos disponíveis'),
                        ),
                      ],
                    ),
                  ],
                ),
              )
            else
              ...filtered.map(
                (passage) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _ParallelPassageCard(
                    passage: passage,
                    languageName: selectedLang.name,
                    highlighted:
                        widget.controller.highlightedPassageId == passage.id,
                    showEnglish: _showEnglishColumn,
                    showPhonetics: _showPhonetics,
                    sideBySide: resp.width >= 820,
                    compact: resp.isCompact,
                    controller: widget.controller,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ParallelPassageCard extends StatelessWidget {
  final ParallelBookPassage passage;
  final String languageName;
  final bool highlighted;
  final bool showEnglish;
  final bool showPhonetics;
  final bool sideBySide;
  final bool compact;
  final AppController controller;

  const _ParallelPassageCard({
    required this.passage,
    required this.languageName,
    required this.highlighted,
    required this.showEnglish,
    required this.showPhonetics,
    required this.sideBySide,
    required this.compact,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final pad = compact ? 14.0 : 18.0;

    final localBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _VerseColumnBlock(
          badge: 'MZ • $languageName (Original)',
          accentColor:
              isDark ? BantuColors.hcGreen : BantuColors.emeraldVibrant,
          text: passage.localText,
          onSpeak: () => controller.speakText(passage.localText),
        ),
        if (showPhonetics && passage.phoneticGuide.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Pronúncia: ${passage.phoneticGuide}',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontSize: 12.5,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );

    final ptBlock = _VerseColumnBlock(
      badge: 'PT • Bíblia em Português (Base)',
      accentColor: isDark ? BantuColors.hcAccent : BantuColors.forestDeep,
      text: passage.portugueseText,
      onSpeak: () => controller.speakText(passage.portugueseText),
    );

    final enBlock = _VerseColumnBlock(
      badge: 'EN • English Bible',
      accentColor: isDark ? BantuColors.hcAccent : BantuColors.sunsetOrange,
      text: passage.englishText.isNotEmpty
          ? passage.englishText
          : '(Gerado automaticamente via Português no motor)',
      onSpeak: () => controller.speakText(passage.englishText, english: true),
    );

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: highlighted
              ? BantuColors.sunsetOrange
              : (isDark ? BantuColors.hcGreen : BantuColors.borderSubtle),
          width: highlighted ? 2.2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(pad, 14, pad, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: passage.isUserContributed
                              ? BantuColors.peachSoft
                              : BantuColors.mintSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          passage.reference,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: passage.isUserContributed
                                ? BantuColors.sunsetOrange
                                : BantuColors.forestDeep,
                          ),
                        ),
                      ),
                      Text(
                        '${passage.bookName} • ${passage.category}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Abrir no tradutor',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    controller.setDirection(TranslationDirection.localToGlobal);
                    controller.runTranslation(passage.localText);
                    controller.setTab(0);
                  },
                  icon: Icon(
                    Icons.north_east_rounded,
                    color: isDark
                        ? BantuColors.hcAccent
                        : BantuColors.forestDeep,
                  ),
                ),
              ],
            ),
          ),
          if (highlighted) const BantuAccentStrip(height: 3),

          Padding(
            padding: EdgeInsets.fromLTRB(pad, 8, pad, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (sideBySide)
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: localBlock),
                        VerticalDivider(
                          width: 28,
                          color: isDark
                              ? const Color(0xFF2B4C38)
                              : BantuColors.borderSubtle,
                        ),
                        Expanded(child: ptBlock),
                        if (showEnglish) ...[
                          VerticalDivider(
                            width: 28,
                            color: isDark
                                ? const Color(0xFF2B4C38)
                                : BantuColors.borderSubtle,
                          ),
                          Expanded(child: enBlock),
                        ],
                      ],
                    ),
                  )
                else ...[
                  localBlock,
                  const Divider(height: 24),
                  ptBlock,
                  if (showEnglish) ...[
                    const Divider(height: 24),
                    enBlock,
                  ],
                ],

                if (passage.alignments.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(
                    'GLOSSÁRIO EXTRAÍDO DESTA COMPARAÇÃO',
                    style: theme.textTheme.labelSmall,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: passage.alignments.map((a) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF152A1E)
                              : BantuColors.creamBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF3E634D)
                                : BantuColors.borderSubtle,
                          ),
                        ),
                        child: Text(
                          '${a.localWord} = ${a.portugueseWord} • ${a.englishWord}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VerseColumnBlock extends StatelessWidget {
  final String badge;
  final Color accentColor;
  final String text;
  final VoidCallback onSpeak;

  const _VerseColumnBlock({
    required this.badge,
    required this.accentColor,
    required this.text,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                badge,
                style: theme.textTheme.labelSmall?.copyWith(color: accentColor),
              ),
            ),
            IconButton(
              tooltip: 'Ouvir versículo em áudio',
              visualDensity: VisualDensity.compact,
              onPressed: onSpeak,
              icon: Icon(Icons.volume_up_rounded, size: 20, color: accentColor),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SelectableText(
          text,
          style: theme.textTheme.bodyLarge?.copyWith(height: 1.48),
        ),
      ],
    );
  }
}
