import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/mozambican_corpus.dart';
import '../models/language_models.dart';
import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import '../widgets/bantu_logo.dart';
import '../widgets/responsive_layout.dart';

enum _SeminarRole { boothSpeaker, attendeeStage }

/// Interactive Simultaneous Conference, Seminar & Meeting Voice Interpreter.
/// - Interactive Dual-Channel Router: Speaker can choose Auto-Detect OR lock
///   their exact language; Listener independently picks any target channel
///   (PT, EN, PT+EN, or any of the 10 Mozambican languages) with instant live
///   re-translation on channel switch!
/// - 1-Tap Swap (Orador ⇄ Ouvinte) for live Q&A / Perguntas & Respostas
/// - Animated Live Audio Waveform + Stage Teleprompter + Full-Screen Projection
///   with interactive channel switcher inside full screen.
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

  _SeminarRole _role = _SeminarRole.boothSpeaker;
  bool _sessionActive = false;
  bool _isMicListening = false;
  bool _isDemoStreaming = false;
  bool _hasCommittedChunk = false;

  int _elapsedSeconds = 0;
  Timer? _clockTimer;
  Timer? _restartMicTimer;
  Timer? _demoStreamTimer;
  int _demoStepIndex = 0;

  String _livePartialTranscript = '';
  String _lastSourceSpoken = '';
  String _activeSpeakerLabel = 'Orador Principal';
  TranslationResult? _livePreview;
  String _statusBanner =
      'Escolha o canal do Orador e do Ouvinte e inicie a tradução simultânea ao vivo';

  static const List<Map<String, String>> _seminarDemoScript = [
    {
      'speaker': 'Orador Maputo',
      'chipLabel': 'Xichangana',
      'text': 'Xewani! Ndza khensa ngopfu hi rirhandzu ra wena',
    },
    {
      'speaker': 'Oradora Nampula',
      'chipLabel': 'Emakhuwa',
      'text': 'Muluku oophenta olumwenku vanceene',
    },
    {
      'speaker': 'Orador Beira',
      'chipLabel': 'Cisena',
      'text': 'Moni! Ndinapereka takhuta kakamwe',
    },
    {
      'speaker': 'Moderadora PT',
      'chipLabel': 'Português',
      'text': 'Bom dia, muito obrigado pela paz e amizade neste seminário',
    },
    {
      'speaker': 'Convidado EN',
      'chipLabel': 'English',
      'text': 'Hello thank you for peace and love',
    },
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _restartMicTimer?.cancel();
    _demoStreamTimer?.cancel();
    _pulseController.dispose();
    _capturedCtrl.dispose();
    super.dispose();
  }

  String get _formattedClock {
    final hrs = (_elapsedSeconds ~/ 3600).toString().padLeft(2, '0');
    final mins = ((_elapsedSeconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (_elapsedSeconds % 60).toString().padLeft(2, '0');
    return '$hrs:$mins:$secs';
  }

  void _startClock() {
    _clockTimer?.cancel();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsedSeconds++);
    });
  }

  void _stopClock() {
    _clockTimer?.cancel();
    _clockTimer = null;
  }

  /// Re-evaluates the currently active spoken text immediately whenever the
  /// speaker or listener switches language channels!
  void _recomputeLivePreview({bool speakOnSwitch = false}) {
    final source = _capturedCtrl.text.trim().isNotEmpty
        ? _capturedCtrl.text.trim()
        : _lastSourceSpoken.trim();
    if (source.isEmpty) return;

    final preview = widget.controller.previewRealtimeInterpretation(source);
    setState(() {
      _livePreview = preview;
      final targetName = _targetDisplayName(widget.controller.realtimeTargetCode);
      final srcName = preview.perceivedLanguage?.detectedName ??
          preview.sourceLanguageName;
      _statusBanner = 'Canal actualizado: $srcName → $targetName em tempo real';
    });

    if (speakOnSwitch && widget.controller.autoReadTranslations) {
      _speakForTarget(preview, widget.controller.realtimeTargetCode);
    }
  }

  void _speakForTarget(TranslationResult result, String targetCode) {
    if (targetCode == 'en') {
      widget.controller.speakText(result.englishTranslation, english: true);
    } else if (targetCode == 'pt' || targetCode == 'pt_en') {
      widget.controller.speakText(result.portugueseTranslation, english: false);
    } else {
      widget.controller.speakText(result.localTranslation, english: false);
    }
  }

  void _updateLivePreview(String text) {
    final clean = text.trim();
    if (clean.isEmpty) {
      setState(() => _livePreview = null);
      return;
    }
    _lastSourceSpoken = clean;
    final preview = widget.controller.previewRealtimeInterpretation(clean);
    setState(() => _livePreview = preview);
  }

  void _commitSpokenSegment(
    String rawText, {
    String? speaker,
    bool isDemo = false,
  }) {
    final text = rawText.trim();
    if (text.isEmpty) return;
    _lastSourceSpoken = text;

    final result = widget.controller.addTranscriptFromVoice(
      spokenText: text,
      languageCode: widget.controller.selectedLanguageCode,
      realtimeTargetOverride: widget.controller.realtimeTargetCode,
      elapsedLabel: _formattedClock,
      speakerTag: speaker ?? _activeSpeakerLabel,
      isDemo: isDemo,
    );

    final detected =
        result.perceivedLanguage?.detectedName ?? result.sourceLanguageName;
    final confPct =
        ((result.perceivedLanguage?.confidence ?? result.confidence) * 100)
            .round();
    final targetName = _targetDisplayName(widget.controller.realtimeTargetCode);

    if (mounted) {
      setState(() {
        _livePreview = result;
        _activeSpeakerLabel = speaker ?? _activeSpeakerLabel;
        _statusBanner =
            'AO VIVO • $detected ($confPct%) → $targetName';
      });
    }
  }

  Future<void> _startMicListenCycle() async {
    if (!_sessionActive || !mounted) return;
    final audio = widget.controller.audioService;
    _hasCommittedChunk = false;
    _livePartialTranscript = '';

    final speakerCode = widget.controller.realtimeSpeakerCode;
    final localeId = speakerCode == 'en' ? 'en_US' : 'pt_PT';

    final started = await audio.startListening(
      localeId: localeId,
      onResult: (words) {
        if (!mounted) return;
        _lastSourceSpoken = words;
        final preview = widget.controller.previewRealtimeInterpretation(words);
        final detectedName =
            preview.perceivedLanguage?.detectedName ?? preview.sourceLanguageName;
        setState(() {
          _livePartialTranscript = words;
          _capturedCtrl.text = words;
          _livePreview = preview;
          _statusBanner = 'AO VIVO ($detectedName): “$words”';
        });
      },
      onStatusStopped: () {
        if (!mounted) return;
        _handleMicCycleEnded();
      },
      onError: (errMsg) {
        if (!mounted) return;
        if (_livePartialTranscript.trim().isNotEmpty) {
          _handleMicCycleEnded();
        } else if (_sessionActive) {
          _restartMicTimer?.cancel();
          _restartMicTimer = Timer(const Duration(milliseconds: 700), () {
            if (_sessionActive && mounted) _startMicListenCycle();
          });
        }
      },
    );

    if (started && mounted) {
      setState(() => _isMicListening = true);
    } else if (mounted) {
      setState(() => _isMicListening = false);
      _startSeminarDemoStream(
        reason:
            'Microfone nativo indisponível aqui — iniciámos a simulação de seminário ao vivo.',
      );
    }
  }

  void _handleMicCycleEnded() {
    if (_hasCommittedChunk) return;
    _hasCommittedChunk = true;

    final captured = _livePartialTranscript.trim();
    if (mounted) setState(() => _isMicListening = false);

    if (captured.isNotEmpty) {
      _commitSpokenSegment(captured, speaker: _activeSpeakerLabel);
      _livePartialTranscript = '';
      _capturedCtrl.clear();
    }

    if (_sessionActive && mounted) {
      _restartMicTimer?.cancel();
      _restartMicTimer = Timer(const Duration(milliseconds: 380), () {
        if (_sessionActive && mounted) _startMicListenCycle();
      });
    }
  }

  Future<void> _toggleLiveSeminarSession() async {
    if (_sessionActive) {
      await _stopAllLiveActivity();
      return;
    }

    _demoStreamTimer?.cancel();
    setState(() {
      _sessionActive = true;
      _isDemoStreaming = false;
      _statusBanner =
          'AO VIVO • A escutar o orador e traduzir no canal escolhido...';
    });
    _pulseController.repeat(reverse: true);
    _startClock();
    await _startMicListenCycle();
  }

  Future<void> _stopAllLiveActivity() async {
    _restartMicTimer?.cancel();
    _demoStreamTimer?.cancel();
    _stopClock();
    _pulseController.stop();
    await widget.controller.audioService.stopListening();

    if (_livePartialTranscript.trim().isNotEmpty) {
      _commitSpokenSegment(_livePartialTranscript.trim());
    }

    if (mounted) {
      setState(() {
        _sessionActive = false;
        _isMicListening = false;
        _isDemoStreaming = false;
        _livePartialTranscript = '';
        _statusBanner =
            'Sessão em pausa. Pode alternar canais, exportar a acta ou retomar.';
      });
    }
  }

  void _startSeminarDemoStream({String? reason}) {
    _restartMicTimer?.cancel();
    _demoStreamTimer?.cancel();
    _demoStepIndex = 0;

    // Ensure Auto-Detect is enabled during the 5-language demo so it detects all 5 speakers!
    widget.controller.setRealtimeSpeakerCode('auto');

    setState(() {
      _sessionActive = true;
      _isDemoStreaming = true;
      _statusBanner = reason ??
          'AO VIVO (Demo de Seminário) • Alternando oradores em 5 idiomas...';
    });
    _pulseController.repeat(reverse: true);
    _startClock();

    void emitNextLine() {
      if (!mounted || !_isDemoStreaming) return;
      final item =
          _seminarDemoScript[_demoStepIndex % _seminarDemoScript.length];
      _demoStepIndex++;
      _capturedCtrl.text = item['text'] ?? '';
      _commitSpokenSegment(
        item['text'] ?? '',
        speaker: item['speaker'],
        isDemo: true,
      );
      if (_demoStepIndex >= _seminarDemoScript.length) {
        _demoStreamTimer?.cancel();
        if (mounted) {
          setState(() {
            _isDemoStreaming = false;
            _sessionActive = false;
            _statusBanner =
                'Demonstração concluída! Experimente trocar o Canal do Ouvinte acima para ver a re-tradução instantânea.';
          });
          _stopClock();
          _pulseController.stop();
        }
      }
    }

    emitNextLine();
    _demoStreamTimer = Timer.periodic(
      const Duration(milliseconds: 2400),
      (_) => emitNextLine(),
    );
  }

  void _handleChannelSwap() {
    widget.controller.swapRealtimeChannels(
      lastDetectedSpeakerCode: _livePreview?.perceivedLanguage?.detectedCode,
    );
    _recomputeLivePreview(speakOnSwitch: true);
  }

  void _selectListenerChannel(String code, {bool speakOnSwitch = true}) {
    widget.controller.setRealtimeTargetCode(code);
    _recomputeLivePreview(speakOnSwitch: speakOnSwitch);
  }

  void _selectSpeakerLanguage(String code) {
    widget.controller.setRealtimeSpeakerCode(code);
    _recomputeLivePreview();
  }

  void _editSeminarTitleDialog() {
    final titleCtrl =
        TextEditingController(text: widget.controller.seminarTitle);
    showResponsiveModal<void>(
      context: context,
      maxDialogWidth: 460,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final resp = BantuResponsive.of(ctx);
        return Padding(
          padding: EdgeInsets.only(
            bottom: resp.isWide ? 0 : MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: resp.isWide
                  ? BorderRadius.circular(24)
                  : const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.all(20),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Nome do Seminário / Reunião',
                      style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Título da Sessão',
                      hintText: 'Ex: Conferência Anual de Maputo',
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        widget.controller.setSeminarTitle(titleCtrl.text);
                        Navigator.of(ctx).pop();
                      },
                      child: const Text('Guardar Título'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openFullScreenStageProjection() {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.94),
      builder: (ctx) {
        return Dialog.fullscreen(
          backgroundColor: const Color(0xFF07160D),
          child: StatefulBuilder(
            builder: (ctx, setDialogState) {
              return AnimatedBuilder(
                animation: widget.controller,
                builder: (ctx, _) {
                  final targetCode = widget.controller.realtimeTargetCode;
                  final targetName = _targetDisplayName(targetCode);
                  final recent = widget.controller.transcripts.take(3).toList();
                  final latest = _livePreview;

                  return SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Top Stage Header
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const BantuLogoBadge(
                                    size: 34,
                                    showWordmark: true,
                                    lightOnDark: true,
                                  ),
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _sessionActive
                                          ? BantuColors.flameRed
                                          : BantuColors.forestRich,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      _sessionActive
                                          ? '● AO VIVO • $_formattedClock'
                                          : 'ECRÃ DE PALCO',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Ouvir nos auscultadores',
                                    onPressed: () {
                                      widget.controller
                                          .setAutoReadTranslations(
                                        !widget.controller.autoReadTranslations,
                                      );
                                    },
                                    icon: Icon(
                                      widget.controller.autoReadTranslations
                                          ? Icons.volume_up_rounded
                                          : Icons.volume_off_rounded,
                                      color:
                                          widget.controller.autoReadTranslations
                                              ? BantuColors.emeraldVibrant
                                              : Colors.white60,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Diminuir legenda',
                                    onPressed: () =>
                                        widget.controller.setCaptionFontSize(
                                      widget.controller.captionFontSize - 2,
                                    ),
                                    icon: const Icon(
                                      Icons.text_decrease_rounded,
                                      color: Colors.white,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Aumentar legenda',
                                    onPressed: () =>
                                        widget.controller.setCaptionFontSize(
                                      widget.controller.captionFontSize + 2,
                                    ),
                                    icon: const Icon(
                                      Icons.text_increase_rounded,
                                      color: Colors.white,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Sair da projecção',
                                    onPressed: () => Navigator.of(ctx).pop(),
                                    icon: const Icon(
                                      Icons.close_fullscreen_rounded,
                                      color: BantuColors.goldBright,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          const BantuAccentStrip(height: 3),
                          const SizedBox(height: 12),

                          // LIVE Interactive Channel Switcher INSIDE Full-Screen!
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                const Text(
                                  'CANAL: ',
                                  style: TextStyle(
                                    color: BantuColors.goldBright,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                ..._listenerQuickChannels.map((ch) {
                                  final selected = targetCode == ch.$1;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: ChoiceChip(
                                      selected: selected,
                                      selectedColor: BantuColors.sunsetOrange,
                                      backgroundColor:
                                          Colors.white.withValues(alpha: 0.12),
                                      label: Text(
                                        ch.$2,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                        ),
                                      ),
                                      onSelected: (_) {
                                        _selectListenerChannel(ch.$1);
                                        setDialogState(() {});
                                      },
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            '${widget.controller.seminarTitle}  •  Sala ${widget.controller.seminarRoomCode}  •  $targetName',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Scrolling Stage Captions Centerpiece
                          Expanded(
                            child: SingleChildScrollView(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (recent.length > 1)
                                    ...recent.skip(1).toList().reversed.map(
                                          (entry) => Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 16),
                                            child: Text(
                                              _entryTextForChannel(
                                                  entry, targetCode),
                                              style: TextStyle(
                                                color: Colors.white54,
                                                fontSize: (widget.controller
                                                            .captionFontSize -
                                                        4)
                                                    .clamp(14.0, 28.0),
                                                height: 1.35,
                                              ),
                                            ),
                                          ),
                                        ),
                                  if (latest != null &&
                                      latest.sourceText.isNotEmpty) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: BantuColors.emeraldVibrant
                                            .withValues(alpha: 0.25),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        'ORADOR (${latest.perceivedLanguage?.detectedName ?? latest.sourceLanguageName}): “${latest.sourceText}”',
                                        style: const TextStyle(
                                          color: BantuColors.goldBright,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _primaryTranslatedText(
                                          latest, targetCode),
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize:
                                            widget.controller.captionFontSize +
                                                4,
                                        fontWeight: FontWeight.w800,
                                        height: 1.32,
                                      ),
                                    ),
                                  ] else
                                    Text(
                                      'A aguardar a fala do orador...\nAs legendas traduzidas em tempo real aparecerão aqui em formato de palco.',
                                      style: TextStyle(
                                        color: Colors.white70,
                                        fontSize:
                                            widget.controller.captionFontSize,
                                        height: 1.4,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  List<(String, String)> get _listenerQuickChannels => [
        ('pt_en', 'PT + EN'),
        ('pt', 'Português'),
        ('en', 'English'),
        ...MozambicanCorpus.languages.map((l) => (l.code, l.name)),
      ];

  String _speakerDisplayName(String code) {
    switch (code) {
      case 'auto':
        return 'Auto-Detectar';
      case 'pt':
        return 'Português';
      case 'en':
        return 'English';
      default:
        return MozambicanCorpus.byCode(code).name;
    }
  }

  String _targetDisplayName(String code) {
    switch (code) {
      case 'pt_en':
        return 'Português & Inglês';
      case 'pt':
        return 'Português';
      case 'en':
        return 'English';
      default:
        return MozambicanCorpus.byCode(code).name;
    }
  }

  String _primaryTranslatedText(TranslationResult result, String targetCode) {
    switch (targetCode) {
      case 'pt':
        return result.portugueseTranslation;
      case 'en':
        return result.englishTranslation;
      case 'pt_en':
        return '${result.portugueseTranslation}\nEN: ${result.englishTranslation}';
      default:
        return result.localTranslation;
    }
  }

  String _entryTextForChannel(TranscriptEntry entry, String targetCode) {
    switch (targetCode) {
      case 'pt':
        return entry.portugueseText;
      case 'en':
        return entry.englishText;
      case 'pt_en':
        return '${entry.portugueseText}  |  ${entry.englishText}';
      default:
        return entry.localText;
    }
  }

  Widget _buildSeminarSessionHeader(
    ThemeData theme,
    bool isDark,
    BantuResponsive resp,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(resp.isCompact ? 14 : 18),
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFF0E2216), Color(0xFF08140D)],
              )
            : BantuColors.deepGreenGradient,
        borderRadius: BorderRadius.circular(24),
        border: isDark
            ? Border.all(color: BantuColors.hcAccent, width: 1.5)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _sessionActive
                      ? BantuColors.flameRed
                      : Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _sessionActive
                          ? Icons.radio_button_checked_rounded
                          : Icons.sensors_rounded,
                      size: 13,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        _sessionActive
                            ? 'AO VIVO • $_formattedClock'
                            : 'PRONTO • $_formattedClock',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  Clipboard.setData(
                    ClipboardData(text: widget.controller.seminarRoomCode),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text(
                        'Código da sala ${widget.controller.seminarRoomCode} copiado.',
                      ),
                    ),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: BantuColors.goldBright.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    'Sala ${widget.controller.seminarRoomCode}',
                    style: const TextStyle(
                      color: BantuColors.goldBright,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Modo Projecção em Ecrã Inteiro',
                visualDensity: VisualDensity.compact,
                onPressed: _openFullScreenStageProjection,
                icon: const Icon(
                  Icons.open_in_full_rounded,
                  color: BantuColors.goldBright,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.controller.seminarTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Editar nome do seminário',
                visualDensity: VisualDensity.compact,
                onPressed: _editSeminarTitleDialog,
                icon: const Icon(
                  Icons.edit_rounded,
                  size: 18,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                selected: _role == _SeminarRole.boothSpeaker,
                selectedColor: BantuColors.sunsetOrange,
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                label: const Text(
                  '🎙️ Cabine / Orador',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                onSelected: (_) =>
                    setState(() => _role = _SeminarRole.boothSpeaker),
              ),
              ChoiceChip(
                selected: _role == _SeminarRole.attendeeStage,
                selectedColor: BantuColors.emeraldVibrant,
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                label: const Text(
                  '🎧 Ouvinte / Ecrã de Palco',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                onSelected: (_) =>
                    setState(() => _role = _SeminarRole.attendeeStage),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Interactive Dual-Channel Router Card:
  /// Speaker chooses Auto-Detect OR specific language <-> 1-tap Swap <->
  /// Listener chooses ANY output language via dropdown OR instant channel chips!
  Widget _buildInteractiveDualChannelRouter(
    ThemeData theme,
    bool isDark,
    BantuResponsive resp,
  ) {
    final speakerCode = widget.controller.realtimeSpeakerCode;
    final targetCode = widget.controller.realtimeTargetCode;

    final speakerDropdown = DropdownButtonFormField<String>(
      initialValue: speakerCode,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: '🎙️ Idioma do Orador (Entrada)',
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      ),
      items: [
        const DropdownMenuItem(
          value: 'auto',
          child: Text(
            '✨ Auto-Detectar (Percepção)',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const DropdownMenuItem(
          value: 'pt',
          child: Text('PT • Português', overflow: TextOverflow.ellipsis),
        ),
        const DropdownMenuItem(
          value: 'en',
          child: Text('EN • English', overflow: TextOverflow.ellipsis),
        ),
        ...MozambicanCorpus.languages.map(
          (l) => DropdownMenuItem(
            value: l.code,
            child: Text(
              'MZ • ${l.name} (${l.region})',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (v) {
        if (v != null) _selectSpeakerLanguage(v);
      },
    );

    final listenerDropdown = DropdownButtonFormField<String>(
      initialValue: targetCode,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: '🎧 Traduzir para (Canal Ouvinte)',
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      ),
      items: [
        const DropdownMenuItem(
          value: 'pt_en',
          child: Text(
            'PT + EN • Dupla Legenda',
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const DropdownMenuItem(
          value: 'pt',
          child: Text('PT • Português', overflow: TextOverflow.ellipsis),
        ),
        const DropdownMenuItem(
          value: 'en',
          child: Text('EN • English', overflow: TextOverflow.ellipsis),
        ),
        ...MozambicanCorpus.languages.map(
          (l) => DropdownMenuItem(
            value: l.code,
            child: Text(
              'MZ • ${l.name} (${l.region})',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (v) {
        if (v != null) _selectListenerChannel(v);
      },
    );

    final swapButton = Tooltip(
      message: 'Inverter Orador ⇄ Ouvinte (Perguntas & Respostas)',
      child: InkWell(
        onTap: _handleChannelSwap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(11),
          decoration: BoxDecoration(
            gradient: BantuColors.warmAccentGradient,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: BantuColors.sunsetOrange.withValues(alpha: 0.28),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Icon(
            Icons.swap_horiz_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
    );

    return Container(
      width: double.infinity,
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
            spacing: 8,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.tune_rounded,
                    size: 17,
                    color:
                        isDark ? BantuColors.hcAccent : BantuColors.forestDeep,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'ROTA INTERACTIVA: ${_speakerDisplayName(speakerCode).toUpperCase()}  →  ${_targetDisplayName(targetCode).toUpperCase()}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: isDark
                            ? BantuColors.hcAccent
                            : BantuColors.forestDeep,
                      ),
                    ),
                  ),
                ],
              ),
              if (speakerCode != 'auto')
                TextButton.icon(
                  onPressed: () => _selectSpeakerLanguage('auto'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                  label: const Text('Activar Auto-Detectar'),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Dual Dropdowns + Swap button (side-by-side on medium/wide, stacked on compact)
          if (resp.width < 560 || resp.isTightLayout) ...[
            speakerDropdown,
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _handleChannelSwap,
                    icon: const Icon(Icons.swap_vert_rounded, size: 18),
                    label: const Text('Inverter Orador ⇄ Ouvinte (Q&A)'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            listenerDropdown,
          ] else
            Row(
              children: [
                Expanded(child: speakerDropdown),
                const SizedBox(width: 10),
                swapButton,
                const SizedBox(width: 10),
                Expanded(child: listenerDropdown),
              ],
            ),

          const SizedBox(height: 14),
          Text(
            'TROCA RÁPIDA DO CANAL DO OUVINTE (1 TOQUE RE-TRADUZ AO VIVO)',
            style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _listenerQuickChannels.map((ch) {
                final selected = targetCode == ch.$1;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    selected: selected,
                    selectedColor: isDark
                        ? BantuColors.hcAccent
                        : BantuColors.sunsetOrange,
                    label: Text(
                      ch.$2,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: selected
                            ? (isDark ? Colors.black : Colors.white)
                            : theme.colorScheme.onSurface,
                      ),
                    ),
                    onSelected: (_) => _selectListenerChannel(ch.$1),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  /// Dark High-Contrast Live Stage Subtitle Monitor + Live Audio Waveform
  Widget _buildLiveStageMonitor(ThemeData theme, bool isDark) {
    final targetCode = widget.controller.realtimeTargetCode;
    final targetName = _targetDisplayName(targetCode);
    final preview = _livePreview;
    final perception = preview?.perceivedLanguage;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0A1911),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _sessionActive
              ? BantuColors.emeraldVibrant
              : BantuColors.goldBright.withValues(alpha: 0.45),
          width: _sessionActive ? 2 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: BantuColors.forestDeep.withValues(alpha: 0.22),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: _sessionActive
                          ? BantuColors.flameRed
                          : BantuColors.emeraldVibrant,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      'LEGENDAS SIMULTÂNEAS → ${targetName.toUpperCase()}',
                      style: const TextStyle(
                        color: BantuColors.goldBright,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Ouvir legenda actual em áudio',
                    visualDensity: VisualDensity.compact,
                    onPressed: preview != null && preview.sourceText.isNotEmpty
                        ? () => _speakForTarget(preview, targetCode)
                        : null,
                    icon: const Icon(
                      Icons.volume_up_rounded,
                      color: BantuColors.emeraldVibrant,
                      size: 20,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Diminuir legenda',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => widget.controller.setCaptionFontSize(
                      widget.controller.captionFontSize - 2,
                    ),
                    icon: const Icon(
                      Icons.text_decrease_rounded,
                      color: Colors.white70,
                      size: 19,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Aumentar legenda',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => widget.controller.setCaptionFontSize(
                      widget.controller.captionFontSize + 2,
                    ),
                    icon: const Icon(
                      Icons.text_increase_rounded,
                      color: Colors.white70,
                      size: 19,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Projectar em ecrã inteiro',
                    visualDensity: VisualDensity.compact,
                    onPressed: _openFullScreenStageProjection,
                    icon: const Icon(
                      Icons.fullscreen_rounded,
                      color: BantuColors.goldBright,
                      size: 21,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // Animated Live Conference Equalizer Waveform when live
          if (_sessionActive) ...[
            const SizedBox(height: 10),
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, _) {
                return SizedBox(
                  height: 24,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(18, (idx) {
                      final phase =
                          (_pulseController.value * math.pi * 2) + (idx * 0.55);
                      final barH = 6.0 + (math.sin(phase).abs() * 16.0);
                      final barColor = idx % 3 == 0
                          ? BantuColors.emeraldVibrant
                          : (idx % 3 == 1
                              ? BantuColors.goldBright
                              : BantuColors.sunsetOrange);
                      return Container(
                        width: 4,
                        height: barH,
                        margin: const EdgeInsets.symmetric(horizontal: 2.5),
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      );
                    }),
                  ),
                );
              },
            ),
          ],

          // Live Perceived Language Radar Badge + Confidence Bars
          if (perception != null && perception.confidence > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        widget.controller.realtimeSpeakerCode == 'auto'
                            ? 'PERCEPÇÃO AUTOMÁTICA ($_activeSpeakerLabel)'
                            : 'ORADOR FIXADO ($_activeSpeakerLabel)',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          gradient: BantuColors.brandGradient,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${perception.detectedName} • ${(perception.confidence * 100).round()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (perception.topCandidates.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ...perception.topCandidates.map((cand) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 88,
                              child: Text(
                                cand.languageName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: cand.confidence,
                                  minHeight: 6,
                                  backgroundColor: Colors.white12,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    cand.languageCode == perception.detectedCode
                                        ? BantuColors.emeraldVibrant
                                        : BantuColors.goldBright,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${(cand.confidence * 100).round()}%',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          if (preview != null && preview.sourceText.isNotEmpty) ...[
            Text(
              '“${preview.sourceText}”',
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 13.5,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 8),
            SelectableText(
              _primaryTranslatedText(preview, targetCode),
              style: TextStyle(
                color: Colors.white,
                fontSize: widget.controller.captionFontSize,
                fontWeight: FontWeight.w800,
                height: 1.32,
              ),
            ),
            if (preview.didYouMeanText != null &&
                preview.spellingCorrections.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                '💡 Aproximação corrigida: “${preview.didYouMeanText!}”',
                style: const TextStyle(
                  color: BantuColors.goldBright,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ] else
            Text(
              'Escolha os idiomas acima e toque em "Iniciar Seminário Ao Vivo" ou teste qualquer orador abaixo para ver a tradução instantânea.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: widget.controller.captionFontSize - 4,
                height: 1.4,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildConferenceConsolePanel(
    ThemeData theme,
    bool isDark,
    BantuResponsive resp,
    MozambicanLanguage lang,
  ) {
    final earphoneSwitch = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.headset_mic_rounded,
            size: 16, color: BantuColors.emeraldVibrant),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            'Áudio nos Auscultadores',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall,
          ),
        ),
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
        // 1. Interactive Dual-Channel Router (Orador <-> Ouvinte)
        _buildInteractiveDualChannelRouter(theme, isDark, resp),
        const SizedBox(height: 14),

        // 2. Stage Subtitle Monitor
        _buildLiveStageMonitor(theme, isDark),
        const SizedBox(height: 14),

        // 3. Live Session Controls + Interactive Q&A + Quick Speaker Tests
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(resp.isCompact ? 15 : 20),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: isDark ? BantuColors.hcAccent : BantuColors.borderSubtle,
              width: isDark ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _toggleLiveSeminarSession,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _sessionActive
                              ? BantuColors.flameRed
                              : BantuColors.forestDeep,
                          foregroundColor: Colors.white,
                        ),
                        icon: Icon(
                          _sessionActive
                              ? Icons.stop_circle_rounded
                              : Icons.mic_rounded,
                        ),
                        label: Text(
                          _sessionActive
                              ? (_isMicListening
                                  ? 'Terminar Sessão'
                                  : 'Parar Sessão')
                              : 'Iniciar Seminário Ao Vivo',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isDemoStreaming
                            ? _stopAllLiveActivity
                            : () => _startSeminarDemoStream(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: isDark
                              ? BantuColors.hcAccent
                              : BantuColors.sunsetOrange,
                          side: BorderSide(
                            color: isDark
                                ? BantuColors.hcAccent
                                : BantuColors.sunsetOrange
                                    .withValues(alpha: 0.55),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: Icon(
                          _isDemoStreaming
                              ? Icons.pause_circle_rounded
                              : Icons.campaign_rounded,
                        ),
                        label: Text(
                          _isDemoStreaming
                              ? 'Parar Simulação'
                              : 'Simular Seminário (5 Idiomas)',
                        ),
                      ),
                    ],
                  ),
                  earphoneSwitch,
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _statusBanner,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),

              // 1-Tap Interactive Speaker Samples (test live detection + channel switching!)
              Text(
                'TESTAR ORADOR EM 1 TOQUE (E TROQUE O CANAL DO OUVINTE ACIMA)',
                style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _seminarDemoScript.map((item) {
                  return ActionChip(
                    avatar: const Icon(
                      Icons.record_voice_over_rounded,
                      size: 16,
                      color: BantuColors.emeraldVibrant,
                    ),
                    label: Text(item['chipLabel'] ?? ''),
                    onPressed: () {
                      _capturedCtrl.text = item['text'] ?? '';
                      _commitSpokenSegment(
                        item['text'] ?? '',
                        speaker: item['speaker'],
                        isDemo: true,
                      );
                    },
                  );
                }).toList(),
              ),

              if (_role == _SeminarRole.boothSpeaker) ...[
                const Divider(height: 24),
                Text(
                  'CAPTAÇÃO MANUAL / DITAR FALA DO ORADOR',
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
                        onChanged: _updateLivePreview,
                        onSubmitted: (val) => _commitSpokenSegment(val),
                        decoration: const InputDecoration(
                          hintText:
                              'Fale ao microfone ou escreva para testar a tradução simultânea...',
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () =>
                          _commitSpokenSegment(_capturedCtrl.text),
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
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMeetingMinutesPanel(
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
          runSpacing: 6,
          children: [
            Text(
              'ACTA / TRANSCRIÇÃO DO SEMINÁRIO (${transcripts.length})',
              style: theme.textTheme.labelSmall,
            ),
            if (transcripts.isNotEmpty)
              Wrap(
                spacing: 6,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () {
                      final minutes = widget.controller.exportSeminarMinutes();
                      Clipboard.setData(ClipboardData(text: minutes));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: BantuColors.forestDeep,
                          content: Text(
                            'Acta bilíngue do seminário copiada para partilha!',
                          ),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.description_outlined, size: 16),
                    label: const Text('Exportar Acta'),
                  ),
                  TextButton(
                    onPressed: widget.controller.clearTranscripts,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Limpar'),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),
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
                  Icons.interpreter_mode_rounded,
                  size: 40,
                  color: isDark ? BantuColors.hcAccent : BantuColors.forestRich,
                ),
                const SizedBox(height: 10),
                Text(
                  'A acta da reunião aparecerá aqui em tempo real',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Cada intervenção do orador é detectada, traduzida para o canal do ouvinte e registada com hora para exportação imediata.',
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
                    color: BantuColors.sunsetOrange,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '03 / PERCEPÇÃO DE IDIOMA • SEMINÁRIOS & REUNIÕES AO VIVO',
                    style: theme.textTheme.labelSmall
                        ?.copyWith(letterSpacing: 1.2),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Interpretação simultânea interactiva para convenções e reuniões.',
              style: theme.textTheme.displaySmall?.copyWith(
                fontSize: resp.isCompact ? 22 : 26,
              ),
            ),
            const SizedBox(height: 14),

            _buildSeminarSessionHeader(theme, isDark, resp),
            const SizedBox(height: 14),

            if (_role == _SeminarRole.boothSpeaker) ...[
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
                            'Orador fala em ${lang.name}? Treine padrões de voz (${widget.controller.trainedPatternsForLanguage(lang.code).length} guardados)',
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
                      onPressed: () => widget.controller.openOtherService(1),
                      icon: const Icon(Icons.record_voice_over_rounded,
                          size: 17),
                      label: const Text('Treinar Voz'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            if (twoColumn)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: _buildConferenceConsolePanel(
                      theme,
                      isDark,
                      resp,
                      lang,
                    ),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    flex: 5,
                    child: _buildMeetingMinutesPanel(
                      theme,
                      isDark,
                      transcripts,
                    ),
                  ),
                ],
              )
            else ...[
              _buildConferenceConsolePanel(theme, isDark, resp, lang),
              const SizedBox(height: 22),
              _buildMeetingMinutesPanel(theme, isDark, transcripts),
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
    final showPt = controller.realtimeTargetCode != 'en';
    final showEn = controller.realtimeTargetCode != 'pt';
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
                    if (entry.elapsedLabel != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white12
                              : BantuColors.sandSurface,
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          entry.elapsedLabel!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 10.5,
                          ),
                        ),
                      ),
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
                        '${entry.speakerTag ?? "Orador"} • ${entry.inputLanguageLabel}',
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
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Copiar registo',
                iconSize: 18,
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  final combined =
                      '[${entry.elapsedLabel ?? ""}] ${entry.speakerTag ?? "Orador"} (${entry.inputLanguageLabel}): ${entry.spokenText}\nPT: ${entry.portugueseText}\nEN: ${entry.englishText}';
                  Clipboard.setData(ClipboardData(text: combined));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text('Registo copiado.'),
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
