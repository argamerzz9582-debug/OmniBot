import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ui/services/storage_service.dart';
import 'package:ui/theme/app_theme.dart';
import 'package:ui/theme/app_theme_controller.dart';
import 'package:ui/theme/app_theme_mode.dart';
import 'package:ui/theme/omni_theme_palette.dart';
import 'package:ui/theme/theme_context.dart';
import 'package:ui/widgets/common_app_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StorageService.init();
  });

  test('theme mode parsing keeps compatibility and falls back to system', () {
    expect(appThemeModeFromString('light'), AppThemeMode.light);
    expect(appThemeModeFromString('dark'), AppThemeMode.dark);
    expect(appThemeModeFromString('system'), AppThemeMode.system);
    expect(appThemeModeFromString('legacy-value'), AppThemeMode.system);
    expect(appThemeModeFromString(null), AppThemeMode.system);
  });

  test('theme controller persists selected mode', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(appThemeModeProvider), AppThemeMode.system);

    await container
        .read(appThemeModeProvider.notifier)
        .setThemeMode(AppThemeMode.dark);

    expect(container.read(appThemeModeProvider), AppThemeMode.dark);
    expect(StorageService.getThemeMode(), AppThemeMode.dark);
  });

  test('primary controls preserve readable contrast in both themes', () {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      final foreground = theme.colorScheme.onPrimary.computeLuminance();
      final background = theme.colorScheme.primary.computeLuminance();
      final lighter = foreground > background ? foreground : background;
      final darker = foreground > background ? background : foreground;
      expect((lighter + 0.05) / (darker + 0.05), greaterThanOrEqualTo(7));
      expect(
        theme.switchTheme.thumbColor!.resolve({WidgetState.selected}),
        theme.brightness == Brightness.dark ? OmniThemePalette.dark.pageBackground : Colors.white,
      );
      expect(
        theme.switchTheme.trackColor!.resolve({WidgetState.selected}),
        theme.brightness == Brightness.dark
            ? OmniThemePalette.dark.brandPrimary
            : OmniThemePalette.light.accentPrimary,
      );
    }
  });

  test('scheme roles carry the brand palette in both themes', () {
    for (final (theme, palette) in [
      (AppTheme.lightTheme, OmniThemePalette.light),
      (AppTheme.darkTheme, OmniThemePalette.dark),
    ]) {
      final scheme = theme.colorScheme;
      expect(scheme.primary, palette.accentPrimary);
      expect(scheme.secondary, palette.textSecondary);
      expect(scheme.surface, palette.surfacePrimary);
      expect(scheme.onSurface, palette.textPrimary);
      expect(scheme.onSurfaceVariant, palette.textSecondary);
      expect(scheme.error, palette.danger);
      expect(scheme.errorContainer, isNot(scheme.surface));
      expect(scheme.primaryFixed, palette.brandSurface);
      expect(scheme.outline, palette.borderStrong);
      expect(scheme.outlineVariant, palette.borderSubtle);
      expect(scheme.surfaceTint, Colors.transparent);
      expect(
        scheme.inverseSurface,
        theme.brightness == Brightness.dark
            ? OmniThemePalette.light.surfacePrimary
            : OmniThemePalette.dark.surfacePrimary,
      );
      // Every themed surface keeps its own background and a readable text pair.
      expect(scheme.surfaceContainer, isNot(scheme.surface));
      expect(scheme.secondaryContainer, palette.surfaceSecondary);
    }
  });

  testWidgets('round back control keeps the provided navigation callback', (
    tester,
  ) async {
    var backCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: CommonAppBar(
            title: 'Settings',
            primary: true,
            onBackPressed: () => backCount++,
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    expect(backCount, 1);
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('system mode follows platform brightness for core surfaces', (
    tester,
  ) async {
    final binding = tester.binding;
    binding.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(binding.platformDispatcher.clearPlatformBrightnessTestValue);

    Widget buildHarness() {
      return ProviderScope(
        child: Consumer(
          builder: (context, ref, _) {
            return MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: ref.watch(appThemeModeProvider).materialThemeMode,
              home: Builder(
                builder: (context) => Scaffold(
                  backgroundColor: context.omniPalette.pageBackground,
                  appBar: const CommonAppBar(title: '主题', primary: true),
                  body: Container(
                    key: const ValueKey('surface'),
                    color: context.omniPalette.surfacePrimary,
                  ),
                ),
              ),
            );
          },
        ),
      );
    }

    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      OmniThemePalette.dark.pageBackground,
    );
    expect(
      tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
      OmniThemePalette.dark.pageBackground,
    );
    expect(
      tester.widget<Container>(find.byKey(const ValueKey('surface'))).color,
      OmniThemePalette.dark.surfacePrimary,
    );

    binding.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(buildHarness());
    await tester.pumpAndSettle();

    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      OmniThemePalette.light.pageBackground,
    );
    expect(
      tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
      OmniThemePalette.light.pageBackground,
    );
    expect(
      tester.widget<Container>(find.byKey(const ValueKey('surface'))).color,
      OmniThemePalette.light.surfacePrimary,
    );
  });
}
