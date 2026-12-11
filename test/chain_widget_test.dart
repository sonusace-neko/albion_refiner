import 'package:albion_refiner/main.dart';
import 'package:albion_refiner/logic/refining_chain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
      'Record refining calculates silver from quantities and saved prices',
      (tester) async {
    final chain = RefiningChain();
    chain.tiers[4]!
      ..rawPrice = 136
      ..rawAvailable = 300
      ..stationRate = 312
      ..nutrition = 3;
    SharedPreferences.setMockInitialValues({'albion_chain_v1': chain.encode()});
    await tester.pumpWidget(const AlbionRefiner());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Record refining').first, 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Record refining').first);
    await tester.pumpAndSettle();
    expect(find.text('Added cost (silver)'), findsNothing);
    await tester.enterText(
        find.byKey(const ValueKey('chain-dialog-Finished items made')), '100');
    await tester.enterText(
        find.byKey(const ValueKey('chain-dialog-Raw materials remaining')),
        '170');
    await tester.enterText(
        find.byKey(
            const ValueKey('chain-dialog-T3 refined materials remaining')),
        '940');
    await tester.pumpAndSettle();
    expect(find.text('18,616.0 silver'), findsOneWidget);
    await tester.ensureVisible(find.text('Save actual result'));
    await tester.tap(find.text('Save actual result'));
    await tester.pumpAndSettle();
    expect(find.text('T4 planks · Refined'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    final saved = RefiningChain.decode(prefs.getString('albion_chain_v1')!);
    expect(saved.tiers[4]!.actualAddedCost, 18616);
    expect(saved.tiers[4]!.actualRaw, 130);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'Actual breakdown reconciles the recorded session before sale profit',
      (tester) async {
    final chain = RefiningChain()
      ..end = 4
      ..startingQuantity = 1334
      ..startingPrice = 105
      ..sellPrice = 375;
    final step = chain.tiers[4]!
      ..rawAvailable = 4995
      ..rawPrice = 136;
    ChainCalculator.recordRemaining(chain, step,
        output: 2103,
        rawRemaining: 2334,
        lowerRemaining: 0,
        stationCharge: 11792);
    SharedPreferences.setMockInitialValues({'albion_chain_v1': chain.encode()});
    await tester.pumpWidget(const AlbionRefiner());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('3 · Refining breakdown'), 400,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Materials you started with'), findsOneWidget);
    expect(find.text('819,390.0 silver'), findsOneWidget);
    expect(find.text('Station payments'), findsOneWidget);
    expect(find.text('11,792.0 silver'), findsOneWidget);
    expect(find.text('Leftover value'), findsOneWidget);
    expect(find.text('317,424.0 silver'), findsOneWidget);
    expect(find.text('Download PDF'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('T4 - 2,103 planks made'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('T4 - 2,103 planks made'));
    await tester.pumpAndSettle();
    expect(find.text('wood returned'), findsOneWidget);
    expect(find.text('1,545 items'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('4 · Final output & sale'), 400,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Expected profit · recorded production cost'),
        findsOneWidget);
    await tester.scrollUntilVisible(find.text('5 · Your actual progress'), 400,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Realized ROI on sold items: — (record a sale first)'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final width in [320.0, 375.0, 390.0, 430.0, 768.0, 1280.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Chain layout and help at $width / $scale', (tester) async {
        tester.view.physicalSize = Size(width, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({});
        await tester.pumpWidget(MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: const AlbionRefiner(),
        ));
        await tester.pumpAndSettle();
        expect(find.text('1 · Materials you already have'), findsOneWidget);
        final help =
            find.byKey(const ValueKey('help-Refined materials you have'));
        await tester.ensureVisible(help);
        await tester.tap(help);
        await tester.pumpAndSettle();
        expect(find.textContaining('Your next refining step'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('1 · Materials you already have'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
            find.text('5 · Your actual progress'), 300,
            scrollable: find.byType(Scrollable).first);
        expect(find.text('0 of 2 tiers refined'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
