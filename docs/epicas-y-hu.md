# CartFlow — Épicas e historias de usuario

Especificación de los requisitos funcionales del backend CartFlow, organizada por épicas e historias de usuario. El documento se mantiene sincronizado con los requisitos de GitHub Projects, donde se gestiona el avance del desarrollo.

## Índice general

| Épica | HU | Must | Should |
| --- | ---: | ---: | ---: |
| [Épica 1: Autenticación y Gestión de Usuarios](#epica-1) | 4 | 3 | 1 |
| [Épica 2: Gestión del Catálogo de Productos](#epica-2) | 27 | 23 | 4 |
| [Épica 3: Gestión del Carrito de Compras](#epica-3) | 5 | 4 | 1 |
| [Épica 4: Gestión de Pedidos y Procesamiento de Pagos](#epica-4) | 9 | 8 | 1 |
| [Épica 5: Gestión de Tickets de Soporte](#epica-5) | 9 | 9 | 0 |
| [Épica 6: Gestión de Usuarios](#epica-6) | 10 | 6 | 4 |
| **Total** | **64** | **53** | **11** |

## Convenciones

Las historias se identifican mediante `HU-XXX` y se priorizan según MoSCoW: **Must** (imprescindible), **Should** (importante), **Could** (deseable) y **Won't** (fuera del alcance acordado).

---

<a name="epica-1"></a>

## Épica 1: Autenticación y Gestión de Usuarios

[Volver al índice general](#índice-general)

### Usuario(s)

Visitante, usuario registrado no verificado y usuario autenticado (USER y ADMIN).

### Descripción

Como usuario, quiero registrarme en la plataforma, verificar mi correo electrónico e iniciar sesión de forma segura, para acceder a las funcionalidades del sistema según los permisos asociados a mi cuenta.

### Objetivo

Implementar los mecanismos de autenticación, verificación de cuentas y control de acceso basado en roles, garantizando que únicamente los usuarios autorizados puedan acceder a las funcionalidades protegidas del sistema.

### Alcance

- Registro de usuarios.
- Verificación de cuentas mediante correo electrónico.
- Inicio de sesión mediante correo electrónico y contraseña.
- Generación y validación de tokens JWT.
- Control de acceso basado en roles (USER y ADMIN).
- Reenvío de correos de verificación.
- Protección de credenciales y limitación de intentos en operaciones sensibles.

### Criterios de Épica (Para darla por completada)

- Un visitante puede registrar una cuenta y recibir un correo de verificación.
- Un usuario registrado puede verificar su correo electrónico mediante un enlace válido.
- Un usuario con correo verificado y cuenta activa puede iniciar sesión y obtener un token JWT.
- Un usuario no verificado o con una cuenta desactivada no puede acceder a las funcionalidades protegidas.
- Un usuario no verificado puede solicitar un nuevo correo de verificación.
- Las contraseñas se almacenan mediante un mecanismo seguro de hashing.
- Las rutas protegidas responden con un estado 401 ante la ausencia de un token válido.
- Las operaciones restringidas por rol responden con un estado 403 cuando el usuario no posee los permisos necesarios.

### Historias de usuario relacionadas

| HU | Historia de usuario | Prioridad |
| --- | --- | --- |
| [HU-001](#hu-001) | Registro de usuario | Must |
| [HU-002](#hu-002) | Inicio de sesión | Must |
| [HU-017](#hu-017) | Verificar cuenta mediante enlace de correo | Must |
| [HU-018](#hu-018) | Reenviar correo de verificación | Should |

### Especificación detallada

<a name="hu-001"></a>

#### HU-001 — Registro de usuario

[Volver a la épica](#epica-1)

**Estructura de la HU**

Como usuario no registrado, quiero crear una cuenta con mi correo electrónico, para recibir un correo de verificación y activar mi cuenta antes de poder iniciar sesión.

**Rol**

Usuario no registrado (futuro Cliente)

**¿Por qué existe?**

Para garantizar que solo los usuarios autenticados puedan acceder a las funcionalidades de compra y consultar su historial, estableciendo la base de la seguridad del sistema.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un usuario ingresa un email válido y una contraseña con al menos 8 caracteres, entonces el sistema crea la cuenta del usuario inactiva, genera un token único con expiración de 8 horas, envía un correo de verificación y responde con un estado 201.
- Dado que un usuario intenta registrarse con un email que ya existe en la base de datos, entonces el sistema responde con un error 409 (Conflicto) y un mensaje claro.
- Dado que un usuario ingresa un email con formato inválido o una contraseña demasiado corta, entonces el sistema responde con un error 400 (Bad Request) y detalla el campo inválido.

<a name="hu-002"></a>

#### HU-002 — Inicio de sesión

[Volver a la épica](#epica-1)

**Estructura de la HU**

Como usuario registrado y verificado, quiero iniciar sesión con mi email y contraseña, para acceder de forma segura a mi cuenta y a las funcionalidades protegidas.

**Rol**

Usuario registrado (verificado)

**¿Por qué existe?**

Para garantizar que solo los usuarios autenticados y con correo verificado puedan realizar operaciones protegidas, manteniendo la sesión de forma stateless.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que el usuario envía credenciales correctas Y su correo está verificado, entonces el sistema responde con un estado 200 y un token JWT válido con expiración de 1 hora.
- Dado que el usuario envía credenciales correctas pero su correo NO está verificado, entonces el sistema responde con un error 403 (Forbidden) indicando que debe verificar su correo.
- Dado que el usuario envía email o contraseña incorrectos, entonces el sistema responde con un error 401 (Unauthorized).
- Dado que el token ha expirado, entonces el sistema responde con un error 401 al usarlo en una petición.

<a name="hu-017"></a>

#### HU-017 — Verificar cuenta mediante enlace de correo

[Volver a la épica](#epica-1)

**Estructura de la HU**

Como usuario registrado (no verificado), quiero hacer clic en el enlace de verificación que recibí en mi correo, para activar mi cuenta y poder iniciar sesión.

**Rol**

Usuario registrado (no verificado)

**¿Por qué existe?**

Para confirmar que el correo electrónico es real y pertenece al usuario que se registró, evitando cuentas falsas.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que el usuario hace clic en un enlace con un token válido (no expirado y no usado), entonces el sistema activa el usuario, invalida el token (uso único) y responde con estado 200.
- Dado que el token ha expirado (más de 8 horas), entonces el sistema responde con un error 400 indicando que el enlace expiró.
- Dado que el token ya fue usado anteriormente, entonces el sistema responde con un error 400 indicando que ya fue utilizado.
- Dado que el token no existe, entonces el sistema responde con un error 404.

<a name="hu-018"></a>

#### HU-018 — Reenviar correo de verificación

[Volver a la épica](#epica-1)

**Estructura de la HU**

Como usuario registrado que no ha verificado su correo, quiero solicitar un nuevo enlace de verificación, para poder activar mi cuenta si el anterior expiró o no llegó.

**Rol**

Usuario registrado (no verificado)

**¿Por qué existe?**

Para brindar una segunda oportunidad al usuario en caso de que el correo original no haya llegado o haya expirado.

**Prioridad MoSCoW:** Should

**Criterios de Aceptación**

- Dado que el usuario solicita reenvío con un email de una cuenta no verificada, entonces el sistema invalida el token anterior, genera uno nuevo con expiración de 8 horas, envía el correo y responde con estado 200.
- Dado que el usuario ya tiene su correo verificado, entonces el sistema responde con un error 400 indicando que su cuenta ya está activa.
- Dado que el email no existe en la base de datos, entonces el sistema responde con un error 404.
- Dado que el usuario solicita más de 3 reenvíos en 1 hora, entonces el sistema responde con un error 429 (Too Many Requests).

---

<a name="epica-2"></a>

## Épica 2: Gestión del Catálogo de Productos

[Volver al índice general](#índice-general)

### Usuario(s)

Visitante, Cliente (USER) y Administrador (ADMIN).

### Descripción

Como administrador, quiero gestionar el catálogo de productos, sus categorías, atributos dinámicos, variantes, imágenes, precios y existencias, para mantener actualizada la oferta comercial de la plataforma. Como visitante o cliente, quiero explorar, buscar y filtrar los productos disponibles, consultar sus características y seleccionar las variantes que deseo adquirir.

### Objetivo

Implementar un sistema de gestión de catálogo que permita administrar productos, categorías, atributos dinámicos y sus valores, variantes, imágenes e inventario básico, garantizando la integridad de la información, la disponibilidad de los productos y el acceso autorizado a las operaciones administrativas.

### Alcance

- Creación, consulta y actualización de productos.
- Activación y desactivación lógica de productos.
- Administración de categorías.
- Administración dinámica de atributos de productos y sus valores.
- Configuración de los atributos aplicables a cada producto.
- Gestión de variantes mediante combinaciones de atributos y valores previamente registrados.
- Activación y desactivación lógica de categorías, atributos, valores y variantes, preservando sus relaciones existentes.
- Identificación única de variantes mediante SKU.
- Gestión de precios en pesos colombianos (COP).
- Gestión y validación del stock total, reservado y disponible por variante, en coordinación con el ciclo de vida de los pedidos de la épica 4.
- Carga, eliminación y ordenamiento global de imágenes mediante Cloudflare R2, con imágenes generales y específicas reutilizables entre variantes del mismo producto.
- Gestión de clasificación y asociaciones de imágenes existentes sin duplicar archivos.
- Catálogo público con búsqueda, filtros, ordenamiento y paginación.
- Consulta del detalle público y administrativo de productos.
- Auditoría básica de creación y última modificación de los registros administrables.
- Control de acceso basado en roles.

### Criterios de Épica (Para darla por completada)

- Un administrador puede crear, consultar, actualizar, activar y desactivar productos.
- Un administrador puede gestionar las categorías del catálogo.
- Cada producto pertenece a una única categoría y posee al menos una variante.
- Cada variante posee un SKU único, un precio en COP y su propio stock total y reservado; las nuevas variantes se crean con cero unidades reservadas.
- El stock disponible para nuevas compras se calcula como el stock total menos el stock reservado; las consultas públicas y filtros de disponibilidad utilizan este valor y las consultas administrativas distinguen los tres valores.
- No existen combinaciones duplicadas de variantes dentro de un mismo producto.
- Un administrador puede ajustar el stock total de una variante sin generar existencias negativas ni reducirlo por debajo del stock reservado; los ajustes se coordinan transaccionalmente con la gestión de reservas de la épica 4.
- Un administrador puede agregar, eliminar y ordenar las imágenes de un producto, clasificarlas como generales o específicas y gestionar sus asociaciones con variantes del mismo producto.
- Las imágenes generales se muestran para todas las variantes; las específicas solo para las variantes activas asociadas en el catálogo público, precediendo a las generales. Las específicas sin asociaciones permanecen disponibles únicamente para gestión.
- Se admiten hasta 50 imágenes por producto, 8 generales y 8 específicas por variante, con un tamaño máximo individual de 5 MB. Una imagen compartida cuenta una sola vez en el total.
- Los visitantes y clientes pueden explorar el catálogo mediante búsquedas, filtros y paginación.
- Los productos y variantes inactivos no están disponibles para nuevas compras; su desactivación no cancela pedidos ya iniciados ni libera sus reservas.
- Los productos con stock disponible igual a cero pueden permanecer visibles en el catálogo como agotados.
- Un administrador puede crear, consultar, actualizar, activar y desactivar atributos de productos y sus valores asociados, respetando las restricciones de integridad.
- Cada producto define hasta 20 tipos distintos de atributos que utilizarán sus variantes.
- Cada variante posee exactamente un valor por cada atributo definido para su producto.
- Las nuevas variantes únicamente pueden utilizar atributos y valores activos previamente registrados.
- La desactivación de atributos o valores no altera las características ni los estados de las variantes existentes.
- La configuración de atributos y los valores de variantes existentes se protegen frente a modificaciones que puedan alterar su identidad comercial.
- Los productos únicamente son visibles en el catálogo público cuando están activos, pertenecen a categorías activas y poseen al menos una variante activa.
- La desactivación de todas las variantes de un producto no modifica automáticamente el estado de activación del producto padre.
- El sistema registra los responsables y fechas de creación y última modificación de los registros sujetos a auditoría, así como la creación de asociaciones de imágenes.
- Las operaciones administrativas están restringidas al rol ADMIN.
- Las operaciones protegidas responden con los estados 401 o 403 según corresponda.

### Historias de usuario relacionadas

| HU | Historia de usuario | Prioridad |
| --- | --- | --- |
| [HU-004](#hu-004) | Crear producto | Must |
| [HU-005](#hu-005) | Editar producto | Must |
| [HU-006](#hu-006) | Listar productos activos | Must |
| [HU-007](#hu-007) | Actualizar estado de activación de producto | Must |
| [HU-008](#hu-008) | Listar productos para gestión | Must |
| [HU-019](#hu-019) | Consultar detalle público de producto | Must |
| [HU-036](#hu-036) | Crear categoría | Must |
| [HU-037](#hu-037) | Consultar categorías activas | Must |
| [HU-038](#hu-038) | Listar categorías para gestión | Must |
| [HU-039](#hu-039) | Actualizar categoría | Must |
| [HU-040](#hu-040) | Actualizar estado de activación de categoría | Should |
| [HU-041](#hu-041) | Agregar variante a un producto | Must |
| [HU-042](#hu-042) | Actualizar precio de una variante | Must |
| [HU-043](#hu-043) | Actualizar estado de activación de variante | Must |
| [HU-044](#hu-044) | Ajustar stock de una variante | Must |
| [HU-045](#hu-045) | Agregar imágenes a un producto | Must |
| [HU-046](#hu-046) | Eliminar imagen de un producto | Must |
| [HU-047](#hu-047) | Actualizar orden de imágenes de un producto | Should |
| [HU-048](#hu-048) | Consultar detalle administrativo de producto | Must |
| [HU-049](#hu-049) | Crear atributo de producto | Must |
| [HU-050](#hu-050) | Consultar atributos y sus valores | Must |
| [HU-051](#hu-051) | Actualizar atributo de producto | Must |
| [HU-052](#hu-052) | Actualizar estado de activación de atributo | Should |
| [HU-053](#hu-053) | Agregar valor a un atributo | Must |
| [HU-054](#hu-054) | Actualizar valor de un atributo | Must |
| [HU-055](#hu-055) | Actualizar estado de activación de valor de atributo | Should |
| [HU-056](#hu-056) | Gestionar asociaciones de imágenes con variantes | Must |

### Especificación detallada

<a name="hu-004"></a>

#### HU-004 — Crear producto

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero crear un producto con su información general, categoría y variante inicial, para incorporarlo al catálogo de la plataforma.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir que el administrador amplíe la oferta comercial de la tienda, registrando tanto la información general del producto como las características de su unidad de venta inicial.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona datos válidos, entonces el sistema crea el producto y su variante inicial dentro de una misma transacción y responde con un estado 201 (Created).
- Dado que el administrador registra un producto, entonces debe proporcionar su nombre, categoría, los tipos de atributos que utilizarán sus variantes y los datos de su variante inicial. La descripción es opcional.
- Dado que el administrador selecciona los atributos aplicables al producto, entonces únicamente puede utilizar atributos previamente registrados y activos en el sistema, con un máximo de 20 tipos distintos; superar el límite genera 400 (Bad Request).
- Dado que el administrador registra la variante inicial, entonces debe proporcionar exactamente un valor activo y válido por cada atributo seleccionado.
- Dado que el administrador proporciona atributos o valores inexistentes, inactivos, duplicados, faltantes o incompatibles, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el administrador registra la variante inicial, entonces debe proporcionar un SKU único, un precio válido en COP, un stock inicial no negativo y los atributos que correspondan al producto.
- Dado que el administrador no selecciona atributos diferenciadores para el producto, entonces el sistema registra una variante estándar sin atributos asociados.
- Dado que la categoría proporcionada no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que la categoría está inactiva, entonces el sistema responde con un error 409 (Conflict).
- Dado que el SKU ya existe, entonces el sistema responde con un error 409 (Conflict).
- Dado que el administrador proporciona datos inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el producto se crea exitosamente, entonces el sistema lo registra inicialmente como inactivo y registra la fecha de creación y el administrador responsable.
- Dado que la variante inicial se crea exitosamente, entonces el sistema establece su estado como activo, independientemente del estado de activación del producto, e inicializa su stock reservado en cero.
- Dado que alguna operación necesaria para registrar el producto, su configuración de atributos o su variante inicial falla, entonces el sistema revierte la transacción y no persiste registros parciales.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-005"></a>

#### HU-005 — Editar producto

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero actualizar la información general de un producto existente, para mantener actualizado el catálogo y corregir posibles errores en sus datos.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir la modificación de la información comercial de los productos sin afectar sus variantes, existencias ni registros históricos de compra.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona datos válidos para actualizar un producto existente, entonces el sistema persiste los cambios y responde con un estado 200 (OK).
- Dado que el administrador modifica un producto, entonces el sistema permite actualizar únicamente su nombre, descripción y categoría.
- Dado que el administrador proporciona únicamente algunos campos editables, entonces el sistema conserva los demás campos sin modificaciones.
- Dado que el administrador selecciona una categoría inexistente, entonces el sistema responde con un error 404 (Not Found).
- Dado que el administrador selecciona una categoría inactiva, entonces el sistema responde con un error 409 (Conflict).
- Dado que el administrador proporciona datos inválidos o intenta modificar campos no permitidos mediante esta operación, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el producto no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que el producto se actualiza, entonces el sistema registra la fecha de modificación y el administrador responsable.
- Dado que el producto ha sido utilizado en compras anteriores, entonces su actualización no modifica la información histórica almacenada en dichos pedidos.
- Dado que el administrador intenta modificar los tipos de atributos definidos para un producto o los valores asociados a sus variantes mediante esta operación, entonces el sistema rechaza la solicitud y responde con un error 400 (Bad Request).
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-006"></a>

#### HU-006 — Listar productos activos

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como visitante o cliente, quiero consultar el catálogo de productos mediante búsquedas, filtros, ordenamiento y paginación, para encontrar fácilmente los productos que se ajusten a mis necesidades.

**Rol**

Visitante y usuario autenticado (USER y ADMIN).

**¿Por qué existe?**

Para facilitar la exploración del catálogo sin requerir autenticación y permitir que los usuarios encuentren productos según sus preferencias.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que cualquier usuario consulta el catálogo público, entonces el sistema responde con un estado 200 (OK) y una lista paginada que incluye únicamente productos activos, pertenecientes a categorías activas y que poseen al menos una variante activa.
- Dado que el usuario consulta el catálogo, entonces cada producto incluye su ID, nombre, categoría, imagen principal general cuando exista, rango de precios en COP y disponibilidad de stock calculada sobre las existencias disponibles (stock total menos stock reservado).
- Dado que un producto posee imágenes generales, entonces la primera según el orden global es su imagen principal; si no posee ninguna, se devuelve una referencia de imagen nula, sin utilizar imágenes específicas como sustituto.
- Dado que el usuario proporciona un término de búsqueda, entonces el sistema devuelve los productos cuyo nombre contiene dicho término, sin distinguir mayúsculas de minúsculas.
- Dado que el usuario proporciona un filtro por categoría, entonces el sistema devuelve únicamente los productos pertenecientes a dicha categoría.
- Dado que el usuario proporciona un rango de precios, entonces el sistema devuelve los productos que poseen al menos una variante activa dentro del rango solicitado.
- Dado que el usuario solicita únicamente productos disponibles, entonces el sistema devuelve los productos que poseen al menos una variante activa con stock disponible mayor que cero.
- Dado que el usuario combina filtros de precio y disponibilidad, entonces al menos una misma variante activa debe satisfacer ambos criterios.
- Dado que el usuario aplica varios filtros, entonces el sistema devuelve únicamente los productos que cumplen todos los criterios proporcionados.
- Dado que el usuario solicita un ordenamiento válido, entonces el sistema permite ordenar por nombre, fecha de creación o precio mínimo de las variantes que coinciden con los filtros, de forma ascendente o descendente.
- Dado que un producto posee variantes con diferentes precios, entonces el sistema devuelve el precio mínimo y máximo de las variantes activas que coinciden con los filtros aplicados.
- Dado que un producto cumple las condiciones de visibilidad pública, pero todas sus variantes activas poseen stock disponible igual a cero, entonces permanece visible en el catálogo como agotado, salvo que el usuario haya solicitado únicamente productos disponibles.
- Dado que un producto o variante está inactivo, entonces no se incluye en la información pública correspondiente.
- Dado que ningún producto coincide con los filtros, entonces el sistema responde con un estado 200 (OK) y una lista vacía.
- Dado que el usuario proporciona filtros, rangos de precios, parámetros de paginación u ordenamientos inválidos, entonces el sistema responde con un error 400 (Bad Request).

<a name="hu-007"></a>

#### HU-007 — Actualizar estado de activación de producto

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero activar o desactivar un producto del catálogo, para controlar su disponibilidad comercial sin eliminar su información de la base de datos.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir la publicación, retirada temporal o reincorporación de productos al catálogo, conservando sus variantes, imágenes y registros históricos asociados.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que el administrador solicita activar un producto, entonces este debe pertenecer a una categoría activa, independientemente del estado de activación de sus variantes.
- Dado que un administrador autenticado solicita activar o desactivar un producto existente y la operación cumple las reglas de negocio, entonces el sistema actualiza su estado y responde con un estado 200 (OK).
- Dado que el administrador intenta activar un producto perteneciente a una categoría inactiva, entonces el sistema responde con un error 409 (Conflict).
- Dado que un producto es activado y no posee variantes activas, entonces el sistema permite la operación, pero el producto permanece oculto del catálogo público hasta que alguna de sus variantes sea activada.
- Dado que el administrador activa o desactiva un producto, entonces el sistema no modifica automáticamente el estado de activación de sus variantes.
- Dado que un producto es desactivado, entonces deja de aparecer en el catálogo público y sus variantes no pueden incorporarse a nuevas compras.
- Dado que un producto es desactivado, entonces el sistema conserva sus variantes, imágenes, existencias e información histórica, así como los pedidos previamente iniciados y sus reservas de inventario, que se gestionan mediante la épica 4.
- Dado que un producto es reactivado, entonces únicamente sus variantes activas estarán disponibles para su consulta y eventual compra.
- Dado que el stock disponible de todas las variantes activas llega a cero, entonces el sistema no desactiva automáticamente el producto.
- Dado que el administrador solicita establecer el estado actual del producto, entonces el sistema responde con un estado 200 (OK) sin realizar cambios adicionales.
- Dado que el producto no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que el estado proporcionado es inválido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el estado del producto cambia, entonces el sistema registra la fecha de modificación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-008"></a>

#### HU-008 — Listar productos para gestión

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero consultar el catálogo completo mediante búsquedas, filtros, ordenamiento y paginación, para supervisar y gestionar todos los productos registrados.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para proporcionar visibilidad administrativa sobre los productos activos e inactivos y facilitar la gestión del catálogo y sus existencias.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado solicita el listado, entonces el sistema responde con un estado 200 (OK) y una lista paginada de productos, independientemente de su estado de activación.
- Dado que el administrador consulta el listado, entonces cada registro incluye el ID, nombre, categoría, imagen principal general cuando exista, estado de activación, cantidad de variantes, rango de precios de sus variantes activas y resumen de stock total, reservado y disponible (stock total menos stock reservado).
- Dado que un producto posee imágenes generales, entonces la primera según el orden global es su imagen principal administrativa; si no posee ninguna, se devuelve una referencia de imagen nula.
- Dado que un producto no posee variantes activas, entonces el sistema devuelve su rango de precios como nulo.
- Dado que el administrador proporciona filtros por nombre, categoría o estado de activación, entonces el sistema devuelve únicamente los productos que coincidan.
- Dado que el administrador aplica filtros por precio, SKU o disponibilidad, entonces al menos una misma variante debe cumplir los criterios correspondientes, pudiendo considerarse variantes activas e inactivas; los filtros de disponibilidad utilizan el stock disponible de cada variante.
- Dado que el administrador aplica varios filtros, entonces el sistema devuelve únicamente los resultados que cumplen todos los criterios.
- Dado que el administrador solicita un ordenamiento válido, entonces el sistema ordena los productos por nombre, fecha de creación o fecha de última actualización.
- Dado que no existen productos que coincidan con los filtros, entonces el sistema responde con un estado 200 (OK) y una lista vacía.
- Dado que el administrador proporciona parámetros inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que un usuario con rol USER intenta acceder a esta funcionalidad, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-019"></a>

#### HU-019 — Consultar detalle público de producto

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como visitante o cliente, quiero consultar el detalle de un producto, incluyendo sus imágenes, variantes, características, precios y disponibilidad, para evaluar cuál de sus opciones deseo adquirir.

**Rol**

Visitante y usuario autenticado (USER y ADMIN).

**¿Por qué existe?**

Para proporcionar información suficiente sobre los productos y permitir que el usuario identifique la variante que desea seleccionar antes de incorporarla a su carrito.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que cualquier usuario consulta un producto activo, perteneciente a una categoría activa y que posee al menos una variante activa, entonces el sistema responde con un estado 200 (OK) sin requerir autenticación.
- Dado que el producto existe y está disponible públicamente, entonces el sistema devuelve su ID, nombre, descripción, categoría y galería de imágenes generales ordenada por su posición global, incluyendo sus identificadores y URLs de acceso.
- Dado que el producto posee variantes activas, entonces el sistema devuelve el ID, SKU, precio en COP, stock disponible (stock total menos stock reservado) y los atributos diferenciadores asociados a cada variante, incluyendo el identificador y nombre de cada atributo y el identificador y valor correspondiente.
- Dado que una variante no posee atributos diferenciadores, entonces el sistema devuelve una lista de atributos vacía.
- Dado que una variante activa utiliza atributos o valores que fueron desactivados posteriormente, entonces el sistema conserva y devuelve dicha información como parte de las características de la variante.
- Dado que el producto posee variantes inactivas, entonces el sistema no las incluye en la respuesta pública.
- Dado que una variante activa está agotada, entonces el sistema la incluye indicando que su stock disponible es cero.
- Dado que se consulta una variante activa, entonces el sistema incluye sus imágenes específicas ordenadas, con sus identificadores y URLs; su galería se compone primero de estas imágenes y después de las generales, conservando el orden global dentro de cada grupo.
- Dado que una variante no tiene imágenes específicas, entonces utiliza únicamente las generales; si tampoco existen, su galería queda vacía.
- Dado que una imagen específica está desvinculada o solo está asociada a variantes inactivas, entonces no se incluye en la respuesta pública.
- Dado que el producto no posee imágenes generales, entonces devuelve una lista general vacía. La primera imagen aplicable de cada galería es su principal; si no existe ninguna, la referencia principal es nula.
- Dado que el producto no existe, está inactivo, pertenece a una categoría inactiva o no posee ninguna variante activa, entonces el sistema responde con un error 404 (Not Found).
- Dado que el usuario consulta el detalle público, entonces el sistema no expone los datos internos de auditoría ni las credenciales del servicio de almacenamiento.

<a name="hu-036"></a>

#### HU-036 — Crear categoría

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero crear categorías de productos, para organizar el catálogo y facilitar la clasificación y búsqueda de productos.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir que el catálogo se organice mediante categorías administrables, sin depender de valores predefinidos en el código fuente.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona datos válidos, entonces el sistema crea la categoría y responde con un estado 201 (Created).
- Dado que el administrador crea una categoría, entonces debe proporcionar un nombre no vacío y puede proporcionar una descripción opcional.
- Dado que ya existe una categoría con el mismo nombre, independientemente de su estado y sin distinguir mayúsculas de minúsculas, entonces el sistema responde con un error 409 (Conflict).
- Dado que el administrador proporciona datos inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que la categoría se crea exitosamente, entonces el sistema establece su estado como activo y registra la fecha de creación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-037"></a>

#### HU-037 — Consultar categorías activas

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como visitante o cliente, quiero consultar las categorías activas del catálogo, para conocer las clasificaciones disponibles y utilizarlas durante la búsqueda de productos.

**Rol**

Visitante y usuario autenticado (USER y ADMIN).

**¿Por qué existe?**

Para permitir la navegación y el filtrado del catálogo mediante categorías disponibles públicamente.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que cualquier usuario solicita las categorías del catálogo, entonces el sistema responde con un estado 200 (OK) y devuelve únicamente las categorías activas, sin requerir autenticación.
- Dado que el sistema devuelve las categorías, entonces cada registro incluye su ID, nombre y descripción.
- Dado que una categoría está activa, pero no posee productos publicados, entonces permanece disponible en el listado.
- Dado que existen múltiples categorías activas, entonces el sistema las devuelve ordenadas alfabéticamente por nombre.
- Dado que no existen categorías activas, entonces el sistema responde con un estado 200 (OK) y una lista vacía.
- Dado que una categoría está inactiva, entonces el sistema no la incluye en el listado público.

<a name="hu-038"></a>

#### HU-038 — Listar categorías para gestión

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero consultar todas las categorías registradas, incluyendo las inactivas, para gestionar la organización del catálogo.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para proporcionar visibilidad sobre todas las categorías del sistema y facilitar su administración.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado solicita el listado, entonces el sistema responde con un estado 200 (OK) y devuelve una lista paginada de categorías activas e inactivas.
- Dado que el administrador consulta las categorías, entonces cada registro incluye su ID, nombre, descripción, estado de activación, cantidad de productos asociados e información básica de auditoría.
- Dado que el administrador aplica filtros por nombre o estado de activación, entonces el sistema devuelve únicamente las categorías que coincidan.
- Dado que no existen categorías que coincidan con los filtros, entonces el sistema responde con un estado 200 (OK) y una lista vacía.
- Dado que el administrador proporciona parámetros inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que un usuario con rol USER intenta acceder a esta funcionalidad, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-039"></a>

#### HU-039 — Actualizar categoría

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero actualizar la información de una categoría existente, para mantener actualizada la clasificación del catálogo.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir la corrección y actualización de las categorías sin modificar las relaciones con sus productos asociados.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona datos válidos para actualizar una categoría existente, entonces el sistema persiste los cambios y responde con un estado 200 (OK).
- Dado que el administrador actualiza una categoría, entonces el sistema permite modificar únicamente su nombre y descripción.
- Dado que el administrador proporciona únicamente algunos campos editables, entonces el sistema conserva los demás sin modificaciones.
- Dado que el nuevo nombre coincide con el de otra categoría existente, entonces el sistema responde con un error 409 (Conflict).
- Dado que el administrador proporciona datos inválidos o intenta modificar campos no permitidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que la categoría no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que una categoría es actualizada, entonces conserva sus productos asociados.
- Dado que la información de la categoría cambia, entonces el sistema registra la fecha de modificación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-040"></a>

#### HU-040 — Actualizar estado de activación de categoría

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero activar o desactivar una categoría, para controlar su disponibilidad dentro del catálogo sin eliminar sus registros asociados.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir la retirada temporal o reincorporación de categorías, preservando la integridad de los productos asociados.

**Prioridad MoSCoW:** Should

**Criterios de Aceptación**

- Dado que un administrador autenticado solicita modificar el estado de una categoría existente y la operación cumple las reglas de negocio, entonces el sistema actualiza el estado y responde con un estado 200 (OK).
- Dado que la categoría posee productos activos asociados, entonces el sistema impide su desactivación y responde con un error 409 (Conflict).
- Dado que la categoría no posee productos activos, entonces el sistema permite desactivarla.
- Dado que una categoría está inactiva, entonces no puede utilizarse para registrar nuevos productos ni para reasignar productos existentes.
- Dado que una categoría está inactiva, entonces no se incluye en el catálogo público.
- Dado que la categoría no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que el estado proporcionado es inválido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el estado de la categoría cambia, entonces el sistema registra la fecha de modificación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-041"></a>

#### HU-041 — Agregar variante a un producto

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero agregar variantes a un producto existente mediante combinaciones de atributos previamente definidos en el sistema, para ofrecer diferentes opciones comerciales con sus propios precios y existencias.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir que un mismo producto agrupe diferentes unidades comerciales mediante atributos dinámicos, evitando la duplicación de información general y permitiendo ampliar las características de los productos sin modificar la estructura del sistema.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona datos válidos para agregar una variante a un producto existente, entonces el sistema registra la variante y responde con un estado 201 (Created).
- Dado que el administrador registra una variante, entonces debe proporcionar un SKU único, un precio válido en COP, un stock inicial no negativo y los valores de los atributos correspondientes al producto.
- Dado que el administrador selecciona los atributos de una variante, entonces únicamente puede utilizar atributos y valores previamente registrados y activos en el sistema.
- Dado que un producto tiene definidos determinados tipos de atributos, entonces todas sus variantes deben proporcionar exactamente un valor para cada uno de dichos atributos.
- Dado que el administrador proporciona un valor que no pertenece al atributo correspondiente, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el administrador proporciona atributos faltantes, adicionales o duplicados, entonces el sistema responde con un error 400 (Bad Request).
- Dado que una variante con la misma combinación de valores de atributos ya existe dentro del producto, independientemente de su estado y del orden en que se proporcionen los atributos, entonces el sistema responde con un error 409 (Conflict).
- Dado que el SKU proporcionado ya pertenece a otra variante del catálogo, entonces el sistema responde con un error 409 (Conflict).
- Dado que el producto fue registrado como producto simple con una variante estándar, entonces el sistema no permite agregar variantes incompatibles con su configuración.
- Dado que el administrador proporciona precios, cantidades u otros datos inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el producto no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que la variante se crea exitosamente, entonces el sistema establece su estado como activo, inicializa su stock reservado en cero y registra la fecha de creación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-042"></a>

#### HU-042 — Actualizar precio de una variante

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero actualizar el precio de una variante de producto, para mantener actualizados sus valores comerciales de venta.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir la modificación independiente del precio de cada variante sin alterar sus características, existencias ni información histórica de compra.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona un precio válido para una variante existente, entonces el sistema persiste el nuevo precio y responde con un estado 200 (OK).
- Dado que el administrador proporciona un precio menor o igual a cero, con más de dos decimales o fuera del rango permitido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el administrador modifica el precio, entonces el sistema utiliza exclusivamente pesos colombianos (COP).
- Dado que el administrador intenta modificar atributos diferenciadores, SKU, stock, identificadores o estados mediante esta operación, entonces el sistema responde con un error 400 (Bad Request).
- Dado que la variante no existe o no pertenece al producto especificado, entonces el sistema responde con un error 404 (Not Found).
- Dado que la variante es utilizada en compras anteriores, entonces la actualización de su precio no modifica los valores históricos de dichos pedidos.
- Dado que el precio cambia, entonces el sistema registra la fecha de modificación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-043"></a>

#### HU-043 — Actualizar estado de activación de variante

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero activar o desactivar una variante de un producto, para controlar individualmente las opciones disponibles para la venta.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para retirar temporalmente determinadas combinaciones de atributos sin afectar las demás variantes del producto ni sus registros históricos.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado solicita modificar el estado de una variante existente y la operación cumple las reglas de negocio, entonces el sistema actualiza su estado y responde con un estado 200 (OK).
- Dado que una variante es desactivada, entonces deja de mostrarse en el detalle público y no puede incorporarse a nuevas compras.
- Dado que una variante es reactivada, entonces vuelve a estar disponible públicamente siempre que su producto y categoría estén activos.
- Dado que el administrador desactiva la última variante activa de un producto, entonces el sistema permite la operación y el producto deja de estar visible en el catálogo público, sin modificar su estado de activación.
- Dado que un producto activo perteneciente a una categoría activa no posee variantes activas y el administrador reactiva alguna de ellas, entonces el producto vuelve a estar visible en el catálogo público.
- Dado que el producto está inactivo, entonces el administrador puede gestionar los estados de sus variantes sin publicar automáticamente el producto.
- Dado que una variante es desactivada, entonces el sistema conserva su SKU, atributos, precio, stock y registros históricos asociados, incluidos los pedidos previamente iniciados y sus reservas de inventario, que se gestionan mediante la épica 4.
- Dado que una variante está agotada, entonces el sistema no la desactiva automáticamente.
- Dado que el administrador solicita establecer el estado actual de la variante, entonces el sistema responde con un estado 200 (OK) sin realizar cambios adicionales.
- Dado que la variante no existe o no pertenece al producto especificado, entonces el sistema responde con un error 404 (Not Found).
- Dado que el estado proporcionado es inválido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el estado de la variante cambia, entonces el sistema registra la fecha de modificación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-044"></a>

#### HU-044 — Ajustar stock de una variante

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero aumentar o disminuir el stock de una variante de producto, para actualizar las existencias disponibles según las necesidades del catálogo.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir el reabastecimiento y la corrección de existencias de cada variante, garantizando que el inventario permanezca consistente.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona una cantidad positiva y solicita aumentar el stock de una variante existente, entonces el sistema incrementa las existencias y responde con un estado 200 (OK) junto con el nuevo stock total, reservado y disponible.
- Dado que el administrador solicita disminuir el stock mediante una cantidad positiva que no supera las existencias disponibles (stock total menos stock reservado), entonces el sistema descuenta dicha cantidad del stock total, sin modificar el reservado, y responde con un estado 200 (OK) junto con los tres valores de existencias.
- Dado que el administrador intenta disminuir el stock total por debajo del stock reservado o de cero, entonces el sistema rechaza la operación y responde con un error 409 (Conflict).
- Dado que el administrador proporciona una cantidad negativa, igual a cero, no entera, fuera del rango permitido o un tipo de ajuste inválido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que la variante no existe o no pertenece al producto especificado, entonces el sistema responde con un error 404 (Not Found).
- Dado que se reciben operaciones concurrentes sobre el stock de una variante, entonces el sistema garantiza que ningún ajuste válido se pierda y que las existencias nunca sean negativas ni el stock reservado supere el total, coordinando los ajustes con las reservas, consumos y liberaciones de la épica 4.
- Dado que el stock disponible llega a cero, entonces el sistema conserva el estado de activación de la variante.
- Dado que el stock es modificado por el administrador, entonces el sistema registra la fecha de modificación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-045"></a>

#### HU-045 — Agregar imágenes a un producto

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero agregar imágenes a un producto, para proporcionar una representación visual que permita a los clientes conocer sus características.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para mejorar la información visual del catálogo mediante una galería de imágenes asociada a cada producto, utilizando un servicio externo de almacenamiento de objetos.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona una o más imágenes válidas para un producto existente, entonces el sistema almacena los archivos en Cloudflare R2, registra su información en la base de datos y responde con un estado 201 (Created).
- Dado que el administrador agrega imágenes, entonces el sistema acepta únicamente archivos JPEG, PNG o WebP cuyo contenido corresponda a un formato permitido y cuyo tamaño individual no supere los 5 MB.
- Dado que una carga supera 50 imágenes totales por producto, 8 imágenes generales por producto o 8 imágenes específicas asociadas a una misma variante, entonces el sistema rechaza la solicitud con un error 400 (Bad Request). Los archivos compartidos cuentan una sola vez para el límite total; las imágenes específicas sin asociaciones también cuentan para dicho límite. La comprobación se coordina transaccionalmente con otras operaciones de imágenes.
- Dado que se carga una imagen, entonces se indica si es general o específica; una imagen general no admite asociaciones individuales y una específica puede asociarse a cero, una o varias variantes del mismo producto, activas o inactivas.
- Dado que se proporcionan identificadores de variantes duplicados, inexistentes o de otro producto, o asociaciones individuales para una imagen general, entonces se responde con 400 (Bad Request).
- Dado que una imagen se almacena exitosamente, entonces el sistema registra la clave de objeto única generada por el backend, tipo MIME validado, tamaño en bytes, posición global, clasificación y auditoría de creación; también registra la auditoría de creación de las asociaciones correspondientes.
- Dado que existen imágenes generales, entonces la primera según el orden global es la principal del producto; para una variante, la primera específica asociada es la principal y, si no existe, se utiliza la primera general. Sin imágenes aplicables, la referencia principal es nula.
- Dado que el producto ya posee imágenes, entonces las nuevas imágenes se agregan al final de la galería.
- Dado que el producto no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que el administrador proporciona archivos inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el almacenamiento externo no está disponible, entonces el sistema responde con un error 503 (Service Unavailable) sin registrar referencias a imágenes inexistentes.
- Dado que una parte de la carga múltiple o persistencia de imágenes y asociaciones falla, entonces el sistema no registra parcialmente la solicitud y gestiona la eliminación compensatoria de los archivos que hayan sido almacenados, conservando información suficiente para reintentar la limpieza si esta falla.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-046"></a>

#### HU-046 — Eliminar imagen de un producto

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero eliminar una imagen de la galería de un producto, para retirar imágenes incorrectas, obsoletas o innecesarias.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para mantener actualizada la representación visual de los productos y evitar el almacenamiento innecesario de archivos.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado solicita eliminar una imagen existente asociada a un producto, entonces el sistema retira la imagen de la galería y responde con un estado 204 (No Content).
- Dado que una imagen se elimina del producto, entonces se eliminan todas sus asociaciones con variantes y se reorganizan las posiciones restantes en una misma transacción; el archivo se elimina de R2 después de confirmar la transacción y cuando no existan referencias históricas que requieran conservarlo.
- Dado que el administrador solo desea desvincular una imagen de una variante, entonces utiliza la HU-056, sin eliminar el registro ni el archivo.
- Dado que se elimina una imagen, entonces se recalcula la principal del producto y de las variantes afectadas: primera general para el producto y primera específica asociada para la variante, con respaldo en la primera general; si no existen imágenes aplicables, la referencia principal es nula.
- Dado que el administrador elimina la última imagen, entonces el producto permanece registrado con una galería vacía.
- Dado que se reorganizan posiciones de imágenes restantes, entonces se actualiza la auditoría de los registros modificados.
- Dado que la imagen no existe o no pertenece al producto especificado, entonces el sistema responde con un error 404 (Not Found).
- Dado que la eliminación del archivo externo falla después de retirar la imagen de la galería, entonces el sistema registra el fallo y garantiza que la operación de limpieza pueda reintentarse.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-047"></a>

#### HU-047 — Actualizar orden de imágenes de un producto

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero modificar el orden de las imágenes de un producto, para organizar su presentación visual y seleccionar cuál se muestra como imagen principal.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir que el administrador controle la presentación de las imágenes dentro del catálogo y el detalle del producto.

**Prioridad MoSCoW:** Should

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona un orden válido para las imágenes de un producto, entonces el sistema actualiza sus posiciones dentro de una misma transacción y responde con un estado 200 (OK).
- Dado que el administrador modifica el orden global, entonces la imagen principal del producto corresponde a la primera general; cada variante muestra primero sus imágenes específicas y luego las generales, conservando el orden relativo de cada grupo y utilizando la primera imagen aplicable como principal.
- Dado que se actualiza el orden, entonces las posiciones son consecutivas desde 1 y únicas por producto; el sistema coordina transaccionalmente el reordenamiento con cargas y eliminaciones, evitando conflictos temporales de unicidad y actualizando la auditoría de las imágenes modificadas.
- Dado que el administrador proporciona el nuevo orden, entonces debe incluir exactamente una vez cada identificador de imagen asociado al producto.
- Dado que el administrador proporciona identificadores duplicados, imágenes faltantes o imágenes que no pertenecen al producto, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el producto no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que el orden de las imágenes es actualizado, entonces el sistema no modifica ni vuelve a cargar los archivos almacenados externamente.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-048"></a>

#### HU-048 — Consultar detalle administrativo de producto

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero consultar la información detallada de un producto existente, incluyendo sus variantes, imágenes, estados y datos de auditoría, para gestionar correctamente su información comercial.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para proporcionar acceso administrativo a la información completa de un producto, independientemente de su disponibilidad dentro del catálogo público.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado consulta un producto existente, entonces el sistema responde con un estado 200 (OK), independientemente del estado de activación del producto o su categoría.
- Dado que el administrador consulta el producto, entonces el sistema devuelve su ID, nombre, descripción, categoría y estado de activación.
- Dado que el producto posee variantes, entonces el sistema devuelve todas sus variantes activas e inactivas, incluyendo sus identificadores, SKU, atributos, precios en COP, stock total, reservado y disponible (stock total menos stock reservado), y estados.
- Dado que el administrador consulta un producto, entonces el sistema devuelve la configuración de atributos aplicables a sus variantes, incluyendo los identificadores, nombres y estados de activación de dichos atributos.
- Dado que el administrador consulta las variantes de un producto, entonces el sistema devuelve los identificadores, nombres, valores y estados de activación de sus atributos y valores asociados, independientemente de que estos se encuentren activos o inactivos.
- Dado que un producto no posee atributos diferenciadores, entonces el sistema devuelve una configuración de atributos vacía.
- Dado que el producto posee imágenes, entonces el sistema devuelve su galería completa ordenada por posición global, incluyendo ID, URL de acceso, clasificación general o específica, tipo MIME, tamaño en bytes, posición y los identificadores de variantes asociadas, activas o inactivas; incluye las imágenes específicas sin asociaciones.
- Dado que el administrador consulta las imágenes y asociaciones, entonces el sistema incluye sus datos de auditoría correspondientes y no expone credenciales de R2.
- Dado que el producto no posee imágenes, entonces el sistema devuelve una lista vacía.
- Dado que el administrador consulta el producto y sus variantes, entonces el sistema incluye los datos correspondientes de auditoría básica, incluyendo las fechas y los identificadores de los responsables cuando existan.
- Dado que el producto no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que un usuario con rol USER intenta acceder a esta funcionalidad, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-049"></a>

#### HU-049 — Crear atributo de producto

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero crear tipos de atributos de productos, para definir dinámicamente las características diferenciadoras que podrán utilizarse en sus variantes.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir que el catálogo incorpore nuevas características de productos, como talla, color, capacidad, material o memoria RAM, sin modificar el código fuente ni la estructura de la base de datos.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona datos válidos, entonces el sistema crea el atributo y responde con un estado 201 (Created).
- Dado que el administrador registra un atributo, entonces debe proporcionar un nombre no vacío.
- Dado que ya existe un atributo con el mismo nombre, independientemente de su estado y sin distinguir mayúsculas de minúsculas, entonces el sistema responde con un error 409 (Conflict).
- Dado que el administrador proporciona datos inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el atributo se crea exitosamente, entonces el sistema establece su estado como activo y registra la fecha de creación y el administrador responsable.
- Dado que el atributo es creado, entonces puede permanecer registrado sin valores asociados hasta que el administrador los agregue.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-050"></a>

#### HU-050 — Consultar atributos y sus valores

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero consultar los atributos registrados y sus valores asociados, para gestionar las características del catálogo y seleccionar aquellas que utilizarán los productos y sus variantes.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para proporcionar acceso a los atributos y valores disponibles en el sistema, facilitando su administración y la creación de productos con variantes dinámicas.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado solicita el listado de atributos, entonces el sistema responde con un estado 200 (OK) y devuelve los atributos registrados junto con sus valores asociados, independientemente de sus estados de activación.
- Dado que el administrador consulta los atributos, entonces cada registro incluye su identificador, nombre, estado de activación e información básica de auditoría.
- Dado que un atributo posee valores asociados, entonces el sistema devuelve el identificador, valor, estado de activación e información básica de auditoría de cada uno.
- Dado que un atributo no posee valores asociados, entonces el sistema devuelve una lista de valores vacía.
- Dado que el administrador solicita únicamente las opciones disponibles para nuevas variantes, entonces el sistema devuelve los atributos activos que poseen al menos un valor activo e incluye únicamente sus valores activos.
- Dado que existen múltiples atributos o valores, entonces el sistema los devuelve ordenados alfabéticamente.
- Dado que no existen atributos que coincidan con los criterios solicitados, entonces el sistema responde con un estado 200 (OK) y una lista vacía.
- Dado que el administrador proporciona parámetros inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que un usuario con rol USER intenta acceder a esta funcionalidad, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-051"></a>

#### HU-051 — Actualizar atributo de producto

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero actualizar el nombre de un atributo existente, para corregir errores y mantener organizada la definición de características del catálogo.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir la modificación de atributos que todavía no han sido utilizados por productos, evitando cambios que puedan alterar las características comerciales de variantes existentes.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona un nombre válido para un atributo existente que no está asociado a ningún producto, entonces el sistema actualiza el nombre y responde con un estado 200 (OK).
- Dado que el administrador actualiza un atributo, entonces el sistema permite modificar únicamente su nombre.
- Dado que el atributo está asociado a uno o más productos, independientemente de sus estados de activación, entonces el sistema rechaza cualquier cambio de nombre y responde con un error 409 (Conflict).
- Dado que el nuevo nombre coincide con el de otro atributo existente, independientemente de su estado y sin distinguir mayúsculas de minúsculas, entonces el sistema responde con un error 409 (Conflict).
- Dado que el administrador proporciona datos inválidos o intenta modificar campos no permitidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el atributo no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que el nombre del atributo es actualizado, entonces conserva todos sus valores asociados.
- Dado que el administrador proporciona el nombre actual del atributo sin realizar modificaciones, entonces el sistema responde con un estado 200 (OK).
- Dado que el nombre cambia, entonces el sistema registra la fecha de modificación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-052"></a>

#### HU-052 — Actualizar estado de activación de atributo

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero activar o desactivar un atributo de producto, para controlar su disponibilidad en la creación de nuevos productos y variantes.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir que determinados atributos dejen de utilizarse en nuevas configuraciones comerciales sin eliminar ni modificar las características de productos existentes.

**Prioridad MoSCoW:** Should

**Criterios de Aceptación**

- Dado que un administrador autenticado solicita modificar el estado de un atributo existente, entonces el sistema actualiza su estado y responde con un estado 200 (OK).
- Dado que un atributo es desactivado, entonces el sistema impide seleccionarlo durante la creación de nuevos productos y variantes.
- Dado que un atributo es desactivado, entonces el sistema no modifica automáticamente el estado de sus valores asociados.
- Dado que un atributo inactivo posee valores activos, entonces estos no pueden utilizarse en nuevas variantes mientras el atributo permanezca inactivo.
- Dado que un atributo está asociado a productos o variantes existentes, entonces su desactivación no elimina ni modifica dichas asociaciones.
- Dado que una variante existente utiliza un atributo desactivado, entonces su consulta, comercialización y reactivación no se ven afectadas por dicha desactivación.
- Dado que un atributo es reactivado, entonces vuelve a estar disponible para nuevas asignaciones utilizando únicamente sus valores activos.
- Dado que el administrador solicita establecer el estado actual del atributo, entonces el sistema responde con un estado 200 (OK) sin realizar cambios adicionales.
- Dado que el atributo no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que el estado proporcionado es inválido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el estado del atributo cambia, entonces el sistema registra la fecha de modificación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-053"></a>

#### HU-053 — Agregar valor a un atributo

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero agregar valores a un atributo existente, para ampliar las opciones disponibles durante la creación de variantes de productos.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir que los atributos admitan nuevas opciones comerciales de manera dinámica, sin modificar el código fuente ni duplicar tipos de atributos.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona un valor válido para un atributo activo existente, entonces el sistema registra el valor asociado al atributo y responde con un estado 201 (Created).
- Dado que el administrador registra un valor, entonces debe proporcionar un contenido textual no vacío.
- Dado que el atributo ya posee un valor idéntico, independientemente de su estado y sin distinguir mayúsculas de minúsculas, entonces el sistema responde con un error 409 (Conflict).
- Dado que el mismo valor existe en otro atributo diferente, entonces el sistema permite su registro.
- Dado que el atributo está inactivo, entonces el sistema rechaza la creación del valor y responde con un error 409 (Conflict).
- Dado que el atributo no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que el administrador proporciona datos inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el valor se crea exitosamente, entonces el sistema establece su estado como activo y registra la fecha de creación y el administrador responsable.
- Dado que el valor se registra correctamente, entonces queda disponible para nuevas variantes que utilicen el atributo correspondiente.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-054"></a>

#### HU-054 — Actualizar valor de un atributo

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero actualizar un valor de atributo existente, para corregir errores en las opciones disponibles para las variantes de productos.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir la modificación de valores que todavía no han sido utilizados por variantes, preservando la identidad comercial y la consistencia de las variantes existentes.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona un nuevo valor válido para un valor de atributo existente que no está asociado a ninguna variante, entonces el sistema actualiza su contenido y responde con un estado 200 (OK).
- Dado que el administrador actualiza un valor, entonces el sistema permite modificar únicamente su contenido textual.
- Dado que el valor está asociado a una o más variantes, independientemente de sus estados de activación, entonces el sistema rechaza cualquier modificación de su contenido y responde con un error 409 (Conflict).
- Dado que el nuevo contenido coincide con otro valor existente dentro del mismo atributo, independientemente de su estado y sin distinguir mayúsculas de minúsculas, entonces el sistema responde con un error 409 (Conflict).
- Dado que el administrador intenta modificar el atributo al que pertenece el valor, su identificador, estado u otros campos no permitidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el administrador proporciona datos inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el valor no existe o no pertenece al atributo especificado, entonces el sistema responde con un error 404 (Not Found).
- Dado que el administrador proporciona el contenido actual del valor sin realizar modificaciones, entonces el sistema responde con un estado 200 (OK).
- Dado que el contenido del valor cambia, entonces el sistema registra la fecha de modificación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-055"></a>

#### HU-055 — Actualizar estado de activación de valor de atributo

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero activar o desactivar un valor de atributo, para controlar las opciones disponibles durante la creación de nuevas variantes de productos.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir que determinadas opciones de un atributo dejen de utilizarse en nuevas variantes sin eliminar ni modificar la información comercial de las variantes existentes.

**Prioridad MoSCoW:** Should

**Criterios de Aceptación**

- Dado que un administrador autenticado solicita modificar el estado de un valor de atributo existente, entonces el sistema actualiza su estado y responde con un estado 200 (OK).
- Dado que un valor es desactivado, entonces el sistema impide seleccionarlo durante la creación de nuevos productos y variantes.
- Dado que un valor está asociado a variantes existentes, entonces su desactivación no elimina ni modifica dichas asociaciones.
- Dado que una variante existente utiliza un valor desactivado, entonces su consulta, comercialización y reactivación no se ven afectadas por dicha desactivación.
- Dado que un valor es reactivado, entonces vuelve a estar disponible para nuevas asignaciones siempre que el atributo al que pertenece esté activo.
- Dado que el estado de un valor es modificado, entonces el sistema conserva el estado de activación de su atributo y de los demás valores asociados.
- Dado que el administrador solicita establecer el estado actual del valor, entonces el sistema responde con un estado 200 (OK) sin realizar cambios adicionales.
- Dado que el valor no existe o no pertenece al atributo especificado, entonces el sistema responde con un error 404 (Not Found).
- Dado que el estado proporcionado es inválido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el estado del valor cambia, entonces el sistema registra la fecha de modificación y el administrador responsable.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-056"></a>

#### HU-056 — Gestionar asociaciones de imágenes con variantes

[Volver a la épica](#epica-2)

**Estructura de la HU**

Como administrador, quiero gestionar las asociaciones de las imágenes existentes con las variantes de un producto y su clasificación como generales o específicas, para mostrar las fotografías adecuadas sin duplicar archivos.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para reutilizar una imagen en varias variantes del mismo producto, modificar su alcance visual y evitar cargas o eliminaciones innecesarias en Cloudflare R2.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona una clasificación y un conjunto válido de variantes para una imagen existente del producto, entonces el sistema actualiza su clasificación y reemplaza sus asociaciones por el conjunto solicitado dentro de una misma transacción y responde con un estado 200 (OK).
- Dado que una imagen es específica, entonces el administrador puede asociarla a una o varias variantes del mismo producto, activas o inactivas, o dejarla sin asociaciones.
- Dado que una imagen se clasifica como general, entonces se aplica a todas las variantes y el sistema elimina sus asociaciones individuales existentes; una solicitud que indique simultáneamente que es general y proporcione asociaciones individuales se rechaza con 400 (Bad Request).
- Dado que una imagen general se reclasifica como específica, entonces el sistema registra las asociaciones solicitadas; si no se proporcionan variantes, queda oculta públicamente hasta que se asocie a una variante activa.
- Dado que una imagen específica deja de estar asociada a una variante, entonces deja de mostrarse para esa variante, conservando el archivo en R2, el registro de imagen y las asociaciones restantes.
- Dado que una imagen específica no posee asociaciones, entonces permanece disponible para gestión administrativa, pero no se muestra públicamente.
- Dado que el administrador proporciona identificadores de variantes duplicados, inexistentes o de otro producto, o una clasificación inválida, entonces el sistema responde con 400 (Bad Request).
- Dado que el producto o la imagen no existe, o la imagen no pertenece al producto indicado, entonces el sistema responde con 404 (Not Found).
- Dado que la operación supera el límite de 8 imágenes generales por producto o 8 imágenes específicas asociadas a una variante, entonces el sistema responde con 400 (Bad Request); la validación y modificación se coordinan transaccionalmente con las demás operaciones de gestión de imágenes.
- Dado que se crean asociaciones nuevas, entonces se registra su fecha de creación y el administrador responsable; si cambia la clasificación, se actualiza la auditoría de la imagen. Las asociaciones que se conservan mantienen su auditoría original.
- Dado que la clasificación y las asociaciones solicitadas coinciden con las existentes, entonces el sistema responde con 200 (OK) sin modificar registros ni auditoría.
- Dado que se modifican asociaciones o clasificación, entonces el sistema conserva el archivo en R2 y el orden global de la imagen sin volver a cargarlo.
- Dado que alguna operación de persistencia falla, entonces el sistema revierte todos los cambios de la solicitud.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

---

<a name="epica-3"></a>

## Épica 3: Gestión del Carrito de Compras

[Volver al índice general](#índice-general)

### Usuario(s)

Cliente autenticado (USER).

### Descripción

Como cliente, quiero gestionar un carrito de compras personal en el que pueda agregar variantes de productos, modificar sus cantidades, eliminar ítems y consultar sus precios y disponibilidad actuales, para organizar los productos que deseo adquirir antes de iniciar el proceso de pago.

### Objetivo

Implementar un sistema de gestión del carrito de compras que permita a cada cliente mantener un único carrito persistente y gestionar las variantes seleccionadas, garantizando la integridad de las cantidades, el cálculo correcto de los importes, la validación de disponibilidad comercial y el acceso exclusivo a su información.

### Alcance

- Creación automática del carrito al agregar la primera variante.
- Gestión de un único carrito persistente por cliente.
- Adición de variantes de productos al carrito.
- Acumulación de cantidades de variantes existentes.
- Actualización de cantidades.
- Eliminación individual de ítems.
- Vaciado completo del carrito.
- Validación de los estados de activación de categorías, productos y variantes.
- Validación de existencias disponibles (stock total menos stock reservado).
- Consulta del detalle de los ítems, atributos diferenciadores e imágenes correspondientes.
- Cálculo dinámico de subtotales y total estimado en COP.
- Identificación de ítems que dejaron de estar disponibles.
- Conservación de ítems con problemas de disponibilidad hasta que el cliente los modifique o elimine.
- Gestión transaccional de modificaciones concurrentes y versionado de ítems para la limpieza selectiva del carrito tras la confirmación del pago.
- Control de acceso basado en roles y propiedad del carrito.

### Criterios de Épica (Para darla por completada)

- Cada cliente puede poseer como máximo un carrito persistente.
- El carrito se crea automáticamente al agregar exitosamente la primera variante.
- Un carrito no puede contener registros duplicados de una misma variante.
- Diferentes variantes de un mismo producto pueden coexistir en el carrito.
- Agregar nuevamente una variante incrementa su cantidad existente.
- Las cantidades almacenadas son números enteros positivos.
- Las operaciones de adición e incremento no permiten superar el stock disponible vigente (stock total menos stock reservado).
- Agregar variantes al carrito no reserva ni descuenta inventario; las reservas se gestionan al iniciar el pedido en la épica 4.
- Eliminar ítems, modificar sus cantidades o vaciar el carrito no cancela pedidos ya iniciados ni libera sus reservas.
- El sistema utiliza los precios actuales de las variantes para calcular subtotales y total estimado en COP.
- Los cambios de precio, stock disponible o estados de activación se reflejan al consultar el carrito.
- Los ítems que dejan de estar disponibles permanecen en el carrito con su correspondiente motivo de indisponibilidad.
- El sistema permite identificar si el carrito cumple las condiciones comerciales preliminares para continuar hacia el proceso de compra e informa si existe un pedido pendiente que impide iniciar otro.
- Las modificaciones concurrentes no generan carritos duplicados, ítems duplicados ni pérdidas de actualizaciones.
- Cada modificación efectiva de cantidad incrementa la versión del ítem; al confirmarse un pedido solo se eliminan los ítems originales que coincidan con el identificador y versión registrados, conforme a la épica 4.
- Cada cliente únicamente puede consultar y modificar su propio carrito.
- Las operaciones están restringidas a usuarios autenticados con rol USER.
- Las operaciones no autorizadas responden con los estados 401 o 403, según corresponda.

### Historias de usuario relacionadas

| HU | Historia de usuario | Prioridad |
| --- | --- | --- |
| [HU-009](#hu-009) | Agregar variante al carrito | Must |
| [HU-010](#hu-010) | Actualizar cantidad de una variante en el carrito | Must |
| [HU-011](#hu-011) | Eliminar variante del carrito | Must |
| [HU-012](#hu-012) | Consultar detalle y total del carrito | Must |
| [HU-057](#hu-057) | Vaciar carrito de compras | Should |

### Especificación detallada

<a name="hu-009"></a>

#### HU-009 — Agregar variante al carrito

[Volver a la épica](#epica-3)

**Estructura de la HU**

Como cliente, quiero agregar una variante de un producto a mi carrito indicando la cantidad deseada, para guardar las unidades comerciales que deseo adquirir.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para permitir que el cliente seleccione las variantes específicas de los productos que desea comprar, considerando sus características diferenciadoras, disponibilidad y existencias.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado proporciona una variante existente y una cantidad válida, y se cumplen las condiciones comerciales, entonces el sistema agrega la variante al carrito y responde con un estado 200 (OK).
- Dado que el cliente agrega su primera variante y todavía no posee un carrito, entonces el sistema crea el carrito y registra el ítem dentro de una misma transacción.
- Dado que la variante ya existe en el carrito, entonces el sistema incrementa la cantidad existente con la cantidad solicitada, sin crear un registro duplicado, e incrementa la versión del ítem.
- Dado que diferentes variantes pertenecen a un mismo producto, entonces el sistema permite agregarlas como ítems independientes.
- Dado que el cliente agrega una variante, entonces su categoría, producto y variante deben encontrarse activos.
- Dado que la variante utiliza atributos o valores desactivados posteriormente a su creación, entonces dicha condición no impide agregarla si cumple las demás reglas comerciales.
- Dado que la cantidad resultante supera el stock disponible de la variante (stock total menos stock reservado), entonces el sistema responde con un error 409 (Conflict) sin modificar el carrito.
- Dado que la categoría, producto o variante está inactivo, entonces el sistema responde con un error 409 (Conflict).
- Dado que la variante no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que el cliente proporciona una cantidad nula, negativa, igual a cero, fraccionaria, fuera del rango admitido o cualquier otro dato inválido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el cliente agrega una variante al carrito, entonces el sistema no reserva ni descuenta existencias; las reservas solo se crean al iniciar un pedido mediante la épica 4.
- Dado que se realizan solicitudes concurrentes sobre un mismo carrito, entonces el sistema garantiza que no se creen carritos o ítems duplicados ni se pierdan actualizaciones de cantidades.
- Dado que se registra un ítem nuevo, entonces el sistema inicializa su versión; cualquier modificación posterior de cantidad incrementa dicha versión para permitir la limpieza selectiva del carrito tras el pago.
- Dado que la operación se realiza exitosamente, entonces el sistema actualiza la fecha de modificación del carrito existente.
- Dado que un usuario con rol ADMIN intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-010"></a>

#### HU-010 — Actualizar cantidad de una variante en el carrito

[Volver a la épica](#epica-3)

**Estructura de la HU**

Como cliente, quiero modificar la cantidad de una variante existente en mi carrito, para ajustar las unidades que deseo adquirir antes de realizar una compra.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para permitir que el cliente ajuste sus cantidades y resuelva problemas de disponibilidad sin necesidad de eliminar y agregar nuevamente los ítems.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado proporciona una nueva cantidad válida para un ítem de su carrito, y se cumplen las reglas de actualización, entonces el sistema establece la cantidad solicitada y responde con un estado 200 (OK).
- Dado que el cliente solicita modificar la cantidad, entonces el sistema reemplaza la cantidad anterior por la nueva cantidad, sin acumular ambas.
- Dado que el cliente solicita incrementar la cantidad, entonces la categoría, producto y variante deben encontrarse activos y la nueva cantidad no debe superar el stock disponible (stock total menos stock reservado).
- Dado que el cliente solicita incrementar una cantidad y no se cumplen las condiciones comerciales o de stock, entonces el sistema responde con un error 409 (Conflict) sin modificar el ítem.
- Dado que el cliente solicita reducir la cantidad de un ítem, entonces el sistema permite la operación incluso si la variante dejó de estar disponible o la cantidad resultante todavía supera el stock disponible, siempre que la nueva cantidad sea un entero positivo.
- Dado que el cliente solicita establecer la cantidad que ya posee el ítem, entonces el sistema responde con un estado 200 (OK) sin realizar modificaciones adicionales.
- Dado que la cantidad proporcionada es nula, negativa, igual a cero, fraccionaria o se encuentra fuera del rango admitido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el ítem no existe o no pertenece al carrito del cliente autenticado, entonces el sistema responde con un error 404 (Not Found).
- Dado que la cantidad es actualizada, entonces el sistema no modifica el inventario de la variante ni las reservas de pedidos previamente iniciados.
- Dado que se realizan modificaciones concurrentes, entonces el sistema garantiza la integridad de las cantidades almacenadas.
- Dado que la cantidad cambia exitosamente, entonces el sistema actualiza las fechas de modificación del ítem y del carrito e incrementa la versión del ítem; una solicitud que no cambia la cantidad no incrementa la versión.
- Dado que un usuario con rol ADMIN intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-011"></a>

#### HU-011 — Eliminar variante del carrito

[Volver a la épica](#epica-3)

**Estructura de la HU**

Como cliente, quiero eliminar una variante de mi carrito de compras, para retirar las unidades comerciales que ya no deseo adquirir.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para permitir que el cliente retire ítems de su carrito y resuelva problemas relacionados con productos agotados, desactivados o que ya no desea comprar.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado solicita eliminar un ítem existente de su carrito, entonces el sistema elimina el registro correspondiente y responde con un estado 204 (No Content).
- Dado que el cliente elimina un ítem, entonces el sistema elimina todas las unidades de esa variante presentes en dicho ítem.
- Dado que la categoría, producto o variante se encuentra inactivo o agotado, entonces el sistema permite igualmente eliminar el ítem.
- Dado que el cliente elimina un ítem, entonces el sistema no modifica el stock, los datos del producto ni sus variantes, ni cancela pedidos pendientes o libera sus reservas.
- Dado que el cliente elimina el último ítem, entonces el carrito permanece registrado y vacío.
- Dado que el ítem solicitado no existe o no pertenece al carrito del cliente autenticado, entonces el sistema responde con un error 404 (Not Found).
- Dado que el ítem se elimina exitosamente, entonces el sistema actualiza la fecha de modificación del carrito.
- Dado que un usuario con rol ADMIN intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-012"></a>

#### HU-012 — Consultar detalle y total del carrito

[Volver a la épica](#epica-3)

**Estructura de la HU**

Como cliente, quiero consultar el detalle de mi carrito de compras, incluyendo las variantes seleccionadas, sus características, cantidades, precios vigentes y disponibilidad, para revisar las condiciones de mi compra antes de iniciar el proceso de pago.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para proporcionar al cliente información actualizada sobre las unidades comerciales seleccionadas, sus importes y los posibles problemas de disponibilidad que debe resolver antes de continuar.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado consulta su carrito, entonces el sistema responde con un estado 200 (OK) y devuelve únicamente la información de su propio carrito.
- Dado que el cliente todavía no posee un carrito, entonces el sistema devuelve una representación vacía con identificador nulo, cantidades y total iguales a cero, sin crear registros en la base de datos.
- Dado que el carrito existe y no posee ítems, entonces el sistema devuelve una lista vacía, cantidades y total iguales a cero.
- Dado que el carrito contiene ítems, entonces el sistema devuelve los identificadores de los ítems, productos y variantes, nombres de productos, SKU, atributos diferenciadores, cantidades, precios unitarios vigentes, existencias disponibles (stock total menos stock reservado) y subtotales correspondientes.
- Dado que una variante posee imágenes específicas, entonces el sistema utiliza la primera según el orden establecido; si no posee imágenes específicas, utiliza la primera imagen general del producto, y si no existe ninguna imagen aplicable, devuelve una referencia nula.
- Dado que el precio de una variante cambia después de agregarla al carrito, entonces el sistema utiliza el precio vigente para calcular su subtotal.
- Dado que el carrito posee ítems, entonces el sistema calcula los subtotales multiplicando el precio unitario vigente por la cantidad almacenada y calcula el total estimado sumando los subtotales de todos sus ítems.
- Dado que el cliente consulta el carrito, entonces el sistema devuelve los importes en COP, la cantidad de ítems diferentes y el total de unidades seleccionadas.
- Dado que la categoría, producto o variante está inactivo, o no existe stock disponible suficiente para satisfacer la cantidad solicitada, entonces el sistema conserva el ítem en la respuesta e informa su condición de indisponibilidad y el motivo correspondiente.
- Dado que una variante utiliza atributos o valores desactivados posteriormente, entonces el sistema conserva sus características diferenciadoras y no la considera indisponible únicamente por dicha condición.
- Dado que existen ítems no disponibles, entonces el sistema informa que el carrito requiere ajustes antes de continuar hacia el proceso de compra.
- Dado que el carrito contiene al menos un ítem, todos cumplen las condiciones comerciales y de stock disponible y el cliente no posee un pedido pendiente de pago, entonces el sistema informa que el carrito cumple las condiciones preliminares para continuar.
- Dado que el cliente posee un pedido pendiente de pago, entonces el sistema informa dicha condición y su referencia, e indica que no puede iniciar otro pedido simultáneamente, sin impedir la consulta o edición del carrito.
- Dado que el cliente consulta el carrito, entonces el sistema no modifica automáticamente las cantidades, no elimina ítems ni reserva existencias.
- Dado que el carrito está vacío, entonces el sistema informa que no puede continuar hacia el proceso de compra.
- Dado que un usuario con rol ADMIN intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-057"></a>

#### HU-057 — Vaciar carrito de compras

[Volver a la épica](#epica-3)

**Estructura de la HU**

Como cliente, quiero vaciar completamente mi carrito de compras mediante una única operación, para eliminar todas las variantes seleccionadas cuando decida comenzar una nueva compra.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para facilitar la gestión del carrito y evitar que el cliente tenga que eliminar individualmente cada uno de sus ítems.

**Prioridad MoSCoW:** Should

**Criterios de Aceptación**

- Dado que un cliente autenticado solicita vaciar su carrito, entonces el sistema elimina todos sus ítems dentro de una misma transacción y responde con un estado 204 (No Content).
- Dado que el carrito contiene variantes inactivas, agotadas o con cantidades superiores al stock, entonces el sistema permite igualmente vaciarlo.
- Dado que el cliente solicita vaciar un carrito que ya está vacío o todavía no existe, entonces el sistema responde con un estado 204 (No Content) sin realizar modificaciones adicionales.
- Dado que el carrito es vaciado, entonces su registro principal permanece disponible para futuras compras.
- Dado que el cliente vacía el carrito, entonces el sistema no modifica las existencias ni la información de los productos y variantes, ni cancela pedidos pendientes o libera sus reservas.
- Dado que se eliminan ítems exitosamente, entonces el sistema actualiza la fecha de modificación del carrito.
- Dado que alguna operación de persistencia falla, entonces el sistema revierte los cambios y no elimina parcialmente los ítems.
- Dado que un usuario con rol ADMIN intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

---

<a name="epica-4"></a>

## Épica 4: Gestión de Pedidos y Procesamiento de Pagos

[Volver al índice general](#índice-general)

### Usuario(s)

Cliente autenticado (USER), Administrador (ADMIN) y Sistema (Backend).

### Descripción

Como cliente, quiero finalizar la compra de las variantes seleccionadas en mi carrito mediante una pasarela de pagos segura, recibir la confirmación de mi pedido y consultar su información histórica. Como administrador, quiero supervisar los pedidos y sus transacciones de pago para garantizar la integridad de las operaciones comerciales y del inventario.

### Objetivo

Implementar el ciclo de vida de los pedidos y el procesamiento seguro de pagos mediante Wompi, garantizando la persistencia de la información histórica de las compras, la gestión transaccional de las reservas de inventario, la verificación de las transacciones y el acceso autorizado a la información.

### Alcance

- Validación del carrito antes de iniciar el pago.
- Selección y conservación histórica de la dirección de entrega.
- Creación de pedidos pendientes de pago.
- Conservación histórica de las variantes, características, cantidades y precios adquiridos.
- Reserva, confirmación y liberación de existencias.
- Integración con Wompi mediante Web Checkout, inicialmente en Sandbox.
- Generación de referencias comerciales y firmas de integridad.
- Registro de las transacciones de pago relacionadas con cada pedido.
- Recepción, validación y procesamiento idempotente de webhooks.
- Gestión de pagos pendientes, aprobados, rechazados y anulados.
- Gestión de expiraciones y conciliación de transacciones.
- Actualización selectiva del carrito después de confirmar una compra.
- Consulta del historial y detalle de pedidos propios.
- Consulta administrativa de pedidos y transacciones.
- Envío de correos de confirmación de compra con persistencia y reintentos.
- Control de acceso y protección de credenciales de integración.

### Criterios de Épica (Para darla por completada)

- El sistema impide iniciar pagos con carritos vacíos o que incumplan las condiciones comerciales.
- Cada pedido conserva la información comercial y de entrega utilizada al iniciar la compra.
- El sistema no permite reservar más existencias de las disponibles (stock total menos stock reservado).
- Cada cliente puede mantener como máximo un pedido pendiente de pago.
- El importe del pago se determina exclusivamente desde el backend y se expresa en COP.
- Si las condiciones de compra cambian respecto a las revisadas por el cliente, se requiere una nueva revisión antes de crear el pedido.
- Los pedidos se crean antes de iniciar el pago externo.
- El checkout tiene un plazo inicial de 30 minutos para iniciar el pago; el vencimiento no implica por sí mismo que pueda liberarse la reserva.
- Los resultados de pago se verifican mediante mecanismos confiables de Wompi.
- Una compra únicamente se confirma cuando existe un pago aprobado y verificado.
- La confirmación de un pedido descuenta las existencias correspondientes una sola vez.
- Los procesos finalizados sin pago liberan sus reservas sin alterar indebidamente el carrito.
- Los pedidos gestionan los estados PENDING_PAYMENT, PAID, PAYMENT_FAILED, EXPIRED y CANCELLED, separadamente de los estados de transacción de Wompi y de reserva (RESERVED, CONSUMED, RELEASED).
- Los resultados inciertos y las inconsistencias se gestionan mediante conciliación, con evidencia y auditoría de las resoluciones; las reservas con resultado incierto se conservan hasta verificar su situación.
- Los webhooks duplicados no provocan confirmaciones ni descuentos de inventario duplicados.
- Al confirmar la compra, solo se retiran los ítems originales del carrito que no hayan sido modificados.
- El cliente únicamente puede consultar sus propios pedidos.
- El administrador puede consultar los pedidos y transacciones de la plataforma.
- Los fallos en el envío de correos no revierten pedidos confirmados.
- El sistema no almacena datos sensibles de tarjetas ni expone secretos de integración.

### Límites del alcance inicial

- Se utilizan precios finales en COP y envío sin costo adicional para el entorno académico.
- No se contempla cancelación manual inmediata del checkout sin garantías de la pasarela, reembolsos automáticos, logística, promociones ni facturación electrónica.
- Las devoluciones económicas excepcionales se gestionan externamente y se documentan en conciliación.

### Historias de usuario relacionadas

| HU | Historia de usuario | Prioridad |
| --- | --- | --- |
| [HU-013](#hu-013) | Iniciar proceso de compra y pago con Wompi | Must |
| [HU-014](#hu-014) | Procesar confirmaciones de pago de Wompi | Must |
| [HU-015](#hu-015) | Gestionar pagos fallidos, cancelados y expirados | Must |
| [HU-016](#hu-016) | Consultar historial de pedidos propios | Must |
| [HU-020](#hu-020) | Enviar email de confirmación de compra | Should |
| [HU-058](#hu-058) | Consultar detalle de un pedido propio | Must |
| [HU-059](#hu-059) | Listar pedidos para gestión administrativa | Must |
| [HU-060](#hu-060) | Consultar detalle administrativo de un pedido | Must |
| [HU-061](#hu-061) | Conciliar pedidos y transacciones de pago | Must |

### Especificación detallada

<a name="hu-013"></a>

#### HU-013 — Iniciar proceso de compra y pago con Wompi

[Volver a la épica](#epica-4)

**Estructura de la HU**

Como cliente, quiero iniciar el proceso de compra de las variantes seleccionadas en mi carrito, indicando una dirección de entrega y accediendo al checkout seguro de Wompi, para realizar el pago de mi pedido.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para permitir que el cliente complete una compra mediante una pasarela externa de pagos, garantizando la validación de las condiciones comerciales, la conservación de la información histórica del pedido y la reserva de las existencias necesarias.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado inicia el proceso de compra con un carrito válido y una dirección de entrega propia, entonces el sistema crea un pedido pendiente de pago, reserva las existencias correspondientes y responde con un estado 201 (Created).
- Dado que el cliente no posee un carrito o este se encuentra vacío, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el cliente inicia una compra, entonces debe proporcionar el identificador de una dirección de entrega registrada previamente en su cuenta.
- Dado que la dirección no existe o no pertenece al cliente autenticado, entonces el sistema responde con un error 404 (Not Found).
- Dado que alguna categoría, producto o variante del carrito se encuentra inactivo, entonces el sistema responde con un error 409 (Conflict).
- Dado que la cantidad solicitada de alguna variante supera sus existencias disponibles, calculadas como el stock total menos el stock reservado, entonces el sistema responde con un error 409 (Conflict).
- Dado que una variante utiliza atributos o valores desactivados posteriormente a su creación, entonces esta condición no impide realizar la compra si cumple las demás reglas comerciales.
- Dado que el cliente inicia el proceso de compra, entonces el sistema calcula los precios, subtotales y total del pedido exclusivamente desde el backend, utilizando los precios vigentes de las variantes.
- Dado que el importe o las condiciones del carrito han cambiado respecto a la compra revisada por el cliente, entonces el sistema informa el conflicto mediante un estado 409 (Conflict) y requiere que el cliente revise nuevamente la compra antes de crear el pedido.
- Dado que el pedido se crea exitosamente, entonces el sistema conserva una copia histórica del nombre de los productos, SKU, atributos diferenciadores, cantidades, precios unitarios, correo del cliente y dirección de entrega.
- Dado que el sistema registra los ítems del pedido, entonces conserva los identificadores y versiones originales de los ítems del carrito necesarios para su posterior eliminación selectiva.
- Dado que el pedido se crea, entonces se establece su estado inicial como PENDING_PAYMENT y el estado de su reserva como RESERVED.
- Dado que el cliente inicia el proceso de pago, entonces el sistema reserva las unidades correspondientes sin descontarlas todavía del stock total.
- Dado que el cliente ya posee un pedido pendiente de pago, entonces el sistema impide crear otro simultáneamente y responde con un error 409 (Conflict), proporcionando la referencia de su pedido pendiente.
- Dado que se generan los parámetros de pago, entonces el sistema establece una referencia comercial única, el importe exacto expresado en centavos de COP, la fecha de expiración y la firma de integridad requerida por Wompi.
- Dado que se crea el proceso de compra, entonces se establece inicialmente un plazo de 30 minutos para iniciar el pago.
- Dado que el pedido se registra correctamente, entonces el sistema devuelve su identificador, referencia comercial, importe, moneda, estado, fecha de expiración y los parámetros necesarios para acceder a Wompi Web Checkout.
- Dado que se realizan solicitudes concurrentes de compra, entonces el sistema garantiza que no se creen pedidos pendientes duplicados para un cliente ni se reserven más existencias de las disponibles.
- Dado que alguna operación de creación del pedido, registro de información histórica o reserva de existencias falla, entonces el sistema revierte la transacción completa.
- Dado que el cliente inicia el pago, entonces el sistema conserva intacto su carrito hasta que se confirme la compra.
- Dado que el sistema prepara el checkout, entonces no expone los secretos de integración ni recibe o almacena información sensible de tarjetas.
- Dado que el cliente proporciona datos inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que un usuario con rol ADMIN intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-014"></a>

#### HU-014 — Procesar confirmaciones de pago de Wompi

[Volver a la épica](#epica-4)

**Estructura de la HU**

Como sistema, quiero recibir, verificar y procesar las notificaciones de transacciones de Wompi, para registrar sus resultados y confirmar de forma segura los pedidos cuyos pagos hayan sido aprobados.

**Rol**

Sistema (Backend).

**¿Por qué existe?**

Para garantizar la integridad de las transacciones económicas, confirmar únicamente pagos legítimos y evitar descuentos duplicados de inventario o inconsistencias en los pedidos.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que Wompi notifica una actualización de una transacción mediante el evento transaction.updated, entonces el sistema recibe y valida la notificación.
- Dado que el webhook contiene una estructura inválida, entonces el sistema responde con un error 400 (Bad Request).
- Dado que la firma de seguridad del evento es inválida, entonces el sistema rechaza la notificación con un error 401 (Unauthorized) sin modificar pedidos, pagos ni inventario.
- Dado que el sistema recibe un evento, entonces verifica que corresponda al ambiente de integración configurado.
- Dado que una notificación es auténtica, entonces el sistema verifica mediante la API de Wompi el identificador de la transacción, referencia comercial, importe, moneda y estado.
- Dado que la información verificada corresponde a un pedido existente, entonces el sistema registra o actualiza la transacción de pago utilizando su identificador externo único.
- Dado que Wompi genera diferentes transacciones para una misma referencia comercial, entonces el sistema conserva cada transacción como un registro independiente asociado al pedido.
- Dado que una transacción permanece en estado PENDING, entonces el sistema conserva el pedido pendiente y sus existencias reservadas.
- Dado que una transacción APPROVED coincide con el importe, moneda y referencia del pedido pendiente y su reserva permanece vigente, entonces el sistema confirma el pedido y establece su estado como PAID.
- Dado que un pedido se confirma, entonces el sistema descuenta las unidades correspondientes del stock total y del stock reservado, estableciendo el estado de la reserva como CONSUMED.
- Dado que el pedido es confirmado, entonces el sistema registra la fecha de confirmación del pago y la transacción responsable de dicha confirmación.
- Dado que los ítems originales del carrito permanecen sin modificaciones, entonces el sistema elimina únicamente aquellos que coincidan con los identificadores y versiones registrados al iniciar la compra.
- Dado que el cliente agregó, eliminó o modificó ítems del carrito después de iniciar el pago, entonces el sistema conserva los ítems nuevos o modificados.
- Dado que un pedido se confirma exitosamente, entonces el sistema deja registrada la confirmación que permitirá iniciar el envío del correo correspondiente mediante la HU-020.
- Dado que se recibe repetidamente una misma notificación, entonces el sistema no duplica registros de pago, confirmaciones, descuentos de inventario ni eliminaciones de ítems.
- Dado que diferentes notificaciones se reciben simultáneamente, entonces el sistema garantiza que cada pedido se confirme como máximo una vez.
- Dado que llegan eventos fuera de orden, entonces el sistema utiliza el estado verificado de la transacción y no revierte automáticamente un pedido confirmado por recibir una notificación anterior.
- Dado que una transacción presenta una referencia desconocida, un importe incorrecto, una moneda incompatible o cualquier inconsistencia relevante, entonces el sistema registra la incidencia para conciliación sin confirmar automáticamente el pedido.
- Dado que se recibe una segunda transacción aprobada para un pedido ya pagado, entonces el sistema registra la transacción y genera una incidencia de conciliación sin volver a descontar inventario.
- Dado que se recibe una aprobación para un pedido cuya reserva ya fue liberada, entonces el sistema registra el pago y genera una incidencia de conciliación sin confirmar automáticamente una venta sin existencias garantizadas.
- Dado que se recibe un resultado de pago no exitoso, entonces el sistema aplica las reglas de la HU-015.
- Dado que alguna operación de persistencia necesaria para confirmar el pedido falla, entonces el sistema revierte los cambios de la confirmación.
- Dado que una notificación válida se procesa correctamente, se registra de forma duradera para conciliación o ya había sido procesada, entonces el sistema responde con un estado 200 (OK).
- Dado que ocurre un fallo temporal que impide verificar o registrar de forma segura una notificación, entonces el sistema responde con un estado de error 5xx para permitir su reintento.

<a name="hu-015"></a>

#### HU-015 — Gestionar pagos fallidos, cancelados y expirados

[Volver a la épica](#epica-4)

**Estructura de la HU**

Como cliente, quiero que el sistema gestione correctamente los pagos rechazados, anulados, fallidos o procesos de compra expirados, para conservar mi carrito y poder iniciar una nueva compra cuando corresponda.

**Rol**

Cliente (USER) y Sistema (Backend).

**¿Por qué existe?**

Para garantizar la recuperación segura de las compras que no se completan, liberar las existencias reservadas cuando corresponda y evitar inconsistencias entre los pedidos y las transacciones externas.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que Wompi informa una transacción DECLINED, ERROR o VOIDED, entonces el sistema registra o actualiza el resultado de la transacción correspondiente.
- Dado que un intento de pago falla, pero el checkout todavía admite reintentos, entonces el sistema conserva el pedido en estado PENDING_PAYMENT y mantiene sus existencias reservadas.
- Dado que existe alguna transacción PENDING asociada al pedido, entonces el sistema no libera automáticamente sus existencias reservadas.
- Dado que el cliente abandona el checkout o cierra el navegador, entonces el sistema no considera dicho comportamiento como una confirmación de cancelación o fallo del pago.
- Dado que el plazo establecido para iniciar el pago ha vencido, entonces el sistema impide generar nuevamente un checkout vigente para la misma referencia y verifica si existen transacciones o reintentos pendientes.
- Dado que se confirma que el proceso de pago finalizó sin éxito, no existe ningún pago aprobado y no pueden iniciarse nuevos intentos, entonces el sistema establece el estado del pedido como PAYMENT_FAILED.
- Dado que se confirma que un proceso de compra expiró sin pagos ni transacciones pendientes y no admite nuevos intentos, entonces el sistema establece el estado del pedido como EXPIRED.
- Dado que un proceso de compra fue cancelado de forma verificable antes de su confirmación y no existen pagos aprobados o pendientes, entonces el sistema establece el estado del pedido como CANCELLED.
- Dado que un pedido finaliza sin pago y su reserva permanece vigente, entonces el sistema libera las unidades reservadas y establece el estado de la reserva como RELEASED dentro de una misma transacción.
- Dado que el sistema libera una reserva, entonces reduce únicamente el stock reservado, sin modificar el stock total.
- Dado que un pedido finaliza sin pago, entonces el sistema conserva el contenido actual del carrito del cliente.
- Dado que una reserva ya fue liberada o consumida, entonces el sistema no vuelve a liberarla.
- Dado que el resultado del proceso de pago no puede determinarse de forma confiable, entonces el sistema conserva el pedido pendiente y registra la situación para conciliación mediante la HU-061.
- Dado que se recibe una anulación posterior a la confirmación de un pedido pagado, entonces el sistema registra la incidencia para conciliación sin revertir automáticamente la venta ni devolver existencias.
- Dado que un pedido anterior finalizó sin pago y ya no posee reservas vigentes, entonces el cliente puede iniciar una nueva compra desde su carrito, validando nuevamente los precios y existencias y generando una nueva referencia comercial.
- Dado que se realizan operaciones concurrentes de confirmación y liberación de reservas, entonces el sistema garantiza que una misma reserva no pueda consumirse y liberarse simultáneamente.
- Dado que ocurre un fallo durante la finalización del pedido o liberación de sus existencias, entonces el sistema revierte la transacción y conserva un estado consistente que permita reintentar la operación.

<a name="hu-016"></a>

#### HU-016 — Consultar historial de pedidos propios

[Volver a la épica](#epica-4)

**Estructura de la HU**

Como cliente, quiero consultar el historial de mis pedidos mediante filtros, ordenamiento y paginación, para conocer el estado de mis compras y revisar las operaciones realizadas anteriormente.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para proporcionar al cliente acceso organizado y seguro a la información histórica de sus pedidos, incluyendo compras confirmadas y procesos de pago que todavía se encuentran pendientes o finalizaron sin éxito.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado consulta su historial de pedidos, entonces el sistema responde con un estado 200 (OK) y una lista paginada de sus propios pedidos.
- Dado que el cliente consulta su historial, entonces el sistema incluye los pedidos independientemente de su estado.
- Dado que el sistema devuelve los pedidos, entonces cada registro incluye su identificador, referencia comercial, estado, importe histórico en COP, cantidad de unidades, fecha de creación y fecha de confirmación del pago cuando corresponda.
- Dado que un pedido requiere revisión por una inconsistencia de pago, entonces el sistema informa al cliente que su compra se encuentra en revisión, sin exponer información técnica o administrativa interna.
- Dado que el cliente proporciona un filtro por estado, referencia comercial o rango de fechas de creación, entonces el sistema devuelve únicamente los pedidos propios que coincidan.
- Dado que el cliente utiliza varios filtros, entonces el sistema devuelve únicamente los pedidos que cumplen todos los criterios proporcionados.
- Dado que el cliente no proporciona un ordenamiento, entonces el sistema ordena los pedidos desde el más reciente hasta el más antiguo, utilizando un criterio secundario estable por identificador.
- Dado que el cliente proporciona un ordenamiento válido, entonces el sistema permite ordenar los pedidos por fecha de creación o importe total, de forma ascendente o descendente.
- Dado que el cliente no posee pedidos o ninguno coincide con los filtros proporcionados, entonces el sistema responde con un estado 200 (OK) y una lista vacía.
- Dado que el cliente proporciona filtros, rangos de fechas, parámetros de paginación u ordenamientos inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que un usuario con rol ADMIN intenta acceder a esta operación de consulta personal, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-020"></a>

#### HU-020 — Enviar email de confirmación de compra

[Volver a la épica](#epica-4)

**Estructura de la HU**

Como cliente, quiero recibir un correo electrónico con la confirmación y el resumen de mi pedido después de realizar un pago exitoso, para disponer de una constancia de mi compra y consultar posteriormente su información.

**Rol**

Cliente (USER) y Sistema (Backend).

**¿Por qué existe?**

Para proporcionar una confirmación adicional de la compra, mejorar la trazabilidad de los pedidos y facilitar el acceso del cliente a su información histórica.

**Prioridad MoSCoW:** Should

**Criterios de Aceptación**

- Dado que el pago de un pedido se verifica exitosamente y el pedido se confirma como PAID, entonces el sistema inicia el proceso de envío del correo de confirmación.
- Dado que el sistema genera el correo de confirmación, entonces utiliza el correo del cliente conservado al iniciar la compra.
- Dado que se genera el contenido del correo, entonces este incluye el número o referencia del pedido, fecha de compra, productos y variantes adquiridas, cantidades, precios unitarios, subtotales, importe total en COP y dirección de entrega.
- Dado que los precios, nombres o características del catálogo cambian después de crear el pedido, entonces el sistema utiliza exclusivamente la información histórica registrada para generar el resumen.
- Dado que el cliente recibe la confirmación, entonces el correo incluye un enlace que permite consultar el detalle del pedido mediante su cuenta autenticada.
- Dado que el pago se encuentra pendiente, rechazado, anulado o requiere conciliación sin que se haya confirmado el pedido, entonces el sistema no envía un correo de compra exitosa.
- Dado que el sistema recibe notificaciones duplicadas de un mismo pago, entonces no genera nuevas solicitudes de confirmación por correo para el mismo pedido.
- Dado que el envío del correo falla, entonces el sistema registra el error y conserva la información necesaria para reintentar su envío.
- Dado que se produce un fallo de notificación, entonces el sistema no revierte el pedido confirmado, el pago ni las modificaciones de inventario.
- Dado que se reintenta el envío del correo, entonces el sistema reutiliza la notificación correspondiente al pedido sin crear nuevas confirmaciones comerciales.
- Dado que se genera el correo, entonces el sistema no incluye credenciales de integración, información sensible del medio de pago ni datos de otros clientes.

<a name="hu-058"></a>

#### HU-058 — Consultar detalle de un pedido propio

[Volver a la épica](#epica-4)

**Estructura de la HU**

Como cliente, quiero consultar el detalle de uno de mis pedidos, incluyendo los productos adquiridos, sus características, precios históricos, dirección de entrega y estado del pago, para conocer toda la información relacionada con mi compra.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para permitir que el cliente consulte la información completa de una compra, independientemente de los cambios posteriores realizados sobre el catálogo, su carrito o sus direcciones registradas.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado consulta un pedido existente que le pertenece, entonces el sistema responde con un estado 200 (OK).
- Dado que el cliente consulta el detalle, entonces el sistema devuelve el identificador, referencia comercial, estado, importe histórico, moneda, fecha de creación, fecha de expiración y fecha de confirmación del pago cuando corresponda.
- Dado que el pedido contiene variantes adquiridas, entonces el sistema devuelve sus identificadores, nombres históricos de productos, SKU, atributos diferenciadores, cantidades, precios unitarios y subtotales históricos.
- Dado que el pedido posee una dirección de entrega registrada, entonces el sistema devuelve la información histórica del destinatario, teléfono y dirección utilizados al iniciar la compra.
- Dado que el cliente modifica o elimina posteriormente una dirección de su cuenta, entonces dicha operación no altera la dirección histórica del pedido.
- Dado que los productos o variantes cambian de nombre, precio, estado de activación o disponibilidad después de crear el pedido, entonces el sistema conserva la información histórica correspondiente a la compra.
- Dado que el pedido posee transacciones de pago, entonces el sistema devuelve información resumida sobre sus estados, importes, fechas y medios de pago cuando estén disponibles.
- Dado que el pedido no posee transacciones registradas, entonces el sistema devuelve una representación de pago pendiente sin inventar resultados de transacciones.
- Dado que el pedido requiere conciliación, entonces el sistema informa que la compra se encuentra en revisión sin exponer información administrativa sensible.
- Dado que el cliente consulta un pedido que no existe o que pertenece a otro usuario, entonces el sistema responde con un error 404 (Not Found).
- Dado que el cliente consulta el pedido, entonces el sistema no modifica sus estados, reservas, importes ni información histórica.
- Dado que se devuelve la información del pedido, entonces el sistema no expone credenciales de integración, datos sensibles de tarjetas, notificaciones internas de Wompi ni información de otros clientes.
- Dado que un usuario con rol ADMIN intenta acceder a esta operación de consulta personal, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-059"></a>

#### HU-059 — Listar pedidos para gestión administrativa

[Volver a la épica](#epica-4)

**Estructura de la HU**

Como administrador, quiero consultar los pedidos registrados en la plataforma mediante búsquedas, filtros, ordenamiento y paginación, para supervisar las compras realizadas por los clientes y detectar operaciones que requieran atención.

**Rol**

Administrador (ADMIN).

**¿Por qué existe?**

Para proporcionar visibilidad administrativa sobre las operaciones comerciales de CartFlow, sus estados de pago, reservas de inventario y posibles inconsistencias.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado consulta el listado de pedidos, entonces el sistema responde con un estado 200 (OK) y una lista paginada de todos los pedidos registrados.
- Dado que el administrador consulta el listado, entonces el sistema incluye pedidos de cualquier cliente e independientemente de su estado.
- Dado que el sistema devuelve los pedidos, entonces cada registro incluye su identificador, referencia comercial, identificador y correo del cliente, estado del pedido, estado de la reserva, importe histórico en COP, cantidad de unidades y fechas relevantes.
- Dado que un pedido presenta una incidencia de conciliación pendiente, entonces el sistema incluye un indicador que permita identificar dicha condición.
- Dado que el administrador proporciona un filtro por identificador de cliente, correo electrónico, referencia comercial, estado del pedido, estado de reserva o condición de conciliación, entonces el sistema devuelve únicamente los pedidos que coincidan.
- Dado que el administrador proporciona un rango de fechas de creación o un rango de importes, entonces el sistema devuelve los pedidos que se encuentren dentro de los límites solicitados.
- Dado que el administrador proporciona varios filtros, entonces el sistema devuelve únicamente los pedidos que cumplen todos los criterios proporcionados.
- Dado que el administrador solicita un ordenamiento válido, entonces el sistema permite ordenar los pedidos por fecha de creación, fecha de última actualización o importe total, de forma ascendente o descendente.
- Dado que no se proporciona un ordenamiento, entonces el sistema devuelve primero los pedidos más recientes utilizando un criterio secundario estable por identificador.
- Dado que no existen pedidos que coincidan con los filtros, entonces el sistema responde con un estado 200 (OK) y una lista vacía.
- Dado que el administrador proporciona parámetros inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que un usuario con rol USER intenta acceder a esta funcionalidad, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-060"></a>

#### HU-060 — Consultar detalle administrativo de un pedido

[Volver a la épica](#epica-4)

**Estructura de la HU**

Como administrador, quiero consultar el detalle completo de un pedido, incluyendo la información histórica de la compra, los datos del cliente, las transacciones de pago, el estado de sus reservas y las incidencias de conciliación, para supervisar y verificar las operaciones comerciales.

**Rol**

Administrador (ADMIN).

**¿Por qué existe?**

Para proporcionar información suficiente al administrador para gestionar consultas, investigar inconsistencias y comprobar la relación entre los pedidos, las transacciones de pago y las existencias reservadas.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado consulta un pedido existente, entonces el sistema responde con un estado 200 (OK), independientemente de su estado o del estado de activación del cliente.
- Dado que el administrador consulta el pedido, entonces el sistema devuelve su identificador, referencia comercial, información del cliente, importe histórico, moneda, estado y fechas relevantes.
- Dado que el pedido contiene ítems, entonces el sistema devuelve la información histórica de las variantes, nombres de productos, SKU, atributos diferenciadores, cantidades, precios unitarios y subtotales.
- Dado que el pedido posee una dirección de entrega, entonces el sistema devuelve la copia histórica registrada al iniciar la compra.
- Dado que el pedido posee transacciones de pago, entonces el sistema devuelve todas las transacciones asociadas, independientemente de su resultado.
- Dado que se consultan las transacciones, entonces el sistema devuelve sus identificadores internos y externos, proveedor, importe, moneda, estado, medio de pago y fechas de creación, actualización y finalización cuando correspondan.
- Dado que una transacción confirmó el pedido, entonces el sistema permite identificar cuál fue la transacción responsable de la confirmación comercial.
- Dado que el pedido no posee transacciones registradas, entonces el sistema devuelve una lista vacía.
- Dado que el pedido posee una reserva de inventario, entonces el sistema devuelve su estado y las cantidades correspondientes a los ítems del pedido.
- Dado que el pedido presenta inconsistencias de conciliación, entonces el sistema devuelve su descripción, estado de revisión, fechas y responsables de las actuaciones administrativas cuando existan.
- Dado que el pedido ha sido confirmado, entonces el sistema permite consultar el estado de envío de su correo de confirmación cuando dicha funcionalidad se encuentre implementada.
- Dado que el administrador consulta el detalle, entonces el sistema no modifica los datos históricos, estados, transacciones ni existencias.
- Dado que el pedido no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que se devuelve información administrativa de pagos, entonces el sistema no expone credenciales de integración, números completos de tarjetas, códigos de seguridad ni otros datos sensibles innecesarios.
- Dado que un usuario con rol USER intenta acceder a esta funcionalidad, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-061"></a>

#### HU-061 — Conciliar pedidos y transacciones de pago

[Volver a la épica](#epica-4)

**Estructura de la HU**

Como administrador y sistema, quiero verificar y conciliar los pedidos y sus transacciones con la información registrada en Wompi, para detectar y resolver inconsistencias de pago, mantener la integridad del inventario y garantizar la trazabilidad de las actuaciones realizadas.

**Rol**

Administrador (ADMIN) y Sistema (Backend).

**¿Por qué existe?**

Para recuperar operaciones cuyos resultados no pudieron procesarse correctamente, detectar pagos duplicados o inconsistentes y gestionar de forma segura las reservas asociadas a pedidos pendientes.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que existen pedidos pendientes de pago, entonces el sistema ejecuta periódicamente un proceso de revisión y conciliación de sus transacciones conocidas.
- Dado que el sistema conoce el identificador externo de una transacción pendiente, entonces consulta su estado mediante la API de Wompi utilizando las credenciales del ambiente correspondiente.
- Dado que la consulta permite identificar un resultado de pago que todavía no había sido procesado, entonces el sistema aplica las reglas de confirmación o finalización establecidas en las HU-014 y HU-015.
- Dado que un administrador autenticado solicita conciliar un pedido existente, entonces el sistema realiza las verificaciones correspondientes y devuelve su resultado mediante un estado 200 (OK).
- Dado que el administrador proporciona un identificador externo de transacción que todavía no está registrado, entonces el sistema verifica su información directamente con Wompi antes de asociarlo a un pedido.
- Dado que la transacción proporcionada no corresponde a la referencia comercial, importe o moneda esperados, entonces el sistema registra la inconsistencia y no confirma automáticamente el pedido.
- Dado que un pedido supera su plazo para iniciar el pago, entonces el sistema comprueba las transacciones conocidas y la posibilidad de nuevos intentos antes de considerar la liberación de sus reservas.
- Dado que no existe información suficiente para confirmar que un proceso terminó sin pago, entonces el sistema conserva la reserva y registra una incidencia pendiente de revisión.
- Dado que no se conoce el identificador de ninguna transacción y no existe un mecanismo automatizado confiable para comprobar el resultado, entonces el sistema permite que un administrador realice una revisión mediante el panel de Wompi y registre la evidencia correspondiente.
- Dado que se detecta un pago aprobado para un pedido cuya reserva fue liberada, entonces el sistema conserva la información del pago y genera una incidencia que requiere resolución administrativa.
- Dado que se detectan múltiples pagos aprobados para una misma referencia, entonces el sistema registra todas las transacciones y la incidencia correspondiente, sin confirmar nuevamente el pedido ni descontar nuevamente las existencias.
- Dado que se recibe un evento de pago auténtico con una referencia desconocida, entonces el sistema conserva la información necesaria para investigarlo sin asociarlo a un pedido incorrecto.
- Dado que se detecta una anulación posterior a la confirmación de una compra, entonces el sistema registra una incidencia sin devolver inventario automáticamente.
- Dado que un administrador resuelve una incidencia, entonces el sistema exige registrar el resultado, justificación, evidencia de la verificación, fecha y administrador responsable.
- Dado que una incidencia corresponde a un pago aprobado cuya compra todavía no ha sido consolidada, entonces cualquier confirmación posterior debe verificar nuevamente el pago y garantizar las existencias correspondientes antes de consumir inventario.
- Dado que no es posible consolidar una compra que recibió un pago aprobado, entonces el sistema mantiene visible la incidencia hasta que se gestione y documente su resolución mediante los mecanismos administrativos correspondientes.
- Dado que una incidencia requiere la devolución de un importe cobrado, entonces el sistema permite documentar la resolución realizada externamente sin ejecutar automáticamente reembolsos.
- Dado que el administrador intenta establecer un estado económico sin evidencia verificable o ejecutar una transición incompatible, entonces el sistema rechaza la operación con un error 409 (Conflict).
- Dado que se ejecutan conciliaciones repetidas o concurrentes, entonces el sistema garantiza que no se produzcan descuentos, confirmaciones ni liberaciones de inventario duplicadas.
- Dado que Wompi no está disponible, entonces el sistema conserva los estados existentes y permite reintentar la conciliación; si la operación fue solicitada manualmente, responde con un error 503 (Service Unavailable).
- Dado que el pedido solicitado para conciliación no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que el administrador proporciona datos inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que un usuario con rol USER intenta acceder a las operaciones administrativas de conciliación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que una solicitud administrativa no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

---

<a name="epica-5"></a>

## Épica 5: Gestión de Tickets de Soporte

[Volver al índice general](#índice-general)

### Usuario(s)

Cliente autenticado (USER), Administrador (ADMIN) y Sistema (Backend).

### Descripción

Como cliente, quiero reportar problemas relacionados con mis pedidos, pagos o cuenta, consultar el estado de mis solicitudes y mantener una conversación con el equipo de soporte. Como administrador, quiero consultar, asignar, reasignar, responder y gestionar los estados de los tickets, para coordinar la atención de las solicitudes de los clientes.

### Objetivo

Implementar un sistema de gestión de tickets de soporte que permita conservar las conversaciones, controlar la asignación de responsables, gestionar el ciclo de vida de las solicitudes y garantizar el acceso autorizado a la información.

### Alcance

- Creación de tickets por parte de clientes autenticados.
- Clasificación mediante categorías predefinidas: ORDER_ISSUE, PAYMENT_ISSUE y ACCOUNT_ISSUE.
- Asociación de tickets con pedidos propios cuando corresponda.
- Consulta del listado y detalle de tickets propios.
- Consulta administrativa del listado y detalle de todos los tickets.
- Búsqueda, filtros, ordenamiento y paginación.
- Conversación bidireccional entre clientes y administradores.
- Asignación y reasignación de tickets.
- Gestión de estados OPEN, IN_PROGRESS, RESOLVED y CLOSED.
- Reapertura de tickets resueltos mediante respuestas del cliente o actuación explícita del responsable.
- Conservación del historial de conversaciones.
- Notificaciones por correo electrónico con persistencia y reintentos, reutilizando notification.
- Auditoría básica de las operaciones.
- Control de acceso y gestión de operaciones concurrentes.

### Criterios de Épica (Para darla por completada)

- Un cliente autenticado puede crear y consultar sus propios tickets.
- Los tickets de pedidos o pagos requieren un pedido propio, de cualquier estado; en problemas de cuenta el pedido es opcional, pero si se proporciona debe pertenecer al cliente.
- El sistema valida las categorías, asuntos de 1 a 200 caracteres y mensajes de 1 a 2.000 caracteres, rechazando textos vacíos.
- Cada cliente puede crear como máximo tres tickets por ventana móvil de una hora.
- Cada ticket puede poseer como máximo un administrador asignado.
- Un administrador puede tomar un ticket OPEN sin asignación o adquirirlo mediante su primera respuesta; todos los administradores activos pueden consultar los tickets.
- Los tickets asignados no cerrados pueden reasignarse explícitamente a administradores activos, incluso si su responsable anterior fue desactivado o cambió de rol.
- El sistema garantiza que las asignaciones concurrentes no generen conflictos de responsabilidad.
- Solo el administrador asignado activo puede responder o modificar estados de tickets asignados.
- Las transiciones administrativas permitidas son IN_PROGRESS a RESOLVED, RESOLVED a IN_PROGRESS y RESOLVED a CLOSED; tomar un ticket OPEN lo lleva a IN_PROGRESS.
- Un cliente puede responder en sus propios tickets mientras no estén cerrados.
- Una respuesta del cliente en un ticket RESOLVED provoca su reapertura a IN_PROGRESS.
- Los tickets CLOSED no admiten respuestas ni reaperturas.
- Las conversaciones se conservan cronológicamente y no pueden modificarse o eliminarse mediante las operaciones ordinarias.
- Al crear un ticket se notifica al correo compartido de soporte; las respuestas de clientes se notifican al administrador asignado habilitado o, en su ausencia, al correo compartido; las respuestas administrativas, resoluciones y cierres se notifican al cliente.
- Las notificaciones se registran atómicamente con sus eventos de origen, sin duplicar notificaciones lógicas al reintentar, y se envían mediante un proceso independiente con reintentos.
- Los fallos de envío de correo no revierten las operaciones de soporte ya confirmadas.
- Se conservan las fechas de asignación, resolución vigente, cierre y la auditoría de última modificación.
- La gestión de tickets no modifica directamente los estados económicos de pedidos, pagos, incidencias de conciliación ni reservas de inventario.
- Las operaciones están protegidas mediante autenticación, autorización por roles y validación de propiedad; los recursos propios inexistentes o ajenos producen 404, y las operaciones no autorizadas por rol producen 403.

### Límites del alcance inicial

No se incluyen chat en tiempo real, adjuntos, SLA, prioridades de atención, calificaciones, notas internas, cierre automático, edición o eliminación ordinaria de mensajes ni atención automatizada.

### Historias de usuario relacionadas

| HU | Historia de usuario | Prioridad |
| --- | --- | --- |
| [HU-021](#hu-021) | Crear ticket de soporte | Must |
| [HU-022](#hu-022) | Consultar listado de tickets propios | Must |
| [HU-023](#hu-023) | Responder en un ticket (Cliente) | Must |
| [HU-024](#hu-024) | Listar tickets para gestión administrativa | Must |
| [HU-025](#hu-025) | Tomar y cambiar estado de un ticket | Must |
| [HU-026](#hu-026) | Responder en un ticket (Admin) | Must |
| [HU-062](#hu-062) | Consultar detalle de un ticket propio | Must |
| [HU-063](#hu-063) | Consultar detalle administrativo de un ticket | Must |
| [HU-064](#hu-064) | Reasignar ticket de soporte | Must |

### Especificación detallada

<a name="hu-021"></a>

#### HU-021 — Crear ticket de soporte

[Volver a la épica](#epica-5)

**Estructura de la HU**

Como cliente autenticado, quiero reportar un problema relacionado con mis pedidos, pagos o cuenta mediante un ticket, para que el equipo de soporte atienda mi solicitud.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para ofrecer un canal formal de atención con trazabilidad y asignación de responsables.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Si el cliente autenticado proporciona datos válidos, se crea el ticket en estado OPEN, sin administrador asignado ni fechas de asignación, resolución o cierre, y se responde 201 (Created).
- La categoría debe ser ORDER_ISSUE, PAYMENT_ISSUE o ACCOUNT_ISSUE. Las dos primeras requieren orderId; para ACCOUNT_ISSUE es opcional.
- Cuando se proporciona orderId, se admite cualquier estado de un pedido propio; si no existe o pertenece a otro cliente, se responde 404 (Not Found).
- El asunto debe tener entre 1 y 200 caracteres y el mensaje entre 1 y 2.000 caracteres, después de eliminar espacios exteriores; se rechazan textos vacíos o compuestos solo por espacios y demás datos inválidos con 400 (Bad Request).
- El propietario se obtiene del contexto de autenticación; no se admiten campos de asignación, estado, autoría ni archivos adjuntos en la solicitud.
- El cliente puede crear como máximo tres tickets en una ventana móvil de una hora, contando creaciones exitosas; el cuarto se rechaza con 429 (Too Many Requests). La validación y creación se coordinan transaccionalmente ante solicitudes concurrentes.
- Al crear el ticket se registra en la misma transacción una notificación TICKET_CREATED para la dirección compartida de soporte configurada.
- Si falla la persistencia del ticket o de su notificación, se revierte la operación completa. El fallo posterior de SMTP no revierte el ticket; se registra y reintenta el envío.
- La creación no modifica pedidos, pagos, incidencias económicas ni inventario.
- Un usuario ADMIN recibe 403 (Forbidden); una solicitud sin JWT válido recibe 401 (Unauthorized).

<a name="hu-022"></a>

#### HU-022 — Consultar listado de tickets propios

[Volver a la épica](#epica-5)

**Estructura de la HU**

Como cliente, quiero consultar mi listado de tickets con filtros y paginación, para hacer seguimiento al estado de mis solicitudes.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para presentar un historial organizado sin cargar todas las conversaciones en cada listado.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- El cliente autenticado recibe 200 (OK) y una lista paginada exclusivamente de sus propios tickets, independientemente de su estado.
- Cada resumen incluye ID, categoría, asunto, estado, ID de pedido cuando exista, fechas de creación y última actualización; no incluye la conversación completa ni datos internos del administrador.
- Se permite filtrar por estado, categoría, ID de pedido y rango de fechas de creación, y buscar por asunto sin distinguir mayúsculas y minúsculas.
- Si se combinan filtros, todos deben cumplirse; las consultas y búsquedas nunca incluyen tickets ajenos.
- Por defecto se ordena por fecha de creación descendente e ID descendente como desempate; se admite ordenar por creación o última actividad, ascendente o descendente, con desempate estable por ID. La última actividad es updated_at o created_at si no existe actualización.
- Si no hay resultados, se responde 200 (OK) con lista vacía y metadatos de paginación.
- Filtros, rangos, ordenamientos y paginación inválidos producen 400 (Bad Request).
- El detalle y conversación se consultan mediante HU-062.
- Un usuario ADMIN recibe 403 (Forbidden); una solicitud sin JWT válido recibe 401 (Unauthorized).

<a name="hu-023"></a>

#### HU-023 — Responder en un ticket (Cliente)

[Volver a la épica](#epica-5)

**Estructura de la HU**

Como cliente, quiero responder en mis tickets no cerrados, para aportar información y continuar la conversación.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para conservar la comunicación bidireccional y permitir reabrir casos resueltos cuando el problema persiste.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- El cliente autenticado puede responder a un ticket propio OPEN, IN_PROGRESS o RESOLVED con un mensaje válido; se registra la respuesta y se devuelve 201 (Created).
- El backend obtiene author_id del usuario autenticado y establece is_admin_reply = false; no acepta estos valores del cliente.
- El mensaje debe contener entre 1 y 2.000 caracteres tras eliminar espacios exteriores; textos vacíos, solo espacios y datos inválidos producen 400 (Bad Request).
- Una respuesta en RESOLVED cambia el estado a IN_PROGRESS y limpia resolved_at, conservando la asignación existente. Si el responsable ya no es un administrador activo, se requiere reasignación por HU-064 para continuar la atención administrativa.
- Una respuesta en OPEN o IN_PROGRESS conserva el estado y la asignación existentes.
- Un ticket CLOSED no admite respuestas: 409 (Conflict). Un ticket inexistente o ajeno produce 404 (Not Found).
- Se actualizan explícitamente updated_at y updated_by del ticket con el cliente responsable.
- En la misma transacción se registra una única notificación TICKET_CUSTOMER_REPLY por respuesta para el administrador asignado activo con rol ADMIN; si no existe un responsable disponible, se utiliza el correo compartido de soporte.
- Las respuestas son inmutables por las operaciones ordinarias; no se permite adjuntar archivos.
- El registro de respuesta, reapertura, auditoría y notificación es atómico y se coordina con asignaciones, cierres y demás respuestas concurrentes; un fallo de persistencia revierte la operación.
- El fallo posterior del correo no revierte la respuesta; se registra y permite reintentos.
- La respuesta no modifica pedidos, pagos, incidencias económicas ni inventario.
- Un usuario ADMIN recibe 403 (Forbidden); una solicitud sin JWT válido recibe 401 (Unauthorized).

<a name="hu-024"></a>

#### HU-024 — Listar tickets para gestión administrativa

[Volver a la épica](#epica-5)

**Estructura de la HU**

Como administrador, quiero consultar los tickets de la plataforma con filtros y paginación, para priorizar la atención y coordinar responsables.

**Rol**

Administrador (ADMIN).

**¿Por qué existe?**

Para proporcionar una visión organizada de las solicitudes, asignaciones y estados.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- El administrador autenticado recibe 200 (OK) y una lista paginada de todos los tickets, incluidos los cerrados y los de clientes desactivados.
- Cada resumen incluye ID, asunto, categoría, estado, ID y correo del cliente, pedido relacionado cuando exista, administrador asignado cuando exista, fechas de creación, asignación, última actividad, resolución y cierre.
- Se indica si el administrador asignado sigue activo y conserva rol ADMIN; las asignaciones históricas no se eliminan por cambios de rol o activación.
- Se permite filtrar por estado, categoría, ID de cliente, ID de pedido, ID de administrador asignado, ausencia de asignación y rango de fechas de creación, y buscar por asunto sin distinguir mayúsculas y minúsculas.
- Los filtros combinados se aplican conjuntamente.
- Por defecto se ordena por creación descendente e ID descendente; se permite ordenar por creación o última actividad ascendente o descendente, con desempate estable por ID.
- Si no hay coincidencias, se responde 200 (OK) con lista vacía y metadatos de paginación.
- Parámetros inválidos producen 400 (Bad Request).
- El listado no carga conversaciones completas ni altera tickets; su detalle corresponde a HU-063.
- Un usuario USER recibe 403 (Forbidden); una solicitud sin JWT válido recibe 401 (Unauthorized).

<a name="hu-025"></a>

#### HU-025 — Tomar y cambiar estado de un ticket

[Volver a la épica](#epica-5)

**Estructura de la HU**

Como administrador, quiero tomar un ticket sin asignar y gestionar el estado de los tickets bajo mi responsabilidad, para coordinar su atención y resolución.

**Rol**

Administrador (ADMIN).

**¿Por qué existe?**

Para garantizar un responsable único y transiciones coherentes con el ciclo de vida del ticket.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Un administrador activo puede tomar un ticket OPEN sin asignación; se establece assigned_to con su ID, assigned_at con la fecha actual y estado IN_PROGRESS en una transacción, y se responde 200 (OK).
- Si otro administrador ya está asignado, la toma se rechaza con 409 (Conflict); las transferencias se realizan mediante HU-064. Dos tomas simultáneas no pueden tener éxito para responsables distintos.
- Si el mismo administrador vuelve a solicitar tomar un ticket IN_PROGRESS que ya tiene asignado, se responde 200 (OK) sin modificar fechas ni auditoría.
- Solo el administrador asignado activo puede cambiar el estado de un ticket; otro administrador recibe 403 (Forbidden). Un ticket sin asignar debe tomarse antes de cambiar su estado.
- Las transiciones administrativas permitidas son IN_PROGRESS a RESOLVED, RESOLVED a IN_PROGRESS y RESOLVED a CLOSED.
- Al resolver se establece resolved_at; al reabrir se limpia resolved_at; al cerrar se establece closed_at y se conserva la fecha de resolución y el responsable.
- Un cambio válido responde 200 (OK). Un estado reconocido pero una transición no permitida responde 409 (Conflict); un valor de estado inválido responde 400 (Bad Request).
- Repetir el estado vigente por el responsable autorizado responde 200 (OK) sin modificar auditoría, fechas ni notificaciones. CLOSED es terminal y no admite nuevas transiciones.
- Al pasar a RESOLVED o CLOSED se registra una notificación persistente para el cliente, una por transición efectiva; el fallo posterior del correo no revierte el estado.
- Las asignaciones y cambios efectivos actualizan updated_at y updated_by. Las transiciones, auditoría y notificaciones se coordinan en una transacción con respuestas y reasignaciones concurrentes.
- El cambio de estado no modifica pedidos, pagos, conciliaciones ni inventario.
- Un ticket inexistente produce 404 (Not Found) y una solicitud inválida produce 400 (Bad Request).
- Un usuario USER recibe 403 (Forbidden); una solicitud sin JWT válido recibe 401 (Unauthorized).

<a name="hu-026"></a>

#### HU-026 — Responder en un ticket (Admin)

[Volver a la épica](#epica-5)

**Estructura de la HU**

Como administrador, quiero responder a los tickets asignados a mí o tomar un ticket libre al responder, para brindar atención al cliente.

**Rol**

Administrador (ADMIN).

**¿Por qué existe?**

Para mantener una conversación trazable con un único responsable de atención.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Un administrador activo puede responder con un mensaje válido a un ticket no cerrado asignado a él; se registra la respuesta y se devuelve 201 (Created).
- Si el ticket está OPEN y sin asignación, la primera respuesta administrativa lo asigna al autor, establece assigned_at y cambia el estado a IN_PROGRESS en la misma transacción.
- Si el ticket está asignado a otro administrador, se rechaza la respuesta con 403 (Forbidden); se requiere reasignación mediante HU-064.
- Una respuesta administrativa en RESOLVED conserva ese estado, salvo que el responsable lo reabra expresamente mediante HU-025.
- Un ticket CLOSED no admite respuestas y produce 409 (Conflict). Un ticket inexistente produce 404 (Not Found).
- El backend obtiene author_id del contexto de autenticación y establece is_admin_reply = true; el rol histórico no cambia si el autor cambia de rol posteriormente.
- Se exige un mensaje de 1 a 2.000 caracteres tras eliminar espacios exteriores; textos vacíos o compuestos solo por espacios y datos inválidos producen 400 (Bad Request).
- Se actualizan updated_at y updated_by del ticket con el administrador responsable.
- Se registra una única notificación TICKET_ADMIN_REPLY por respuesta para el correo del cliente, con enlace al ticket sujeto a autenticación.
- Asignación automática, respuesta, auditoría y notificación se registran atómicamente y se coordinan con tomas, reasignaciones, cierres y respuestas concurrentes.
- Si falla la persistencia se revierte la operación; el fallo posterior de SMTP se registra y reintenta sin revertir la respuesta.
- No se permite editar o eliminar respuestas mediante operaciones ordinarias ni adjuntar archivos.
- La respuesta no cambia estados económicos de pedidos, pagos ni reservas de inventario.
- Un usuario USER recibe 403 (Forbidden); una solicitud sin JWT válido recibe 401 (Unauthorized).

<a name="hu-062"></a>

#### HU-062 — Consultar detalle de un ticket propio

[Volver a la épica](#epica-5)

**Estructura de la HU**

Como cliente, quiero consultar el detalle y la conversación de un ticket propio, para conocer el progreso de mi solicitud.

**Rol**

Cliente (USER).

**¿Por qué existe?**

Para proporcionar acceso seguro a toda la comunicación de soporte.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado consulta un ticket propio existente, entonces el sistema responde 200 (OK), independientemente de su estado.
- El detalle incluye ID, categoría, asunto, mensaje inicial, estado, referencia o ID del pedido propio si existe, fechas de creación, última actividad, resolución vigente y cierre.
- La conversación incluye el mensaje inicial y todas las respuestas en orden cronológico ascendente, con ID como desempate estable, fechas y distinción histórica entre cliente y equipo de soporte; si no hay respuestas, se devuelve una lista vacía de respuestas.
- El cliente no recibe identificadores internos, correos ni datos personales del administrador, ni evidencias internas de conciliación.
- Si el ticket está cerrado, se permite consultarlo pero se indica que no admite respuestas.
- Consultar el detalle no cambia estados, asignaciones ni mensajes.
- Un ticket inexistente o ajeno produce 404 (Not Found).
- Un usuario ADMIN recibe 403 (Forbidden); una solicitud sin JWT válido recibe 401 (Unauthorized).

<a name="hu-063"></a>

#### HU-063 — Consultar detalle administrativo de un ticket

[Volver a la épica](#epica-5)

**Estructura de la HU**

Como administrador, quiero consultar la información completa de un ticket y su conversación, para conocer el contexto y atenderlo adecuadamente.

**Rol**

Administrador (ADMIN).

**¿Por qué existe?**

Para disponer de los datos necesarios para la atención, asignación y seguimiento de cada caso.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Un administrador autenticado puede consultar cualquier ticket existente, asignado o no, en cualquier estado, y recibe 200 (OK).
- El detalle incluye ID, categoría, asunto, mensaje inicial, estado, ID y datos básicos del cliente (nombre, correo y estado de activación), pedido relacionado cuando exista, ID y datos básicos del responsable actual (nombre, rol y activación) y fechas de creación, asignación, última actividad, resolución vigente y cierre.
- Se indica si el responsable actual ya no está habilitado para atender tickets; los responsables históricos se conservan.
- Se devuelven todas las respuestas cronológicamente por fecha e ID, con identificador y nombre del autor, indicador histórico is_admin_reply y texto. El mensaje inicial se identifica separadamente; una conversación sin respuestas devuelve una lista vacía.
- Se devuelve la auditoría básica de última modificación, incluido el responsable cuando exista.
- Para pedidos relacionados se incluye su ID, referencia y estado; las verificaciones económicas se realizan mediante las operaciones de la épica 4, sin exponer secretos de pago ni datos de tarjetas.
- Consultar no modifica ningún dato, ni requiere que el administrador esté asignado al ticket.
- Un ticket inexistente produce 404 (Not Found).
- Un usuario USER recibe 403 (Forbidden); una solicitud sin JWT válido recibe 401 (Unauthorized).

<a name="hu-064"></a>

#### HU-064 — Reasignar ticket de soporte

[Volver a la épica](#epica-5)

**Estructura de la HU**

Como administrador, quiero transferir un ticket asignado a otro administrador activo, para garantizar la continuidad de su atención.

**Rol**

Administrador (ADMIN).

**¿Por qué existe?**

Para redistribuir casos y recuperar tickets cuyo responsable fue desactivado o perdió su rol administrativo.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador activo solicita reasignar un ticket existente no cerrado que ya tiene responsable, a un usuario activo con rol ADMIN, entonces se cambia assigned_to, se registra assigned_at y se responde 200 (OK).
- Cualquier administrador activo puede ejecutar la transferencia explícita, aunque no sea el responsable actual; no se introduce un rol de supervisor.
- El destinatario puede ser el propio administrador solicitante u otro administrador activo; un usuario desactivado o que no tenga rol ADMIN produce 409 (Conflict).
- Si el administrador destinatario no existe o el ticket no existe, se responde 404 (Not Found). Los datos inválidos producen 400 (Bad Request).
- Un ticket OPEN sin responsable se toma mediante HU-025 o HU-026, no mediante transferencia; se rechaza la reasignación de tickets sin asignar o CLOSED con 409 (Conflict).
- Si el responsable solicitado coincide con el actual y sigue habilitado, se responde 200 (OK) sin modificar fechas ni auditoría.
- Se conserva el estado IN_PROGRESS o RESOLVED, las fechas de resolución vigentes, el propietario, el pedido asociado y toda la conversación; la reasignación no reabre ni resuelve el ticket.
- Se permite reasignar cuando el responsable anterior está desactivado o dejó de ser ADMIN, sin eliminar su autoría histórica.
- Se actualizan updated_at y updated_by con el administrador que realiza la transferencia; assigned_at refleja la asignación actual.
- La reasignación y la validación del destinatario se coordinan transaccionalmente con cambios de rol/activación, respuestas, tomas y transiciones de estado, sin dejar múltiples responsables ni perder actualizaciones.
- No se alteran pedidos, pagos, reservas ni incidencias económicas.
- Un usuario USER recibe 403 (Forbidden); una solicitud sin JWT válido recibe 401 (Unauthorized).

---

<a name="epica-6"></a>

## Épica 6: Gestión de Usuarios

[Volver al índice general](#índice-general)

### Usuario(s)

Usuario autenticado (USER y ADMIN).

### Descripción

Como usuario autenticado, quiero consultar y actualizar mi información personal y, como cliente, gestionar mis direcciones de envío, para mantener mis datos actualizados y facilitar el proceso de compra. Como administrador, quiero consultar y administrar las cuentas registradas en la plataforma, para gestionar sus roles y estados de activación.

### Objetivo

Implementar las funcionalidades de gestión de perfiles, datos de contacto, direcciones de envío y administración de cuentas, garantizando la integridad de la información y el acceso autorizado a los recursos de cada usuario.

### Alcance

- Consulta del perfil propio.
- Actualización de información personal y número telefónico de contacto.
- Registro, consulta, actualización y eliminación de direcciones de envío.
- Selección de una dirección de envío predeterminada.
- Listado de usuarios registrados con filtros y paginación.
- Consulta del detalle de una cuenta por parte del administrador.
- Administración de roles y estados de activación de cuentas.
- Validación de propiedad y permisos sobre los recursos de usuario.

### Criterios de Épica (Para darla por completada)

- Un usuario autenticado puede consultar y actualizar su propia información personal.
- Un usuario puede registrar y actualizar su número telefónico sin modificar sus credenciales ni permisos.
- Un cliente puede registrar, consultar, actualizar y eliminar sus propias direcciones de envío.
- Un cliente no puede acceder ni modificar las direcciones pertenecientes a otros usuarios.
- Un administrador puede listar y consultar las cuentas registradas.
- Un administrador puede modificar los roles y estados de activación de las cuentas, respetando las restricciones establecidas.
- Los datos sensibles de autenticación no se exponen en las respuestas del sistema.
- Las operaciones protegidas responden con los códigos 401 o 403 según corresponda.

### Historias de usuario relacionadas

| HU | Historia de usuario | Prioridad |
| --- | --- | --- |
| [HU-003](#hu-003) | Obtener perfil propio | Must |
| [HU-027](#hu-027) | Listar todos los usuarios | Should |
| [HU-028](#hu-028) | Obtener detalle de usuario por ID | Should |
| [HU-029](#hu-029) | Actualizar cuenta de usuario | Must |
| [HU-030](#hu-030) | Actualizar perfil propio | Should |
| [HU-031](#hu-031) | Registrar dirección de envío | Must |
| [HU-032](#hu-032) | Consultar mis direcciones | Must |
| [HU-033](#hu-033) | Actualizar dirección de envío | Must |
| [HU-034](#hu-034) | Eliminar dirección de envío | Must |
| [HU-035](#hu-035) | Establecer dirección predeterminada | Should |

### Especificación detallada

<a name="hu-003"></a>

#### HU-003 — Obtener perfil propio

[Volver a la épica](#epica-6)

**Estructura de la HU**

Como usuario autenticado, quiero consultar mi perfil, incluyendo mi nombre, correo electrónico, número telefónico y rol, para verificar mi información personal y los permisos asociados a mi cuenta.

**Rol**

Usuario autenticado (USER y ADMIN)

**¿Por qué existe?**

Para que el usuario pueda consultar su información personal, sus datos de contacto y conocer los permisos que posee dentro del sistema.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un usuario autenticado consulta su perfil, entonces el sistema responde con un estado 200 (OK) y devuelve su ID, nombre, correo electrónico, número telefónico y rol.
- Dado que el usuario no ha registrado un número telefónico, entonces el sistema devuelve dicho campo con un valor nulo.
- Dado que el usuario consulta su perfil, entonces el sistema devuelve únicamente la información correspondiente a su propia cuenta.
- Dado que el sistema devuelve los datos del perfil, entonces no expone la contraseña, los tokens de verificación ni otros datos sensibles de autenticación.
- Dado que el token JWT es inválido, ha expirado o no existe, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-027"></a>

#### HU-027 — Listar todos los usuarios

[Volver a la épica](#epica-6)

**Estructura de la HU**

Como administrador, quiero consultar la lista de usuarios registrados en la plataforma con soporte para paginación y filtros, para supervisar y administrar las cuentas del sistema.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para que el equipo de administración tenga visibilidad sobre las cuentas registradas, sus estados de verificación y activación, y sus roles asignados.

**Prioridad MoSCoW:** Should

**Criterios de Aceptación**

- Dado que un administrador autenticado solicita la lista de usuarios, entonces el sistema responde con un estado 200 (OK) y una lista paginada de cuentas ordenadas por fecha de registro descendente.
- Dado que el sistema devuelve la lista de usuarios, entonces cada registro contiene el ID, nombre, correo electrónico, rol, estado de verificación, estado de activación y fecha de creación.
- Dado que el administrador aplica filtros por rol (USER o ADMIN), estado de verificación o estado de activación, entonces el sistema devuelve únicamente los registros que coinciden con los filtros proporcionados.
- Dado que ningún usuario coincide con los filtros aplicados, entonces el sistema responde con un estado 200 (OK) y una lista vacía.
- Dado que el administrador proporciona parámetros de filtrado o paginación inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el sistema devuelve la lista de usuarios, entonces no expone datos sensibles de autenticación.
- Dado que un usuario con rol USER intenta acceder a esta funcionalidad, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-028"></a>

#### HU-028 — Obtener detalle de usuario por ID

[Volver a la épica](#epica-6)

**Estructura de la HU**

Como administrador, quiero consultar la información detallada de una cuenta específica mediante su ID, para conocer sus datos personales, información de contacto y estado dentro de la plataforma.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para permitir la consulta puntual de una cuenta de usuario cuando se requiere soporte técnico, supervisión o administración de permisos y estados de activación.

**Prioridad MoSCoW:** Should

**Criterios de Aceptación**

- Dado que un administrador autenticado solicita la información de un usuario mediante un userId existente, entonces el sistema responde con un estado 200 (OK) y devuelve el ID, nombre, correo electrónico, número telefónico, rol, estado de verificación, estado de activación, fecha de creación y fecha de última actualización.
- Dado que el usuario consultado no ha registrado un número telefónico, entonces el sistema devuelve dicho campo con un valor nulo.
- Dado que el userId proporcionado no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que el sistema devuelve el detalle de una cuenta, entonces no expone la contraseña, tokens de verificación ni otros datos sensibles de autenticación.
- Dado que un usuario con rol USER intenta acceder a esta funcionalidad administrativa, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-029"></a>

#### HU-029 — Actualizar cuenta de usuario

[Volver a la épica](#epica-6)

**Estructura de la HU**

Como administrador, quiero actualizar la información personal, el rol y el estado de activación de una cuenta de usuario, para corregir sus datos, administrar sus permisos y gestionar su acceso a la plataforma.

**Rol**

Administrador (ADMIN)

**¿Por qué existe?**

Para proporcionar al administrador un mecanismo de gestión de las cuentas registradas, permitiendo corregir información personal, administrar privilegios y restringir o restablecer el acceso al sistema cuando sea necesario.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un administrador autenticado proporciona datos válidos para actualizar una cuenta de usuario existente, entonces el sistema persiste los cambios y responde con un estado 200 (OK) junto con la información actualizada de la cuenta.
- Dado que el administrador solicita actualizar una cuenta, entonces el sistema permite modificar únicamente el nombre, número telefónico, rol y estado de activación.
- Dado que el administrador proporciona únicamente algunos de los campos permitidos, entonces el sistema actualiza dichos campos y conserva los demás sin modificaciones.
- Dado que el administrador intenta modificar campos no permitidos, como el ID, correo electrónico, contraseña, estado de verificación o fechas de registro y actualización, entonces el sistema rechaza la solicitud con un error 400 (Bad Request).
- Dado que el administrador proporciona datos inválidos, un rol no permitido o un estado de activación inválido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el userId proporcionado no existe, entonces el sistema responde con un error 404 (Not Found).
- Dado que un administrador intenta retirar su propio rol administrativo o desactivar su propia cuenta, entonces el sistema bloquea la operación y responde con un error 400 (Bad Request).
- Dado que el rol de una cuenta ha sido modificado, entonces los nuevos permisos se aplican desde su siguiente solicitud protegida, independientemente de los tokens JWT emitidos anteriormente.
- Dado que una cuenta ha sido desactivada, entonces el sistema impide nuevos inicios de sesión y el acceso a funcionalidades protegidas mediante tokens emitidos previamente.
- Dado que una cuenta ha sido reactivada, entonces el usuario puede iniciar sesión nuevamente siempre que su correo electrónico esté verificado y proporcione credenciales válidas. Los tokens emitidos antes de la desactivación permanecen invalidados.
- Dado que el administrador modifica el estado de activación de una cuenta, entonces el sistema conserva su información personal, estado de verificación y registros asociados.
- Dado que el sistema devuelve la información actualizada de la cuenta, entonces no expone datos sensibles de autenticación.
- Dado que un usuario con rol USER intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-030"></a>

#### HU-030 — Actualizar perfil propio

[Volver a la épica](#epica-6)

**Estructura de la HU**

Como usuario autenticado, quiero actualizar mi información personal, incluyendo mi nombre y número telefónico de contacto, para mantener mis datos correctos y actualizados dentro de la plataforma.

**Rol**

Usuario autenticado (USER y ADMIN)

**¿Por qué existe?**

Para otorgar autonomía al usuario sobre la gestión de su información personal y sus datos de contacto, sin requerir soporte técnico ni intervención administrativa.

**Prioridad MoSCoW:** Should

**Criterios de Aceptación**

- Dado que un usuario autenticado proporciona datos válidos para actualizar su nombre o número telefónico, entonces el sistema persiste los cambios y responde con un estado 200 (OK) junto con el perfil actualizado.
- Dado que el usuario proporciona únicamente uno de los campos editables, entonces el sistema actualiza dicho campo y conserva los demás datos sin modificaciones.
- Dado que el usuario solicita eliminar su número telefónico, entonces el sistema establece dicho campo como nulo y responde con un estado 200 (OK).
- Dado que el usuario proporciona un número telefónico con un formato internacional inválido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el usuario proporciona un nombre vacío, nulo o que excede el límite de caracteres permitido, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el usuario intenta modificar campos no permitidos, como el correo electrónico, contraseña, rol, estado de verificación o estado de activación, entonces el sistema rechaza la solicitud con un error 400 (Bad Request).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-031"></a>

#### HU-031 — Registrar dirección de envío

[Volver a la épica](#epica-6)

**Estructura de la HU**

Como cliente autenticado, quiero registrar una dirección de envío junto con los datos de contacto del destinatario, para utilizarla como lugar de entrega durante mis compras.

**Rol**

Cliente autenticado (USER)

**¿Por qué existe?**

Para permitir que el cliente almacene múltiples direcciones de envío y pueda reutilizarlas durante futuras compras sin ingresar nuevamente todos sus datos.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado proporciona una dirección de envío válida, entonces el sistema registra la dirección asociándola a su cuenta y responde con un estado 201 (Created) junto con la dirección registrada.
- Dado que el cliente ya posee direcciones registradas, entonces el sistema permite registrar direcciones adicionales.
- Dado que el cliente proporciona datos obligatorios incompletos o inválidos, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el cliente registra su primera dirección, entonces el sistema la establece automáticamente como dirección predeterminada.
- Dado que el cliente registra una dirección adicional, entonces el sistema conserva la dirección predeterminada existente.
- Dado que un usuario con rol ADMIN intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-032"></a>

#### HU-032 — Consultar mis direcciones

[Volver a la épica](#epica-6)

**Estructura de la HU**

Como cliente autenticado, quiero consultar las direcciones de envío registradas en mi cuenta, para revisar mis datos de entrega y conocer cuál es mi dirección predeterminada.

**Rol**

Cliente autenticado (USER)

**¿Por qué existe?**

Para proporcionar visibilidad sobre las direcciones disponibles y facilitar su administración y selección durante futuras compras.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado consulta sus direcciones, entonces el sistema responde con un estado 200 (OK) y devuelve únicamente las direcciones asociadas a su cuenta.
- Dado que el cliente posee una dirección predeterminada, entonces el sistema permite identificarla dentro de la lista de direcciones.
- Dado que el cliente no posee direcciones registradas, entonces el sistema responde con un estado 200 (OK) y una lista vacía.
- Dado que un usuario con rol ADMIN intenta acceder a esta funcionalidad, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-033"></a>

#### HU-033 — Actualizar dirección de envío

[Volver a la épica](#epica-6)

**Estructura de la HU**

Como cliente autenticado, quiero actualizar una de mis direcciones de envío, para corregir sus datos o mantener actualizada mi información de entrega.

**Rol**

Cliente autenticado (USER)

**¿Por qué existe?**

Para permitir que el cliente modifique sus datos de envío sin necesidad de eliminar y registrar nuevamente una dirección.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado proporciona datos válidos para actualizar una dirección propia, entonces el sistema persiste los cambios y responde con un estado 200 (OK) junto con la dirección actualizada.
- Dado que el cliente proporciona únicamente algunos campos editables, entonces el sistema conserva los campos que no fueron incluidos en la solicitud.
- Dado que el cliente proporciona datos inválidos o elimina el contenido de un campo obligatorio, entonces el sistema responde con un error 400 (Bad Request).
- Dado que el identificador de la dirección no existe o no pertenece al cliente autenticado, entonces el sistema responde con un error 404 (Not Found).
- Dado que el cliente intenta modificar el propietario o el identificador de la dirección, entonces el sistema rechaza la solicitud con un error 400 (Bad Request).
- Dado que una dirección está asociada históricamente a un pedido, entonces su actualización no modifica los datos de envío almacenados en dicho pedido.
- Dado que un usuario con rol ADMIN intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-034"></a>

#### HU-034 — Eliminar dirección de envío

[Volver a la épica](#epica-6)

**Estructura de la HU**

Como cliente autenticado, quiero eliminar una dirección de envío registrada en mi cuenta, para mantener únicamente aquellas direcciones que todavía utilizo.

**Rol**

Cliente autenticado (USER)

**¿Por qué existe?**

Para permitir que el cliente administre sus direcciones almacenadas y elimine información de entrega obsoleta o innecesaria.

**Prioridad MoSCoW:** Must

**Criterios de Aceptación**

- Dado que un cliente autenticado solicita eliminar una dirección propia existente, entonces el sistema elimina la dirección y responde con un estado 204 (No Content).
- Dado que el identificador de la dirección no existe o no pertenece al cliente autenticado, entonces el sistema responde con un error 404 (Not Found).
- Dado que el cliente elimina su dirección predeterminada y posee otras direcciones registradas, entonces el sistema establece automáticamente como predeterminada la dirección restante más antigua.
- Dado que el cliente elimina su única dirección registrada, entonces el sistema permite que su cuenta permanezca sin direcciones.
- Dado que una dirección ha sido utilizada en pedidos anteriores, entonces su eliminación no afecta los datos históricos de envío de dichos pedidos.
- Dado que un usuario con rol ADMIN intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

<a name="hu-035"></a>

#### HU-035 — Establecer dirección predeterminada

[Volver a la épica](#epica-6)

**Estructura de la HU**

Como cliente autenticado, quiero establecer una de mis direcciones de envío como predeterminada, para facilitar su selección durante el proceso de compra.

**Rol**

Cliente autenticado (USER)

**¿Por qué existe?**

Para mejorar la experiencia de compra del cliente, permitiéndole definir una dirección habitual sin impedir la selección de otras direcciones registradas.

**Prioridad MoSCoW:** Should

**Criterios de Aceptación**

- Dado que un cliente autenticado selecciona una dirección propia existente como predeterminada, entonces el sistema actualiza la dirección y responde con un estado 200 (OK).
- Dado que el cliente ya posee una dirección predeterminada, entonces el sistema retira dicha condición de la dirección anterior y la asigna a la nueva dirección seleccionada dentro de una misma operación atómica.
- Dado que el cliente selecciona como predeterminada una dirección que ya posee dicha condición, entonces el sistema responde con un estado 200 (OK) sin realizar cambios adicionales.
- Dado que el identificador de la dirección no existe o no pertenece al cliente autenticado, entonces el sistema responde con un error 404 (Not Found).
- Dado que el cliente establece una dirección predeterminada, entonces las demás direcciones permanecen disponibles para futuras compras.
- Dado que un usuario con rol ADMIN intenta realizar esta operación, entonces el sistema responde con un error 403 (Forbidden).
- Dado que la solicitud no contiene un token JWT válido, entonces el sistema responde con un error 401 (Unauthorized).

---

[Volver al índice general](#índice-general)
