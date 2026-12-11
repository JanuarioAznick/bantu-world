import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import 'responsive_layout.dart';

/// Quick Accessibility panel available from every screen.
/// Renders as a bottom sheet on mobile and a centered dialog on tablet/desktop.
class AccessibilitySheet extends StatelessWidget {
  final AppController controller;

  const AccessibilitySheet({super.key, required this.controller});

  static void show(BuildContext context, AppController controller) {
    showResponsiveModal<void>(
      context: context,
      maxDialogWidth: 540,
      builder: (_) => AccessibilitySheet(controller: controller),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final resp = BantuResponsive.of(context);

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: resp.height * 0.88,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: resp.isWide
                  ? BorderRadius.circular(28)
                  : const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(
                color: isDark ? BantuColors.hcAccent : BantuColors.borderSubtle,
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              resp.isCompact ? 16 : 22,
              14,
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
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.outline,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isDark
                                ? BantuColors.hcAccent.withValues(alpha: 0.18)
                                : BantuColors.mintSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.accessibility_new_rounded,
                            color: isDark
                                ? BantuColors.hcAccent
                                : BantuColors.forestDeep,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Acessibilidade Inclusiva',
                                style: theme.textTheme.titleLarge,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Ajuste texto, contraste e áudio em tempo real',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Fechar painel de acessibilidade',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Text scale slider
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Text(
                          'Tamanho da letra',
                          style: theme.textTheme.titleMedium,
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? BantuColors.hcAccent.withValues(alpha: 0.2)
                                : BantuColors.peachSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '${(controller.textScale * 100).round()}%',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: isDark
                                  ? BantuColors.hcAccent
                                  : BantuColors.sunsetOrange,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: controller.textScale,
                      min: 0.95,
                      max: 1.50,
                      divisions: 11,
                      label: '${(controller.textScale * 100).round()}%',
                      activeColor: isDark
                          ? BantuColors.hcAccent
                          : BantuColors.emeraldVibrant,
                      onChanged: controller.setTextScale,
                    ),

                    // Speech rate slider
                    const SizedBox(height: 6),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        Text(
                          'Velocidade da voz (Áudio)',
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          controller.speechRate <= 0.4
                              ? 'Lenta e clara'
                              : controller.speechRate >= 0.75
                                  ? 'Rápida'
                                  : 'Natural',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    Slider(
                      value: controller.speechRate,
                      min: 0.30,
                      max: 0.90,
                      divisions: 6,
                      activeColor: isDark
                          ? BantuColors.hcGreen
                          : BantuColors.sunsetOrange,
                      onChanged: controller.setSpeechRate,
                    ),
                    const Divider(height: 24),

                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Modo Alto Contraste',
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: const Text(
                        'Cores de contraste máximo para baixa visão',
                      ),
                      value: controller.highContrast,
                      activeTrackColor: BantuColors.emeraldVibrant,
                      onChanged: controller.setHighContrast,
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Leitura Facilitada (Espaçamento)',
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: const Text(
                        'Aumenta espaçamento entre letras e linhas',
                      ),
                      value: controller.easyReading,
                      activeTrackColor: BantuColors.emeraldVibrant,
                      onChanged: controller.setEasyReading,
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'Ler Traduções em Voz Alta',
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: const Text(
                        'Reproduz áudio automaticamente após cada tradução',
                      ),
                      value: controller.autoReadTranslations,
                      activeTrackColor: BantuColors.sunsetOrange,
                      onChanged: controller.setAutoReadTranslations,
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          controller.speakText(
                            'BantuWorld: Línguas moçambicanas, mais perto de todos. Acessibilidade por voz activa.',
                          );
                        },
                        icon: const Icon(Icons.volume_up_rounded),
                        label: const Text('Testar Leitura em Voz Alta'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
