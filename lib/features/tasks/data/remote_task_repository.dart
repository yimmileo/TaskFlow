import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/task_failure.dart';
import '../domain/task.dart';
import 'task_api_service.dart';
import 'task_repository.dart';

class RemoteTaskRepository implements TaskRepository {
  RemoteTaskRepository(this._apiService);

  final TaskApiService _apiService;
  List<Task> _tasks = [];

  Future<T> _request<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (error) {
      debugPrint('Task API request failed: $error');
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        throw const TaskFailure('El servidor tardó demasiado.');
      }
      final statusCode = error.response?.statusCode;
      if (statusCode != null) {
        throw TaskFailure('La API respondió con HTTP $statusCode.');
      }
      throw const TaskFailure('Revisa tu conexión a internet.');
    } on FormatException catch (error) {
      debugPrint('Task API returned an invalid response: $error');
      throw const TaskFailure('La API devolvió datos inesperados.');
    }
  }

  @override
  Future<List<Task>> getTasks() async {
    final tasks = await _request(_apiService.getTasks);
    _tasks = tasks;
    return List.unmodifiable(_tasks);
  }

  @override
  void save(Task task) {
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index == -1) return;
    _tasks[index] = task;
  }

  @override
  Future<Task> createTask(
    String title,
    String description,
    String priority,
  ) async {
    final response = await _request(() => _apiService.createTask(title));
    final id = _tasks.any((item) => item.id == response.id)
        // JSONPlaceholder returns the same simulated id for every POST.
        ? _tasks.map((item) => item.id).reduce((a, b) => a > b ? a : b) + 1
        : response.id;
    final task = Task(
      id: id,
      title: title,
      description: description,
      priority: priority,
      isCompleted: false,
      userId: response.userId,
    );
    _tasks = [..._tasks, task];
    return task;
  }

  @override
  Future<void> updateTask(Task task) async {
    await _request(() => _apiService.updateTask(task));
    save(task);
  }

  @override
  Future<void> deleteTask(int id) async {
    await _request(() => _apiService.deleteTask(id));
    _tasks = _tasks.where((task) => task.id != id).toList();
  }
}
