import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/motion/motion.dart';
import 'core/platform/platform_bridge.dart';
import 'core/routing/router.dart';
import 'core/theme/dally_tokens.dart';
import 'core/theme/palette.dart';
import 'core/theme/theme_controller.dart';
import 'core/theme/type_scale.dart';

/// Root widget wiring [MotionScope], OS dark-mode listener, scroll-aware
/// [DallyHaptics], [ThemeRipple], one-time RAM check, and router navigation.
class DallyApp extends ConsumerStatefulWidget {
  const DallyApp({super.key});

  @override
  ConsumerState<DallyApp> createState() => _DallyAppState();
}

class _DallyAppState extends ConsumerState<DallyApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
          .read(systemBrightnessProvider.notifier)
          .set(WidgetsBinding.instance.platformDispatcher.platformBrightness);
      unawaited(
        ref
            .read(settingsControllerProvider.notifier)
            .checkDeviceClass(PlatformBridge.deviceMemory),
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (!mounted) return;
    ref
        .read(systemBrightnessProvider.notifier)
        .set(WidgetsBinding.instance.platformDispatcher.platformBrightness);
  }

  @override
  Widget build(BuildContext context) {
    final palette = ref.watch(paletteProvider);
    final router = ref.watch(routerProvider);
    final prefLevel = ref.watch(motionLevelProvider);
    final sysOff = systemMotionOff(context);
    final effectiveLevel = sysOff ? MotionLevel.off : prefLevel;

    return MotionScope(
      level: effectiveLevel,
      systemOff: sysOff,
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n is ScrollStartNotification) {
            DallyHaptics.scrolling = true;
          } else if (n is ScrollEndNotification) {
            DallyHaptics.scrolling = false;
          }
          return false;
        },
        child: MaterialApp.router(
          title: 'Dally',
          debugShowCheckedModeBanner: false,
          theme: _themeFor(palette),
          themeAnimationDuration: Duration.zero,
          routerConfig: router,
          builder: (context, child) => ThemeRipple(
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }

  ThemeData _themeFor(Palette p) => ThemeData(
        useMaterial3: true,
        brightness: p.isDark ? Brightness.dark : Brightness.light,
        fontFamily: DallyType.display,
        scaffoldBackgroundColor: p.bg,
        colorScheme: ColorScheme(
          brightness: p.isDark ? Brightness.dark : Brightness.light,
          primary: p.accent,
          onPrimary: p.onAccent,
          secondary: p.accent,
          onSecondary: p.onAccent,
          error: p.danger,
          onError: p.onAccent,
          surface: p.surface,
          onSurface: p.textPrimary,
          surfaceContainerLowest: p.bg,
          surfaceContainerLow: p.bg,
          surfaceContainer: p.surface,
          surfaceContainerHigh: p.surfaceAlt,
          surfaceContainerHighest: p.surfaceAlt,
          onSurfaceVariant: p.textMuted,
          outline: p.border,
          outlineVariant: p.border,
        ),
        dividerColor: p.border,
        extensions: [DallyTokens.of(p)],
      );
}
