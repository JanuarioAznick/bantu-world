import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/mozambican_corpus.dart';
import '../models/language_models.dart';
import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import '../widgets/responsive_layout.dart';

/// Accessible Voice, Audio & Live Transcription Studio.
/// Fixes voice recognition reliability with:
/// - Auto-detection across Mozambican languages, Portuguese, and English
/// - Phonetic & fuzzy STT matching (recognizes approximate spellings from Android/iOS STT)
/// - Reliable commit when speech stops or pauses
/// - Live editable transcription bar for quick confirmation/correction
class VoiceStudioScreen extends StatefulWidget {
  final AppController controller;

  const VoiceStudioScreen({super.key, required this.controller});

  @override
  State<VoiceStudioScreen> createState() => _VoiceStudioScreenState();
}

class _VoiceStudioScreenState extends State<VoiceStudioScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  final TextEditingController _capturedCtrl = TextEditingController();

  bool _isRecording = false;
  bool _hasCommittedCurrentSession = false;
  String _livePartialTranscript = '';
  String _statusBanner =
      'Toque no microfone e fale em Português, Inglês ou Língua Local';

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _capturedCtrl.dispose();
    super.dispose();
  }

  void _commitSpokenText(String rawText, {bool isDemo = false}) {
    final text = rawText.trim();
    if (text.isEmpty) return;

    final result = widget.controller.addTranscriptFromVoice(
      spokenText: text,
      languageCode: widget.controller.selectedLanguageCode,
      voiceMode: widget.controller.voiceInputLanguage,
      isDemo: isDemo,
    );

    final matched =
        result.matchedPassage != null || result.matchedWords.isNotEmpty;
    if (mounted) {
      setState(() {
        _statusBanner = matched
            ? 'Encontrado (${(result.confidence * 100).round()}% • ${result.sourceLanguageName})!'
            : 'Voz captada! Pode ajustar uma palavra abaixo ou adicionar o termo na aba Bíblia.';
      });
    }
  }

  void _finalizeSession() {
    if (_hasCommittedCurrentSession) return;
    _hasCommittedCurrentSession = true;
    _pulseController.stop();

    final textToCommit = _livePartialTranscript.trim().isNotEmpty
        ? _livePartialTranscript.trim()
        : _capturedCtrl.text.trim();

    if (mounted) {
      setState(() => _isRecording = false);
    }

    if (textToCommit.isNotEmpty) {
      _commitSpokenText(textToCommit);
      if (mounted) {
        setState(() {
          _livePartialTranscript = '';
        });
      }
    } else if (mounted) {
      setState(() {
        _statusBanner =
            'Não captámos palavras desta vez. Fale mais perto do microfone ou teste os exemplos abaixo.';
      });
    }
  }

  Future<void> _toggleRecording() async {
    final audio = widget.controller.audioService;
    if (_isRecording) {
      await audio.stopListening();
      _finalizeSession();
      return;
    }

    final voiceMode = widget.controller.voiceInputLanguage;
    final localeId = switch (voiceMode) {
      VoiceInputLanguage.english => 'en_US',
      _ => 'pt_PT',
    };

    _hasCommittedCurrentSession = false;
    _livePartialTranscript = '';
    _capturedCtrl.clear();

    final started = await audio.startListening(
      localeId: localeId,
      onResult: (words) {
        if (!mounted) return;
        setState(() {
          _livePartialTranscript = words;
          _capturedCtrl.text = words;
          _statusBanner = 'A ouvir: "$words"';
        });
      },
      onStatusStopped: () {
        if (!mounted) return;
        _finalizeSession();
      },
      onError: (errMsg) {
        if (!mounted) return;
        _pulseController.stop();
        if (_livePartialTranscript.trim().isNotEmpty) {
          _finalizeSession();
        } else {
          setState(() {
            _isRecording = false;
            _statusBanner =
                'Erro de microfone ($errMsg). Verifique a permissão ou escreva/teste abaixo.';
          });
        }
      },
    );

    if (started) {
      _pulseController.repeat(reverse: true);
      if (mounted) {
        setState(() {
          _isRecording = true;
          _statusBanner = 'A ouvir a sua voz... Fale com clareza.';
        });
      }
    } else if (mounted) {
      _runVoiceDemo(MozambicanCorpus.voiceDemoSamples.first);
      setState(() {
        _statusBanner =
            'Microfone nativo indisponível aqui — transcrição de demonstração executada.';
      });
    }
  }

  void _runVoiceDemo(Map<String, String> sample) {
    final code =
        sample['languageCode'] ?? widget.controller.selectedLanguageCode;
    final text = sample['text'] ?? '';
    widget.controller.setSelectedLanguage(code);
    _capturedCtrl.text = text;
    widget.controller.addTranscriptFromVoice(
      spokenText: text,
      languageCode: code,
      voiceMode: VoiceInputLanguage.autoDetect,
      isDemo: true,
    );
    setState(() {
      _statusBanner =
          'Áudio transcrito e traduzido com detecção automática!';
    });
  }

  Widget _buildMicStudioPanel(
    ThemeData theme,
    bool isDark,
    BantuResponsive resp,
    MozambicanLanguage lang,
  ) {
    final voiceMode = widget.controller.voiceInputLanguage;

    final targetDropdown = DropdownButtonFormField<TargetLanguageMode>(
      initialValue: widget.controller.targetMode,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Saída da transcrição',
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
      items: const [
        DropdownMenuItem(
          value: TargetLanguageMode.portuguese,
          child: Text('PT • Português', overflow: TextOverflow.ellipsis),
        ),
        DropdownMenuItem(
          value: TargetLanguageMode.english,
          child: Text('EN • Inglês', overflow: TextOverflow.ellipsis),
        ),
        DropdownMenuItem(
          value: TargetLanguageMode.both,
          child: Text('PT + EN (Bilíngue)', overflow: TextOverflow.ellipsis),
        ),
      ],
      onChanged: (mode) {
        if (mode != null) {
          widget.controller.setTargetMode(mode);
        }
      },
    );

    final autoAudioControl = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Auto-Áudio', style: theme.textTheme.labelSmall),
        const SizedBox(width: 6),
        Switch.adaptive(
          value: widget.controller.autoReadTranslations,
          activeTrackColor: BantuColors.emeraldVibrant,
          onChanged: widget.controller.setAutoReadTranslations,
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(resp.isCompact ? 16 : 22),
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
              // Spoken Input Language Selector ("ESTOU A FALAR EM:")
              Text(
                'ESTOU A FALAR EM',
                style: theme.textTheme.labelSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    selected: voiceMode == VoiceInputLanguage.autoDetect,
                    selectedColor:
                        isDark ? BantuColors.hcAccent : BantuColors.forestDeep,
                    label: Text(
                      'Auto (Detectar)',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: voiceMode == VoiceInputLanguage.autoDetect
                            ? (isDark ? Colors.black : Colors.white)
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    onSelected: (_) => widget.controller
                        .setVoiceInputLanguage(VoiceInputLanguage.autoDetect),
                  ),
                  ChoiceChip(
                    selected: voiceMode == VoiceInputLanguage.portuguese,
                    selectedColor:
                        isDark ? BantuColors.hcAccent : BantuColors.forestDeep,
                    label: Text(
                      'Português',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: voiceMode == VoiceInputLanguage.portuguese
                            ? (isDark ? Colors.black : Colors.white)
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    onSelected: (_) => widget.controller
                        .setVoiceInputLanguage(VoiceInputLanguage.portuguese),
                  ),
                  ChoiceChip(
                    selected: voiceMode == VoiceInputLanguage.english,
                    selectedColor:
                        isDark ? BantuColors.hcAccent : BantuColors.forestDeep,
                    label: Text(
                      'English',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: voiceMode == VoiceInputLanguage.english
                            ? (isDark ? Colors.black : Colors.white)
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    onSelected: (_) => widget.controller
                        .setVoiceInputLanguage(VoiceInputLanguage.english),
                  ),
                  ChoiceChip(
                    selected: voiceMode == VoiceInputLanguage.localLanguage,
                    selectedColor:
                        isDark ? BantuColors.hcAccent : BantuColors.forestDeep,
                    label: Text(
                      lang.name,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: voiceMode == VoiceInputLanguage.localLanguage
                            ? (isDark ? Colors.black : Colors.white)
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    onSelected: (_) => widget.controller.setVoiceInputLanguage(
                      VoiceInputLanguage.localLanguage,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              if (resp.isTightLayout) ...[
                targetDropdown,
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: autoAudioControl,
                ),
              ] else
                Row(
                  children: [
                    Expanded(child: targetDropdown),
                    const SizedBox(width: 12),
                    autoAudioControl,
                  ],
                ),
              const SizedBox(height: 22),

              // Animated Giant Accessible Microphone Button
              Center(
                child: Semantics(
                  button: true,
                  label: _isRecording
                      ? 'Parar gravação de voz'
                      : 'Iniciar gravação de voz para transcrição',
                  child: GestureDetector(
                    onTap: _toggleRecording,
                    child: AnimatedBuilder(
                      animation: _pulseController,
                      builder: (context, child) {
                        final scale = _isRecording
                            ? 1.0 + (_pulseController.value * 0.14)
                            : 1.0;
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            Transform.scale(
                              scale: scale,
                              child: Container(
                                width: 118,
                                height: 118,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: (_isRecording
                                          ? BantuColors.flameRed
                                          : BantuColors.emeraldVibrant)
                                      .withValues(alpha: 0.16),
                                ),
                              ),
                            ),
                            Container(
                              width: 90,
                              height: 90,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: _isRecording
                                    ? BantuColors.warmAccentGradient
                                    : BantuColors.brandGradient,
                                boxShadow: [
                                  BoxShadow(
                                    color: (_isRecording
                                            ? BantuColors.flameRed
                                            : BantuColors.emeraldVibrant)
                                        .withValues(alpha: 0.35),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Icon(
                                _isRecording
                                    ? Icons.stop_rounded
                                    : Icons.mic_rounded,
                                color: Colors.white,
                                size: 40,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  _statusBanner,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  'Língua moçambicana alvo: ${lang.name} (${lang.region})',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: 16),

              // Editable Captured Speech Field (lets user confirm/fix STT output or test directly)
              Text(
                'TEXTO CAPTADO PELA VOZ (PODE AJUSTAR OU CONFIRMAR)',
                style: theme.textTheme.labelSmall,
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _capturedCtrl,
                      minLines: 1,
                      maxLines: 3,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (val) => _commitSpokenText(val),
                      decoration: const InputDecoration(
                        hintText:
                            'Ex: "Olá, obrigado", "Deus amou o mundo" ou "Xewani"...',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () => _commitSpokenText(_capturedCtrl.text),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                    child: const Icon(Icons.send_rounded, size: 18),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'TESTE RÁPIDO DE TRANSCRIÇÃO POR ÁUDIO',
          style: theme.textTheme.labelSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: MozambicanCorpus.voiceDemoSamples.map((sample) {
            return ActionChip(
              avatar: const Icon(
                Icons.play_circle_fill_rounded,
                size: 18,
                color: BantuColors.sunsetOrange,
              ),
              label: Text(sample['label'] ?? ''),
              onPressed: () => _runVoiceDemo(sample),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTranscriptHistoryPanel(
    ThemeData theme,
    bool isDark,
    List<TranscriptEntry> transcripts,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Text(
              'HISTÓRICO DE TRANSCRIÇÕES (${transcripts.length})',
              style: theme.textTheme.labelSmall,
            ),
            if (transcripts.isNotEmpty)
              TextButton(
                onPressed: widget.controller.clearTranscripts,
                child: const Text('Limpar'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (transcripts.isEmpty)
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
                  Icons.subtitles_rounded,
                  size: 38,
                  color: isDark ? BantuColors.hcAccent : BantuColors.forestRich,
                ),
                const SizedBox(height: 10),
                Text(
                  'As suas transcrições aparecerão aqui',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Fale palavras como "Bom dia", "Obrigado", "Deus é amor", "O Senhor é meu pastor" ou "Xewani" para ver a transcrição nas três línguas.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          )
        else
          ...transcripts.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _TranscriptCard(
                entry: entry,
                controller: widget.controller,
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resp = BantuResponsive.of(context);
    final lang = widget.controller.selectedLanguage;
    final transcripts = widget.controller.transcripts;
    final twoColumn = resp.width >= 880;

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
                    color: BantuColors.sunsetOrange,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '03 / ESTÚDIO DE VOZ & TRANSCRIÇÃO',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(letterSpacing: 1.2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Fale, ouça e transcreva para o idioma escolhido.',
              style: theme.textTheme.displaySmall?.copyWith(
                fontSize: resp.isCompact ? 22 : 26,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: Text(
                'Detecção inteligente de voz com aproximação fonética: fale em Português, Inglês ou Língua Moçambicana e obtenha a tradução imediata com áudio.',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 12),

            // Quick Callout to Voice & Reading Trainer for local languages
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(resp.isCompact ? 12 : 14),
              decoration: BoxDecoration(
                color: isDark
                    ? BantuColors.hcAccent.withValues(alpha: 0.14)
                    : BantuColors.peachSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark
                      ? BantuColors.hcAccent
                      : BantuColors.sunsetOrange.withValues(alpha: 0.35),
                ),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.school_rounded,
                        size: 20,
                        color: isDark
                            ? BantuColors.hcAccent
                            : BantuColors.sunsetOrange,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Fala em ${lang.name}? Treine a sua leitura (${widget.controller.trainedPatternsForLanguage(lang.code).length} padrões guardados)',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  FilledButton.tonalIcon(
                    onPressed: () => widget.controller.setTab(3),
                    icon: const Icon(Icons.record_voice_over_rounded, size: 17),
                    label: const Text('Treinar Voz'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            if (twoColumn)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: _buildMicStudioPanel(theme, isDark, resp, lang),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    flex: 5,
                    child: _buildTranscriptHistoryPanel(
                      theme,
                      isDark,
                      transcripts,
                    ),
                  ),
                ],
              )
            else ...[
              _buildMicStudioPanel(theme, isDark, resp, lang),
              const SizedBox(height: 22),
              _buildTranscriptHistoryPanel(theme, isDark, transcripts),
            ],
          ],
        ),
      ),
    );
  }
}

class _TranscriptCard extends StatelessWidget {
  final TranscriptEntry entry;
  final AppController controller;

  const _TranscriptCard({
    required this.entry,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final showPt = controller.targetMode != TargetLanguageMode.english;
    final showEn = controller.targetMode != TargetLanguageMode.portuguese;
    final localLangName = MozambicanCorpus.byCode(entry.languageCode).name;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? BantuColors.hcGreen : BantuColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: BantuColors.mintSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'Detectado: ${entry.inputLanguageLabel}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: BantuColors.forestDeep,
                        ),
                      ),
                    ),
                    if (entry.usedTrainedPattern)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          gradient: BantuColors.warmAccentGradient,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          '✨ Padrão Treinado',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    if (entry.isDemo)
                      const Text(
                        'DEMO',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: BantuColors.sunsetOrange,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Copiar transcrição',
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  final combined =
                      'Voz: ${entry.spokenText}\n$localLangName: ${entry.localText}\nPT: ${entry.portugueseText}\nEN: ${entry.englishText}';
                  Clipboard.setData(ClipboardData(text: combined));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text('Transcrição copiada.'),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '“${entry.spokenText}”',
            style: theme.textTheme.titleMedium?.copyWith(
              fontStyle: FontStyle.italic,
            ),
          ),
          const Divider(height: 18),

          // Always show Mozambican Local Language line
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'MZ • ${localLangName.toUpperCase()}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isDark
                            ? BantuColors.hcGreen
                            : BantuColors.emeraldVibrant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(entry.localText, style: theme.textTheme.bodyLarge),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ouvir $localLangName',
                visualDensity: VisualDensity.compact,
                onPressed: () => controller.speakText(entry.localText),
                icon: const Icon(
                  Icons.volume_up_rounded,
                  color: BantuColors.emeraldVibrant,
                ),
              ),
            ],
          ),

          if (showPt) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PT • PORTUGUÊS',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark
                              ? BantuColors.hcGreen
                              : BantuColors.forestDeep,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(entry.portugueseText,
                          style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Ouvir em Português',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => controller.speakText(entry.portugueseText),
                  icon: const Icon(
                    Icons.volume_up_rounded,
                    color: BantuColors.forestDeep,
                  ),
                ),
              ],
            ),
          ],

          if (showEn) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'EN • ENGLISH',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: isDark
                              ? BantuColors.hcAccent
                              : BantuColors.sunsetOrange,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(entry.englishText, style: theme.textTheme.bodyLarge),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Listen in English',
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      controller.speakText(entry.englishText, english: true),
                  icon: const Icon(
                    Icons.volume_up_rounded,
                    color: BantuColors.sunsetOrange,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
