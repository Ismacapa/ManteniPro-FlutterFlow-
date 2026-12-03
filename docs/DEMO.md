# Guion de demostración (flujo mínimo)

**Preparación**
- Usuario solicitante: `solicitante@manteni.pro` (rol `solicitante`).
- Usuario encargado: `encargado@manteni.pro` (rol `encargado`, asignado en la consola).
- Las 4 categorías están cargadas en `categorias`.
- Ten a mano 2 o 3 fotos de prueba en el dispositivo.

| # | Paso | Resultado esperado |
|---|------|--------------------|
| 1 | Iniciar sesión como solicitante | `InicioPage` ejecuta `obtenerRolUsuario` y abre `SolicitanteHome` con "Hola, {nombre}" |
| 2 | "+" → llenar título, categoría, descripción y ubicación → "Seleccionar foto" | Aparece la vista previa (la imagen ya está en Firebase Storage) |
| 3 | Guardar | Snack "Solicitud registrada". Aparece en la lista con estado **Pendiente** (naranja). En Firestore se ven `solicitante_id`, `fecha_creacion` y `estado` |
| 4 | Crear una segunda solicitud de prueba | Dos tarjetas en la lista |
| 5 | Tocar una tarjeta | Detalle con foto, estado Pendiente, "Sin asignar" |
| 6 | Editar (✏️) y cambiar el título o la foto → Guardar | Snack "Solicitud actualizada" y la lista se actualiza |
| 7 | Eliminar (🗑️) la segunda → "Cancelar" y luego "Eliminar" | Primero no pasa nada; después desaparece de la lista |
| 8 | Cerrar sesión e iniciar como encargado | Se abre `EncargadoHome` con todas las solicitudes |
| 9 | Filtrar por **Pendiente** | Solo se ven las pendientes |
| 10 | Abrir la solicitud → "Asignarme y comenzar" | La Custom Action devuelve OK. El estado cambia a **En proceso** (azul) y aparece el encargado |
| 11 | Escribir el comentario → "Finalizar solicitud" | Estado **Finalizada** (verde) y comentario guardado |
| 12 | (Custom Code) Intentar finalizar con el comentario vacío | Snack: "Escribe un comentario sobre el trabajo realizado…" (mensaje de la Custom Action) |
| 13 | Cerrar sesión e iniciar como solicitante → abrir la solicitud | Estado Finalizada, nombre del encargado y comentario. Sin botones de editar ni eliminar |

**Para demostrar el Custom Code (punto 7 del enunciado):**
- Muestra en FF **Custom Code → actualizarEstadoSolicitud** (código y argumentos) y dónde
  se llama, en **AtenderSolicitud → Actions**.
- Pasos 10 a 12: el cambio de estado lo hace esa acción. En el paso 12 se ve su
  validación. Opcional: abre la misma solicitud pendiente con dos encargados y pulsa
  "Asignarme" en ambos; el segundo recibe "La solicitud ya fue asignada a otro encargado.".
- El paso 1 muestra `obtenerRolUsuario` decidiendo la pantalla según el rol.
