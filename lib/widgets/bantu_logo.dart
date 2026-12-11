import 'package:flutter/material.dart';

import '../theme/bantu_theme.dart';

/// Displays the official BantuWorld logo image cleanly framed for AppBars,
/// side navigation rails, hero banners, and brand footers.
class BantuLogoBadge extends StatelessWidget {
  final double size;
  final bool showWordmark;
  final bool showTagline;
  final bool lightOnDark;

  const BantuLogoBadge({
    super.key,
    this.size = 44,
    this.showWordmark = true,
    this.showTagline = false,
    this.lightOnDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final useLightWordmark = lightOnDark || isDark;

    return Semantics(
      label: 'Logótipo BantuWorld, Línguas Moçambicanas mais perto de todos',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(size * 0.28),
              border: Border.all(
                color: isDark
                    ? BantuColors.hcAccent
                    : BantuColors.emeraldVibrant.withValues(alpha: 0.35),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: BantuColors.forestDeep.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(2),
              child: Image.asset(
                'assets/images/bantuworld_logo.jpg',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Container(
                  decoration: const BoxDecoration(
                    gradient: BantuColors.brandGradient,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'B',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 22,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (showWordmark) ...[
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: RichText(
                      maxLines: 1,
                      text: TextSpan(
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.2,
                        ),
                        children: [
                          TextSpan(
                            text: 'BANTU',
                            style: TextStyle(
                              color: useLightWordmark
                                  ? Colors.white
                                  : BantuColors.forestDeep,
                            ),
                          ),
                          TextSpan(
                            text: 'WORLD',
                            style: TextStyle(
                              color: useLightWordmark
                                  ? BantuColors.goldBright
                                  : BantuColors.sunsetOrange,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (showTagline)
                    Text(
                      'LÍNGUAS MOÇAMBICANAS',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 9.5,
                        letterSpacing: 1.1,
                        color: lightOnDark ? Colors.white70 : null,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Decorative tri-color accent bar matching the bottom underline of the logo.
class BantuAccentStrip extends StatelessWidget {
  final double height;
  final double? width;

  const BantuAccentStrip({
    super.key,
    this.height = 4,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width ?? double.infinity,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(height),
        gradient: const LinearGradient(
          colors: [
            BantuColors.forestDeep,
            BantuColors.emeraldVibrant,
            BantuColors.goldBright,
            BantuColors.sunsetOrange,
            BantuColors.flameRed,
            BantuColors.emeraldVibrant,
          ],
        ),
      ),
    );
  }
}
