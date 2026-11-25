import 'package:flutter_test/flutter_test.dart';

import 'package:image_describer/main.dart';

void main() {
  testWidgets('Pokazuje ekran startowy z CTA wyboru zdjęcia', (tester) async {
    await tester.pumpWidget(const ImageDescriberApp());
    await tester.pump();

    expect(find.text('Opisz zdjęcie'), findsWidgets);
    expect(find.textContaining('Wybierz zdjęcie'), findsOneWidget);
  });
}
