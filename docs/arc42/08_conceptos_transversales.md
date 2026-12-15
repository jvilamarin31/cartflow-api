# 8. Conceptos transversales

Los conceptos siguientes establecen reglas comunes de la arquitectura objetivo de CartFlow. Complementan las [vistas de construcción](05_vista_de_componentes.md), [ejecución](06_vista_de_tiempo_de_ejecucion.md) y [despliegue](07_vista_de_despliegue.md). Los requisitos funcionales se mantienen en [Épicas e historias de usuario](../epicas-y-hu.md); los detalles de las clases y las versiones de las dependencias se mantienen en el código y `pom.xml`.

## 8.1. Seguridad y autorización

Spring Security protege la API mediante una cadena de filtros stateless. La autenticación de cuentas (`auth`) se distingue de la seguridad de las solicitudes, que es transversal. No se almacenan sesiones HTTP ni tokens JWT en Redis.

| Mecanismo | Regla |
| --- | --- |
| Credenciales | Contraseñas almacenadas como hash BCrypt con salt; nunca se devuelven ni registran. Se valida la longitud y las limitaciones de entrada del algoritmo sin truncamiento silencioso. |
| Verificación | Token aleatorio de alta entropía, único, de un solo uso y con vigencia de ocho horas. Se invalida al verificar o renovar el enlace. Se recomienda almacenar su resumen criptográfico en vez del secreto recuperable. |
| JWT | Firma HMAC-SHA256 con clave secreta adecuada, expiración de una hora y versión del token. Validación de firma, algoritmo esperado, expiración e identidad de cuenta antes de utilizar las claims. |
| Estado de cuenta | En login y peticiones protegidas se requiere cuenta activa y correo verificado; el rol vigente se obtiene de MariaDB, no de una claim de rol desactualizada. |
| Autorización | `USER` y `ADMIN` son los roles persistidos. El visitante no es un rol. Las reglas de propiedad se validan en servicios de negocio además de las restricciones por endpoint. |
| Transporte | HTTPS en producción; CORS por orígenes permitidos específicos de la instalación y cabeceras de seguridad apropiadas para una API. La política CSRF depende del mecanismo de credenciales: el diseño actual usa Bearer JWT, no cookies de sesión. |

Los recursos privados se consultan con la identidad autenticada; no se confía en un `userId` enviado por el cliente para determinar la propiedad. Los recursos propios ajenos o inexistentes se tratan conforme al contrato de cada HU (por ejemplo, `404` para un pedido, dirección o ticket ajeno). Las operaciones administrativas se limitan a usuarios `ADMIN` activos; un administrador no puede desactivarse ni quitarse su propio rol de administrador. El webhook de Wompi es accesible sin JWT, pero exige la validación de autenticidad descrita en 8.5.

### Invalidación de credenciales tras desactivar cuentas

Para cumplir HU-029 se adopta una versión persistente de credencial, `token_version`, en `user`. El JWT incorpora el valor vigente al emitirse. La desactivación efectiva cambia el estado e incrementa la versión dentro de una única transacción; la reactivación no reduce ni restaura esa versión. El filtro rechaza cualquier JWT cuya versión no coincida con la almacenada. Los cambios de rol se reflejan en las autoridades consultadas en la siguiente solicitud, sin esperar a la expiración. Las solicitudes ya autorizadas y en curso no se consideran automáticamente canceladas: los comandos críticos vuelven a comprobar las condiciones de negocio dentro de su coordinación transaccional.

```mermaid
sequenceDiagram
    actor C as Cliente
    participant S as Seguridad de la API
    participant DB as MariaDB
    Note over C,DB: JWT emitido con versión 0
    DB->>DB: Desactivar cuenta e incrementar versión a 1
    DB->>DB: Reactivar cuenta conservando versión 1
    C->>S: JWT anterior (versión 0)
    S->>DB: Consultar cuenta y versión vigente
    DB-->>S: Activa, versión 1
    S-->>C: 401 Unauthorized
    Note over C,DB: Se requiere un nuevo inicio de sesión
```

El esquema de referencia incluye `token_version` (BIGINT, no nulo, valor inicial 0); falta aplicar la migración a instalaciones existentes, mapear el campo en Java y probar la concurrencia. Al activar el mecanismo, los tokens sin versión deben rechazarse y los usuarios deberán iniciar sesión nuevamente. El nuevo campo interno `activation_blocked` distingue la desactivación administrativa de la inactividad inicial: el registro crea `is_active=false`, `email_verified=false`, `activation_blocked=false`. Una desactivación administrativa establece el bloqueo y deja la cuenta inactiva; una reactivación explícita lo retira. La verificación válida marca el correo verificado y activa solo si no existe bloqueo. Un administrador puede habilitar una cuenta no verificada, pero esta no obtiene acceso hasta verificar el correo. `activation_blocked` y `token_version` no son campos editables ni expuestos por la API.

HU-017 exige distinguir token utilizado/expirado (`400`) de token inexistente (`404`). La tabla `email_verification_token` reemplaza los dos campos de token de `user`. Almacena el resumen SHA-256 hexadecimal de un token aleatorio de alta entropía (por ejemplo, 32 bytes de un generador criptográfico), usuario, propósito `INITIAL` o `RESEND`, fechas de emisión y expiración y marcas `used_at`/`invalidated_at`. La columna generada `current_user_id` permite como máximo un token no consumido ni sustituido por cuenta, incluso si expiró. Al renovar, se invalida el anterior antes de insertar el nuevo, bajo bloqueo de usuario; al consumir, se marca el uso y se actualiza la cuenta atómicamente. Token usado, vencido o sustituido: `400`; desconocido: `404`. Se comprueba expiración al verificar, no solo la unicidad. Se conservan los resúmenes y fechas mientras se exija distinguir tokens históricos; no se purgan sin definir una política compatible con el contrato y la privacidad. El secreto original solo se utiliza para generar el enlace en memoria.

## 8.2. Protección contra abusos y Rate Limiting

La protección se aplica en dos niveles complementarios: la infraestructura reduce tráfico abusivo antes de ejecutar la aplicación, y el backend controla operaciones sensibles por IP y cuenta. No se promete mitigación completa de DDoS mediante Redis o un filtro Java.

### Proveedor de limitación configurable

Se define un contrato interno de limitación que evalúa una política y devuelve si la petición es permitida y cuándo puede reintentarse. Autenticación y Seguridad no dependen directamente de comandos Redis. Una biblioteca Java como Bucket4j es una opción de implementación, no una dependencia ya incorporada ni una función nativa de Spring Boot. La selección de biblioteca y algoritmo se validará antes de programar.

| Proveedor | Uso previsto | Compromiso |
| --- | --- | --- |
| Redis | Preferido para producción y requerido cuando se usa el limitador distribuido de CartFlow en varias réplicas. | Estado compartido, TTL y actualización atómica; dependencia de red y disponibilidad adicional. |
| Memoria local JVM | Desarrollo y despliegues de una sola instancia que acepten reinicios de contadores. | Menor costo y complejidad; no garantiza límites compartidos ni durables. Debe tener expiración y capacidad acotada. |

La propiedad propuesta `app.rate-limit.provider` distingue `local` y `redis`; es una propiedad propia del producto, no de Spring Boot. Se configura explícitamente por entorno. No se activa el proveedor local de manera silenciosa ante una caída de Redis. Los límites estrictos de negocio no dependen de los contadores temporales.

### Políticas por operación

| Operación | Criterio | Mecanismo objetivo |
| --- | --- | --- |
| Login (HU-002) | Limitar intentos por IP y cuenta normalizada, antes de operaciones costosas, sin bloqueo administrativo permanente. | Proveedor de Rate Limiting. Umbrales, ventana y recuperación de intentos pendientes de calibración. |
| Registro (HU-001) | Limitar solicitudes abusivas por IP y aplicar controles de entrada. | Proveedor de Rate Limiting y protección perimetral. Umbral pendiente. |
| Verificación y reenvío (HU-017, HU-018) | Proteger contra automatización y limitar a tres reenvíos por hora por cuenta, conforme a HU-018. | Limitador para abuso; control persistente de reenvíos coordinado con la renovación del token para preservar el máximo tras reinicios y pérdida de claves. Registro `email_verification_token` y coordinación transaccional por cuenta; los reenvíos admitidos consumen cuota aun ante fallos SMTP. |
| Creación de tickets (HU-021) | Tres creaciones exitosas por cliente en ventana móvil de una hora; la cuarta devuelve `429`. | MariaDB: bloquear la coordinación por usuario, contar tickets de la última hora mediante el índice `(user_id, created_at)` e insertar ticket y notificación en la misma transacción. Un rollback no consume cupo. |
| Catálogo público | Control general de frecuencia y conexiones, sin impedir navegación legítima. | Infraestructura; umbrales según mediciones. |
| Imágenes | Tamaño permitido por HU-045 y control de frecuencia de cargas. | Validación en aplicación, límites de cuerpo y tráfico en infraestructura. |
| Checkout | Un pedido pendiente por cliente y comprobación de stock. | Regla transaccional en MariaDB, no contador Redis. |
| Webhooks | Autenticidad y efectos idempotentes; evitar descartar notificaciones legítimas por límites de login. | Verificación específica de Wompi y protección perimetral diferenciada. |

La limitación de HU-018 se apoya en `email_verification_token`: en una transacción, bloquear la fila de `user`, comprobar que el correo no esté verificado y contar con una lectura actual (sin reutilizar una instantánea anterior al bloqueo) los registros `RESEND` emitidos en la ventana móvil de una hora mediante el índice `(user_id, purpose, created_at)`. Si hay tres, devolver `429`; si no, invalidar el token previo e insertar uno nuevo con ocho horas de vigencia. Solo las transacciones confirmadas de emisión consumen cuota; un fallo o resultado incierto de SMTP después del commit no devuelve el cupo. El primer enlace `INITIAL` no cuenta como reenvío. Todas las réplicas aplican la misma regla. El envío se realiza fuera de la transacción. La política concreta de conteo ante fallo de SMTP es una decisión técnica a validar, sin relajar el máximo de HU-018.

### Concurrencia, claves y fallos

- Las claves se aíslan por instalación, operación y dimensión (IP o cuenta). Los identificadores de cuenta usados en las claves deben normalizarse de forma coherente con el login; se evita almacenar emails en claro cuando no son necesarios. Se limita la cardinalidad y se usa TTL, sin registrar secretos.
- La IP real se obtiene del origen o de cabeceras reenviadas exclusivamente por proxies de confianza configurados. No se confía en un `X-Forwarded-For` arbitrario del cliente. Se combinan dimensiones de cuenta e IP para reducir evasión por múltiples IP y efectos sobre usuarios detrás de NAT.
- Redis ejecuta de forma atómica la evaluación, actualización y expiración del límite (script Lua o biblioteca que garantice esa semántica). `INCR` seguido de `EXPIRE` en dos operaciones independientes no es suficiente. Se valida la ventana y la concurrencia con pruebas; una cuenta no se marca `is_active=false` por superar un límite.
- Cuando el límite se supera, se responde `429` y se incluye `Retry-After` cuando pueda calcularse con fiabilidad. Los errores de dependencia no se presentan como límites excedidos.
- Política objetivo propuesta para producción: ante indisponibilidad del proveedor configurado, las operaciones de autenticación o reenvío que lo requieren se rechazan temporalmente con `503`, tiempos de espera acotados y señal operativa. Las consultas públicas, solicitudes protegidas válidas, webhooks y reglas de negocio independientes del limitador continúan si sus propias dependencias funcionan. No se elimina la protección ni se cambia a memoria local automáticamente. La política se validará con pruebas de disponibilidad antes de comercializar.

Referencias técnicas: [Redis: rate limiting](https://redis.io/docs/latest/develop/use-cases/rate-limiter/), [Redis: INCR](https://redis.io/docs/latest/commands/incr/), [OWASP: Authentication Cheat Sheet](https://cheatsheetseries.owasp.org/cheatsheets/Authentication_Cheat_Sheet.html).

## 8.3. Contrato REST, validación y tratamiento de errores

Los controladores reciben y devuelven DTOs (preferiblemente `record` cuando corresponda). Jakarta Validation cubre tipos, formatos, obligatoriedad y tamaños; los servicios validan invariantes de negocio, permisos y concurrencia. Las entidades JPA nunca se exponen directamente. Los precios, estados, roles y propietarios no se aceptan como datos autoritativos enviados por el cliente.

Se mantiene el concepto de `CartflowException`, `GlobalExceptionHandler` y `ErrorResponse` para respuestas homogéneas. Las excepciones producidas en la cadena de filtros de seguridad necesitan manejadores equivalentes (no se presupone que `@RestControllerAdvice` capture todos esos errores). Se evita devolver trazas, SQL, credenciales, cuerpos de proveedores o mensajes internos.

| Código | Uso |
| --- | --- |
| 400 | Formato inválido, campos no permitidos o reglas de entrada según HU. |
| 401 | Credenciales incorrectas, JWT ausente/inválido/expirado/revocado o webhook con firma inválida. |
| 403 | Identidad válida sin permisos o cuenta no verificada al iniciar sesión, según HU. |
| 404 | Recurso inexistente o ajeno cuando el contrato exige ocultar su existencia. |
| 409 | Conflicto de unicidad, disponibilidad, estado, concurrencia o condiciones comerciales modificadas. |
| 429 | Límite de peticiones o cuota funcional excedidos. |
| 5xx | Fallo interno o de dependencia que impide completar la operación; `503` para indisponibilidad temporal según la política. |

Los códigos exactos se rigen por cada HU; el contrato de cuenta desactivada en login debe concretarse. Las respuestas de registro y reenvío que distinguen cuentas existentes (409/404/400) introducen riesgo de enumeración: se mitiga con límites y respuestas cuidadosas sin cambiar unilateralmente los criterios aprobados. Para producción puede evaluarse una modificación formal del contrato.

**OpenAPI.** El contrato describe endpoints, esquemas, campos obligatorios, paginación, ordenamiento, filtros, ejemplos, códigos de respuesta y autenticación Bearer JWT; los webhooks documentan su mecanismo propio. Se revisará la compatibilidad de la herramienta generadora con la versión de Spring Boot usada. Se conservan contratos de API y pruebas sincronizados con las HU. La UI interactiva de documentación no debe quedar expuesta indiscriminadamente en producción ni mostrar datos reales o secretos.

## 8.4. Modelo de datos y persistencia

MariaDB (InnoDB) es la fuente de verdad del negocio. El siguiente modelo entidad-relación lógico se deriva de las 22 tablas del esquema consolidado de referencia, [database/init.sql](../../database/init.sql). No sustituye el DDL ni añade columnas o tablas futuras. Los nombres corresponden a las tablas SQL; las claves y campos representados son una selección. Se omiten conexiones de auditoría hacia `user` para conservar la legibilidad; las claves foráneas compuestas se detallan posteriormente.

```mermaid
erDiagram
    USER ||--o{ EMAIL_VERIFICATION_TOKEN : emite
    USER ||--o{ ADDRESS : tiene
    USER ||--o| CART : posee
    USER ||--o{ ORDER : realiza
    USER ||--o{ SUPPORT_TICKET : crea
    USER o|--o{ SUPPORT_TICKET : asignado_a
    USER ||--o{ SUPPORT_TICKET_REPLY : escribe
    USER o|--o{ PAYMENT_INCIDENT : resuelve
    CATEGORY ||--o{ PRODUCT : clasifica
    PRODUCT ||--|{ PRODUCT_VARIANT : contiene
    PRODUCT ||--o{ PRODUCT_ATTRIBUTE : define
    ATTRIBUTE ||--o{ PRODUCT_ATTRIBUTE : configura
    ATTRIBUTE ||--o{ ATTRIBUTE_VALUE : contiene
    PRODUCT_VARIANT ||--o{ VARIANT_ATTRIBUTE_VALUE : selecciona
    PRODUCT_ATTRIBUTE ||--o{ VARIANT_ATTRIBUTE_VALUE : autoriza
    ATTRIBUTE_VALUE ||--o{ VARIANT_ATTRIBUTE_VALUE : identifica
    PRODUCT ||--o{ PRODUCT_IMAGE : tiene
    PRODUCT_VARIANT ||--o{ VARIANT_IMAGE : utiliza
    PRODUCT_IMAGE ||--o{ VARIANT_IMAGE : asocia
    CART ||--o{ CART_ITEM : contiene
    PRODUCT_VARIANT ||--o{ CART_ITEM : seleccionado
    ORDER ||--|{ ORDER_ITEM : conserva
    PRODUCT_VARIANT ||--o{ ORDER_ITEM : referencia
    ORDER ||--|| ORDER_ADDRESS : conserva
    ORDER ||--o{ PAYMENT : registra
    ORDER o|--o{ PAYMENT_INCIDENT : concilia
    ORDER o|--o{ SUPPORT_TICKET : relacionado
    SUPPORT_TICKET ||--o{ SUPPORT_TICKET_REPLY : contiene
    ORDER o|--o{ NOTIFICATION : origina
    SUPPORT_TICKET o|--o{ NOTIFICATION : origina
    USER {
        bigint id PK
        varchar email UK
        varchar role
        boolean is_active
        boolean email_verified
        boolean activation_blocked
        bigint token_version
    }
    EMAIL_VERIFICATION_TOKEN {
        bigint id PK
        bigint user_id FK
        char token_hash UK
        varchar purpose
        timestamp created_at
        timestamp expires_at
        timestamp used_at
        timestamp invalidated_at
    }
    ADDRESS {
        bigint id PK
        bigint user_id FK
        boolean is_default
        char country_code
    }
    CATEGORY {
        bigint id PK
        varchar name UK
        boolean is_active
    }
    PRODUCT {
        bigint id PK
        bigint category_id FK
        varchar name
        boolean is_active
    }
    ATTRIBUTE {
        bigint id PK
        varchar name UK
        boolean is_active
    }
    ATTRIBUTE_VALUE {
        bigint id PK
        bigint attribute_id FK
        varchar value
        boolean is_active
    }
    PRODUCT_ATTRIBUTE {
        bigint product_id PK, FK
        bigint attribute_id PK, FK
    }
    PRODUCT_VARIANT {
        bigint id PK
        bigint product_id FK
        varchar sku UK
        varchar combination_key
        decimal price
        int stock
        int reserved_stock
        boolean is_active
    }
    VARIANT_ATTRIBUTE_VALUE {
        bigint variant_id PK, FK
        bigint product_id FK
        bigint attribute_id PK, FK
        bigint attribute_value_id FK
    }
    PRODUCT_IMAGE {
        bigint id PK
        bigint product_id FK
        varchar object_key UK
        int display_order
        boolean is_general
    }
    VARIANT_IMAGE {
        bigint variant_id PK, FK
        bigint image_id PK, FK
        bigint product_id FK
    }
    CART {
        bigint id PK
        bigint user_id FK, UK
        timestamp updated_at
    }
    CART_ITEM {
        bigint id PK
        bigint cart_id FK
        bigint variant_id FK
        int quantity
        bigint version
    }
    ORDER {
        bigint id PK
        bigint user_id FK
        varchar payment_reference UK
        decimal total_amount
        char currency
        varchar status
        varchar reservation_status
        timestamp expires_at
        timestamp paid_at
    }
    ORDER_ITEM {
        bigint id PK
        bigint order_id FK
        bigint variant_id FK
        int quantity
        decimal unit_price
        varchar sku
        json attributes_snapshot
        bigint source_cart_item_id
        bigint source_cart_item_version
    }
    ORDER_ADDRESS {
        bigint order_id PK, FK
        varchar recipient_name
        varchar city
        char country_code
    }
    PAYMENT {
        bigint id PK
        bigint order_id FK
        varchar provider_transaction_id
        decimal amount
        char currency
        varchar status
        timestamp confirmed_at
    }
    PAYMENT_INCIDENT {
        bigint id PK
        bigint order_id FK
        char incident_key UK
        varchar incident_type
        varchar status
        bigint resolved_by FK
    }
    SUPPORT_TICKET {
        bigint id PK
        bigint user_id FK
        bigint order_id FK
        varchar category
        varchar status
        bigint assigned_to FK
        timestamp created_at
    }
    SUPPORT_TICKET_REPLY {
        bigint id PK
        bigint ticket_id FK
        bigint author_id FK
        boolean is_admin_reply
        timestamp created_at
    }
    NOTIFICATION {
        bigint id PK
        bigint order_id FK
        bigint support_ticket_id FK
        varchar event_key UK
        varchar type
        varchar status
        timestamp next_attempt_at
        char claim_token
        timestamp lease_expires_at
    }
```

Las cardinalidades mínimas de producto-variante, pedido-ítem y pedido-dirección representan invariantes del negocio que deben garantizarse en la transacción de creación; no todas se imponen mediante FK por sí solas. Una notificación pertenece exclusivamente a un pedido o un ticket según su tipo. Una incidencia puede existir sin pedido identificado. El identificador de ítem de carrito de origen en `order_item` no tiene FK al carrito, porque debe conservarse tras retirar el ítem.

### Reglas de integridad del modelo

| Área | Invariante y mecanismo |
| --- | --- |
| Identidad y direcciones | Email único; versión JWT no negativa, bloqueo administrativo explícito y registro de verificación con resumen único y un token no consumido ni sustituido por cuenta. Cada dirección pertenece a un usuario; primera dirección por defecto, máximo una por defecto cuando existen direcciones. Cambios y elección de sustituta coordinados por usuario. |
| Catálogo | Una categoría por producto, al menos una variante incluso si no tiene atributos, SKU global único e inmutable, combinación de valores única por producto mediante `combination_key` canónica. Los atributos seleccionados de una variante deben corresponder exactamente a los definidos para el producto. |
| Asociaciones | FK compuesta de `variant_attribute_value` hacia variante/producto, producto/atributo y atributo/valor. FK compuestas de `variant_image` garantizan que variante e imagen pertenezcan al mismo producto. No se permite asociar imágenes generales explícitamente a variantes. |
| Inventario | `0 <= reserved_stock <= stock`; precio positivo y cantidades enteras. Se conserva `stock` como unidades aún no vendidas, incluyendo las reservadas. El catálogo y carrito muestran `stock - reserved_stock`. |
| Carrito | Una fila persistente por cliente; unicidad de `(cart_id, variant_id)` y versión de cada ítem incrementada al cambiar efectivamente su cantidad. No almacena precio histórico, total ni reserva. |
| Pedido | Referencia comercial única, máximo un `PENDING_PAYMENT` por usuario mediante columna generada y clave única. Snapshots independientes del catálogo, correo y dirección. |
| Pago | Varias transacciones por pedido, identidad única por proveedor, ambiente e ID externo. La columna generada `confirmed_order_id` y su unicidad impiden aplicar más de una confirmación por pedido. |
| Soporte | Estados y asignaciones compatibles mediante CHECK; titularidad y administrador elegible verificados en el backend. Las respuestas conservan el rol histórico del autor. |
| Notificaciones | Clave de evento única y origen exclusivo según tipo; estados de procesamiento coherentes con sus datos de reclamo. |

El DDL define PK, FK, restricciones CHECK, índices y reglas de eliminación. Las invariantes que abarcan varias filas o estados (una dirección por defecto, conjunto completo de atributos, propietario de un pedido y límites de negocio) se garantizan mediante servicios y coordinación transaccional. No se confía únicamente en validaciones de frontend o JPA. Las desactivaciones del catálogo y de cuentas preservan las referencias e información histórica; el alcance no incluye borrado físico de pedidos o tickets.

### Convenciones de persistencia y migraciones

- Java representa importes mediante `BigDecimal`; las operaciones de negocio se realizan en COP con precisión y escala compatibles con las columnas DECIMAL. El importe enviado a Wompi se convierte a centavos de forma exacta, sin aritmética de punto flotante. Los timestamps de aplicación se manejan en UTC con conversiones explícitas de presentación; se conserva la precisión del DDL.
- Se adoptan Spring Data JPA/Hibernate y JDBC cuando sea necesario. Los repositorios pertenecen a sus módulos; las restricciones SQL complementan los mapeos ORM.
- Flyway administra la evolución versionada del esquema (`db/migration`). El objetivo es `spring.jpa.hibernate.ddl-auto=validate`; no se ejecuta `update` en producción. La validación de Hibernate no demuestra por sí sola que todos los CHECK, índices y columnas generadas estén correctos: se verifican con pruebas de integración y revisión de migraciones.
- La migración inicial se deriva del DDL consolidado, sin instrucciones de creación/selección de una base de datos específica cuando esta es aprovisionada externamente. Se valida contra una base vacía. Las bases existentes requieren inventario de esquema, respaldo, reconciliación de diferencias y baseline controlado; no se activa `baseline-on-migrate` indiscriminadamente. Una vez realizada la transición, las migraciones constituyen la fuente de verdad del esquema; `database/init.sql` puede mantenerse como referencia derivada, no como segundo mecanismo de inicialización.

## 8.5. Consistencia transaccional, concurrencia e idempotencia

Las transacciones locales protegen efectos de negocio relacionados. Las llamadas HTTP a Wompi y R2, y el envío SMTP, no forman parte de una transacción distribuida con MariaDB; se emplean operaciones compensatorias, reconciliación e idempotencia según corresponda. Se evitan bloqueos de base de datos mantenidos durante llamadas de red externas.

### Reservas y compra

| Fase | Operación durable |
| --- | --- |
| Carrito | Validar disponibilidad y estado de variante, producto y categoría. Serializar mutaciones del carrito y crear la fila solo con la primera adición exitosa. No se reserva stock. |
| Inicio de checkout | Bloquear/coordinar usuario, carrito y variantes, revalidar revisión comercial y dirección propia. Crear pedido y snapshots; aumentar `reserved_stock` sin descontar `stock`. El estado es `PENDING_PAYMENT` / `RESERVED`. |
| Aprobación verificada | Registrar/actualizar pago, confirmar exactamente una vez el pedido (`PAID` / `CONSUMED`), reducir `stock` y `reserved_stock`, limpiar selectivamente ítems originales por ID y versión, registrar la notificación en la misma transacción. |
| Finalización sin pago | Solo con evidencia suficiente de que no existe aprobación ni transacción pendiente y que no puede iniciarse otro pago por la referencia: liberar `reserved_stock` sin reducir `stock`; estado terminal `PAYMENT_FAILED`, `EXPIRED` o `CANCELLED` / `RELEASED`, según corresponda. |
| Incertidumbre | Mantener la reserva y registrar una incidencia cuando proceda. Conciliar mediante transacciones conocidas y revisión administrativa; no se supone una consulta de Wompi por referencia que no se haya verificado. |

Las variantes se coordinan en orden estable de identificador, con comprobaciones dentro de la transacción; se define un orden global de adquisición de bloqueos para las operaciones que comparten recursos, y se prueban conflictos y deadlocks. El bloqueo exacto y los reintentos se diseñarán en la implementación; solo se reintentan transacciones seguras, no efectos externos arbitrarios. La administración del inventario no puede reducir stock por debajo del reservado. Desactivar catálogo no cancela reservas ya creadas. La desactivación posterior de atributos o valores no invalida una combinación ya existente.

Los 30 minutos de checkout son un plazo inicial para iniciar el pago, no una garantía de finalización. Un estado `DECLINED`, el cierre del navegador o el vencimiento del plazo no justifican aisladamente liberar inventario. Los snapshots de `order_item` y `order_address` no se recalculan a partir del catálogo o perfil vigente.

### Autenticidad e idempotencia de pagos

Wompi Web Checkout recibe referencia, importe, moneda, expiración y firma de integridad generados por el backend. La clave de integridad y el secreto de eventos son distintos de la configuración pública; nunca se envían al cliente. La redirección de retorno no confirma la compra.

Para `POST /api/payments/wompi/webhook`, el backend valida estructura, ambiente y checksum según las propiedades firmadas y el timestamp del evento, empleando el secreto de eventos de Wompi. Verifica mediante la API del proveedor la transacción por ID, referencia, importe, moneda, estado y pertenencia a la integración. Utiliza el resultado verificado, no un estado aportado por el navegador. La comprobación de firma se realiza en tiempo constante donde corresponda y se evita registrar el cuerpo sensible del evento.

La identidad externa de pago y las restricciones de confirmación se combinan con una transacción y reglas explícitas de transición. Los eventos repetidos o fuera de orden no duplican confirmaciones, notificaciones ni consumos de inventario. Una segunda aprobación, una aprobación tardía tras liberar reservas, una referencia desconocida, diferencias económicas o una anulación posterior se registran como incidencias para revisión; no se aplican cobros ni devoluciones adicionales automáticamente. Un evento auténtico se reconoce con `200` después de persistir el resultado o la incidencia; fallos temporales de verificación/persistencia responden `5xx` para permitir recuperación. La conciliación programada y administrativa comparte el mismo procesamiento idempotente.

Referencia técnica: [Wompi Web Checkout](https://docs.wompi.co/docs/colombia/widget-checkout-web/) y [Wompi Eventos](https://docs.wompi.co/docs/colombia/eventos/). Las particularidades de reintentos y expiración de la pasarela se validarán en Sandbox antes del despliegue comercial.

### Otras operaciones coordinadas

Se serializan por usuario los cambios de dirección por defecto y el límite de tickets; por carrito, sus mutaciones; por producto, las operaciones que modifican asociaciones, atributos o el orden de imágenes; y por ticket, las respuestas, asignación y cambios de estado. La elegibilidad del administrador y las relaciones de propiedad se comprueban en el contexto de estas operaciones. El inventario, los pedidos y las transacciones no se modifican desde Soporte.

## 8.6. Notificaciones transaccionales

Notificaciones centraliza el acceso SMTP mediante `JavaMailSender` y plantillas de correo. Para registro/reenvío se propone envío síncrono después del commit de cuenta y token, sin persistir el secreto ni mantener una transacción abierta durante SMTP. Si SMTP acepta el mensaje, se devuelve `201` o `200` según la HU (no se garantiza entrega final). Si falla o su resultado es incierto, se devuelve `503` y se conservan los registros; HU-018 permite recuperar el enlace dentro de su cuota. Un reintento de registro puede devolver `409` porque la cuenta ya existe. No se promete outbox de verificación: `notification` solo admite confirmación de pedidos y eventos de soporte. Esta política debe probarse y documentarse en OpenAPI.

### Outbox en MariaDB

Los eventos de pedidos y soporte se registran como notificaciones en la misma transacción que modifica el negocio. El envío ocurre después del commit, desde un trabajador programado que puede ejecutarse en varias instancias.

| Evento | Destinatario |
| --- | --- |
| `ORDER_CONFIRMATION` | Correo histórico del cliente registrado en el pedido. |
| `TICKET_CREATED` | Correo compartido de soporte configurado. |
| `TICKET_CUSTOMER_REPLY` | Administrador asignado activo con rol ADMIN, o correo compartido de soporte si no está disponible. |
| `TICKET_ADMIN_REPLY`, `TICKET_RESOLVED`, `TICKET_CLOSED` | Correo del cliente asociado al ticket. |

Cada registro dispone de una `event_key` única, origen, destinatario y estado de procesamiento. La confirmación de compra es única por pedido; los eventos de soporte se identifican por respuesta o transición efectiva (no por tipo de ticket únicamente). Los correos incluyen datos mínimos y enlaces que requieren autorización al consultar recursos; no contienen datos sensibles de pagos ni de conciliación. Si se necesita reproducir contenido histórico específico de una respuesta, habrá que concretar su referencia o payload inmutable antes de prometerlo; el esquema actual no tiene una columna `reply_id` ni un payload genérico.

```mermaid
stateDiagram-v2
    [*] --> PENDING
    PENDING --> PROCESSING : Reclamo válido
    PROCESSING --> SENT : SMTP aceptado y reclamo vigente
    PROCESSING --> PENDING : Fallo recuperable o reclamo vencido
    PROCESSING --> FAILED : Error permanente o intentos agotados
    SENT --> [*]
    FAILED --> [*]
```

El trabajador reclama un registro con una transacción corta, asigna `claim_token` y `lease_expires_at`, e incrementa el contador al iniciar el intento. Solo el propietario vigente del reclamo registra su resultado; si el reclamo vence, otra instancia puede recuperarlo conforme a la política de intentos. El envío se ejecuta fuera de la transacción. Se usan tiempos de espera acotados y un plazo de reclamo superior al tiempo previsto de envío; no se permite que un trabajador obsoleto sobrescriba el resultado de otro.

Se propone backoff exponencial acotado con jitter, máximo de intentos configurable y clasificación de errores transitorios/permanentes. El estado `FAILED` conserva evidencia sanitizada y es observable por el operador. Los intervalos, máximo y mecanismo de reenvío administrativo controlado se fijarán tras pruebas del proveedor SMTP; no se incorpora un endpoint administrativo que no exista en las HU. No se garantiza entrega exactamente una vez por SMTP: una caída entre aceptación del mensaje y registro de `SENT` puede producir un duplicado. El fallo del envío nunca revierte el pedido confirmado o el ticket ya persistido.

## 8.7. Almacenamiento y ciclo de vida de imágenes

Cloudflare R2 almacena objetos; MariaDB conserva `object_key`, tipo, tamaño, orden, clasificación y asociaciones. El backend valida el contenido real y las restricciones de HU-045 (JPEG, PNG o WebP; máximo 5 MB por imagen, 50 por producto, ocho generales y ocho específicas por variante). Se generan claves únicas controladas por el backend; nunca se utiliza directamente el nombre o una ruta arbitraria enviada por el cliente como clave de almacenamiento.

Las imágenes generales se muestran para todas las variantes; las específicas pueden asociarse a varias variantes del mismo producto, o quedar sin asociaciones y no mostrarse públicamente. Al seleccionar una variante, sus imágenes específicas preceden a las generales, conservando el orden de cada grupo. La imagen principal de producto es la primera general o nula; la principal de variante es la primera específica, o la primera general, o nula. No se recurre a imágenes específicas de otra variante.

| Operación | Coordinación |
| --- | --- |
| Carga | Subir a R2, persistir metadatos y asociaciones en transacción, compensar si falla la persistencia. |
| Eliminación | Retirar asociaciones y metadatos, reordenar en transacción, eliminar el objeto después del commit si no tiene referencias que deban conservarse. |
| Reordenamiento y reclasificación | Solo modificar metadatos y asociaciones en MariaDB, sin volver a cargar objetos; validar límites, propiedad y unicidad antes de confirmar. |

El estado de MariaDB y R2 puede divergir si falla una operación externa. Se necesitan compensaciones y reintentos de limpieza, con mecanismo persistente o reconciliación de objetos huérfanos. Su diseño concreto y retención quedan pendientes; no se presupone que la tabla `notification` gestione trabajos R2. La exposición de imágenes se realiza por URLs configuradas del almacenamiento o servicio de entrega, sin exponer credenciales. La baja lógica del catálogo controla su visibilidad en la API, no revoca necesariamente una URL pública ya distribuida; el acceso y la política de caché se concretarán al elegir la entrega de imágenes.

## 8.8. Auditoría y trazabilidad

Las marcas `created_at`, `updated_at`, `created_by` y `updated_by` se aplican según el DDL. Se obtiene el actor de la identidad autenticada; las acciones automáticas pueden registrar `updated_by=NULL` donde el esquema lo permite. JPA Auditing puede utilizarse donde sea compatible, coordinando el origen de timestamps con los defaults y triggers de MariaDB; no todas las tablas tienen las mismas columnas. No se actualizan campos de auditoría en operaciones sin cambios efectivos, salvo contrato explícito.

Se conserva trazabilidad de pagos por transacción externa, incidencias y resolución con evidencia, conversaciones de soporte y notificaciones. El rol histórico de una respuesta se conserva en `is_admin_reply` aunque cambie el rol actual del autor. La reasignación de ticket actualiza responsable y auditoría; el esquema no contiene un historial completo de asignaciones. El stock no dispone de un libro mayor de movimientos en el alcance actual. No se atribuye a estas columnas la capacidad de reconstruir todo cambio histórico.

## 8.9. Configuración, secretos y aislamiento por comercio

Los secretos se inyectan externamente mediante variables de entorno o un gestor del proveedor; `.env` local no versionado es una comodidad de desarrollo. Se propone agrupar la configuración mediante propiedades tipadas y validadas al arranque (por ejemplo, `@ConfigurationProperties`). Los nombres concretos de variables se fijan en la configuración de la aplicación y `.env.example`, que solo contiene valores de ejemplo no secretos.

| Área | Configuración |
| --- | --- |
| MariaDB | URL, usuario, contraseña, pool y parámetros de migración. |
| JWT | Clave de firma, algoritmo fijo y duración explícita (una hora); rotación controlada e invalidación de credenciales según la política. |
| Rate Limiting | Proveedor, conexión y autenticación Redis si corresponde, límites, ventanas y tiempos de espera. |
| Wompi | Ambiente Sandbox/Production, clave pública, credenciales requeridas por la API, secreto de integridad, secreto de eventos, URLs de retorno y webhook. |
| R2 | Endpoint, bucket, credenciales limitadas al alcance necesario y URL de entrega. |
| SMTP | Host, puerto, credenciales, TLS, remitente, correo de soporte y política de reintentos. |
| Comercio y seguridad | Identidad del comercio, URLs, orígenes CORS, proxies de confianza y políticas operativas. |

Cada comercio utiliza una instalación aislada con su base de datos y credenciales; sus réplicas comparten solo los secretos y almacenes de esa instalación. Se separan credenciales y datos de prueba/producción; no se incluye información real en imágenes Docker, logs o documentación. El producto no presupone una plataforma multi-tenant. Las políticas de retención y obligaciones comerciales, privacidad y tratamiento de datos deberán concretarse para el comercio real antes de ofrecer el servicio.

## 8.10. Procesos programados y escalamiento

Los procesos de notificación y conciliación son parte del monolito y pueden activarse en más de una réplica. `@Scheduled` por sí solo no garantiza ejecución única. Se utilizan reclamos persistentes o coordinación equivalente y operaciones idempotentes; para conciliación se debe concretar el mecanismo de selección/reclamo y evitar mantener transacciones SQL abiertas durante consultas al proveedor. Las tareas de mantenimiento de tokens y objetos se diseñarán de acuerdo con sus políticas de retención, sin introducir bloqueos distribuidos en Redis por defecto.

Las réplicas comparten datos persistentes y configuración coherente, sin depender de archivos locales durables. Los pools de conexiones y el número de trabajadores se dimensionan considerando la capacidad total de MariaDB y los límites de proveedores externos. La migración de esquema se coordina antes de admitir tráfico de una versión compatible. Véase [Vista de despliegue](07_vista_de_despliegue.md).

## 8.11. Observabilidad y operación

Se adopta Spring Boot Actuator para salud de la aplicación y métricas básicas, junto con logging estructurado. La exposición de endpoints de gestión se restringe a lo estrictamente necesario y se protege en producción. No se publican detalles de configuración o dependencias sensibles.

| Señal | Propósito |
| --- | --- |
| Peticiones HTTP por ruta normalizada, estado y latencia | Detectar degradación, errores y saturación. |
| Intentos de login y rechazos 429/503 | Detectar abusos o fallo del limitador sin revelar credenciales. |
| Pedidos pendientes, antigüedad de reservas e incidencias abiertas | Identificar pagos sin resolver y anomalías económicas. |
| Notificaciones pendientes/fallidas, antigüedad y reclamos vencidos | Detectar retrasos o caída de SMTP/procesamiento. |
| Pool JDBC, recursos JVM y estado de dependencias | Dimensionar y diagnosticar problemas de infraestructura. |

Los logs utilizan identificadores de correlación y referencias internas cuando sean necesarios para diagnóstico, sin contraseñas, JWT, tokens de verificación, secretos Wompi, direcciones completas ni datos de tarjeta. Se sanitizan errores de servicios externos y se evitan identificadores de usuario, IP o pedido como etiquetas de métricas de alta cardinalidad. Las comprobaciones de liveness no dependen de un proveedor externo transitoriamente indisponible; readiness refleja capacidad real de recibir tráfico. Las alertas, retención, plataforma de métricas y SLO se definirán en el despliegue. Prometheus, Grafana y trazas distribuidas son opciones futuras, no requisitos iniciales.

## 8.12. Estrategia de pruebas

| Nivel | Enfoque |
| --- | --- |
| Unitarias | JUnit y Mockito para reglas de negocio, validación, cálculo de disponibilidad, estados, generación de claves y casos de error. |
| Contrato HTTP y seguridad | Pruebas de controladores y filtros: roles, propiedad, validación, códigos, revocación de JWT y coherencia con OpenAPI. |
| Integración | Testcontainers con MariaDB real y Redis cuando se evalúa ese proveedor; aplicar Flyway desde una base vacía y probar mapeos, CHECK, FK compuestas, columnas generadas y unicidad. |
| Concurrencia | Varias transacciones o instancias lógicas contra almacenes compartidos: última unidad, pedido pendiente único, webhooks duplicados, limpieza de carrito versionado, límites de tickets y reclamos de notificación. |
| Integraciones externas | Simuladores HTTP/SMTP para errores reproducibles; pruebas controladas en Wompi Sandbox, bucket de pruebas R2 y proveedor SMTP de pruebas. Nunca usar tarjetas, credenciales ni datos reales en CI. |
| Recuperación y operación | Simular caída de Redis, reinicio de trabajadores, SMTP/R2 no disponible, pérdida de respuesta de checkout, migraciones y restauración de backups. |

Las pruebas de integración deben verificar invariantes de negocio bajo concurrencia real, no solo llamadas de mocks. Una canalización CI (por ejemplo, GitHub Actions) puede ejecutar compilación y pruebas reproducibles; su implementación y los umbrales de cobertura/rendimiento quedan pendientes de instrumentación. Las métricas concretas se definirán en [Requisitos de calidad](10_requisitos_de_calidad.md).

## 8.13. Detalles técnicos pendientes de concreción

Estas cuestiones no invalidan las decisiones aprobadas ni cambian las HU, pero requieren diseño, migraciones o comprobaciones antes de implementar o comercializar los flujos correspondientes.

| Tema | Trabajo pendiente |
| --- | --- |
| Versión de JWT | Aplicar la línea base o migración a BD existente, implementar rechazo de tokens anteriores y probar desactivación/reactivación. |
| Verificación y reenvío | Implementar el historial y bloqueo administrativo definidos en el SQL, validar la cuota persistente y la política de recuperación SMTP; definir retención compatible con HU-017 y migración de tokens existentes. |
| Rate Limiting | Elegir biblioteca y algoritmo, configurar umbrales de abuso no fijados por HU y validar política de indisponibilidad. |
| Checkout | Concretar recuperación de parámetros de un pedido pendiente cuando se pierde la respuesta inicial y conciliación cuando no se conoce el ID de transacción. Validar comportamiento Wompi en Sandbox. |
| Imágenes | Definir mecanismo persistente de compensación/limpieza y entrega pública de objetos. |
| Notificaciones | Fijar tiempos de espera, reclamos, backoff y máximos de intento, tratamiento operativo de `FAILED` y necesidad de snapshot de contenido. |
| Migraciones | Establecer baseline y comprobar esquema con MariaDB real antes de adoptar `validate`. |
| Operación | Seleccionar hosting, SMTP productivo, umbrales de monitorización, retención, capacidad y objetivos de recuperación según el comercio. |

Las decisiones y sus consecuencias se registran en [Decisiones arquitectónicas](09_decisiones_arquitectonicas.md). Los riesgos técnicos se mantienen en [Riesgos y deuda técnica](11_riesgos_y_deuda_tecnica.md).
