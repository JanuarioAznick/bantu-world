import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import '../widgets/responsive_layout.dart';
import 'explore_screen.dart';
import 'voice_studio_screen.dart';
import 'voice_trainer_screen.dart';

/// "Outros Serviços" Hub (Purple signature accent from BantuWorld visual).
/// Houses Estúdio de Voz & Transcrição, Treino de Leitura (Sua Voz), and
/// Explorar Línguas, Planos & Comunidade, cleanly extensible for future tools.
class OtherServicesScreen extends StatelessWidget {
  final AppController controller;

  const OtherServicesScreen({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resp = BantuResponsive.of(context);
    final subTab = controller.otherServiceSubTab;

    return Column(
      children: [
        // Sleek Purple-accented Sub-Service Switcher Bar
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            resp.horizontalPadding,
            10,
            resp.horizontalPadding,
            10,
          ),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(
              bottom: BorderSide(
                color: isDark
                    ? const Color(0xFF2B4C38)
                    : BantuColors.borderSubtle,
              ),
            ),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: resp.contentMaxWidth),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SubServicePill(
                    icon: Icons.interpreter_mode_rounded,
                    label: 'Seminários Ao Vivo',
                    selected: subTab == 0,
                    onTap: () => controller.openOtherService(0),
                  ),
                  _SubServicePill(
                    icon: Icons.school_rounded,
                    label: 'Treinar Voz',
                    selected: subTab == 1,
                    onTap: () => controller.openOtherService(1),
                  ),
                  _SubServicePill(
                    icon: Icons.explore_rounded,
                    label: 'Línguas & Planos',
                    selected: subTab == 2,
                    onTap: () => controller.openOtherService(2),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: subTab,
            children: [
              VoiceStudioScreen(controller: controller),
              VoiceTrainerScreen(controller: controller),
              ExploreScreen(controller: controller),
            ],
          ),
        ),
      ],
    );
  }
}

class _SubServicePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SubServicePill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: selected
              ? (isDark ? BantuColors.hcAccent : BantuColors.servicesPurple)
              : (isDark
                  ? const Color(0xFF142A1E)
                  : BantuColors.servicesPurpleSoft),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected
                ? Colors.transparent
                : BantuColors.servicesPurple.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected
                  ? (isDark ? Colors.black : Colors.white)
                  : (isDark
                      ? BantuColors.hcAccent
                      : BantuColors.servicesPurple),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? (isDark ? Colors.black : Colors.white)
                      : (isDark
                          ? Colors.white
                          : BantuColors.servicesPurple),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
