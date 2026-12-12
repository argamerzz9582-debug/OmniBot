import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/theme/app_theme.dart';
import 'package:ui/widgets/omni_brand_mark.dart';
import 'package:ui/widgets/omni_motion.dart';

Widget _host(Widget child, {bool reduceMotion = false}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(
        size: const Size(400, 800),
        devicePixelRatio: 2,
        disableAnimations: reduceMotion,
      ),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('brand mark is decorative unless a label is supplied', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host(const OmniBrandMark(size: 48)));
    await tester.pump();

    expect(find.byType(OmniBrandMark), findsOneWidget);
    expect(find.bySemanticsLabel('OmniBot'), findsNothing);

    await tester.pumpWidget(
      _host(const OmniBrandMark(size: 48, semanticLabel: 'OmniBot logo')),
    );
    await tester.pump();
    expect(find.bySemanticsLabel('OmniBot logo'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('wordmark exposes one readable label', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_host(const OmniBrandWordmark(showTagline: true)));
    await tester.pump();

    expect(find.text('OmniBot'), findsOneWidget);
    expect(find.bySemanticsLabel('OmniBot. Your agent workspace.'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('status orb settles under reduced motion while working', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const OmniStatusOrb(state: OmniStatusOrbState.working),
        reduceMotion: true,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(OmniStatusOrb), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('status orb animates only for in-flight states', (tester) async {
    await tester.pumpWidget(
      _host(const OmniStatusOrb(state: OmniStatusOrbState.working)),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.hasRunningAnimations, isTrue);

    await tester.pumpWidget(
      _host(const OmniStatusOrb(state: OmniStatusOrbState.completed)),
    );
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('entrance animation is skipped with reduced motion', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        const OmniFadeSlideIn(child: Text('content')),
        reduceMotion: true,
      ),
    );
    await tester.pump();

    expect(find.text('content'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('pressable keeps its tap target and semantics', (tester) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await tester.pumpWidget(
      _host(
        OmniPressable(
          semanticLabel: 'Open settings',
          onTap: () => taps++,
          child: const SizedBox(width: 120, height: 44),
        ),
        reduceMotion: true,
      ),
    );
    await tester.pump();

    await tester.tap(find.byType(OmniPressable));
    expect(taps, 1);
    expect(find.bySemanticsLabel('Open settings'), findsOneWidget);
    semantics.dispose();
  });
}
