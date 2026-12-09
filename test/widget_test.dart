import 'package:flutter_test/flutter_test.dart';
import 'package:catalogo_comunitario/main.dart';

void main() {
  testWidgets('Exibe o nome do aplicativo', (WidgetTester tester) async {
    await tester.pumpWidget(const CatalogoApp());

    expect(find.text('Catálogo Comunitário'), findsOneWidget);
  });
}