import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/mozambican_corpus.dart';
import '../models/language_models.dart';
import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import '../widgets/bantu_logo.dart';
import '../widgets/responsive_layout.dart';

/// Main Translator Screen inspired by the clean editorial "Fluxo de Tradução"
/// flow from the reference video.
/// Responsive across all viewports:
/// - Ultra-compact & high text-scale: zero overflow, wrapped headers & tiles
/// - Mobile: editorial single-column flow
/// - Tablet & Desktop (>= 860px): true 2-column side-by-side Studio workspace
class TranslatorScreen extends StatefulWidget {
  final AppController controller;

  const TranslatorScreen({super.key, required this.controller});

  @override
  State<TranslatorScreen> createState() => _TranslatorScreenState();
}

class _TranslatorScreenState extends State<TranslatorScreen> {
  final TextEditingController _inputController = TextEditingController();
  bool _isVoiceListening = false;

  @override
  void initState() {
    super.initState();
    final defaultExample =
        widget.controller.selectedLanguage.quickExamples.first;
    _inputController.text = defaultExample;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.controller.currentResult == null) {
        widget.controller.runTranslation(defaultExample);
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _translateNow() {
    widget.controller.runTranslation(_inputController.text);
  }

  Future<void> _toggleMicInput() async {
    final audio = widget.controller.audioService;
    if (_isVoiceListening) {
      await audio.stopListening();
      if (mounted) setState(() => _isVoiceListening = false);
      return;
    }

    final localeId = switch (widget.controller.direction) {
      TranslationDirection.englishToLocal => 'en_US',
      _ => 'pt_PT',
    };

    final started = await audio.startListening(
      localeId: localeId,
      onResult: (words) {
        if (!mounted) return;
        setState(() => _inputController.text = words);
        if (words.trim().isNotEmpty) {
          final res = widget.controller.runTranslation(words, fromVoice: true);
          if (res.usedTrainedPattern && mounted) {
            setState(() => _inputController.text = res.localTranslation);
          }
        }
      },
      onStatusStopped: () {
        if (mounted) setState(() => _isVoiceListening = false);
      },
    );

    if (started) {
      if (mounted) setState(() => _isVoiceListening = true);
    } else if (mounted) {
      final sample = widget.controller.selectedLanguage.quickExamples.first;
      _inputController.text = sample;
      widget.controller.runTranslation(sample);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: BantuColors.forestDeep,
          content: const Text(
            'Microfone nativo indisponível neste dispositivo — carregámos uma frase de exemplo para demonstração.',
          ),
          action: SnackBarAction(
            label: 'Estúdio Voz',
            textColor: BantuColors.goldBright,
            onPressed: () => widget.controller.setTab(2),
          ),
        ),
      );
    }
  }

  Future<void> _speakWithFeedback(String text, {bool english = false}) async {
    final ok = await widget.controller.speakText(text, english: english);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Leitura em voz alta pronta em Android, iOS e Web (TTS nativo indisponível neste ambiente).',
          ),
        ),
      );
    }
  }

  Widget _buildInputFlowCard(
    BuildContext context,
    ThemeData theme,
    bool isDark,
    BantuResponsive resp,
    MozambicanLanguage lang,
  ) {
    final cardPad = resp.isCompact ? 15.0 : 20.0;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark ? BantuColors.hcAccent : BantuColors.borderSubtle,
          width: isDark ? 1.5 : 1,
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: BantuColors.forestDeep.withValues(alpha: 0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card top header strip (wraps cleanly on compact + 150% text scale)
          Padding(
            padding: EdgeInsets.fromLTRB(cardPad, 18, cardPad, 12),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: BantuColors.sunsetOrange,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'BW / 01  •  FLUXO DE TRADUÇÃO',
                        style: theme.textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? BantuColors.hcGreen.withValues(alpha: 0.16)
                        : BantuColors.mintSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.auto_stories_rounded,
                        size: 13,
                        color: isDark
                            ? BantuColors.hcGreen
                            : BantuColors.forestRich,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Motor Bíblico',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 10,
                          color: isDark
                              ? BantuColors.hcGreen
                              : BantuColors.forestRich,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const BantuAccentStrip(height: 3),

          Padding(
            padding: EdgeInsets.all(cardPad),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DIRECÇÃO DA TRADUÇÃO',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _DirectionPill(
                      label: '${lang.name} → PT / EN',
                      selected: widget.controller.direction ==
                          TranslationDirection.localToGlobal,
                      onTap: () {
                        widget.controller.setDirection(
                          TranslationDirection.localToGlobal,
                        );
                        _translateNow();
                      },
                    ),
                    _DirectionPill(
                      label: 'Português → ${lang.name}',
                      selected: widget.controller.direction ==
                          TranslationDirection.portugueseToLocal,
                      onTap: () {
                        widget.controller.setDirection(
                          TranslationDirection.portugueseToLocal,
                        );
                        _translateNow();
                      },
                    ),
                    _DirectionPill(
                      label: 'English → ${lang.name}',
                      selected: widget.controller.direction ==
                          TranslationDirection.englishToLocal,
                      onTap: () {
                        widget.controller.setDirection(
                          TranslationDirection.englishToLocal,
                        );
                        _translateNow();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Mozambican Language Selector
                Text(
                  'LÍNGUA MOÇAMBICANA',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 8),
                Semantics(
                  label: 'Escolher língua moçambicana',
                  child: DropdownButtonFormField<String>(
                    initialValue: widget.controller.selectedLanguageCode,
                    isExpanded: true,
                    decoration: InputDecoration(
                      prefixIcon: Icon(
                        Icons.translate_rounded,
                        color: isDark
                            ? BantuColors.hcAccent
                            : BantuColors.forestDeep,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                    items: MozambicanCorpus.languages.map((l) {
                      return DropdownMenuItem<String>(
                        value: l.code,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${l.name} — ${l.region}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            if (l.isFreeTier && !resp.isTightLayout) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: BantuColors.mintSoft,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Grátis',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: BantuColors.forestDeep,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (code) {
                      if (code == null) return;
                      widget.controller.setSelectedLanguage(code);
                      final newLang = MozambicanCorpus.byCode(code);
                      if (widget.controller.direction ==
                          TranslationDirection.localToGlobal) {
                        _inputController.text = newLang.quickExamples.first;
                      }
                      _translateNow();
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // Text Input Label + Voice Microphone button
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      'TEXTO A TRADUZIR',
                      style: theme.textTheme.labelSmall,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton.icon(
                          onPressed: _toggleMicInput,
                          style: TextButton.styleFrom(
                            foregroundColor: _isVoiceListening
                                ? BantuColors.flameRed
                                : (isDark
                                    ? BantuColors.hcAccent
                                    : BantuColors.sunsetOrange),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                          ),
                          icon: Icon(
                            _isVoiceListening
                                ? Icons.stop_circle_rounded
                                : Icons.mic_rounded,
                            size: 18,
                          ),
                          label: Text(
                            _isVoiceListening ? 'A ouvir...' : 'Falar',
                          ),
                        ),
                        if (_inputController.text.isNotEmpty)
                          IconButton(
                            tooltip: 'Limpar texto',
                            iconSize: 18,
                            onPressed: () {
                              _inputController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.clear_rounded),
                          ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _inputController,
                  minLines: 3,
                  maxLines: 5,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: widget.controller.direction ==
                            TranslationDirection.localToGlobal
                        ? 'Escreva ou fale em ${lang.name} (ex: versículo bíblico ou frase)...'
                        : widget.controller.direction ==
                                TranslationDirection.portugueseToLocal
                            ? 'Escreva em Português para traduzir para ${lang.name}...'
                            : 'Write in English to translate into ${lang.name}...',
                  ),
                ),
                const SizedBox(height: 12),

                // Quick 1-tap example chips in the selected Mozambican language
                if (widget.controller.direction ==
                    TranslationDirection.localToGlobal) ...[
                  Text(
                    'Experimente com exemplos reais em ${lang.name}:',
                    style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: lang.quickExamples.map((example) {
                      return ActionChip(
                        label: Text(
                          example.length > 32
                              ? '${example.substring(0, 32)}…'
                              : example,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () {
                          _inputController.text = example;
                          _translateNow();
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                ],

                // Target Language Selector ("TRADUZIR PARA: PT | EN | PT+EN")
                if (widget.controller.direction ==
                    TranslationDirection.localToGlobal) ...[
                  Text(
                    'TRADUZIR PARA',
                    style: theme.textTheme.labelSmall,
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final stacked = constraints.maxWidth < 310 ||
                          (constraints.maxWidth < 360 && resp.textScale >= 1.35);
                      final tiles = [
                        _TargetOptionTile(
                          code: 'PT',
                          label: 'Português',
                          selected: widget.controller.targetMode ==
                              TargetLanguageMode.portuguese,
                          onTap: () => widget.controller
                              .setTargetMode(TargetLanguageMode.portuguese),
                        ),
                        _TargetOptionTile(
                          code: 'EN',
                          label: 'Inglês',
                          selected: widget.controller.targetMode ==
                              TargetLanguageMode.english,
                          onTap: () => widget.controller
                              .setTargetMode(TargetLanguageMode.english),
                        ),
                        _TargetOptionTile(
                          code: 'PT+EN',
                          label: 'Ambos',
                          selected: widget.controller.targetMode ==
                              TargetLanguageMode.both,
                          onTap: () => widget.controller
                              .setTargetMode(TargetLanguageMode.both),
                        ),
                      ];

                      if (stacked) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            tiles[0],
                            const SizedBox(height: 8),
                            tiles[1],
                            const SizedBox(height: 8),
                            tiles[2],
                          ],
                        );
                      }

                      return Row(
                        children: [
                          Expanded(child: tiles[0]),
                          const SizedBox(width: 8),
                          Expanded(child: tiles[1]),
                          const SizedBox(width: 8),
                          Expanded(child: tiles[2]),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                ],

                // Primary Translate CTA Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _translateNow,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text(
                      'Traduzir com Comparação Paralela',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpotlightBanner(
    ThemeData theme,
    bool isDark,
    BantuResponsive resp,
  ) {
    final metricColumn = Column(
      crossAxisAlignment:
          resp.isTightLayout ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        ShaderMask(
          shaderCallback: (bounds) =>
              BantuColors.warmAccentGradient.createShader(bounds),
          child: const Text(
            '20+',
            style: TextStyle(
              color: Colors.white,
              fontSize: 34,
              fontWeight: FontWeight.w900,
              height: 1.0,
            ),
          ),
        ),
        Text(
          resp.isTightLayout ? 'LÍNGUAS NA META' : 'LÍNGUAS\nNA META',
          textAlign: resp.isTightLayout ? TextAlign.left : TextAlign.right,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
          ),
        ),
      ],
    );

    final textColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'A NOSSA DIRECÇÃO',
          style: theme.textTheme.labelSmall?.copyWith(
            color: BantuColors.goldBright,
            letterSpacing: 1.3,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Mais línguas compreendidas.\nMais pessoas incluídas.',
          style: TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w800,
            height: 1.25,
          ),
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(resp.isCompact ? 18 : 24),
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFF10281B), Color(0xFF0A1D12)],
              )
            : BantuColors.deepGreenGradient,
        borderRadius: BorderRadius.circular(26),
        border: isDark
            ? Border.all(color: BantuColors.hcAccent, width: 1.5)
            : null,
      ),
      child: resp.isTightLayout
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                textColumn,
                const SizedBox(height: 16),
                metricColumn,
              ],
            )
          : Row(
              children: [
                Expanded(child: textColumn),
                const SizedBox(width: 14),
                metricColumn,
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resp = BantuResponsive.of(context);
    final lang = widget.controller.selectedLanguage;
    final result = widget.controller.currentResult;
    final twoColumnStudio = resp.width >= 900;

    final inputCard = _buildInputFlowCard(context, theme, isDark, resp, lang);
    final outputCard = (result != null && result.sourceText.isNotEmpty)
        ? _TranslationOutputCard(
            result: result,
            controller: widget.controller,
            onSpeak: _speakWithFeedback,
          )
        : Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: isDark ? BantuColors.hcGreen : BantuColors.borderSubtle,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PRÉVIA DA TRADUÇÃO',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 10),
                Text(
                  'Escreva ou fale uma frase à esquerda para ver a tradução em Português e Inglês com referências bíblicas paralelas.',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          );

    return SingleChildScrollView(
      child: ResponsiveContentFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _EditorialHeroCard(
              controller: widget.controller,
              resp: resp,
              onOpenBible: () => widget.controller.setTab(1),
              onOpenVoice: () => widget.controller.setTab(2),
            ),
            SizedBox(height: resp.isWide ? 26 : 20),

            if (twoColumnStudio)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 5, child: inputCard),
                  const SizedBox(width: 22),
                  Expanded(flex: 5, child: outputCard),
                ],
              )
            else ...[
              inputCard,
              if (result != null && result.sourceText.isNotEmpty) ...[
                const SizedBox(height: 20),
                outputCard,
              ],
            ],

            const SizedBox(height: 24),
            _buildSpotlightBanner(theme, isDark, resp),
          ],
        ),
      ),
    );
  }
}

class _EditorialHeroCard extends StatelessWidget {
  final AppController controller;
  final BantuResponsive resp;
  final VoidCallback onOpenBible;
  final VoidCallback onOpenVoice;

  const _EditorialHeroCard({
    required this.controller,
    required this.resp,
    required this.onOpenBible,
    required this.onOpenVoice,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: BantuColors.sunsetOrange,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'TRADUÇÃO COMPARATIVA POR BÍBLIA & ÁUDIO',
                style: theme.textTheme.labelSmall?.copyWith(
                  letterSpacing: 1.2,
                  color: isDark ? BantuColors.hcAccent : BantuColors.forestRich,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          'Línguas moçambicanas,\nem português e inglês.',
          style: resp.isDesktop
              ? theme.textTheme.displayLarge
              : theme.textTheme.displaySmall?.copyWith(
                  fontSize: resp.isCompact ? 24 : 28,
                ),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Text(
            'Compare livros como a Bíblia em línguas locais com o Português e o Inglês, ouça em áudio e transcreva por voz com total acessibilidade.',
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 15),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            ElevatedButton.icon(
              onPressed: onOpenBible,
              icon: const Icon(Icons.menu_book_rounded, size: 18),
              label: const Text('Bíblia Paralela'),
            ),
            OutlinedButton.icon(
              onPressed: onOpenVoice,
              style: OutlinedButton.styleFrom(
                foregroundColor:
                    isDark ? BantuColors.hcAccent : BantuColors.sunsetOrange,
                side: BorderSide(
                  color: isDark
                      ? BantuColors.hcAccent
                      : BantuColors.sunsetOrange.withValues(alpha: 0.55),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 15,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.graphic_eq_rounded, size: 18),
              label: const Text('Voz & Transcrição'),
            ),
          ],
        ),
      ],
    );
  }
}

class _DirectionPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DirectionPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? BantuColors.hcAccent : BantuColors.forestDeep)
              : (isDark ? const Color(0xFF162C20) : BantuColors.sandSurface),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? Colors.transparent
                : (isDark ? const Color(0xFF3E634D) : BantuColors.borderSubtle),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected
                ? (isDark ? Colors.black : Colors.white)
                : Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _TargetOptionTile extends StatelessWidget {
  final String code;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TargetOptionTile({
    required this.code,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? (isDark
                  ? BantuColors.hcGreen.withValues(alpha: 0.22)
                  : BantuColors.mintSoft)
              : (isDark ? const Color(0xFF0B1810) : BantuColors.creamBackground),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? (isDark ? BantuColors.hcGreen : BantuColors.emeraldVibrant)
                : (isDark ? const Color(0xFF3B5A47) : BantuColors.borderSubtle),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: selected
                    ? (isDark ? BantuColors.hcGreen : BantuColors.forestDeep)
                    : BantuColors.sunsetOrange,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(fontSize: 13.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _TranslationOutputCard extends StatelessWidget {
  final TranslationResult result;
  final AppController controller;
  final Future<void> Function(String text, {bool english}) onSpeak;

  const _TranslationOutputCard({
    required this.result,
    required this.controller,
    required this.onSpeak,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resp = BantuResponsive.of(context);
    final showPt = result.direction == TranslationDirection.localToGlobal &&
        (controller.targetMode == TargetLanguageMode.portuguese ||
            controller.targetMode == TargetLanguageMode.both);
    final showEn = result.direction == TranslationDirection.localToGlobal &&
        (controller.targetMode == TargetLanguageMode.english ||
            controller.targetMode == TargetLanguageMode.both);
    final showLocalOutput =
        result.direction != TranslationDirection.localToGlobal;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isDark
              ? BantuColors.hcGreen
              : BantuColors.emeraldVibrant.withValues(alpha: 0.4),
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.all(resp.isCompact ? 15 : 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  gradient: BantuColors.warmAccentGradient,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${(result.confidence * 100).round()}% alinhado',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                result.methodLabel,
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (showPt) ...[
            _LanguageOutputBlock(
              tag: 'PT • PORTUGUÊS (Referência Base)',
              tagColor:
                  isDark ? BantuColors.hcGreen : BantuColors.forestDeep,
              text: result.portugueseTranslation,
              onSpeak: () =>
                  onSpeak(result.portugueseTranslation, english: false),
              onCopy: () {
                Clipboard.setData(
                  ClipboardData(text: result.portugueseTranslation),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text('Tradução em Português copiada.'),
                  ),
                );
              },
            ),
            if (showEn) const Divider(height: 28),
          ],

          if (showEn) ...[
            _LanguageOutputBlock(
              tag: 'EN • ENGLISH (Pivô via Português)',
              tagColor:
                  isDark ? BantuColors.hcAccent : BantuColors.sunsetOrange,
              text: result.englishTranslation,
              onSpeak: () => onSpeak(result.englishTranslation, english: true),
              onCopy: () {
                Clipboard.setData(
                  ClipboardData(text: result.englishTranslation),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text('English translation copied.'),
                  ),
                );
              },
            ),
          ],

          if (showLocalOutput) ...[
            _LanguageOutputBlock(
              tag:
                  'MZ • ${MozambicanCorpus.byCode(result.languageCode).name.toUpperCase()}',
              tagColor:
                  isDark ? BantuColors.hcGreen : BantuColors.emeraldVibrant,
              text: result.localTranslation,
              onSpeak: () => onSpeak(result.localTranslation, english: false),
              onCopy: () {
                Clipboard.setData(
                  ClipboardData(text: result.localTranslation),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    behavior: SnackBarBehavior.floating,
                    content: Text('Tradução na língua local copiada.'),
                  ),
                );
              },
            ),
          ],

          if (result.phoneticTranscription.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF0C1C13)
                    : BantuColors.creamBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF395944)
                      : BantuColors.borderSubtle,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.record_voice_over_rounded,
                        size: 16,
                        color: isDark
                            ? BantuColors.hcAccent
                            : BantuColors.sunsetOrange,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'TRANSCRIÇÃO FONÉTICA / GUIA DE PRONÚNCIA',
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    result.phoneticTranscription,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontStyle: FontStyle.italic,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (result.matchedWords.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'CORRESPONDÊNCIAS DO CORPUS PARALELO',
              style: theme.textTheme.labelSmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: result.matchedWords.take(8).map((w) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF152C1F)
                        : BantuColors.sandSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${w.localWord} → ${w.portugueseWord} (${w.englishWord})',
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

          if (result.matchedPassage != null) ...[
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () =>
                    controller.openPassageInBible(result.matchedPassage!),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.compare_arrows_rounded),
                label: Text(
                  'Comparar na Bíblia Paralela (${result.matchedPassage!.reference})',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LanguageOutputBlock extends StatelessWidget {
  final String tag;
  final Color tagColor;
  final String text;
  final VoidCallback onSpeak;
  final VoidCallback onCopy;

  const _LanguageOutputBlock({
    required this.tag,
    required this.tagColor,
    required this.text,
    required this.onSpeak,
    required this.onCopy,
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
                tag,
                style: theme.textTheme.labelSmall?.copyWith(color: tagColor),
              ),
            ),
            IconButton(
              tooltip: 'Ouvir em áudio',
              visualDensity: VisualDensity.compact,
              onPressed: onSpeak,
              icon: Icon(Icons.volume_up_rounded, color: tagColor),
            ),
            IconButton(
              tooltip: 'Copiar tradução',
              visualDensity: VisualDensity.compact,
              onPressed: onCopy,
              icon: const Icon(Icons.copy_rounded, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SelectableText(
          text,
          style: theme.textTheme.headlineMedium?.copyWith(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
