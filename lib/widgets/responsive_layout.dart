import 'package:flutter/material.dart';

/// Responsive screen classes covering ultra-compact phones, standard phones,
/// tablets/foldables, and desktop/web widescreens.
enum BantuScreenClass {
  compact, // < 380px (small phones / split-screen / high text zoom)
  mobile, // 380px - 679px (standard phones)
  tablet, // 680px - 1079px (tablets, large landscape phones, foldables)
  desktop, // >= 1080px (desktop & widescreen web)
}

class BantuResponsive {
  final double width;
  final double height;
  final double textScale;

  const BantuResponsive({
    required this.width,
    required this.height,
    required this.textScale,
  });

  factory BantuResponsive.of(BuildContext context) {
    final mq = MediaQuery.of(context);
    return BantuResponsive(
      width: mq.size.width,
      height: mq.size.height,
      textScale: mq.textScaler.scale(1.0),
    );
  }

  BantuScreenClass get screenClass {
    if (width >= 1080) return BantuScreenClass.desktop;
    if (width >= 680) return BantuScreenClass.tablet;
    if (width < 380) return BantuScreenClass.compact;
    return BantuScreenClass.mobile;
  }

  bool get isCompact => screenClass == BantuScreenClass.compact;
  bool get isMobile =>
      screenClass == BantuScreenClass.compact ||
      screenClass == BantuScreenClass.mobile;
  bool get isTablet => screenClass == BantuScreenClass.tablet;
  bool get isDesktop => screenClass == BantuScreenClass.desktop;
  bool get isWide => width >= 760;
  bool get isShortLandscape => height < 500 && width > height;

  /// Effective layout density when user zooms text heavily on narrow screens.
  bool get isTightLayout => width < 390 || (width < 460 && textScale >= 1.3);

  /// Whether to use a side NavigationRail instead of a floating bottom pill.
  bool get useNavigationRail => width >= 740;

  /// Whether the NavigationRail should show full labels next to icons.
  bool get extendNavigationRail => width >= 1120;

  double get horizontalPadding {
    if (isDesktop) return 36;
    if (isTablet) return 28;
    if (isCompact) return 14;
    return 20;
  }

  double get contentMaxWidth {
    if (isDesktop) return 1240;
    if (isTablet) return 960;
    return double.infinity;
  }

  int get languageGridColumns {
    if (width >= 1180) return 3;
    if (width >= 680) return 2;
    return 1;
  }

  double get bottomContentPadding => useNavigationRail ? 36 : 112;
}

/// Centers content cleanly on large tablets and desktops while staying
/// edge-to-edge with adaptive padding on mobile.
class ResponsiveContentFrame extends StatelessWidget {
  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;

  const ResponsiveContentFrame({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final resp = BantuResponsive.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth ?? resp.contentMaxWidth,
        ),
        child: Padding(
          padding: padding ??
              EdgeInsets.fromLTRB(
                resp.horizontalPadding,
                resp.isWide ? 18 : 10,
                resp.horizontalPadding,
                resp.bottomContentPadding,
              ),
          child: child,
        ),
      ),
    );
  }
}

/// Shows a responsive modal: bottom sheet on mobile, crisp centered dialog
/// on tablet/desktop, always safe for keyboards and large accessibility fonts.
Future<T?> showResponsiveModal<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double maxDialogWidth = 560,
}) {
  final resp = BantuResponsive.of(context);
  if (resp.isWide) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxDialogWidth,
            maxHeight: MediaQuery.of(ctx).size.height * 0.88,
          ),
          child: builder(ctx),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: builder,
  );
}
