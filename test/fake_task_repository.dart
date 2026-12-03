import 'dart:async';

import 'package:taskflow/features/tasks/data/task_repository.dart';
import 'package:taskflow/features/tasks/domain/task.dart';

class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository(this.tasks);

  final List<Task> tasks;
  final List<Task> savedTasks = [];
  int getTasksCalls = 0;
  int createCalls = 0;
  Object? error;
  Object? writeError;
  Completer<Task>? pendingCreate;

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
    createCalls++;
    if (pendingCreate != null) return pendingCreate!.future;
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
