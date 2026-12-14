import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../theme/bantu_theme.dart';
import '../widgets/accessibility_sheet.dart';
import '../widgets/bantu_logo.dart';
import '../widgets/responsive_layout.dart';
import '../widgets/user_auth_sheet.dart';
import 'dictionary_screen.dart';
import 'other_services_screen.dart';
import 'parallel_bible_screen.dart';
import 'services_hub_screen.dart';
import 'translator_screen.dart';

/// Adaptive Main Shell aligned with the BantuWorld Service Architecture:
/// 0: Serviços (Hub) | 1: Dicionário | 2: Bíblia | 3: Tradutor | 4: Outros Serviços
/// Includes persistent User Account/Registration button & Accessibility button.
class HomeShell extends StatelessWidget {
  final AppController controller;

  const HomeShell({super.key, required this.controller});

  static const _destinations = [
    (
      icon: Icons.home_rounded,
      label: 'Início',
      accent: BantuColors.sunsetOrange,
    ),
    (
      icon: Icons.menu_book_outlined,
      label: 'Dicionário',
      accent: BantuColors.dictionaryGreen,
    ),
    (
      icon: Icons.auto_stories_rounded,
      label: 'Bíblia',
      accent: BantuColors.bibleAmber,
    ),
    (
      icon: Icons.translate_rounded,
      label: 'Tradutor',
      accent: BantuColors.translatorBlue,
    ),
    (
      icon: Icons.grid_view_rounded,
      label: 'Outros',
      accent: BantuColors.servicesPurple,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final resp = BantuResponsive.of(context);
        final user = controller.currentUser;

        final pages = IndexedStack(
          index: controller.selectedTab,
          children: [
            ServicesHubScreen(controller: controller),
            DictionaryScreen(controller: controller),
            ParallelBibleScreen(controller: controller),
            TranslatorScreen(controller: controller),
            OtherServicesScreen(controller: controller),
          ],
        );

        // Tablet & Desktop adaptive layout with branded side NavigationRail
        if (resp.useNavigationRail) {
          final extended = resp.extendNavigationRail;
          return Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  _BantuSideRail(
                    controller: controller,
                    extended: extended,
                    isDark: isDark,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        _WideTopBar(
                          controller: controller,
                          isDark: isDark,
                          showBrand: !extended,
                        ),
                        Expanded(child: pages),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        // Compact & Mobile adaptive layout
        final hideChipLabels = resp.isTightLayout;
        return Scaffold(
          appBar: AppBar(
            toolbarHeight: resp.isShortLandscape ? 54 : 66,
            titleSpacing: resp.isCompact ? 12 : 18,
            title: BantuLogoBadge(
              size: resp.isCompact || resp.isShortLandscape ? 34 : 40,
              showWordmark: true,
              showTagline: !resp.isTightLayout && !resp.isShortLandscape,
            ),
            actions: [
              // User Account / Registration Avatar Pill
              Semantics(
                button: true,
                label: user != null
                    ? 'Abrir perfil de ${user.fullName}'
                    : 'Entrar ou criar conta',
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => UserAuthSheet.show(
                      context,
                      controller,
                      startInRegisterMode: user == null,
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: hideChipLabels ? 8 : 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        gradient:
                            user != null ? BantuColors.brandGradient : null,
                        color: user != null
                            ? null
                            : (isDark
                                ? BantuColors.hcGreen.withValues(alpha: 0.16)
                                : BantuColors.peachSoft),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: user != null
                              ? Colors.transparent
                              : BantuColors.sunsetOrange.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            user != null
                                ? Icons.verified_user_rounded
                                : Icons.person_add_alt_1_rounded,
                            size: 17,
                            color: user != null
                                ? Colors.white
                                : (isDark
                                    ? BantuColors.hcAccent
                                    : BantuColors.sunsetOrange),
                          ),
                          if (!hideChipLabels) ...[
                            const SizedBox(width: 5),
                            Text(
                              user != null ? user.initials : 'Conta',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: user != null
                                    ? Colors.white
                                    : (isDark
                                        ? BantuColors.hcAccent
                                        : BantuColors.sunsetOrange),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Accessibility Quick Button
              Semantics(
                button: true,
                label: 'Abrir opções de acessibilidade',
                child: Padding(
                  padding: EdgeInsets.only(right: resp.isCompact ? 10 : 14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => AccessibilitySheet.show(context, controller),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: hideChipLabels ? 8 : 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? BantuColors.hcAccent.withValues(alpha: 0.18)
                            : BantuColors.mintSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? BantuColors.hcAccent
                              : BantuColors.emeraldVibrant
                                  .withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(
                        Icons.accessibility_new_rounded,
                        size: 18,
                        color: isDark
                            ? BantuColors.hcAccent
                            : BantuColors.forestDeep,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: Stack(
            children: [
              pages,

              // Fashionable floating pill bottom navigation bar
              Positioned(
                left: resp.isCompact ? 10 : 16,
                right: resp.isCompact ? 10 : 16,
                bottom: resp.isShortLandscape ? 8 : 14,
                child: SafeArea(
                  top: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 500),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: resp.isCompact ? 6 : 8,
                          vertical: resp.isShortLandscape ? 6 : 8,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF0E2116)
                              : BantuColors.forestDeep,
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(
                            color: isDark
                                ? BantuColors.hcAccent
                                : BantuColors.emeraldVibrant
                                    .withValues(alpha: 0.3),
                            width: isDark ? 1.5 : 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  BantuColors.forestDeep.withValues(alpha: 0.28),
                              blurRadius: 22,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Row(
                          children: List.generate(_destinations.length, (i) {
                            final d = _destinations[i];
                            final selected = controller.selectedTab == i;
                            final showPillLabel = selected &&
                                !resp.isTightLayout &&
                                resp.width >= 380;
                            return Expanded(
                              flex: showPillLabel ? 2 : 1,
                              child: _NavPillItem(
                                icon: d.icon,
                                label: d.label,
                                accentColor: d.accent,
                                selected: selected,
                                showLabel: showPillLabel,
                                compact: resp.isCompact || resp.isShortLandscape,
                                onTap: () => controller.setTab(i),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BantuSideRail extends StatelessWidget {
  final AppController controller;
  final bool extended;
  final bool isDark;

  const _BantuSideRail({
    required this.controller,
    required this.extended,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final railWidth = extended ? 248.0 : 88.0;
    final user = controller.currentUser;

    return Container(
      width: railWidth,
      decoration: BoxDecoration(
        gradient: isDark ? null : BantuColors.deepGreenGradient,
        color: isDark ? const Color(0xFF0C1D13) : null,
        border: Border(
          right: BorderSide(
            color: isDark
                ? BantuColors.hcAccent
                : BantuColors.emeraldVibrant.withValues(alpha: 0.25),
            width: isDark ? 1.5 : 1,
          ),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              extended ? 18 : 12,
              20,
              extended ? 18 : 12,
              16,
            ),
            child: BantuLogoBadge(
              size: extended ? 44 : 48,
              showWordmark: extended,
              showTagline: extended,
              lightOnDark: true,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: BantuAccentStrip(height: 3),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.symmetric(horizontal: extended ? 14 : 12),
              itemCount: HomeShell._destinations.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final item = HomeShell._destinations[idx];
                final selected = controller.selectedTab == idx;
                return Semantics(
                  button: true,
                  selected: selected,
                  label: 'Aba ${item.label}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => controller.setTab(idx),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: EdgeInsets.symmetric(
                        horizontal: extended ? 14 : 0,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? item.accent
                            : Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: extended
                          ? Row(
                              children: [
                                Icon(
                                  item.icon,
                                  color: selected
                                      ? Colors.white
                                      : Colors.white70,
                                  size: 22,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    item.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: selected
                                          ? Colors.white
                                          : Colors.white70,
                                      fontSize: 14.5,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Tooltip(
                              message: item.label,
                              child: Center(
                                child: Icon(
                                  item.icon,
                                  color: selected
                                      ? Colors.white
                                      : Colors.white70,
                                  size: 24,
                                ),
                              ),
                            ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Account / Registration Shortcut in Rail
          Padding(
            padding: EdgeInsets.fromLTRB(
              extended ? 14 : 12,
              8,
              extended ? 14 : 12,
              8,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => UserAuthSheet.show(
                context,
                controller,
                startInRegisterMode: user == null,
              ),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: extended ? 14 : 0,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  gradient: BantuColors.warmAccentGradient,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: extended
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            user != null
                                ? Icons.person_rounded
                                : Icons.person_add_alt_1_rounded,
                            color: Colors.white,
                            size: 19,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              user != null ? user.fullName : 'Criar Conta',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Tooltip(
                        message: user != null ? user.fullName : 'Criar Conta',
                        child: Center(
                          child: Icon(
                            user != null
                                ? Icons.person_rounded
                                : Icons.person_add_alt_1_rounded,
                            color: Colors.white,
                            size: 21,
                          ),
                        ),
                      ),
              ),
            ),
          ),

          // Bottom Accessibility Shortcut inside Side Rail
          Padding(
            padding: EdgeInsets.fromLTRB(
              extended ? 14 : 12,
              4,
              extended ? 14 : 12,
              18,
            ),
            child: Semantics(
              button: true,
              label: 'Abrir opções de acessibilidade',
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => AccessibilitySheet.show(context, controller),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: extended ? 14 : 0,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: BantuColors.goldBright.withValues(alpha: 0.55),
                    ),
                  ),
                  child: extended
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.accessibility_new_rounded,
                              color: BantuColors.goldBright,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Acessível',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        )
                      : const Tooltip(
                          message: 'Acessibilidade',
                          child: Center(
                            child: Icon(
                              Icons.accessibility_new_rounded,
                              color: BantuColors.goldBright,
                              size: 22,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WideTopBar extends StatelessWidget {
  final AppController controller;
  final bool isDark;
  final bool showBrand;

  const _WideTopBar({
    required this.controller,
    required this.isDark,
    required this.showBrand,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = controller.selectedLanguage;
    final user = controller.currentUser;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: isDark ? const Color(0xFF284735) : BantuColors.borderSubtle,
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compactTopBar = constraints.maxWidth < 800;
          return Row(
            children: [
              if (showBrand && !compactTopBar) ...[
                const BantuLogoBadge(size: 32, showWordmark: true),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Text(
                  '${lang.name} (${lang.region}) • ${controller.dictionaryEntriesForLanguage(lang.code).length} palavras • ${controller.allPassages.length} versículos',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton.tonalIcon(
                onPressed: () => UserAuthSheet.show(
                  context,
                  controller,
                  startInRegisterMode: user == null,
                ),
                icon: Icon(
                  user != null
                      ? Icons.person_rounded
                      : Icons.person_add_alt_1_rounded,
                  size: 17,
                ),
                label: Text(
                  user != null
                      ? user.initials
                      : (compactTopBar ? 'Conta' : 'Entrar / Registar'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: () => AccessibilitySheet.show(context, controller),
                icon: const Icon(Icons.accessibility_new_rounded, size: 17),
                label: Text(compactTopBar ? 'A+' : 'Acessível'),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color accentColor;
  final bool selected;
  final bool showLabel;
  final bool compact;
  final VoidCallback onTap;

  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.selected,
    required this.showLabel,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Aba $label',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 11,
            vertical: compact ? 8 : 10,
          ),
          decoration: BoxDecoration(
            color: selected ? accentColor : null,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 20,
                color: selected ? Colors.white : Colors.white70,
              ),
              if (showLabel) ...[
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
