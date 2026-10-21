import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perpus_mobile/presentation/widgets/empty_state.dart';

void main() {
  testWidgets('Renders empty state widget for recommendations', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmptyState(
            icon: Icons.recommend_outlined,
            title: 'No Recommendations Yet',
            subtitle: 'Recommendations will appear based on your reading interests.',
            useIllustration: false,
          ),
        ),
      ),
    );

    expect(find.text('No Recommendations Yet'), findsOneWidget);
    expect(find.text('Recommendations will appear based on your reading interests.'), findsOneWidget);
    expect(find.byIcon(Icons.recommend_outlined), findsNothing); // useIllustration is false
  });
}
