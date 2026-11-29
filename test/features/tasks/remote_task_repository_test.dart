import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/data/remote_task_repository.dart';
import 'package:taskflow/features/tasks/data/task_api_service.dart';
import 'package:taskflow/features/tasks/domain/task.dart';

class _FakeTaskApiService extends TaskApiService {
  _FakeTaskApiService() : super();

  final List<Task> tasks = [];
  final List<Task> updatedTasks = [];
  final List<int> deletedIds = [];
  int createCalls = 0;
  Object? writeError;

  @override
  Future<List<Task>> getTasks() async => List.unmodifiable(tasks);

  @override
  Future<Task> createTask(String title) async {
    if (writeError != null) throw writeError!;
    createCalls++;
    return Task(
      id: 201,
      title: title,
      description: 'Sin descripción (API)',
      priority: 'Sin prioridad (API)',
      isCompleted: false,
      userId: 2,
    );
  }

  @override
  Future<void> updateTask(Task task) async {
    if (writeError != null) throw writeError!;
    updatedTasks.add(task);
  }

  @override
  Future<void> deleteTask(int id) async {
    if (writeError != null) throw writeError!;
    deletedIds.add(id);
  }
}

void main() {
  test(
    'remote repository applies successful create, patch, and delete locally',
    () async {
      final service = _FakeTaskApiService();
      service.tasks.add(
        const Task(
          id: 1,
          title: 'Remote task',
          description: 'Sin descripción (API)',
          priority: 'Sin prioridad (API)',
          isCompleted: false,
          userId: 2,
        ),
      );
      final repository = RemoteTaskRepository(service);
      await repository.getTasks();

      final created = await repository.createTask(
        'Created task',
        'Local description',
        'Alta',
      );
      expect(created.id, 201);
      expect(created.description, 'Local description');
      expect(created.priority, 'Alta');
      expect(service.createCalls, 1);
      final secondCreated = await repository.createTask(
        'Second task',
        'Second description',
        'Media',
      );
      expect(secondCreated.id, isNot(created.id));

      final updated = created.copyWith(title: 'Updated title');
      await repository.updateTask(updated);
      expect(service.updatedTasks, [updated]);

      await repository.deleteTask(updated.id);
      expect(service.deletedIds, [updated.id]);
    },
  );

  test('failed remote writes do not mutate the repository cache', () async {
    final service = _FakeTaskApiService();
    const task = Task(
      id: 1,
      title: 'Remote task',
      description: 'Sin descripción (API)',
      priority: 'Sin prioridad (API)',
      isCompleted: false,
      userId: 2,
    );
    service.tasks.add(task);
    final repository = RemoteTaskRepository(service);
    await repository.getTasks();
    service.writeError = StateError('server unavailable');

    await expectLater(
      repository.createTask('New task', 'Details', 'Media'),
      throwsStateError,
    );
    await expectLater(
      repository.updateTask(task.copyWith(title: 'Changed title')),
      throwsStateError,
    );
    await expectLater(repository.deleteTask(task.id), throwsStateError);

    expect(await repository.getTasks(), [task]);
  });
}
