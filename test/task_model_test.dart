import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/features/tasks/domain/task.dart';

void main() {
  test('maps completed and defaults missing fields from API JSON', () {
    final task = Task.fromJson({
      'id': 7,
      'title': 'Preparar demo',
      'completed': true,
      'userId': 1,
    });

    expect(task.id, 7);
    expect(task.title, 'Preparar demo');
    expect(task.isCompleted, isTrue);
    expect(task.description, 'Sin descripción (API)');
    expect(task.priority, 'Sin prioridad (API)');
  });
}
