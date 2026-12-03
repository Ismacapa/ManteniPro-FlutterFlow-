# ManteniPro (FlutterFlow + Firebase)

App móvil para registrar y dar seguimiento a solicitudes de mantenimiento.

- **Solicitantes:** registran problemas con foto, consultan el avance y editan o eliminan
  las solicitudes pendientes.
- **Encargados:** se asignan solicitudes, las pasan a *En proceso* y las finalizan con un
  comentario.

Proyecto FlutterFlow: `manteni-pro-em2ayq`.

## Contenido del repositorio

| Ruta | Qué es |
|------|--------|
| [`docs/GUIA_FLUTTERFLOW.md`](docs/GUIA_FLUTTERFLOW.md) | Guía paso a paso para construir todas las pantallas, consultas y acciones en FlutterFlow |
| [`docs/CUSTOM_ACTIONS.md`](docs/CUSTOM_ACTIONS.md) | Descripción del Custom Code para la entrega |
| [`docs/DEMO.md`](docs/DEMO.md) | Guion para demostrar el flujo mínimo |
| [`custom_code/actions/`](custom_code/actions/) | Código Dart de las Custom Actions, listo para pegar en FlutterFlow |
| [`firebase/firestore.rules`](firebase/firestore.rules) | Reglas de seguridad de Firestore (roles y flujo de estados) |
| [`firebase/storage.rules`](firebase/storage.rules) | Reglas de Storage para las fotos |
| [`firebase/firestore.indexes.json`](firebase/firestore.indexes.json) | Índices compuestos que necesitan las consultas |

## Modelo de datos (Firestore)

- `usuarios/{uid}`: `display_name` (nombre), `email` (correo), `rol` (`solicitante` | `encargado`), más los campos estándar de FF.
- `categorias/{id}`: `nombre`. Electricidad, Fontanería, Equipos tecnológicos, Mantenimiento general.
- `solicitudes/{id}`: `solicitante_id`, `encargado_id`, `categoria_id` (referencias),
  `titulo`, `descripcion`, `ubicacion`, `estado`, `comentario`, `imagen` (URL),
  `fecha_creacion`, más campos de apoyo (`*_nombre`, `fecha_inicio`, `fecha_finalizacion`,
  `fecha_actualizacion`).

Flujo de estados: **Pendiente → En proceso → Finalizada**. Lo controlan la Custom Action
`actualizarEstadoSolicitud` y las reglas de Firestore.

## Verificación realizada

- Custom Actions: compilan con Flutter 3.50 y pasan las pruebas unitarias con `fake_cloud_firestore`.
- Reglas de Firestore: 27 casos probados en el emulador de Firestore (registro, roles,
  creación, lectura propia y ajena, edición y eliminación solo en Pendiente, y
  transiciones del encargado).
