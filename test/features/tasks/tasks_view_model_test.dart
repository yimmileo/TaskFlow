import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/core/task_failure.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

import '../../fake_task_repository.dart';

void main() {
  test('loading and toggling uses the cached task list', () async {
    const task = Task(
      id: 8,
      title: 'Task from API',
      description: 'Sin descripción (API)',
      priority: 'Sin prioridad (API)',
      isCompleted: false,
      userId: 2,
    );
    final repository = FakeTaskRepository([task]);
    final viewModel = TasksViewModel(repository);

    final loading = viewModel.loadTasks();
    expect(viewModel.isLoading, isTrue);
    final duplicateLoading = viewModel.loadTasks();
    expect(repository.getTasksCalls, 1);
    await duplicateLoading;
    await loading;

    expect(viewModel.isLoading, isFalse);
    expect(viewModel.isEmpty, isFalse);
    expect(viewModel.tasks, [task]);
    expect(viewModel.findTask(8), task);

    viewModel.toggleCompleted(8);

    expect(repository.getTasksCalls, 1);
    expect(repository.savedTasks.single.isCompleted, isTrue);
    expect(viewModel.findTask(8)?.isCompleted, isTrue);
  });

  test('loading failure exposes an error state and clears loading', () async {
    final repository = FakeTaskRepository([]);
    repository.error = StateError('network unavailable');
    final viewModel = TasksViewModel(repository);

    await viewModel.loadTasks();

    expect(viewModel.isLoading, isFalse);
    expect(viewModel.errorMessage, 'Ocurrió un problema inesperado.');
    expect(viewModel.tasks, isEmpty);
    expect(viewModel.isEmpty, isFalse);
  });

  test('shows translated loading failures and retries successfully', () async {
    const task = Task(
      id: 8,
      title: 'Recovered task',
      description: 'Details',
      priority: 'Media',
      isCompleted: false,
      userId: 2,
    );
    final repository = FakeTaskRepository([]);
    repository.error = const TaskFailure('Revisa tu conexión a internet.');
    final viewModel = TasksViewModel(repository);

    await viewModel.loadTasks();
    expect(viewModel.errorMessage, 'Revisa tu conexión a internet.');
    expect(viewModel.isLoading, isFalse);

    repository.error = null;
    repository.tasks.add(task);
    await viewModel.loadTasks();
    expect(viewModel.errorMessage, isNull);
    expect(viewModel.tasks, [task]);
  });

  test('a successful empty response is distinct from an error', () async {
    final viewModel = TasksViewModel(FakeTaskRepository([]));

    await viewModel.loadTasks();

    expect(viewModel.isLoading, isFalse);
    expect(viewModel.errorMessage, isNull);
    expect(viewModel.isEmpty, isTrue);
  });

  test(
    'search and pending filters derive results without reloading tasks',
    () async {
      final repository = FakeTaskRepository([
        const Task(
          id: 1,
          title: 'Review Flutter',
          description: '',
          priority: 'Media',
          isCompleted: true,
          userId: 1,
        ),
        const Task(
          id: 2,
          title: 'Plan the week',
          description: '',
          priority: 'Baja',
          isCompleted: false,
          userId: 1,
        ),
        const Task(
          id: 3,
          title: 'Review notes',
          description: '',
          priority: 'Alta',
          isCompleted: false,
          userId: 1,
        ),
      ]);
      final viewModel = TasksViewModel(repository);
      await viewModel.loadTasks();

      viewModel.setQuery(' fLuTtEr ');
      expect(viewModel.visibleTasks.map((task) => task.id), [1]);

      viewModel.setOnlyPending(true);
      expect(viewModel.visibleTasks, isEmpty);

      viewModel.setQuery('REVIEW');
      expect(viewModel.visibleTasks.map((task) => task.id), [3]);

      viewModel.clearFilters();
      expect(viewModel.visibleTasks, hasLength(3));
      expect(viewModel.tasks, hasLength(3));
      expect(repository.getTasksCalls, 1);
      expect(viewModel.query, isEmpty);
      expect(viewModel.onlyPending, isFalse);
    },
  );

  test(
    'create, update, and delete mutate the view model after repository success',
    () async {
      const initialTask = Task(
        id: 8,
        title: 'Initial task',
        description: 'Original description',
        priority: 'Media',
        isCompleted: false,
        userId: 2,
      );
      final repository = FakeTaskRepository([initialTask]);
      final viewModel = TasksViewModel(repository);
      await viewModel.loadTasks();

      await viewModel.createTask('Created task', 'Draft details', 'Alta');
      final created = viewModel.findTask(9)!;
      expect(created.title, 'Created task');
      expect(viewModel.tasks, hasLength(2));

      final updated = created.copyWith(title: 'Updated task');
      await viewModel.updateTask(updated);
      expect(viewModel.findTask(9)?.title, 'Updated task');

      await viewModel.deleteTask(9);
      expect(viewModel.findTask(9), isNull);
      expect(viewModel.tasks, [initialTask]);
    },
  );

  test('failed repository writes do not update the view model', () async {
    const task = Task(
      id: 8,
      title: 'Initial task',
      description: 'Original description',
      priority: 'Media',
      isCompleted: false,
      userId: 2,
    );
    final repository = FakeTaskRepository([task]);
    final viewModel = TasksViewModel(repository);
    await viewModel.loadTasks();
    repository.writeError = StateError('server unavailable');

    await expectLater(
      viewModel.createTask('New task', 'Details', 'Alta'),
      throwsStateError,
    );
    await expectLater(
      viewModel.updateTask(task.copyWith(title: 'Changed title')),
      throwsStateError,
    );
    await expectLater(viewModel.deleteTask(task.id), throwsStateError);

    expect(viewModel.tasks, [task]);
    expect(viewModel.findTask(task.id)?.title, task.title);
    expect(viewModel.isSaving, isFalse);
  });

  test(
    'saving state blocks duplicate creates and resets after completion',
    () async {
      final repository = FakeTaskRepository([]);
      final viewModel = TasksViewModel(repository);
      final created = Task(
        id: 1,
        title: 'New task',
        description: 'Details',
        priority: 'Alta',
        isCompleted: false,
        userId: 2,
      );
      repository.pendingCreate = Completer<Task>();

      final firstCreate = viewModel.createTask('New task', 'Details', 'Alta');
      expect(viewModel.isSaving, isTrue);
      await expectLater(
        viewModel.createTask('Duplicate', 'Details', 'Alta'),
        throwsA(isA<TaskFailure>()),
      );
      expect(repository.createCalls, 1);

      repository.pendingCreate!.complete(created);
      await firstCreate;
      expect(viewModel.isSaving, isFalse);
      expect(viewModel.tasks, [created]);
    },
  );
}
