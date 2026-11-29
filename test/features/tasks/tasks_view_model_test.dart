import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';
import 'package:taskflow/features/tasks/presentation/tasks_view_model.dart';

class _FakeTaskRepository implements TaskRepository {
  _FakeTaskRepository(this.tasks);

  final List<Task> tasks;
  final List<Task> savedTasks = [];
  int getTasksCalls = 0;
  Object? error;
  Object? writeError;

  @override
  Future<List<Task>> getTasks() async {
    getTasksCalls++;
    if (error case final error?) throw error;
    return List.unmodifiable(tasks);
  }

  @override
  void save(Task task) {
    savedTasks.add(task);
  }

  @override
  Future<Task> createTask(
    String title,
    String description,
    String priority,
  ) async {
    if (writeError != null) throw writeError!;
    final task = Task(
      id: tasks.isEmpty ? 1 : tasks.last.id + 1,
      title: title,
      description: description,
      priority: priority,
      isCompleted: false,
      userId: 2,
    );
    tasks.add(task);
    return task;
  }

  @override
  Future<void> updateTask(Task task) async {
    if (writeError != null) throw writeError!;
    final index = tasks.indexWhere((item) => item.id == task.id);
    if (index >= 0) tasks[index] = task;
  }

  @override
  Future<void> deleteTask(int id) async {
    if (writeError != null) throw writeError!;
    tasks.removeWhere((task) => task.id == id);
  }
}

void main() {
  test('Task.fromJson maps API fields and applies explicit defaults', () {
    final task = Task.fromJson({
      'id': 8,
      'userId': 2,
      'title': 'Task from API',
      'completed': true,
    });

    expect(task.id, 8);
    expect(task.userId, 2);
    expect(task.title, 'Task from API');
    expect(task.isCompleted, isTrue);
    expect(task.description, 'Sin descripción (API)');
    expect(task.priority, 'Sin prioridad (API)');
  });

  test('loading and toggling uses the cached task list', () async {
    const task = Task(
      id: 8,
      title: 'Task from API',
      description: 'Sin descripción (API)',
      priority: 'Sin prioridad (API)',
      isCompleted: false,
      userId: 2,
    );
    final repository = _FakeTaskRepository([task]);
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
    final repository = _FakeTaskRepository([]);
    repository.error = StateError('network unavailable');
    final viewModel = TasksViewModel(repository);

    await viewModel.loadTasks();

    expect(viewModel.isLoading, isFalse);
    expect(viewModel.errorMessage, 'No se pudieron cargar las tareas.');
    expect(viewModel.tasks, isEmpty);
    expect(viewModel.isEmpty, isFalse);
  });

  test('a successful empty response is distinct from an error', () async {
    final viewModel = TasksViewModel(_FakeTaskRepository([]));

    await viewModel.loadTasks();

    expect(viewModel.isLoading, isFalse);
    expect(viewModel.errorMessage, isNull);
    expect(viewModel.isEmpty, isTrue);
  });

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
      final repository = _FakeTaskRepository([initialTask]);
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
    final repository = _FakeTaskRepository([task]);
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
  });
}
