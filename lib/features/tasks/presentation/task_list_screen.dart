import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/task_failure.dart';
import 'task_form_screen.dart';
import 'task_search_controls.dart';
import 'tasks_view_model.dart';

class TaskListScreen extends StatelessWidget {
  const TaskListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<TasksViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis tareas'),
        actions: [
          IconButton(
            tooltip: 'Actualizar tareas',
            onPressed: viewModel.isLoading || viewModel.isSaving
                ? null
                : () => context.read<TasksViewModel>().loadTasks(),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Configuración',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: _buildBody(context, viewModel),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: viewModel.isSaving
            ? null
            : () async {
                final draft = await context.push<TaskDraft>('/new');
                if (!context.mounted || draft == null) return;
                try {
                  await context.read<TasksViewModel>().createTask(
                    draft.title,
                    draft.description,
                    draft.priority,
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Tarea creada')),
                    );
                  }
                } catch (error) {
                  final message = error is TaskFailure
                      ? error.message
                      : 'No se pudo crear la tarea.';
                  if (error is! TaskFailure) {
                    debugPrint('Error inesperado al crear tarea: $error');
                  }
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(message)));
                  }
                }
              },
        icon: const Icon(Icons.add),
        label: Text(viewModel.isSaving ? 'Guardando...' : 'Nueva tarea'),
      ),
    );
  }

  Widget _buildBody(BuildContext context, TasksViewModel viewModel) {
    if (viewModel.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (viewModel.errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(viewModel.errorMessage!),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => context.read<TasksViewModel>().loadTasks(),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (viewModel.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Todavía no hay tareas para mostrar.'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => context.read<TasksViewModel>().loadTasks(),
              child: const Text('Actualizar'),
            ),
          ],
        ),
      );
    }

    final visibleTasks = viewModel.visibleTasks;
    return Column(
      children: [
        const TaskSearchControls(),
        if (visibleTasks.isEmpty)
          const Expanded(
            child: Center(child: Text('No hay resultados para estos filtros.')),
          )
        else
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => context.read<TasksViewModel>().loadTasks(),
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: visibleTasks.length,
                itemBuilder: (context, index) {
                  final task = visibleTasks[index];
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        task.isCompleted
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        color: task.isCompleted ? Colors.green : null,
                        semanticLabel: task.isCompleted
                            ? 'Completada'
                            : 'Pendiente',
                      ),
                      title: Text(task.title),
                      subtitle: Text('Prioridad: ${task.priority}'),
                      trailing: const Icon(
                        Icons.chevron_right,
                        semanticLabel: 'Abrir detalle',
                      ),
                      onTap: () => context.push('/task/${task.id}'),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}
