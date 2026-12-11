import 'package:albion_refiner/main.dart';
import 'package:albion_refiner/logic/refining_chain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App opens directly on the refining chain', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AlbionRefiner());
    await tester.pumpAndSettle();
    expect(find.text('Albion Refiner'), findsOneWidget);
    expect(find.text('1 · Materials you already have'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Quick calculator'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Existing saved chain opens without changing its records',
      (tester) async {
    final chain = RefiningChain()
      ..end = 4
      ..startingQuantity = 1334
      ..startingPrice = 105;
    final step = chain.tiers[4]!
      ..rawAvailable = 4995
      ..rawPrice = 136;
    ChainCalculator.recordRemaining(chain, step,
        output: 2103,
        rawRemaining: 2334,
        lowerRemaining: 0,
        stationCharge: 11792);
    final saved = chain.encode();
    SharedPreferences.setMockInitialValues({'albion_chain_v1': saved});
    await tester.pumpWidget(const AlbionRefiner());
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('T4 planks · Refined'), 300,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('T4 planks · Refined'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('albion_chain_v1'), saved);
    expect(tester.takeException(), isNull);
  });
}
