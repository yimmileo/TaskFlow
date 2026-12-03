# TaskFlow

TaskFlow es una aplicación Flutter para que estudiantes organicen tareas
académicas. Consulta tareas de una API REST, permite ver su detalle, crear,
editar y eliminar tareas, y buscar y filtrar la lista. El nombre mostrado se
guarda como una preferencia local.

## Requisitos

- Flutter SDK 3.47 o posterior y Dart 3.13.7 o posterior.
- Para Android: Android SDK, licencias aceptadas y un emulador o teléfono con
  depuración USB activada.
- Conexión a internet para cargar y modificar tareas en JSONPlaceholder.
- Opcional: Chrome para ejecutar la versión web.

Comprueba la instalación de Flutter y Android con:

```shell
flutter doctor -v
```

## Instalación y ejecución

Desde la raíz del repositorio:

```shell
flutter pub get
flutter run
```

`flutter run` permite seleccionar uno de los dispositivos detectados. Para
ejecutar explícitamente en Chrome:

```shell
flutter run -d chrome
```

En Android Studio, inicia un emulador antes de ejecutar `flutter run`, o
conecta un teléfono con depuración USB. La aplicación necesita internet para
consultar la API.

## Arquitectura

La aplicación sigue MVVM y separa presentación, estado y acceso a datos:

```text
TaskListScreen / TaskDetailScreen / TaskFormScreen
                         ↓
                   TasksViewModel
                         ↓
                   TaskRepository
                         ↓
                  RemoteTaskRepository
                         ↓
                   TaskApiService
                         ↓
              JSONPlaceholder (Dio)
```

- `lib/main.dart` configura el repositorio remoto y comparte el ViewModel con
  `provider`.
- `lib/app/taskflow_app.dart` declara las rutas `/`, `/task/:id`, `/new` y
  `/settings`.
- `lib/features/tasks/domain/task.dart` define `Task`, su conversión desde JSON
  y `copyWith`.
- `lib/features/tasks/data/task_api_service.dart` hace las solicitudes Dio;
  `task_repository.dart` define el contrato y
  `remote_task_repository.dart` implementa el acceso remoto y traduce errores.
- `lib/features/tasks/presentation/` contiene lista, detalle, formulario,
  controles de búsqueda y `TasksViewModel`.
- `lib/core/user_preferences.dart` y `settings_screen.dart` leen y guardan el
  nombre mostrado con `SharedPreferencesAsync`.
- `LocalTaskRepository` y `FakeTaskRepository` suministran datos controlados
  para pruebas; la aplicación normal inicia con `RemoteTaskRepository`.

## Funcionalidades

- **Lista y detalle:** muestra las tareas cargadas; al seleccionar una fila se
  abre `/task/:id`.
- **Crear:** `/new` valida título, descripción y prioridad; la fecha límite es
  opcional y no se envía a la API.
- **Editar y eliminar:** permite editar el título y eliminar después de
  confirmar. Los controles se deshabilitan mientras se guarda.
- **Estado:** completar o reabrir una tarea cambia la copia en memoria; no se
  envía una actualización a la API.
- **Búsqueda y filtros:** busca por título sin distinguir mayúsculas y combina
  la búsqueda con **Solo pendientes**, que excluye las tareas completadas. Los
  resultados se derivan de la lista cargada. **Limpiar filtros** recupera todas
  las tareas sin volver a cargar.
- **Errores y recuperación:** diferencia fallos de conexión, timeout, HTTP y
  formato de respuesta; **Reintentar** vuelve a cargar la lista.
- **Configuración:** guarda el nombre local bajo `user_name`; si no existe,
  muestra **Estudiante**. No es autenticación ni almacenamiento de tokens.

## API y limitaciones

El servicio utiliza JSONPlaceholder:

```text
Base URL: https://jsonplaceholder.typicode.com
GET      /todos?userId=2
POST     /todos
PATCH    /todos/:id
DELETE   /todos/:id
```

El modelo interpreta `id`, `userId`, `title` y `completed`. La API no devuelve
descripción ni prioridad, así que TaskFlow muestra valores de ejemplo. El
formulario envía el título, `completed: false` y `userId: 2`; la descripción,
prioridad y fecha opcional no forman parte del contrato de esta API. La edición
envía título y estado.

JSONPlaceholder simula las escrituras y no conserva los cambios en el servidor.
Crear, editar o eliminar puede parecer exitoso en la sesión actual, pero al
volver a consultar la API los datos del servidor pueden reaparecer. Los cambios
locales del estado también se pierden al reiniciar. La preferencia del nombre sí
se guarda localmente entre ejecuciones.

La API de práctica no requiere autenticación. No se incluyen claves, tokens ni
credenciales en el proyecto.

## Pruebas y calidad

Ejecuta desde la raíz:

```shell
dart format lib test
flutter analyze
flutter test
git diff --check
```

Las pruebas usan fakes y servicios controlados en memoria, por lo que `flutter
test` no consulta JSONPlaceholder. Cubren la conversión del modelo, errores y
operaciones del repositorio, estados del ViewModel, formularios, rutas, filtros,
preferencias y recuperación de la lista.

## Lista de verificación

- [x] La aplicación carga tareas desde la API configurada.
- [x] La lista y el detalle conservan y muestran la tarea seleccionada.
- [x] Crear, editar y eliminar tienen estados de éxito/error y evitan envíos
  repetidos.
- [x] Una carga fallida muestra un mensaje y permite reintentar.
- [x] Búsqueda, filtro por pendientes y limpieza conservan la lista original.
- [x] El nombre local se recupera al volver a abrir Configuración.
- [x] `flutter analyze` y `flutter test` terminan sin fallos.

## Capturas de evidencia

Para documentar una ejecución, toma capturas de:

1. La lista cargada y el detalle de una tarea seleccionada.
2. El formulario con su validación y un formulario válido antes de guardar.
3. Un mensaje de error y la lista recuperada al usar **Reintentar**.
4. Búsqueda y **Solo pendientes** activos, y después de **Limpiar filtros**.
5. El nombre en Configuración antes y después de reiniciar o recargar la app.

Las capturas son evidencia visual; no sustituyen las pruebas automatizadas.
