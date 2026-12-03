import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:taskflow/app/taskflow_app.dart';
import 'package:taskflow/core/task_failure.dart';
import 'package:taskflow/features/tasks/data/local_task_repository.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

class _PendingTaskRepository implements TaskRepository {
  final List<Completer<List<Task>>> requests = [];
  Object? createError;
  Object? updateError;
  Completer<Task>? pendingCreate;
  Completer<void>? pendingUpdate;

  @override
  Future<List<Task>> getTasks() {
    final request = Completer<List<Task>>();
    requests.add(request);
    return request.future;
  }

  @override
  void save(Task task) {}

  @override
  Future<Task> createTask(
    String title,
    String description,
    String priority,
  ) async {
    if (createError != null) throw createError!;
    if (pendingCreate != null) return pendingCreate!.future;
    return Task(
      id: 100,
      title: title,
      description: description,
      priority: priority,
      isCompleted: false,
      userId: 2,
    );
  }

  @override
  Future<void> updateTask(Task task) async {
    if (updateError != null) throw updateError!;
    if (pendingUpdate != null) return pendingUpdate!.future;
  }

  @override
  Future<void> deleteTask(int id) async {}
}

Widget createTestApp({TaskRepository? repository}) {
  return ChangeNotifierProvider(
    create: (_) =>
        TasksViewModel(repository ?? LocalTaskRepository())..loadTasks(),
    child: const TaskFlowApp(),
  );
}

void main() {
  setUp(() => appRouter.go('/'));

  testWidgets('shows five local tasks', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Mis tareas'), findsOneWidget);
    expect(find.byType(Card), findsNWidgets(5));
    expect(find.text('Definir las funciones de TaskFlow'), findsOneWidget);
    expect(find.text('Prioridad: Alta'), findsNWidgets(3));
    expect(find.byIcon(Icons.check_circle), findsOneWidget);
  });

  testWidgets('the task list scrolls to the final task', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();
    expect(find.text('Preparar la evidencia del avance'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();

    expect(find.text('Preparar la evidencia del avance'), findsOneWidget);
  });

  testWidgets('search, pending filter, and clear update visible tasks', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsNWidgets(5));

    await tester.enterText(find.byType(TextField), 'tAsKfLoW');
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsOneWidget);
    expect(find.text('Definir las funciones de TaskFlow'), findsOneWidget);

    await tester.tap(find.text('Solo pendientes'));
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsNothing);
    expect(find.text('No hay resultados para estos filtros.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'dIsEñAr');
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsOneWidget);
    expect(find.text('Diseñar la pantalla de tareas'), findsOneWidget);

    await tester.tap(find.text('Limpiar filtros'));
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsNWidgets(5));
    expect(find.text('No hay resultados para estos filtros.'), findsNothing);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
  });

  testWidgets('completion updates detail and list through shared view model', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Diseñar la pantalla de tareas'));
    await tester.pumpAndSettle();

    expect(appRouter.state.uri.path, '/task/2');
    expect(find.text('Prioridad: Alta'), findsOneWidget);
    expect(find.text('Estado: pendiente'), findsOneWidget);
    expect(find.text('Usuario: 1'), findsOneWidget);

    await tester.tap(find.text('Marcar como completada'));
    await tester.pumpAndSettle();

    expect(find.text('Estado: completada'), findsOneWidget);
    expect(find.text('Marcar como pendiente'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(appRouter.state.uri.path, '/');
    final taskTile = find.ancestor(
      of: find.text('Diseñar la pantalla de tareas'),
      matching: find.byType(ListTile),
    );
    expect(
      find.descendant(of: taskTile, matching: find.byIcon(Icons.check_circle)),
      findsOneWidget,
    );

    await tester.tap(find.text('Diseñar la pantalla de tareas'));
    await tester.pumpAndSettle();
    expect(find.text('Estado: completada'), findsOneWidget);
  });

  testWidgets('shows a message for invalid or unknown task routes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();

    appRouter.go('/task/not-a-number');
    await tester.pumpAndSettle();
    expect(find.text('No se encontró esta tarea.'), findsOneWidget);

    appRouter.go('/task/999');
    await tester.pumpAndSettle();
    expect(find.text('No se encontró esta tarea.'), findsOneWidget);

    appRouter.go('/missing');
    await tester.pumpAndSettle();
    expect(find.text('No se encontró esta tarea.'), findsOneWidget);
  });

  testWidgets('validates required fields and returns a dated task draft', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nueva tarea'));
    await tester.pumpAndSettle();

    expect(appRouter.state.uri.path, '/new');
    expect(find.text('Elegir fecha opcional'), findsOneWidget);

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un título.'), findsOneWidget);
    expect(find.text('Escribe una descripción.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'AB');
    await tester.enterText(find.byType(TextFormField).at(1), 'Preparar examen');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Usa al menos 3 caracteres.'), findsOneWidget);
    expect(find.text('Escribe una descripción.'), findsNothing);

    await tester.enterText(find.byType(TextFormField).at(0), 'Repasar Dart');
    await tester.tap(find.text('Media'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Alta').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Elegir fecha opcional'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Fecha límite:'), findsOneWidget);

    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(appRouter.state.uri.path, '/');
    expect(find.text('Tarea creada'), findsOneWidget);
    expect(find.text('Repasar Dart'), findsOneWidget);
  });

  testWidgets('cancelling the form returns without a confirmation message', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nueva tarea'));
    await tester.pumpAndSettle();
    expect(appRouter.state.uri.path, '/new');

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(appRouter.state.uri.path, '/');
    expect(find.textContaining('Formulario válido:'), findsNothing);
    await tester.tap(find.text('Diseñar la pantalla de tareas'));
    await tester.pumpAndSettle();
    expect(appRouter.state.uri.path, '/task/2');
  });

  testWidgets('a failed create shows an error instead of success', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _PendingTaskRepository()
      ..createError = const TaskFailure('La API respondió con HTTP 503.');

    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pump();
    repository.requests[0].complete([]);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Nueva tarea'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Nueva tarea');
    await tester.enterText(find.byType(TextFormField).at(1), 'Descripción');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('La API respondió con HTTP 503.'), findsOneWidget);
    expect(find.text('Tarea creada'), findsNothing);
  });

  testWidgets('create action is disabled while the POST request is pending', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _PendingTaskRepository()
      ..pendingCreate = Completer<Task>();

    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pump();
    repository.requests[0].complete([]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nueva tarea'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Nueva tarea');
    await tester.enterText(find.byType(TextFormField).at(1), 'Descripción');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final createButton = tester.widget<FloatingActionButton>(
      find.byType(FloatingActionButton),
    );
    expect(createButton.onPressed, isNull);
    expect(find.text('Guardando...'), findsOneWidget);

    repository.pendingCreate!.complete(
      const Task(
        id: 100,
        title: 'Nueva tarea',
        description: 'Descripción',
        priority: 'Media',
        isCompleted: false,
        userId: 2,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tarea creada'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ListTile),
        matching: find.text('Nueva tarea'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('edits a title and deletes only after confirmation', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diseñar la pantalla de tareas'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Editar título'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Planificar la semana');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Planificar la semana'), findsOneWidget);
    expect(find.text('Tarea actualizada'), findsOneWidget);

    await tester.tap(find.text('Eliminar tarea'));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar Planificar la semana?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(appRouter.state.uri.path, '/task/2');
    expect(find.text('Planificar la semana'), findsOneWidget);

    await tester.tap(find.text('Eliminar tarea'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar').last);
    await tester.pumpAndSettle();

    expect(appRouter.state.uri.path, '/');
    expect(find.text('Planificar la semana'), findsNothing);
  });

  testWidgets('edit save is disabled while the PATCH request is pending', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _PendingTaskRepository()
      ..pendingUpdate = Completer<void>();

    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pump();
    repository.requests[0].complete([
      const Task(
        id: 2,
        title: 'Task before update',
        description: 'Details',
        priority: 'Media',
        isCompleted: false,
        userId: 2,
      ),
    ]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Task before update'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar título'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Task after update');
    await tester.tap(find.text('Guardar'));
    await tester.pump();

    expect(repository.pendingUpdate!.isCompleted, isFalse);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Cancelar'))
          .onPressed,
      isNull,
    );

    repository.pendingUpdate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Task after update'), findsOneWidget);
    expect(find.text('Tarea actualizada'), findsOneWidget);
  });

  testWidgets('a failed edit keeps the old title and shows the API failure', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _PendingTaskRepository()
      ..updateError = const TaskFailure('El servidor tardó demasiado.');

    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pump();
    repository.requests[0].complete([
      const Task(
        id: 2,
        title: 'Task before update',
        description: 'Details',
        priority: 'Media',
        isCompleted: false,
        userId: 2,
      ),
    ]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Task before update'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar título'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Changed title');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('El servidor tardó demasiado.'), findsOneWidget);
    expect(find.text('Tarea actualizada'), findsNothing);
    expect(find.text('Task before update'), findsOneWidget);
  });

  testWidgets('saves a valid draft without an optional date', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(createTestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nueva tarea'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Leer Flutter');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Revisar la documentación',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(appRouter.state.uri.path, '/');
    expect(find.text('Tarea creada'), findsOneWidget);
    expect(find.text('Leer Flutter'), findsOneWidget);
  });

  testWidgets('shows loading, empty response, and refreshes successfully', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _PendingTaskRepository();

    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(repository.requests, hasLength(1));

    repository.requests[0].complete([]);
    await tester.pumpAndSettle();

    expect(find.text('Todavía no hay tareas para mostrar.'), findsOneWidget);
    expect(find.text('Actualizar'), findsOneWidget);
    expect(find.text('Reintentar'), findsNothing);

    await tester.tap(find.text('Actualizar'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(repository.requests, hasLength(2));

    repository.requests[1].complete([
      const Task(
        id: 20,
        title: 'Tarea remota de prueba',
        description: 'Sin descripción (API)',
        priority: 'Sin prioridad (API)',
        isCompleted: false,
        userId: 2,
      ),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Tarea remota de prueba'), findsOneWidget);
    expect(find.text('Actualizar'), findsNothing);
  });

  testWidgets('shows an error and retry loads tasks without restarting', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _PendingTaskRepository();

    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pump();
    repository.requests[0].completeError(
      const TaskFailure('Revisa tu conexión a internet.'),
    );
    await tester.pumpAndSettle();

    expect(find.text('Revisa tu conexión a internet.'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Actualizar'), findsNothing);

    await tester.tap(find.text('Reintentar'));
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(repository.requests, hasLength(2));

    repository.requests[1].complete([
      const Task(
        id: 21,
        title: 'Tarea recuperada',
        description: 'Sin descripción (API)',
        priority: 'Sin prioridad (API)',
        isCompleted: false,
        userId: 2,
      ),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Tarea recuperada'), findsOneWidget);
    expect(find.text('Revisa tu conexión a internet.'), findsNothing);
  });

  testWidgets('the toolbar refresh button requests updated tasks', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(400, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _PendingTaskRepository();

    await tester.pumpWidget(createTestApp(repository: repository));
    await tester.pump();
    repository.requests[0].complete([
      const Task(
        id: 22,
        title: 'Tarea antes de actualizar',
        description: 'Sin descripción (API)',
        priority: 'Sin prioridad (API)',
        isCompleted: false,
        userId: 2,
      ),
    ]);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Actualizar tareas'));
    await tester.pump();

    expect(repository.requests, hasLength(2));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.requests[1].complete([]);
    await tester.pumpAndSettle();
    expect(find.text('Todavía no hay tareas para mostrar.'), findsOneWidget);
  });
}
