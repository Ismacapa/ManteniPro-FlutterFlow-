# ManteniPro: guía de construcción en FlutterFlow

Esta guía explica, paso a paso, cómo construir la app en el proyecto
`manteni-pro-em2ayq`. Sigue el orden: cada paso usa lo que se creó en los anteriores.

> Convenciones: **negrita** = botón o menú de FlutterFlow. `código` = nombres exactos
> que debes escribir (respeta mayúsculas, minúsculas y tildes, sobre todo en los
> estados `Pendiente`, `En proceso` y `Finalizada`).

---

## 0. Resumen de la arquitectura

| Pantalla (página FF)   | Rol         | Propósito |
|------------------------|-------------|-----------|
| `LoginPage`            | Público     | Iniciar sesión y registrarse (dos pestañas) |
| `InicioPage`           | Autenticado | Lee el rol con la Custom Action `obtenerRolUsuario` y redirige |
| `SolicitanteHome`      | Solicitante | Lista de solicitudes propias, botones editar y eliminar, FAB "Nueva" |
| `FormSolicitud`        | Solicitante | Crear y editar (título, categoría, descripción, ubicación, foto) |
| `DetalleSolicitud`     | Solicitante | Detalle en tiempo real: estado, encargado, comentario, foto |
| `EncargadoHome`        | Encargado   | Todas las solicitudes con filtro por estado |
| `AtenderSolicitud`     | Encargado   | Asignarse (En proceso) y finalizar con comentario, mediante la Custom Action `actualizarEstadoSolicitud` |

Flujo de estados: `Pendiente` → `En proceso` → `Finalizada`.

---

## 1. Firebase (consola)

1. **Authentication → Sign-in method →** habilitar **Correo electrónico/contraseña**.
2. **Firestore Database** creada (ya la tienes).
3. **Storage → Comenzar** (si aún no existe el bucket). Plan Blaze no es obligatorio
   para el bucket por defecto en proyectos antiguos; si Firebase lo pide, actívalo.
4. **Firestore → Reglas:** pega el contenido de [`firebase/firestore.rules`](../firebase/firestore.rules) y pulsa **Publicar**.
5. **Storage → Reglas:** pega [`firebase/storage.rules`](../firebase/storage.rules) y pulsa **Publicar**.
6. **Firestore → Índices → Compuestos → Crear índice** (o espera al error de la app,
   que trae un enlace directo para crearlo):
   - Colección `solicitudes`: `solicitante_id` Ascendente + `fecha_creacion` Descendente.
   - Colección `solicitudes`: `estado` Ascendente + `fecha_creacion` Descendente (solo si
     usas el filtro por consulta; ver 7.2).

   También están en [`firebase/firestore.indexes.json`](../firebase/firestore.indexes.json).

7. **Categorías:** en Firestore crea la colección `categorias` con 4 documentos
   (ID automático), cada uno con el campo `nombre` (string):
   `Electricidad`, `Fontanería`, `Equipos tecnológicos`, `Mantenimiento general`.

> ⚠️ En FlutterFlow, **no** pulses "Deploy" en **Firestore → Settings → Firestore Rules**,
> porque sobrescribiría estas reglas con las generadas por FF. Si ya lo hiciste, vuelve a
> pegar las de este repositorio en la consola.

---

## 2. Esquema de Firestore en FlutterFlow

Menú izquierdo **Firestore** (icono de base de datos) → **+** para crear cada colección.
Si alguna ya existe en Firebase, usa el mismo nombre y agrega los campos que falten.

### 2.1 `usuarios`

Se crea al configurar la autenticación (paso 3). FF añade automáticamente:
`email` (String), `display_name` (String), `photo_url` (Image Path), `uid` (String),
`created_time` (DateTime), `phone_number` (String).

Agrega:

| Campo | Tipo FF | Nota |
|-------|---------|------|
| `rol` | String  | `solicitante` (por defecto) o `encargado` (asignar en consola) |

Equivalencia con el enunciado: id = ID del documento (uid), nombre = `display_name`,
correo = `email`, rol = `rol`.

### 2.2 `categorias`

| Campo    | Tipo FF |
|----------|---------|
| `nombre` | String  |

### 2.3 `solicitudes`

| Campo                | Tipo FF                         | Lo escribe |
|----------------------|---------------------------------|-----------|
| `solicitante_id`     | Doc Reference → `usuarios`      | App al crear |
| `solicitante_nombre` | String                          | App al crear (para mostrar al encargado) |
| `encargado_id`       | Doc Reference → `usuarios`      | Custom Action (En proceso) |
| `encargado_nombre`   | String                          | Custom Action (En proceso) |
| `categoria_id`       | Doc Reference → `categorias`    | Formulario |
| `categoria_nombre`   | String                          | Formulario (para mostrar sin otra consulta) |
| `titulo`             | String                          | Formulario |
| `descripcion`        | String                          | Formulario |
| `ubicacion`          | String                          | Formulario |
| `estado`             | String                          | App (`Pendiente`) / Custom Action |
| `comentario`         | String                          | Custom Action (Finalizada) |
| `imagen`             | Image Path                      | Formulario (URL de Storage) |
| `fecha_creacion`     | DateTime                        | App al crear |
| `fecha_actualizacion`| DateTime                        | App al editar |
| `fecha_inicio`       | DateTime                        | Custom Action |
| `fecha_finalizacion` | DateTime                        | Custom Action |

Los campos `*_nombre` y las fechas extra son apoyos de visualización y auditoría. El
enunciado permite adaptar nombres y agregar campos.

---

## 3. Autenticación

**Settings & Integrations → App Settings → Authentication**

- **Enable Authentication:** ON.
- **Authentication Type:** Firebase.
- **Users Collection:** `usuarios`. Si FF ofrece agregar los campos por defecto, acepta.
- **Entry Page:** `LoginPage` (créala primero, ver paso 6; puedes volver aquí después).
- **Logged In Page:** `InicioPage`.

En **Settings → Firebase** confirma que el proyecto está conectado y que generaste los
**config files** (ya lo hiciste).

---

## 4. Custom Code (Custom Actions)

Menú izquierdo **Custom Code** → **+ Add → Action**. Crea dos acciones.

### 4.1 `obtenerRolUsuario`

1. Nombre: `obtenerRolUsuario`.
2. Panel derecho → **Return Value:** ✓, tipo **String**, *Nullable* desmarcado.
3. **Arguments → + Add Argument:**
   - `usuarioRef`, tipo **Document Reference**, colección **usuarios**, *Nullable* ✓.
4. En el editor reemplaza **todo** el código por el de
   [`custom_code/actions/obtener_rol_usuario.dart`](../custom_code/actions/obtener_rol_usuario.dart).
5. **Save** y luego **Compile Code** (debe compilar sin errores).

### 4.2 `actualizarEstadoSolicitud` (acción principal del proyecto)

1. Nombre: `actualizarEstadoSolicitud`.
2. **Return Value:** ✓, **String**, no nullable.
3. **Arguments** (en este orden):

   | Nombre         | Tipo               | Colección     | Nullable |
   |----------------|--------------------|---------------|----------|
   | `solicitudRef` | Document Reference | `solicitudes` | No |
   | `nuevoEstado`  | String             | —             | No |
   | `encargadoRef` | Document Reference | `usuarios`    | No |
   | `comentario`   | String             | —             | **Sí** |

4. Pega el código de
   [`custom_code/actions/actualizar_estado_solicitud.dart`](../custom_code/actions/actualizar_estado_solicitud.dart).
5. **Save → Compile Code.**

> Si FF muestra "signature mismatch", revisa que los nombres, el orden, los tipos y la
> opción *nullable* de los argumentos coincidan exactamente con la tabla.

No hace falta agregar dependencias: ambas usan `cloud_firestore`, que FF ya incluye al
conectar Firebase.

---

## 5. Estilo (opcional, recomendado)

**Theme Settings → Colors:** Primary `#1565C0` (azul), Secondary `#FF8F00`, Tertiary
`#2E7D32`. Colores de estado usados en las tarjetas:

- Pendiente → naranja `#FB8C00`
- En proceso → azul `#1E88E5`
- Finalizada → verde `#43A047`

---

## 6. `LoginPage` (inicio de sesión y registro)

**Atajo:** **+ Add Page → Templates → Authentication** ("Auth 1" o similar, con pestañas
de *Sign In* y *Create Account*). Renómbrala `LoginPage` y adapta los textos al español.
Si la haces desde cero:

**Estructura:** `Column` → logotipo o `Text` "ManteniPro" → `TabBar` con dos pestañas:

### Pestaña "Iniciar sesión"
- `TextField` **emailLogin** (Keyboard: Email).
- `TextField` **passwordLogin** (Password field ✓).
- `Button` "Ingresar". En **Actions:**
  1. **Authentication → Log In**. Provider: Email. Email = `emailLogin` y Password =
     `passwordLogin` (desde **Widget State**).
  2. **Navigate To → `InicioPage`**, con *Replace Route* ✓.

  (Si el login falla, FF muestra el error en un SnackBar automáticamente.)

### Pestaña "Registrarse"
- `TextField` **nombreRegistro**.
- `TextField` **emailRegistro**.
- `TextField` **passwordRegistro** (Password ✓).
- `TextField` **confirmarRegistro** (Password ✓).
- `Button` "Crear cuenta". En **Actions:**
  1. **Authentication → Create Account**. Provider Email; Email, Password y Confirm
     Password desde los TextFields.
     *Si tu versión de FF muestra campos del documento de usuario dentro de esta acción,
     llena ahí `display_name` y `rol`, y omite el paso 2.*
  2. **Backend/Database → Firestore → Update Document**. Reference: **Authenticated User
     → User Reference**. Campos:
     - `display_name` = Widget State → `nombreRegistro`
     - `rol` = Specific Value `solicitante`
  3. **Navigate To → `InicioPage`** (*Replace Route* ✓).

Las reglas de Firestore impiden que un usuario se ponga a sí mismo el rol `encargado`:
ese rol solo se asigna desde la consola (ver 11).

---

## 7. `InicioPage` (redirección según el rol)

Página sencilla: `Column` centrada con `CircularProgressIndicator` (o un ícono) y el
`Text` "Cargando…".

**Page → Actions → On Page Load:**

1. **Custom Code → `obtenerRolUsuario`**
   - `usuarioRef` = **Authenticated User → User Reference**
   - **Action Output Variable Name:** `rolUsuario`
2. **Conditional Action:** `rolUsuario` (Action Outputs) **Equal To** `encargado`
   - **TRUE →** Navigate To `EncargadoHome` (*Replace Route* ✓)
   - **FALSE →** Navigate To `SolicitanteHome` (*Replace Route* ✓)

Así funciona tanto al iniciar sesión como al abrir la app con una sesión guardada
(FF abre la *Logged In Page*).

---

## 8. Componente reutilizable `TarjetaSolicitud` (opcional)

Para no repetir diseño en las dos listas, crea un **Component** `TarjetaSolicitud` con
el parámetro `solicitud` (Type: **Document**, colección `solicitudes`):

- `Container` (radio 12, sombra) → `Row`:
  - `Image` 64×64 → Network, path `solicitud.imagen` (BoxFit cover, radio 8).
  - `Column` expandida:
    - `Text` `solicitud.titulo` (Title Small, bold).
    - `Text` `solicitud.categoria_nombre` (Body Small).
    - `Text` `solicitud.fecha_creacion` formateado como **Custom → `d/M/y h:mm a`**.
  - "Chip" de estado: `Container` con radio 20 y `Text` `solicitud.estado`. El color de
    fondo es un **Conditional Value**: si estado = `Pendiente`, naranja; si es
    `En proceso`, azul; en otro caso, verde.

Si prefieres no crear el componente, arma la misma tarjeta dentro de cada ListView.

---

## 9. Pantallas del solicitante

### 9.1 `SolicitanteHome`

- **AppBar:** título "Mis solicitudes". En **Actions**, un `IconButton` (logout) →
  **Authentication → Log Out**, luego **Navigate To `LoginPage`** (*Replace Route* ✓).
- Encabezado (identificación del usuario): `Text` "Hola, " + **Authenticated User →
  display_name**. Debajo, `Text` "Rol: Solicitante" o **Authenticated User → rol**.
- `ListView` con **Backend Query:**
  - **Query Collection** `solicitudes`, Query Type **List of Documents**.
  - **Filter:** `solicitante_id` **Equal To** **Authenticated User → User Reference**.
  - **Order:** `fecha_creacion` **Decreasing**.
  - *Single Time Query:* desmarcado (tiempo real).
  - **Empty List Widget:** `Text` "Aún no tienes solicitudes".
- Hijo del ListView (cada `solicitudesItem`):
  - La tarjeta (componente `TarjetaSolicitud` con `solicitud` = `solicitudesItem`, o
    tarjeta manual).
  - **On Tap →** Navigate To `DetalleSolicitud` con parámetro `solicitudRef` =
    `solicitudesItem` → **Reference**.
  - Una `Row` con dos `IconButton`, con **Conditional Visibility:**
    `solicitudesItem.estado` **Equal To** `Pendiente`:
    - ✏️ **Editar →** Navigate To `FormSolicitud`, parámetro `solicitud` =
      `solicitudesItem` (el documento completo).
    - 🗑️ **Eliminar →**
      1. **Alert Dialog → Confirm Dialog:** título "Eliminar solicitud", mensaje
         "¿Seguro que deseas eliminar esta solicitud? Esta acción no se puede deshacer.",
         Cancel "Cancelar", Confirm "Eliminar". Output: `confirmarEliminar`.
      2. **Conditional:** `confirmarEliminar` es True → **Firestore → Delete Document**,
         Reference = `solicitudesItem` → Reference → **Show Snack Bar** "Solicitud eliminada".
- **FloatingActionButton** "+" → Navigate To `FormSolicitud` (sin parámetros = crear).

### 9.2 `FormSolicitud` (crear y editar)

**Page Parameters:**
- `solicitud`, Type **Document** → `solicitudes`, sin requerir (Required ✗).
  Si viene con valor, la página está en modo edición.

**Page State Variables:**
| Nombre            | Tipo                             | Valor inicial |
|-------------------|----------------------------------|---------------|
| `categoriaRef`    | Doc Reference → `categorias` (nullable) | vacío |
| `categoriaNombre` | String                           | vacío |
| `imagenUrl`       | String (o Image Path)            | vacío |
| `subiendo`        | Boolean                          | false |

**On Page Load:**
1. **Conditional:** Page Parameter `solicitud` **Is Set And Not Empty**.
   - TRUE → **Update Page State:** `categoriaRef` = `solicitud.categoria_id`,
     `categoriaNombre` = `solicitud.categoria_nombre`, `imagenUrl` = `solicitud.imagen`.

**AppBar:** título con Conditional Value: si `solicitud` está definido, "Editar solicitud";
si no, "Nueva solicitud".

**Cuerpo:** un `Form` (para usar validaciones) → `Column` (scrollable) con:

1. `TextField` **tituloField**. Initial Value = `solicitud.titulo` (si existe).
   Validator: Required, mínimo 3 caracteres.
2. `Text` "Categoría" + `Wrap` con **Backend Query** `categorias` (List, Order
   `nombre` ascendente) → **Generate Dynamic Children** (`categoriasItem`) →
   `Container` (radio 20, padding 8×14) con `Text` `categoriasItem.nombre`.
   - Color de fondo, Conditional Value: si **Page State `categoriaRef` Equal To
     `categoriasItem.reference`**, Primary; en otro caso, Secondary Background.
     El color del texto se invierte de la misma forma.
   - **On Tap → Update Page State:** `categoriaRef` = `categoriasItem` → Reference;
     `categoriaNombre` = `categoriasItem.nombre`.
3. `TextField` **descripcionField** (multilínea, 4 líneas). Initial Value =
   `solicitud.descripcion`. Validator: Required.
4. `TextField` **ubicacionField** (ej. "Edificio A, piso 2, aula 204"). Initial Value =
   `solicitud.ubicacion`. Validator: Required.
5. **Foto del problema:**
   - `Container` 200 de alto con radio 12:
     - `Image` (Network) path = Page State `imagenUrl`, BoxFit cover. Conditional
       Visibility: `imagenUrl` **Is Set And Not Empty**.
     - Si no hay imagen, un `Column` con ícono 📷 y el texto "Sin foto", con la condición
       contraria (o usa un `ConditionalBuilder`).
   - `Button` "Seleccionar foto" (ícono galería). En **Actions:**
     1. **Update Page State** `subiendo` = true.
     2. **Upload/Save Media:** Upload Type **Firebase Storage**, Media Type **Image**,
        Media Source **Gallery** (o *Camera or Gallery*), Max Width 1280 y Image Quality
        80 para reducir el peso.
     3. **Update Page State:** `imagenUrl` = **Widget State → Uploaded File URL** (el
        output de la acción anterior), `subiendo` = false.
   - Un `Text` "Subiendo imagen…" visible cuando `subiendo` = true.
6. `Button` "Guardar". Actions:
   1. **Validate Form** (el Form de la página). Si falla, FF detiene la acción.
   2. **Conditional:** `categoriaRef` **Is Not Set** → Snack Bar "Selecciona una
      categoría" → **Terminate Action**.
   3. **Conditional:** `imagenUrl` **Is Not Set / Empty** → Snack Bar "Agrega una
      fotografía del problema" → **Terminate**.
   4. **Conditional:** `solicitud` **Is Set And Not Empty**:
      - **TRUE (editar) → Firestore → Update Document**, Reference = `solicitud.reference`:
        `titulo`, `descripcion`, `ubicacion` (de los TextFields), `categoria_id` =
        `categoriaRef`, `categoria_nombre` = `categoriaNombre`, `imagen` = `imagenUrl`,
        `fecha_actualizacion` = **Global Properties → Current Time**.
        Luego Snack Bar "Solicitud actualizada".
      - **FALSE (crear) → Firestore → Create Document** en `solicitudes`:
        - `titulo`, `descripcion`, `ubicacion` ← TextFields
        - `categoria_id` ← `categoriaRef`; `categoria_nombre` ← `categoriaNombre`
        - `imagen` ← `imagenUrl`
        - `solicitante_id` ← **Authenticated User → User Reference**
        - `solicitante_nombre` ← **Authenticated User → display_name**
        - `estado` ← Specific Value `Pendiente`
        - `fecha_creacion` ← **Current Time**
        Luego Snack Bar "Solicitud registrada".
   5. **Navigate Back.**

> El registro automático del solicitante, la fecha y el estado `Pendiente` se hace en la
> acción Create Document: el usuario no puede modificarlos. Las reglas de Firestore
> también lo validan en el servidor.

### 9.3 `DetalleSolicitud`

**Page Parameter:** `solicitudRef` (Doc Reference → `solicitudes`, Required).

**Backend Query de la página** (seleccionar el Scaffold o la Column raíz): **Document
from Reference** → `solicitudRef`, en tiempo real (Single Time Query ✗). Con esto el
solicitante ve el estado actualizado sin recargar.

Contenido (`Column` scrollable), usando el documento de la consulta (`detalleSolicitudesRecord`):
- `Image` network `imagen`, 240 de alto, cover. **On Tap → Expand Image** (opcional).
- `Text` `titulo` (Headline Small).
- Chip de estado con colores (ver 8).
- Filas etiqueta–valor: **Categoría** `categoria_nombre`, **Ubicación** `ubicacion`,
  **Fecha** `fecha_creacion` (formato `d/M/y h:mm a`), **Descripción** `descripcion`.
- **Encargado asignado:** `Text` con Conditional Value: si `encargado_nombre` **Is Set
  And Not Empty**, muestra `encargado_nombre`; si no, "Sin asignar".
- **Comentario de atención:** si `comentario` tiene texto, muestra `comentario`; si no,
  "La solicitud aún no ha sido finalizada".
- `Button` "Editar". Conditional Visibility `estado` = `Pendiente`. Navega a
  `FormSolicitud` con `solicitud` = documento de la consulta.

(La eliminación está en la lista de `SolicitanteHome`, con confirmación. Así no se queda
abierta una pantalla de un documento que ya no existe.)

---

## 10. Pantallas del encargado

### 10.1 `EncargadoHome`

- **AppBar:** "Solicitudes", con un `IconButton` de logout igual que en 9.1.
- Encabezado: "Hola, " + display_name y "Rol: Encargado de mantenimiento".
- `ChoiceChips` **filtroEstado**: Options `Todas`, `Pendiente`, `En proceso`,
  `Finalizada`. Initial Value `Todas`. Allow Multi-select ✗.
- `ListView` con Backend Query: **Query Collection** `solicitudes`, List, **Order**
  `fecha_creacion` Decreasing, tiempo real.
- Hijo (`solicitudesItem`): la tarjeta (componente o manual) y, además, un `Text`
  "Solicitante: " + `solicitante_nombre` y, si existe, "Encargado: " + `encargado_nombre`.
  - **Conditional Visibility** del hijo → **Combine Conditions (OR):**
    - Widget State `filtroEstado` **Equal To** `Todas`
    - `solicitudesItem.estado` **Equal To** Widget State `filtroEstado`
  - **On Tap →** Navigate To `AtenderSolicitud`, `solicitudRef` = `solicitudesItem` → Reference.

> **Alternativa con filtro en la consulta:** agrega al Backend Query el filtro
> `estado` **Equal To** Widget State `filtroEstado` y activa la opción para ignorar el
> filtro cuando el valor está vacío. Usa como opciones `Pendiente`, `En proceso` y
> `Finalizada`, con un chip "Todas" que limpie la selección. Requiere el índice
> `estado + fecha_creacion`. La opción con Conditional Visibility no necesita índice y es
> suficiente para el volumen del proyecto.

### 10.2 `AtenderSolicitud`

**Page Parameter:** `solicitudRef` (Doc Reference → `solicitudes`, Required).
**Backend Query de la página:** Document from Reference `solicitudRef`, tiempo real.

Contenido: la misma información que en `DetalleSolicitud` (foto, título, estado,
categoría, ubicación, descripción, solicitante, encargado y comentario). Debajo, cuatro
bloques con **Conditional Visibility**:

**Bloque A: asignarse.** Visible si `estado` = `Pendiente`.
- `Button` "Asignarme y comenzar (En proceso)". Actions:
  1. **Custom Code → `actualizarEstadoSolicitud`**
     - `solicitudRef` = Page Parameter `solicitudRef`
     - `nuevoEstado` = Specific Value `En proceso`
     - `encargadoRef` = **Authenticated User → User Reference**
     - `comentario` = (vacío)
     - Output: `resultadoAsignar`
  2. **Conditional:** `resultadoAsignar` Equal To `OK`
     - TRUE → Snack Bar "Solicitud asignada. Estado: En proceso".
     - FALSE → Snack Bar con el texto de `resultadoAsignar` (el motivo del rechazo).

**Bloque B: finalizar.** Visible si (AND) `estado` = `En proceso` **y**
`encargado_id` Equal To **Authenticated User → User Reference**.
- `TextField` **comentarioField** (multilínea), con el hint "Describe el trabajo
  realizado…".
- `Button` "Finalizar solicitud". Actions:
  1. (Opcional) **Confirm Dialog** "¿Finalizar la solicitud?".
  2. **Custom Code → `actualizarEstadoSolicitud`**
     - `solicitudRef` = `solicitudRef`
     - `nuevoEstado` = `Finalizada`
     - `encargadoRef` = Authenticated User → User Reference
     - `comentario` = Widget State → `comentarioField`
     - Output: `resultadoFinalizar`
  3. **Conditional:** `resultadoFinalizar` = `OK`
     - TRUE → Snack Bar "Solicitud finalizada" → **Navigate Back**.
     - FALSE → Snack Bar `resultadoFinalizar`.

**Bloque C: atendida por otro.** Visible si `estado` = `En proceso` **y** `encargado_id`
**Not Equal To** User Reference.
- `Text` "En atención por " + `encargado_nombre`.

**Bloque D: finalizada.** Visible si `estado` = `Finalizada`.
- `Text` "Comentario del trabajo realizado:" + `comentario`.

La Custom Action valida el flujo en una transacción. Aunque dos encargados pulsen
"Asignarme" al mismo tiempo, solo uno queda asignado; el otro recibe el mensaje "La
solicitud ya fue asignada a otro encargado.".

---

## 11. Asignar el rol de encargado

1. Registra un usuario desde la app (por ejemplo `encargado@manteni.pro`).
2. Firebase Console → Firestore → `usuarios` → documento de ese usuario (su ID es el uid).
3. Cambia el campo `rol` a `encargado` (si no existe, agrégalo como string).
4. Cierra sesión y vuelve a entrar: `InicioPage` lo enviará a `EncargadoHome`.

---

## 12. Probar

- **Test Mode / Run Mode** en FF (el navegador sirve; la subida de foto funciona con la
  galería de archivos).
- O descarga el APK o ejecuta localmente con **Download Code** y `flutter run`.

El guion para la demostración está en [`DEMO.md`](DEMO.md).

## 13. Problemas comunes

| Síntoma | Causa y solución |
|---------|------------------|
| La lista del solicitante no carga y aparece "requires an index" | Crea el índice `solicitante_id + fecha_creacion` (paso 1.6). El log trae el enlace. |
| `permission-denied` al crear | Las reglas exigen `estado = Pendiente` y `solicitante_id` = tu usuario. Revisa los valores del Create Document. |
| `permission-denied` al editar | Solo se pueden editar los campos del formulario y solo en estado Pendiente. No envíes `estado` ni `solicitante_id` en el Update. |
| El encargado entra a la pantalla del solicitante | El campo `rol` no es exactamente `encargado`, o el documento no está en `usuarios/{uid}`. |
| La Custom Action no compila | Los argumentos no coinciden con la tabla del paso 4 (nombre, orden, tipo o nullable). |
| No se ve la foto | Faltan las reglas de Storage, o el usuario no está autenticado. |
