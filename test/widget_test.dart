// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// Importa tu archivo main.dart donde está definida MyApp y las otras pantallas
import 'package:casetrack/main.dart'; // Asegúrate que 'dai_05' sea el nombre de tu paquete

void main() {
  // Test del contador original, comentado o eliminado ya que no aplica a la app actual
  /*
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that our counter starts at 0.
    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    // Tap the '+' icon and trigger a frame.
    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    // Verify that our counter has incremented.
    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);
  });
  */

  // Test para verificar el Header de la aplicación
  testWidgets('App Header muestra el título y subtítulo correctos',
      (WidgetTester tester) async {
    // 1. Construye el widget principal de tu aplicación.
    await tester.pumpWidget(const MyApp());

    // 2. Verifica que el título principal del sistema esté presente.
    expect(find.text('Sistema Disciplinario'), findsOneWidget);

    // 3. Verifica que el subtítulo del header también esté presente.
    expect(find.text('Dirección de Asuntos Internos'), findsOneWidget);

    // 4. (Opcional) Verificar la presencia del ícono del escudo en el header.
    // Para esto, sería ideal si el Icon en tu main.dart tuviera una Key,
    // pero también podemos buscarlo por tipo si es el único así destacado.
    // Ejemplo (puede necesitar ajustes si hay muchos Icon widgets):
    // expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
  });

  // Test para verificar elementos de la pantalla "Panel de Control"
  testWidgets('Panel de Control muestra su subtítulo y filtros iniciales',
      (WidgetTester tester) async {
    // 1. Construye el widget principal.
    await tester.pumpWidget(const MyApp());

    // 2. Verifica que el subtítulo contextual del Panel de Control esté presente.
    // El DefaultTabController debería mostrar la primera pestaña (Panel de Control) por defecto.
    expect(
        find.text(
            'Monitoreo integral de casos disciplinarios y métricas de rendimiento.'),
        findsOneWidget);

    // 3. Verifica que el filtro de Período esté presente con su valor por defecto.
    // Para encontrar el DropdownButtonFormField o su valor, a veces es más fácil
    // buscar por el texto que muestra.
    expect(find.text('Últimos 30 días'),
        findsOneWidget); // Esto buscará el texto visible

    // 4. Verifica que el botón/filtro de Provincias esté presente con su texto inicial.
    expect(find.text('Seleccionar provincias'), findsOneWidget);

    // 5. (Opcional) Verificar la presencia de las etiquetas de los filtros.
    expect(find.text('Período:'), findsOneWidget);
    expect(find.text('Provincias:'), findsOneWidget);
  });

  // Test de ejemplo para interactuar con el filtro de Período
  testWidgets('Panel de Control - Filtro de Período puede ser cambiado',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Encuentra el DropdownButtonFormField de Período.
    // Puede ser más robusto encontrarlo por una Key si se la añades en main.dart,
    // o por un ancestro común si la estructura es compleja.
    // Por ahora, asumiremos que el texto 'Últimos 30 días' es suficientemente único.
    expect(find.text('Últimos 30 días'), findsOneWidget);

    // Toca el Dropdown para abrir las opciones.
    // Primero, encuentra el widget del Dropdown. Si el DropdownButtonFormField tiene un texto
    // que se muestra antes de abrir (como 'Últimos 30 días'), puedes intentar tocar ese.
    // O, si hay un Icono de flecha distintivo, puedes buscar ese ícono.
    // Vamos a intentar encontrar el widget que contiene el texto.
    await tester.tap(find.text('Últimos 30 días'));
    await tester
        .pumpAndSettle(); // pumpAndSettle para esperar que las animaciones terminen (el menú desplegable aparezca)

    // Verifica que una de las opciones del menú esté visible (ej. 'Últimos 7 días')
    expect(find.text('Últimos 7 días').last,
        findsOneWidget); // .last por si el texto también está en el botón cerrado.

    // Toca la nueva opción.
    await tester.tap(find.text('Últimos 7 días').last);
    await tester
        .pumpAndSettle(); // Espera que el menú se cierre y el estado se actualice.

    // Verifica que el valor del filtro haya cambiado.
    expect(find.text('Últimos 7 días'),
        findsOneWidget); // Ahora debería haber solo una instancia de este texto visible
    expect(find.text('Últimos 30 días'),
        findsNothing); // El valor anterior ya no debería estar
  });

  // Puedes añadir más tests aquí, por ejemplo, para simular la apertura del diálogo de Provincias:
  testWidgets('Panel de Control - Diálogo de Provincias se abre',
      (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    // Encuentra y toca el filtro de Provincias
    await tester.tap(find.text('Seleccionar provincias'));
    await tester.pumpAndSettle(); // Para que el diálogo aparezca

    // Verifica que el título del diálogo esté presente
    expect(find.text('Seleccionar Provincias'),
        findsOneWidget); // Título del AlertDialog

    // Verifica que el campo de búsqueda esté presente
    expect(find.widgetWithText(TextField, 'Buscar provincia...'),
        findsOneWidget); // Por hintText

    // Verifica que el botón "Aplicar" esté presente
    expect(find.widgetWithText(ElevatedButton, 'Aplicar'), findsOneWidget);

    // Puedes cerrar el diálogo para terminar el test limpiamente
    // (si no, podría afectar a tests subsiguientes)
    // await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    // await tester.pumpAndSettle();
  });
}
