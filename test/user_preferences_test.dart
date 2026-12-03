import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:taskflow/app/taskflow_app.dart';
import 'package:taskflow/core/user_preferences.dart';
import 'package:taskflow/features/tasks/data/local_task_repository.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    appRouter.go('/');
  });

  test('reads the default name and persists trimmed names', () async {
    final preferences = UserPreferences(SharedPreferencesAsync());

    expect(await preferences.readName(), 'Estudiante');

    await preferences.saveName('  Alex  ');
    final reopenedPreferences = UserPreferences(SharedPreferencesAsync());
    expect(await reopenedPreferences.readName(), 'Alex');
  });

  testWidgets('settings route saves the name and reloads it when reopened', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => TasksViewModel(LocalTaskRepository())..loadTasks(),
        child: const TaskFlowApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();

    expect(appRouter.state.uri.path, '/settings');
    expect(find.text('Configuración'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
      'Estudiante',
    );

    await tester.enterText(find.byType(TextFormField), 'Camila');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Nombre guardado'), findsOneWidget);

    appRouter.go('/');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Configuración'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextFormField>(find.byType(TextFormField)).controller!.text,
      'Camila',
    );
  });
}
