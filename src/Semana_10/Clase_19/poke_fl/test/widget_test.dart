import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pokemonapi/main.dart';

void main() {
  testWidgets('Renderiza el título de la lista de Pokémon', (tester) async {
    await tester.pumpWidget(const PokemonApp());

    expect(find.text('Lista de Pokémon'), findsOneWidget);
    expect(find.byIcon(Icons.refresh), findsOneWidget);
  });
}
