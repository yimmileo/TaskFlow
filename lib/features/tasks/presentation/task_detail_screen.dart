import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/task_failure.dart';
import '../domain/task.dart';
import 'tasks_view_model.dart';

class _TaskTitleDialog extends StatefulWidget {
  const _TaskTitleDialog({required this.task});

  final Task task;

  @override
  State<_TaskTitleDialog> createState() => _TaskTitleDialogState();
}

class _TaskTitleDialogState extends State<_TaskTitleDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.task.title);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      await context.read<TasksViewModel>().updateTask(
        widget.task.copyWith(title: _controller.text.trim()),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      final message = error is TaskFailure
          ? error.message
          : 'No se pudo actualizar.';
      if (error is! TaskFailure) {
        debugPrint(
          'Error inesperado al actualizar tarea ${widget.task.id}: $error',
        );
      }
      if (mounted) setState(() => _errorMessage = message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.watch<TasksViewModel>().isSaving;
    return AlertDialog(
      title: const Text('Editar título'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _controller,
              autofocus: true,
              enabled: !isSaving,
              decoration: const InputDecoration(labelText: 'Título'),
              validator: (value) {
                final title = value?.trim() ?? '';
                if (title.isEmpty) return 'Escribe un título.';
                if (title.length < 3) return 'Usa al menos 3 caracteres.';
                return null;
              },
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: isSaving ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: isSaving ? null : _submit,
          child: isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Guardar'),
        ),
      ],
    );
  }
}

class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final int? taskId;

  Future<void> _editTitle(BuildContext context, Task task) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => _TaskTitleDialog(task: task),
    );
    if (context.mounted && updated == true) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Tarea actualizada')));
    }
  }

  Future<void> _deleteTask(BuildContext context, Task task) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar tarea'),
        content: Text('¿Eliminar ${task.title}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await context.read<TasksViewModel>().deleteTask(task.id);
      if (context.mounted) context.pop();
    } catch (error) {
      final message = error is TaskFailure
          ? error.message
          : 'No se pudo eliminar la tarea.';
      if (error is! TaskFailure) {
        debugPrint('Error inesperado al eliminar tarea ${task.id}: $error');
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TasksViewModel>();
    final task = viewModel.findTask(taskId);

    return Scaffold(
      appBar: AppBar(title: const Text('Detalle de tarea')),
      body: task == null
          ? const Center(child: Text('No se encontró esta tarea.'))
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  task.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                Text(task.description),
                const SizedBox(height: 16),
                Text('Prioridad: ${task.priority}'),
                Text(
                  task.isCompleted ? 'Estado: completada' : 'Estado: pendiente',
                ),
                Text('Usuario: ${task.userId}'),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: viewModel.isSaving
                      ? null
                      : () {
                          context.read<TasksViewModel>().toggleCompleted(
                            task.id,
                          );
                        },
                  child: Text(
                    task.isCompleted
                        ? 'Marcar como pendiente'
                        : 'Marcar como completada',
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: viewModel.isSaving
                      ? null
                      : () => _editTitle(context, task),
                  child: Text(
                    viewModel.isSaving ? 'Guardando...' : 'Editar título',
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: viewModel.isSaving
                      ? null
                      : () => _deleteTask(context, task),
                  child: const Text('Eliminar tarea'),
                ),
              ],
            ),
    );
  }
}
