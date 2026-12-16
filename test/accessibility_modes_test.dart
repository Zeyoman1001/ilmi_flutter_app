import 'package:flutter_test/flutter_test.dart';
import 'package:ilmi_app/core/services/read_aloud_service.dart';
import 'package:ilmi_app/core/state/settings_controller.dart';
import 'package:ilmi_app/core/theme/app_colors.dart';
import 'package:ilmi_app/core/theme/app_theme.dart';
import 'package:ilmi_app/core/widgets/common.dart';
import 'package:material_ui/material_ui.dart';

// UC001 accessibility modes: what each mode switches on.
void main() {
  test('each mode has its own effects and none has none', () {
    const m = AccessibilityMode.values;
    Set<AccessibilityMode> where(bool Function(AccessibilityMode) f) => m.where(f).toSet();

    expect(where((x) => x.reducesMotion),
        {AccessibilityMode.epilepsy, AccessibilityMode.adhd, AccessibilityMode.cognitive});
    expect(where((x) => x.highContrast), {AccessibilityMode.visual});
    expect(where((x) => x.focusOutlines), {AccessibilityMode.visual, AccessibilityMode.motor});
    expect(where((x) => x.colorSafe), {AccessibilityMode.colorblind});
    expect(where((x) => x.largeTargets), {AccessibilityMode.motor});
    expect(where((x) => x.emphasisedActions), {AccessibilityMode.cognitive});
    expect(where((x) => x.readableFont), {AccessibilityMode.dyslexia});
    expect(where((x) => x.persistentMessages),
        {AccessibilityMode.cognitive, AccessibilityMode.adhd, AccessibilityMode.blindness});
    expect(where((x) => x.readAloud), {AccessibilityMode.tts});
    expect(AccessibilityMode.visual.textScale, 1.3);
    expect(AccessibilityMode.none.textScale, 1.0);

    // Every mode except none changes something.
    for (final x in m.where((x) => x != AccessibilityMode.none)) {
      final any = x.reducesMotion || x.highContrast || x.focusOutlines || x.colorSafe || x.largeTargets ||
          x.emphasisedActions || x.readableFont || x.persistentMessages || x.readAloud || x.textScale != 1;
      expect(any, isTrue, reason: '$x has no effect');
    }
  });

  test('colourblind mode swaps red/green for vermillion/blue', () {
    AppColors.colorSafe = false;
    expect(AppColors.success, const Color(0xFF16A34A));
    expect(AppColors.danger, const Color(0xFFDC2626));
    AppColors.colorSafe = true;
    expect(AppColors.success, const Color(0xFF0072B2));
    expect(AppColors.danger, const Color(0xFFD55E00));
    AppColors.colorSafe = false;
  });

  test('dyslexia mode: readable font, no letter spacing in Arabic', () {
    AppFonts.readable = true;
    AppFonts.arabic = false;
    expect(AppFonts.heading(16).fontFamily, AppFonts.readableFamily);
    expect(AppFonts.heading(16).letterSpacing, 0.6);
    AppFonts.arabic = true;
    expect(AppFonts.heading(16).letterSpacing, isNull);
    expect(AppFonts.heading(16).wordSpacing, 2.5);
    AppFonts.readable = false;
    AppFonts.arabic = false;
    expect(AppFonts.heading(16).fontFamily, AppFonts.family);
  });

  test('theme: motor mode makes buttons bigger, reduced motion drops page transitions', () {
    final normal = AppTheme.light();
    final motor = AppTheme.light(a11y: AccessibilityMode.motor);
    final calm = AppTheme.light(a11y: AccessibilityMode.epilepsy);
    Size? minSize(ThemeData t) => t.filledButtonTheme.style!.minimumSize!.resolve({});
    expect(minSize(normal)!.height, 52);
    expect(minSize(motor)!.height, 60);
    expect(calm.pageTransitionsTheme.builders[TargetPlatform.android], isNot(
        normal.pageTransitionsTheme.builders[TargetPlatform.android]));
  });

  testWidgets('motion() is zero when animations are disabled', (tester) async {
    late Duration d;
    await tester.pumpWidget(MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: Builder(builder: (c) {
        d = motion(c, const Duration(milliseconds: 200));
        return const SizedBox();
      }),
    ));
    expect(d, Duration.zero);
  });

  testWidgets('read aloud collects the screen text in order, without its own button', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Column(children: [
        const Text('Hello'),
        const Text('What\'s on'),
        Semantics(label: 'Read aloud', button: true, child: const SizedBox(width: 10, height: 10)),
      ]),
    ));
    expect(ReadAloudService.screenText(), ['Hello', 'What\'s on']);
    handle.dispose();
  });

  testWidgets('read aloud includes icon-only buttons (tooltip names)', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      home: Column(children: [
        IconButton(tooltip: 'Settings', icon: const Icon(Icons.settings), onPressed: () {}),
        const Text('LOG IN'),
      ]),
    ));
    expect(ReadAloudService.screenText(), containsAllInOrder(['Settings', 'LOG IN']));
    handle.dispose();
  });

  testWidgets('custom round buttons grow to 56 dp in motor mode only', (tester) async {
    late double normal, motor;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: Builder(builder: (c) {
        normal = tapSize(c);
        return const SizedBox();
      }),
    ));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(a11y: AccessibilityMode.motor),
      home: Builder(builder: (c) {
        motor = tapSize(c);
        return const SizedBox();
      }),
    ));
    await tester.pumpAndSettle(); // the theme animates from one mode to the other
    expect(normal, 40);
    expect(motor, 56);
  });

  test('required (*) mark follows colourblind mode', () {
    AppColors.colorSafe = false;
    expect(AppColors.requiredMark, const Color(0xFFE81C07));
    AppColors.colorSafe = true;
    expect(AppColors.requiredMark, const Color(0xFFD55E00));
    AppColors.colorSafe = false;
  });
}
