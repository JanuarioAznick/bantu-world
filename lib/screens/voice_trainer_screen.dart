import 'package:flutter/material.dart';

import '../data/mozambican_corpus.dart';
import '../models/language_models.dart';
import '../services/app_controller.dart';
import '../services/translation_engine.dart';
import '../theme/bantu_theme.dart';
import '../widgets/bantu_logo.dart';
import '../widgets/responsive_layout.dart';

class _ReadingPrompt {
  final String label;
  final String localText;
  final String portugueseText;
  final String englishText;

  const _ReadingPrompt({
    required this.label,
    required this.localText,
    required this.portugueseText,
    required this.englishText,
  });
}

/// Interactive Voice & Reading Training Studio.
/// Users read Changana (or any Mozambican language) aloud; BantuWorld records
/// the exact acoustic/STT transcription pattern produced by the device's
/// recognizer, saves it persistently, and uses it to decode future speech back
/// into the authentic local language + Portuguese + English.
class VoiceTrainerScreen extends StatefulWidget {
  final AppController controller;

  const VoiceTrainerScreen({super.key, required this.controller});

  @override
  State<VoiceTrainerScreen> createState() => _VoiceTrainerScreenState();
}

class _VoiceTrainerScreenState extends State<VoiceTrainerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  bool _customMode = false;
  int _promptIndex = 0;
  bool _isRecording = false;
  String _statusMessage =
      'Toque no botão abaixo e leia o texto em voz alta na língua local';

  final TextEditingController _capturedHeardCtrl = TextEditingController();
  final TextEditingController _customLocalCtrl = TextEditingController();
  final TextEditingController _customPtCtrl = TextEditingController();
  final TextEditingController _customEnCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _capturedHeardCtrl.dispose();
    _customLocalCtrl.dispose();
    _customPtCtrl.dispose();
    _customEnCtrl.dispose();
    super.dispose();
  }

  List<_ReadingPrompt> _buildPromptsForLanguage(String languageCode) {
    final lang = MozambicanCorpus.byCode(languageCode);
    final List<_ReadingPrompt> prompts = [
      _ReadingPrompt(
        label: 'Saudação Essencial',
        localText: lang.greetingSample,
        portugueseText: lang.greetingPt,
        englishText: lang.greetingEn,
      ),
    ];

    // Add Bible & corpus passages for this language
    for (final p in widget.controller.allPassages
        .where((p) => p.languageCode == languageCode)) {
      prompts.add(
        _ReadingPrompt(
          label: '${p.reference} • ${p.category}',
          localText: p.localText,
          portugueseText: p.portugueseText,
          englishText: p.englishText,
        ),
      );
    }

    // Add key everyday vocabulary words for word-level compositional training
    final lexicon = MozambicanCorpus.baseLexicon[languageCode] ?? const [];
    for (final w in lexicon.take(12)) {
      prompts.add(
        _ReadingPrompt(
          label: 'Palavra-chave (${lang.name})',
          localText: w.localWord,
          portugueseText: w.portugueseWord.split('/').first.trim(),
          englishText: w.englishWord.split('/').first.trim(),
        ),
      );
    }
    return prompts;
  }

  Future<void> _toggleReadingCapture() async {
    final audio = widget.controller.audioService;
    if (_isRecording) {
      await audio.stopListening();
      _pulseController.stop();
      if (mounted) {
        setState(() {
          _isRecording = false;
          _statusMessage = _capturedHeardCtrl.text.trim().isNotEmpty
              ? 'Leitura captada! Toque em "Guardar Padrão" para o aplicativo aprender.'
              : 'Gravação parada. Tente ler novamente mais perto do microfone.';
        });
      }
      return;
    }

    _capturedHeardCtrl.clear();

    // Always listen with Portuguese locale so we capture the exact repeatable
    // approximation the phone's STT produces when the user speaks Changana/local!
    final started = await audio.startListening(
      localeId: 'pt_PT',
      onResult: (words) {
        if (!mounted) return;
        setState(() {
          _capturedHeardCtrl.text = words;
          _statusMessage = 'Microfone ouviu: "$words"';
        });
      },
      onStatusStopped: () {
        if (!mounted) return;
        _pulseController.stop();
        setState(() {
          _isRecording = false;
          if (_capturedHeardCtrl.text.trim().isNotEmpty) {
            _statusMessage =
                'Leitura captada! Confirme abaixo e toque em "Guardar Padrão".';
          }
        });
      },
      onError: (err) {
        if (!mounted) return;
        _pulseController.stop();
        setState(() {
          _isRecording = false;
          _statusMessage =
              'Microfone ($err). Pode digitar como o microfone costuma ouvir ou tentar de novo.';
        });
      },
    );

    if (started) {
      _pulseController.repeat(reverse: true);
      if (mounted) {
        setState(() {
          _isRecording = true;
          _statusMessage = 'A ouvir a sua leitura... Leia naturalmente!';
        });
      }
    } else if (mounted) {
      // Friendly fallback for devices/desktops without native mic
      final prompts =
          _buildPromptsForLanguage(widget.controller.selectedLanguageCode);
      final current = prompts[_promptIndex % prompts.length];
      final targetLocal =
          _customMode ? _customLocalCtrl.text.trim() : current.localText;
      final simulated = _simulateSttApproximation(targetLocal);
      setState(() {
        _capturedHeardCtrl.text = simulated;
        _statusMessage =
            'Microfone nativo indisponível aqui — gerámos uma simulação ("$simulated") para testar o treino.';
      });
    }
  }

  /// Creates a realistic Portuguese-orthography approximation of a Bantu string
  /// so users on desktop/test environments can experience the training workflow.
  String _simulateSttApproximation(String local) {
    if (local.isEmpty) return 'chevane';
    return local
        .toLowerCase()
        .replaceAll('x', 'ch')
        .replaceAll('kw', 'cu')
        .replaceAll('kh', 'qu')
        .replaceAll('rh', 'r')
        .replaceAll('ndz', 'nz')
        .replaceAll(RegExp(r'[^\p{L}\s]', unicode: true), '')
        .trim();
  }

  void _saveCurrentPattern(_ReadingPrompt? guidedPrompt) {
    final heard = _capturedHeardCtrl.text.trim();
    final local =
        _customMode ? _customLocalCtrl.text.trim() : (guidedPrompt?.localText ?? '');
    final pt = _customMode
        ? _customPtCtrl.text.trim()
        : (guidedPrompt?.portugueseText ?? '');
    final en = _customMode
        ? _customEnCtrl.text.trim()
        : (guidedPrompt?.englishText ?? '');

    if (local.isEmpty || pt.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Preencha o texto na língua local e o significado em Português.',
          ),
        ),
      );
      return;
    }

    if (heard.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'Primeiro grave a sua leitura (ou escreva como o microfone captou a sua voz).',
          ),
        ),
      );
      return;
    }

    widget.controller.saveVoiceReadingPattern(
      languageCode: widget.controller.selectedLanguageCode,
      localText: local,
      portugueseText: pt,
      englishText: en,
      heardByMic: heard,
    );

    setState(() {
      _capturedHeardCtrl.clear();
      _statusMessage =
          'Padrão guardado! Pode gravar +1 leitura ou avançar para a próxima frase.';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: BantuColors.forestDeep,
        content: Text(
          'Aprendido! Quando o microfone ouvir "$heard", o BantuWorld reconhecerá "$local".',
        ),
      ),
    );
  }

  void _loadPatternForExtraReading(VoiceReadingPattern pattern) {
    setState(() {
      _customMode = true;
      _customLocalCtrl.text = pattern.localText;
      _customPtCtrl.text = pattern.portugueseText;
      _customEnCtrl.text = pattern.englishText;
      _capturedHeardCtrl.clear();
      _statusMessage =
          'Pronto para gravar mais uma variação de voz para "${pattern.localText}".';
    });
  }

  Widget _buildTrainingStudioCard(
    ThemeData theme,
    bool isDark,
    BantuResponsive resp,
    MozambicanLanguage lang,
    List<_ReadingPrompt> prompts,
    List<VoiceReadingPattern> langPatterns,
  ) {
    final safeIdx = _promptIndex % prompts.length;
    final currentPrompt = prompts[safeIdx];

    // Check if the current guided prompt already has saved voice readings
    VoiceReadingPattern? existingForPrompt;
    for (final p in langPatterns) {
      if (p.localText.toLowerCase() == currentPrompt.localText.toLowerCase()) {
        existingForPrompt = p;
        break;
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark ? BantuColors.hcAccent : BantuColors.borderSubtle,
          width: isDark ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              resp.isCompact ? 16 : 20,
              18,
              resp.isCompact ? 16 : 20,
              12,
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                Text(
                  'SESSÃO DE TREINO • ${lang.name.toUpperCase()}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.2,
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      selected: !_customMode,
                      selectedColor: isDark
                          ? BantuColors.hcAccent
                          : BantuColors.forestDeep,
                      label: Text(
                        'Leitura Guiada',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: !_customMode
                              ? (isDark ? Colors.black : Colors.white)
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      onSelected: (_) => setState(() => _customMode = false),
                    ),
                    ChoiceChip(
                      selected: _customMode,
                      selectedColor: isDark
                          ? BantuColors.hcAccent
                          : BantuColors.sunsetOrange,
                      label: Text(
                        'Palavra / Frase Própria',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _customMode
                              ? (isDark ? Colors.black : Colors.white)
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                      onSelected: (_) => setState(() => _customMode = true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const BantuAccentStrip(height: 3),

          Padding(
            padding: EdgeInsets.all(resp.isCompact ? 16 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!_customMode) ...[
                  // Guided Reading Prompt Card
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: BantuColors.mintSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${currentPrompt.label}  (${safeIdx + 1}/${prompts.length})',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: BantuColors.forestDeep,
                          ),
                        ),
                      ),
                      if (existingForPrompt != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: BantuColors.peachSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '✓ ${existingForPrompt.heardVariants.length} leitura(s) aprendida(s)',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: BantuColors.sunsetOrange,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF0C1C13)
                          : BantuColors.creamBackground,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark
                            ? BantuColors.hcGreen
                            : BantuColors.emeraldVibrant.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'LEIA EM VOZ ALTA (${lang.name.toUpperCase()}):',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: isDark
                                ? BantuColors.hcGreen
                                : BantuColors.emeraldVibrant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SelectableText(
                          currentPrompt.localText,
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontSize: resp.isCompact ? 19 : 22,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Sílabas: ${ParallelTranslationEngine.buildPhoneticGuide(currentPrompt.localText)}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontSize: 12.5,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                        const Divider(height: 20),
                        Text(
                          'PT: ${currentPrompt.portugueseText}',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'EN: ${currentPrompt.englishText}',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _promptIndex =
                                  (_promptIndex - 1 + prompts.length) %
                                      prompts.length;
                              _capturedHeardCtrl.clear();
                            });
                          },
                          icon: const Icon(Icons.arrow_back_rounded, size: 18),
                          label: const Text('Anterior'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            setState(() {
                              _promptIndex =
                                  (_promptIndex + 1) % prompts.length;
                              _capturedHeardCtrl.clear();
                            });
                          },
                          icon:
                              const Icon(Icons.arrow_forward_rounded, size: 18),
                          label: const Text('Próximo'),
                        ),
                      ),
                    ],
                  ),
                ] else ...[
                  // Custom Word / Phrase Training Fields
                  TextField(
                    controller: _customLocalCtrl,
                    decoration: InputDecoration(
                      labelText: 'Palavra ou frase em ${lang.name} *',
                      hintText: 'Ex: Xewani tatana, Ndzi lava mati...',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _customPtCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Significado em Português *',
                      hintText: 'Ex: Olá pai, Quero água...',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _customEnCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Significado em Inglês (Opcional)',
                      hintText: 'Se vazio, traduzimos via Português...',
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // Record Reading Button
                Center(
                  child: Semantics(
                    button: true,
                    label: _isRecording
                        ? 'Parar gravação da leitura'
                        : 'Gravar a minha leitura em voz alta',
                    child: GestureDetector(
                      onTap: _toggleReadingCapture,
                      child: AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, _) {
                          final scale = _isRecording
                              ? 1.0 + (_pulseController.value * 0.14)
                              : 1.0;
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              Transform.scale(
                                scale: scale,
                                child: Container(
                                  width: 106,
                                  height: 106,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: (_isRecording
                                            ? BantuColors.flameRed
                                            : BantuColors.sunsetOrange)
                                        .withValues(alpha: 0.16),
                                  ),
                                ),
                              ),
                              Container(
                                width: 82,
                                height: 82,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: _isRecording
                                      ? BantuColors.warmAccentGradient
                                      : BantuColors.brandGradient,
                                  boxShadow: [
                                    BoxShadow(
                                      color: BantuColors.forestDeep
                                          .withValues(alpha: 0.25),
                                      blurRadius: 16,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  _isRecording
                                      ? Icons.stop_rounded
                                      : Icons.record_voice_over_rounded,
                                  color: Colors.white,
                                  size: 36,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    _statusMessage,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // What the Microphone Captured (raw pattern field)
                Text(
                  'COMO O MICROFONE CAPTOU A SUA LEITURA (PADRÃO ACÚSTICO)',
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _capturedHeardCtrl,
                  minLines: 1,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText:
                        'Toque no microfone acima e leia — o texto captado aparece aqui...',
                    prefixIcon: Icon(Icons.hearing_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _saveCurrentPattern(_customMode ? null : currentPrompt),
                    icon: const Icon(Icons.psychology_alt_rounded),
                    label: const Text(
                      'Guardar Padrão de Leitura',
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

  Widget _buildLearnedPatternsPanel(
    ThemeData theme,
    bool isDark,
    MozambicanLanguage lang,
    List<VoiceReadingPattern> langPatterns,
  ) {
    final totalReadings = langPatterns.fold<int>(
      0,
      (sum, p) => sum + p.heardVariants.length,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            Text(
              'PADRÕES APRENDIDOS EM ${lang.name.toUpperCase()} (${langPatterns.length})',
              style: theme.textTheme.labelSmall,
            ),
            if (totalReadings > 0)
              Text(
                '$totalReadings leituras guardadas',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: BantuColors.emeraldVibrant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        if (langPatterns.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color:
                    isDark ? const Color(0xFF3A5C48) : BantuColors.borderSubtle,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  Icons.school_rounded,
                  size: 40,
                  color: isDark ? BantuColors.hcAccent : BantuColors.sunsetOrange,
                ),
                const SizedBox(height: 10),
                Text(
                  'Ainda sem padrões gravados em ${lang.name}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Leia 2 ou 3 frases/palavras ao lado e guarde como o microfone as ouviu. Depois volte à aba Voz e fale em ${lang.name} — o BantuWorld vai reconhecer automaticamente!',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          )
        else
          ...langPatterns.map((pattern) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isDark
                      ? BantuColors.hcGreen
                      : BantuColors.emeraldVibrant.withValues(alpha: 0.35),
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
                              pattern.localText,
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'PT: ${pattern.portugueseText}${pattern.englishText.isNotEmpty ? " • EN: ${pattern.englishText}" : ""}',
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remover padrão',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => widget.controller
                            .removeVoiceReadingPattern(pattern.id),
                        icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Padrões captados pela sua voz:',
                    style: theme.textTheme.labelSmall,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: pattern.heardVariants.map((variant) {
                      return InputChip(
                        avatar: const Icon(
                          Icons.mic_rounded,
                          size: 15,
                          color: BantuColors.sunsetOrange,
                        ),
                        label: Text(
                          '“$variant”',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onDeleted: () => widget.controller
                            .removeHeardVariant(pattern.id, variant),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _loadPatternForExtraReading(pattern),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text('+1 leitura'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () {
                          final sample = pattern.heardVariants.first;
                          widget.controller.addTranscriptFromVoice(
                            spokenText: sample,
                            languageCode: pattern.languageCode,
                            voiceMode: VoiceInputLanguage.autoDetect,
                          );
                          widget.controller.openOtherService(0);
                        },
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.play_arrow_rounded, size: 16),
                        label: const Text('Testar na Voz'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resp = BantuResponsive.of(context);
    final selectedCode = widget.controller.selectedLanguageCode;
    final lang = widget.controller.selectedLanguage;
    final prompts = _buildPromptsForLanguage(selectedCode);
    final langPatterns =
        widget.controller.trainedPatternsForLanguage(selectedCode);
    final twoColumn = resp.width >= 900;

    return SingleChildScrollView(
      child: ResponsiveContentFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: BantuColors.goldBright,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '04 / TREINO DE LEITURA & VOZ LOCAL',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(letterSpacing: 1.2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Ensine o BantuWorld a entender a sua leitura.',
              style: theme.textTheme.displaySmall?.copyWith(
                fontSize: resp.isCompact ? 22 : 26,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: Text(
                'Quando fala em ${lang.name}, o microfone tenta aproximar o som em Português. Leia aqui em voz alta: guardamos esse padrão acústico e passamos a reconhecer a sua fala automaticamente na transcrição!',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 16),

            // Language selector chips
            if (resp.isWide)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: MozambicanCorpus.languages.map((l) {
                  final selected = l.code == selectedCode;
                  final count =
                      widget.controller.trainedPatternsForLanguage(l.code).length;
                  return ChoiceChip(
                    selected: selected,
                    selectedColor:
                        isDark ? BantuColors.hcAccent : BantuColors.forestDeep,
                    label: Text(
                      count > 0 ? '${l.name} ($count)' : l.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? (isDark ? Colors.black : Colors.white)
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    onSelected: (_) {
                      widget.controller.setSelectedLanguage(l.code);
                      setState(() {
                        _promptIndex = 0;
                        _capturedHeardCtrl.clear();
                      });
                    },
                  );
                }).toList(),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: MozambicanCorpus.languages.map((l) {
                    final selected = l.code == selectedCode;
                    final count = widget.controller
                        .trainedPatternsForLanguage(l.code)
                        .length;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: selected,
                        selectedColor: isDark
                            ? BantuColors.hcAccent
                            : BantuColors.forestDeep,
                        label: Text(
                          count > 0 ? '${l.name} ($count)' : l.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? (isDark ? Colors.black : Colors.white)
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        onSelected: (_) {
                          widget.controller.setSelectedLanguage(l.code);
                          setState(() {
                            _promptIndex = 0;
                            _capturedHeardCtrl.clear();
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            const SizedBox(height: 16),

            if (twoColumn)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: _buildTrainingStudioCard(
                      theme,
                      isDark,
                      resp,
                      lang,
                      prompts,
                      langPatterns,
                    ),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    flex: 5,
                    child: _buildLearnedPatternsPanel(
                      theme,
                      isDark,
                      lang,
                      langPatterns,
                    ),
                  ),
                ],
              )
            else ...[
              _buildTrainingStudioCard(
                theme,
                isDark,
                resp,
                lang,
                prompts,
                langPatterns,
              ),
              const SizedBox(height: 22),
              _buildLearnedPatternsPanel(theme, isDark, lang, langPatterns),
            ],
          ],
        ),
      ),
    );
  }
}
