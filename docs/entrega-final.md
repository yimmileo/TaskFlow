# Presentación escrita de TaskFlow

## 1. Proyecto

- **Repositorio:** https://github.com/yimmileo/TaskFlow
- **APK:** `build/app/outputs/flutter-apk/app-release.apk`. Se adjunta como
  archivo separado en Moodle.
- **Firma:** la compilación conserva la configuración actual del proyecto,
  que firma con la clave debug; sirve para instalar y probar, no para publicar
  en Google Play.
- **Problema que resuelve:** TaskFlow reúne tareas académicas en una lista
  consultada desde una API y permite revisar su detalle, organizarlas y
  gestionar su estado. Así, el estudiante puede identificar rápidamente qué
  actividades tiene pendientes.
- **Usuario objetivo:** estudiantes que necesitan organizar y consultar sus
  tareas académicas.
- **Historial:** el repositorio remoto ya contiene al menos 17 commits del
  curso, más que los 16 solicitados.

## 2. Resultado de la aplicación

Las siguientes capturas se tomaron de la vista web de TaskFlow; no son
capturas directas del teléfono Android.

![Lista remota de tareas](capturas/Evidencia_1_lista.png)

La lista muestra tareas obtenidas desde JSONPlaceholder, su estado y la acción
para abrir una tarea.

![Detalle de una tarea](capturas/Evidencia_2_detalle.png)

El detalle presenta la tarea seleccionada y permite cambiar su estado, editar
el título o eliminarla.

![Formulario y validación](capturas/Evidencia_3_formulario.png)

Al intentar guardar el formulario vacío, se indican los campos obligatorios
que deben completarse.

![Error recuperable y Reintentar](capturas/Evidencia_4_error.png)

Ante un fallo de conexión se muestra un mensaje y la acción **Reintentar**;
al restablecer la conexión y reintentar, la lista vuelve a cargar.

## 3. Cómo funciona

- **Arquitectura:** View → ViewModel → Repository → TaskApiService → API.
- **API:** JSONPlaceholder (`https://jsonplaceholder.typicode.com`).
  TaskFlow usa `GET /todos?userId=2`, `POST /todos`, `PATCH /todos/:id` y
  `DELETE /todos/:id`.
- **Flujo comprobado:** en el APK release de Android, cargar la lista desde la
  API (HTTP 200), abrir el detalle y verificar la validación del formulario;
  en la vista web, recuperar la lista con **Reintentar** después de un error.
- **APK Android:** compilado en modo release, instalado y abierto en el
  teléfono Android.
- **Pruebas:** `flutter analyze` terminó sin problemas y `flutter test` aprobó
  las 30 pruebas.
- **Limitaciones:** JSONPlaceholder simula las escrituras y no conserva los
  cambios en el servidor. La API no ofrece descripción, prioridad ni fecha
  límite; esos datos no se persisten en ella. El estado de completado se
  conserva en memoria durante la sesión.
