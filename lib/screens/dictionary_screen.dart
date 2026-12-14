import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/mozambican_corpus.dart';
import '../models/language_models.dart';
import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import '../widgets/responsive_layout.dart';

/// Mozambican Languages Dictionary Screen ("Dicionário Aa").
/// Features instant search across local/Portuguese/English terms, favorites,
/// audio pronunciation, phonetic guides, and community word contributions.
class DictionaryScreen extends StatefulWidget {
  final AppController controller;

  const DictionaryScreen({super.key, required this.controller});

  @override
  State<DictionaryScreen> createState() => _DictionaryScreenState();
}

class _DictionaryScreenState extends State<DictionaryScreen> {
  String _query = '';
  bool _favoritesOnly = false;
  String? _selectedLetter;

  void _openAddWordModal() {
    final localCtrl = TextEditingController();
    final ptCtrl = TextEditingController();
    final enCtrl = TextEditingController();
    final phoneticCtrl = TextEditingController();
    String selectedCode = widget.controller.selectedLanguageCode;

    showResponsiveModal<void>(
      context: context,
      maxDialogWidth: 540,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final theme = Theme.of(ctx);
            final resp = BantuResponsive.of(ctx);
            return Padding(
              padding: EdgeInsets.only(
                bottom: resp.isWide ? 0 : MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: resp.height * 0.88),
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
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Adicionar Palavra ao Dicionário',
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
                            'Contribua com novas palavras moçambicanas. O dicionário e o tradutor aprendem instantaneamente.',
                            style: theme.textTheme.bodyMedium,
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
                                    child: Text('${l.name} (${l.region})'),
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
                          TextField(
                            controller: localCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Palavra na Língua Local *',
                              hintText: 'Ex: Xikwembu, Muluku, Mwana...',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: ptCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Significado em Português *',
                              hintText: 'Ex: Deus, Filho, Água...',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: enCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Significado em Inglês (Opcional)',
                              hintText: 'Ex: God, Son, Water...',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: phoneticCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Pronúncia / Sílabas (Opcional)',
                              hintText: 'Ex: shi-kwem-bu',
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
                                widget.controller.addCustomDictionaryWord(
                                  languageCode: selectedCode,
                                  localWord: localCtrl.text,
                                  portugueseWord: ptCtrl.text,
                                  englishWord: enCtrl.text,
                                  phoneticHint: phoneticCtrl.text,
                                );
                                widget.controller
                                    .setSelectedLanguage(selectedCode);
                                Navigator.of(ctx).pop();
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    behavior: SnackBarBehavior.floating,
                                    backgroundColor:
                                        BantuColors.dictionaryGreen,
                                    content: Text(
                                      'Palavra adicionada ao dicionário BantuWorld!',
                                    ),
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: BantuColors.dictionaryGreen,
                              ),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Guardar no Dicionário'),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resp = BantuResponsive.of(context);
    final selectedCode = widget.controller.selectedLanguageCode;
    final selectedLang = widget.controller.selectedLanguage;

    final allWords = widget.controller.dictionaryEntriesForLanguage(selectedCode);
    final availableLetters = allWords
        .map((w) => w.localWord.trim().isEmpty
            ? ''
            : w.localWord.trim()[0].toUpperCase())
        .where((l) => l.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final filtered = allWords.where((w) {
      if (_favoritesOnly &&
          !widget.controller.isWordFavorite(selectedCode, w.localWord)) {
        return false;
      }
      if (_selectedLetter != null &&
          !w.localWord.toUpperCase().startsWith(_selectedLetter!)) {
        return false;
      }
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return w.localWord.toLowerCase().contains(q) ||
          w.portugueseWord.toLowerCase().contains(q) ||
          w.englishWord.toLowerCase().contains(q);
    }).toList();

    return SingleChildScrollView(
      child: ResponsiveContentFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Branded Dicionário Green Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: BantuColors.dictionaryGreen,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Aa',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'DICIONÁRIO MOÇAMBICANO • ${selectedLang.name.toUpperCase()}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      letterSpacing: 1.2,
                      color: isDark
                          ? BantuColors.hcGreen
                          : BantuColors.dictionaryGreen,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Consulta de palavras e significados.',
              style: theme.textTheme.displaySmall?.copyWith(
                fontSize: resp.isCompact ? 22 : 26,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pesquise em ${selectedLang.name}, Português ou Inglês, ouça a pronúncia em áudio e guarde as suas palavras favoritas.',
              style: theme.textTheme.bodyMedium,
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
                    selectedColor: isDark
                        ? BantuColors.hcAccent
                        : BantuColors.dictionaryGreen,
                    label: Text(
                      lang.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? (isDark ? Colors.black : Colors.white)
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    onSelected: (_) {
                      widget.controller.setSelectedLanguage(lang.code);
                      setState(() => _selectedLetter = null);
                    },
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
                            : BantuColors.dictionaryGreen,
                        label: Text(
                          lang.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? (isDark ? Colors.black : Colors.white)
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        onSelected: (_) {
                          widget.controller.setSelectedLanguage(lang.code);
                          setState(() => _selectedLetter = null);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            const SizedBox(height: 14),

            // Search + Favorites + Add Word Card
            Container(
              padding: EdgeInsets.all(resp.isCompact ? 12 : 16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark
                      ? BantuColors.hcGreen
                      : BantuColors.dictionaryGreen.withValues(alpha: 0.35),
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
                            onChanged: (v) => setState(() => _query = v),
                            decoration: InputDecoration(
                              hintText:
                                  'Pesquisar em ${selectedLang.name}, Português ou Inglês...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ElevatedButton.icon(
                          onPressed: _openAddWordModal,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark
                                ? BantuColors.hcAccent
                                : BantuColors.dictionaryGreen,
                            foregroundColor:
                                isDark ? Colors.black : Colors.white,
                          ),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Adicionar Palavra'),
                        ),
                      ],
                    )
                  else ...[
                    TextField(
                      onChanged: (v) => setState(() => _query = v),
                      decoration: InputDecoration(
                        hintText:
                            'Pesquisar em ${selectedLang.name}, PT ou EN...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: _openAddWordModal,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isDark
                            ? BantuColors.hcAccent
                            : BantuColors.dictionaryGreen,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Adicionar Palavra ao Dicionário'),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilterChip(
                        selected: _favoritesOnly,
                        avatar: Icon(
                          _favoritesOnly
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 16,
                          color: BantuColors.sunsetOrange,
                        ),
                        label: const Text('Só Favoritas'),
                        onSelected: (v) => setState(() => _favoritesOnly = v),
                      ),
                      ChoiceChip(
                        selected: _selectedLetter == null,
                        label: Text('A–Z (${allWords.length})'),
                        onSelected: (_) =>
                            setState(() => _selectedLetter = null),
                      ),
                      ...availableLetters.map((letter) {
                        final active = _selectedLetter == letter;
                        return ChoiceChip(
                          selected: active,
                          label: Text(letter),
                          onSelected: (_) => setState(
                            () => _selectedLetter = active ? null : letter,
                          ),
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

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
                      size: 40,
                      color: BantuColors.dictionaryGreen,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _favoritesOnly
                          ? 'Ainda não marcou palavras favoritas em ${selectedLang.name}.'
                          : 'Nenhuma palavra encontrada para "$_query".',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      onPressed: _openAddWordModal,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Adicionar esta palavra'),
                    ),
                  ],
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  const gap = 12.0;
                  final cols = resp.languageGridColumns;
                  final itemWidth = cols == 1
                      ? constraints.maxWidth
                      : (constraints.maxWidth - gap * (cols - 1)) / cols;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: filtered.map((word) {
                      return SizedBox(
                        width: itemWidth,
                        child: _DictionaryWordCard(
                          word: word,
                          languageCode: selectedCode,
                          controller: widget.controller,
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _DictionaryWordCard extends StatelessWidget {
  final WordAlignment word;
  final String languageCode;
  final AppController controller;

  const _DictionaryWordCard({
    required this.word,
    required this.languageCode,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isFav = controller.isWordFavorite(languageCode, word.localWord);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0xFF395944) : BantuColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word.localWord,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: isDark
                            ? BantuColors.hcGreen
                            : BantuColors.dictionaryGreen,
                      ),
                    ),
                    if (word.phoneticHint != null &&
                        word.phoneticHint!.isNotEmpty)
                      Text(
                        '/${word.phoneticHint}/',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: isFav ? 'Remover dos favoritos' : 'Guardar favorito',
                visualDensity: VisualDensity.compact,
                onPressed: () =>
                    controller.toggleFavoriteWord(languageCode, word.localWord),
                icon: Icon(
                  isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  size: 20,
                  color: isFav
                      ? BantuColors.sunsetOrange
                      : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          Text(
            'PT: ${word.portugueseWord}',
            style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
          ),
          const SizedBox(height: 2),
          Text(
            'EN: ${word.englishWord}',
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton(
                tooltip: 'Ouvir em Português',
                visualDensity: VisualDensity.compact,
                onPressed: () => controller.speakText(word.portugueseWord),
                icon: const Icon(
                  Icons.volume_up_rounded,
                  size: 19,
                  color: BantuColors.dictionaryGreen,
                ),
              ),
              IconButton(
                tooltip: 'Copiar palavra',
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  Clipboard.setData(
                    ClipboardData(
                      text:
                          '${word.localWord} = ${word.portugueseWord} (${word.englishWord})',
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text('Verbete copiado.'),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 17),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () {
                  controller.setDirection(TranslationDirection.localToGlobal);
                  controller.runTranslation(word.localWord);
                  controller.setTab(3);
                },
                child: const Text('Traduzir'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
