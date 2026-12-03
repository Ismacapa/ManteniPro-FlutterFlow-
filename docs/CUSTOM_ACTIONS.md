# Código personalizado: Custom Actions

Mecanismo elegido: **Custom Action**. El proyecto tiene dos y ambas se ejecutan en el
flujo principal de la app.

## 1. `actualizarEstadoSolicitud` (acción principal)

**Archivo:** [`custom_code/actions/actualizar_estado_solicitud.dart`](../custom_code/actions/actualizar_estado_solicitud.dart)

**Propósito.** Cambia el estado de una solicitud de mantenimiento siguiendo el flujo
obligatorio **Pendiente → En proceso → Finalizada**. Registra al encargado cuando inicia
la atención y el comentario cuando la finaliza.

**Funcionamiento.**
1. Abre una **transacción de Firestore** y lee la solicitud y el documento del usuario
   que ejecuta la acción.
2. Verifica que el usuario tenga el rol `encargado`.
3. Si `nuevoEstado = "En proceso"`: exige que la solicitud esté `Pendiente` y sin otro
   encargado. Guarda `estado`, `encargado_id`, `encargado_nombre` y `fecha_inicio`.
4. Si `nuevoEstado = "Finalizada"`: exige que esté `En proceso`, que quien la cierre sea
   el encargado asignado y que haya un comentario (mínimo 5 caracteres). Guarda `estado`,
   `comentario` y `fecha_finalizacion`.
5. Cualquier otra transición (saltos o retrocesos) se rechaza.
6. Devuelve `"OK"` o un mensaje de error en español. La página muestra ese mensaje en un
   SnackBar.

Al hacer la lectura y la escritura de forma atómica, si dos encargados intentan asignarse
la misma solicitud a la vez solo uno lo consigue.

**Dónde se usa.** Pantalla `AtenderSolicitud`: en el botón "Asignarme y comenzar"
(→ En proceso) y en el botón "Finalizar solicitud" (→ Finalizada, con el comentario).

| Argumento | Tipo | Descripción |
|-----------|------|-------------|
| `solicitudRef` | DocumentReference (solicitudes) | Solicitud a actualizar |
| `nuevoEstado` | String | `En proceso` o `Finalizada` |
| `encargadoRef` | DocumentReference (usuarios) | Usuario autenticado |
| `comentario` | String? | Trabajo realizado (solo al finalizar) |
| **Retorno** | String | `OK` o el mensaje de error |

## 2. `obtenerRolUsuario` (acción de apoyo)

**Archivo:** [`custom_code/actions/obtener_rol_usuario.dart`](../custom_code/actions/obtener_rol_usuario.dart)

**Propósito.** Lleva al usuario a la pantalla de su rol después de iniciar sesión.

**Funcionamiento.** Lee el documento `usuarios/{uid}` directamente del servidor de
Firestore (si no hay conexión, usa la caché), normaliza el campo `rol` y devuelve
`"encargado"` o `"solicitante"`. Si el campo no existe, devuelve `"solicitante"`. Se lee
directamente porque, justo después del login, el documento de usuario que FlutterFlow
guarda en memoria puede no estar cargado todavía.

**Dónde se usa.** `InicioPage` → *On Page Load*. Según el valor devuelto navega a
`EncargadoHome` o a `SolicitanteHome`.

## Verificación

- Las dos acciones compilan con Flutter 3.50 y `cloud_firestore`, usando las mismas
  importaciones que genera FlutterFlow.
- Se probaron con pruebas unitarias sobre un Firestore simulado (`fake_cloud_firestore`):
  transiciones válidas, saltos inválidos, asignación por otro encargado, rol incorrecto,
  comentario vacío y solicitud inexistente.
