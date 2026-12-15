# 9. Decisiones arquitectónicas

Los registros de decisión arquitectónica (ADR) explican las elecciones relevantes del diseño de CartFlow, las alternativas consideradas y sus consecuencias. La presente revisión consolida los nueve registros anteriores y añade las decisiones derivadas de la ampliación funcional y la visión comercial.

**Convención de estado:** `Aceptada` identifica una decisión de arquitectura objetivo, no una afirmación de implementación terminada. `Propuesta` identifica una elección pendiente de validación. `Sustituida` identifica una decisión histórica que ya no forma parte del diseño objetivo. Los detalles de implementación pendientes se recogen en [Conceptos transversales](08_conceptos_transversales.md) y los riesgos en la [sección 11](11_riesgos_y_deuda_tecnica.md). Se mantienen los identificadores 001–009 del registro original para facilitar la trazabilidad; la sección de antecedentes explicita los cambios de decisión. Las futuras sustituciones relevantes deberán referenciar el ADR anterior y conservar su historial en el repositorio.

## Índice de decisiones

| ID | Decisión | Estado |
| --- | --- | --- |
| [ADR-001](#adr-001) | Seguridad stateless con JWT y revocación persistente | Aceptada |
| [ADR-002](#adr-002) | Hash de contraseñas con BCrypt | Aceptada |
| [ADR-003](#adr-003) | MariaDB, JPA/Hibernate y migraciones Flyway | Aceptada |
| [ADR-004](#adr-004) | Monolito modular organizado por funcionalidades | Aceptada |
| [ADR-005](#adr-005) | DTOs, validación y contrato OpenAPI | Aceptada |
| [ADR-006](#adr-006) | Manejo centralizado de errores | Aceptada |
| [ADR-007](#adr-007) | Wompi Web Checkout hospedado | Aceptada |
| [ADR-008](#adr-008) | Carrito persistente único por cliente | Aceptada |
| [ADR-009](#adr-009) | Rate Limiting configurable y protección perimetral | Aceptada |
| [ADR-010](#adr-010) | Catálogo basado en atributos y variantes | Aceptada |
| [ADR-011](#adr-011) | Imágenes en Cloudflare R2 | Aceptada |
| [ADR-012](#adr-012) | Reservas transaccionales de inventario | Aceptada |
| [ADR-013](#adr-013) | Snapshots históricos de pedidos | Aceptada |
| [ADR-014](#adr-014) | Procesamiento idempotente de pagos y conciliación | Aceptada |
| [ADR-015](#adr-015) | Transactional Outbox para notificaciones | Aceptada |
| [ADR-016](#adr-016) | Instalación independiente por comercio | Aceptada |
| [ADR-017](#adr-017) | Despliegue portable con escalamiento horizontal | Aceptada |

<a name="adr-001"></a>
## ADR-001 — Seguridad stateless con JWT y revocación persistente

**Estado:** Aceptada. Amplía la decisión original de seguridad stateless con JWT.

**Contexto.** La API REST requiere autenticación para consumidores desacoplados, cambios de rol efectivos en la siguiente petición y bloqueo persistente de credenciales anteriores a una desactivación (HU-002, HU-029). Una cuenta reactivada no debe recuperar automáticamente sus tokens anteriores.

**Alternativas consideradas.** Sesiones HTTP almacenadas en servidor; JWT autocontenido sin consulta de cuenta; JWT con lista de revocación en Redis; JWT con versión persistida en MariaDB.

**Decisión.** Utilizar Spring Security en modo stateless y JWT firmado mediante HMAC-SHA256, con vigencia de una hora. Consultar cuenta, estado de verificación, rol y versión actuales durante la validación de solicitudes protegidas. Incorporar `token_version` persistente, que se incrementa de forma atómica al desactivar una cuenta y no retrocede al reactivarla. Los JWT sin versión compatible no se aceptan. Se comprueba propiedad de recursos en los servicios de negocio. El esquema incorpora `activation_blocked` para impedir que verificar un correo reactive una cuenta bloqueada administrativamente y `email_verification_token` para conservar resúmenes y marcas de uso/expiración; se propone contar reenvíos admitidos después del commit aunque SMTP falle. Véanse 8.1, 8.2 y 8.6.

**Consecuencias positivas.** No requiere sesiones compartidas ni listas de revocación en Redis; las réplicas consultan el mismo estado; los roles vigentes y las revocaciones se aplican sin esperar a la expiración del token.

**Compromisos.** Cada solicitud protegida necesita acceso al estado persistente de la cuenta. Se requiere migración de `user`, actualización de emisión y validación del JWT, invalidación inicial de tokens sin versión y pruebas concurrentes de cambios de estado. La consulta de cuenta no sustituye los controles transaccionales de operaciones críticas. Deben protegerse y rotarse las claves de firma.

**Referencias internas:** [8.1](08_conceptos_transversales.md#81-seguridad-y-autorización), [HU-029](../epicas-y-hu.md#hu-029).

<a name="adr-002"></a>
## ADR-002 — Hash de contraseñas con BCrypt

**Estado:** Aceptada. Conserva la decisión original.

**Contexto.** Las contraseñas no deben almacenarse en texto plano ni mediante cifrado reversible. El proyecto ya utiliza el ecosistema de Spring Security.

**Alternativas consideradas.** BCrypt, Argon2id, PBKDF2 y otros mecanismos de hashing adaptativo. No se consideran aceptables hashes rápidos sin salt ni cifrado reversible.

**Decisión.** Mantener BCrypt a través del `PasswordEncoder` de Spring Security, con factor de trabajo calibrado y validación de entrada compatible con las limitaciones del algoritmo. No registrar, exponer ni truncar silenciosamente contraseñas. El codificador queda encapsulado para permitir una transición futura a otro algoritmo si se requiere.

**Consecuencias positivas.** Integración sencilla con el stack existente, salt y costo de cálculo incorporados; se preserva compatibilidad con las credenciales existentes.

**Compromisos.** Consume CPU deliberadamente y requiere protección contra intentos masivos; se deben verificar límites de longitud en bytes y actualizar parámetros conforme a revisiones de seguridad. Argon2id podrá evaluarse si los requisitos comerciales lo justifican; cambiar de algoritmo requiere una estrategia de migración de hashes.

**Referencia:** [8.1. Seguridad y autorización](08_conceptos_transversales.md#81-seguridad-y-autorización).

<a name="adr-003"></a>
## ADR-003 — MariaDB, JPA/Hibernate y migraciones Flyway

**Estado:** Aceptada. Sustituye la gestión automática del esquema con `ddl-auto=update` del ADR original.

**Contexto.** El modelo relacional consolidado incorpora claves compuestas, CHECK, columnas generadas y restricciones de negocio que deben reproducirse en distintos entornos. La evolución comercial exige cambios controlados y auditables.

**Alternativas consideradas.** Hibernate `ddl-auto=update`; scripts SQL manuales no versionados; Flyway; Liquibase; reemplazar el motor relacional.

**Decisión.** Conservar MariaDB/InnoDB y Spring Data JPA/Hibernate, utilizando JDBC cuando se requiera. Adoptar Flyway para versionar la evolución del esquema y `spring.jpa.hibernate.ddl-auto=validate` para verificar los mapeos. Crear una migración inicial a partir del esquema consolidado adaptada a la base aprovisionada y migraciones posteriores para los cambios aprobados. Las bases existentes requieren baseline controlado tras comparar esquema y datos; no se deben ejecutar simultáneamente dos mecanismos independientes de creación/modificación de tablas.

**Consecuencias positivas.** Despliegues reproducibles, restricciones explícitas en SQL, mayor control sobre cambios y compatibilidad entre entornos.

**Compromisos.** Se deben mantener migraciones y entidades alineadas, preparar respaldos, verificar compatibilidad de versiones y probar recuperación. `validate` no verifica por sí solo todas las invariantes ni evita migraciones destructivas. La introducción de Flyway exige revisar el estado efectivo de las bases existentes.

**Referencias:** [8.4. Modelo de datos y persistencia](08_conceptos_transversales.md#84-modelo-de-datos-y-persistencia), [Spring Boot: inicialización de base de datos](https://docs.spring.io/spring-boot/how-to/data-initialization.html).

<a name="adr-004"></a>
## ADR-004 — Monolito modular organizado por funcionalidades

**Estado:** Aceptada. Amplía la organización por features original.

**Contexto.** CartFlow contiene dominios relacionados (identidad, catálogo, carrito, pedidos, soporte) y operaciones transaccionales que abarcan varios de ellos. Se requiere una estructura mantenible por un equipo pequeño y reutilizable comercialmente.

**Alternativas consideradas.** Paquetes globales por capa técnica; monolito modular por funcionalidades; microservicios desplegables por separado.

**Decisión.** Una aplicación Spring Boot con paquetes por funcionalidad (`auth`, `user`, `product`, `cart`, `order`, `support`, `notification`) y capas internas según necesidad. Seguridad de la API y Notificaciones son responsabilidades transversales; `common` agrupa infraestructura/utilidades. Los módulos colaboran mediante contratos o servicios internos, no HTTP, y se evitan dependencias circulares y accesos indiscriminados a repositorios ajenos. Las consultas cruzadas, incluida la consulta de pedido pendiente desde Carrito, se diseñan mediante contratos de lectura sin ciclos entre implementaciones.

**Consecuencias positivas.** Cohesión por negocio, despliegue sencillo, coordinación de transacciones locales, menor costo operativo y posibilidad de replicar la aplicación completa.

**Compromisos.** Los módulos comparten proceso y almacén relacional; no escalan de forma independiente ni aíslan automáticamente fallos. Los límites deben mantenerse mediante convenciones, interfaces y pruebas, no solo mediante nombres de paquetes. Una futura extracción de servicios exige justificarla y rediseñar transacciones y comunicación.

**Referencia:** [Vista de bloques de construcción](05_vista_de_componentes.md).

<a name="adr-005"></a>
## ADR-005 — DTOs, validación y contrato OpenAPI

**Estado:** Aceptada. Amplía la decisión original de DTOs como records y Bean Validation.

**Contexto.** El frontend y las futuras personalizaciones necesitan un contrato HTTP/JSON comprensible y estable, desacoplado de los cambios del esquema.

**Alternativas consideradas.** Exponer directamente entidades JPA; DTOs sin documentación formal; DTOs documentados mediante OpenAPI.

**Decisión.** Usar DTOs dedicados, preferentemente `record` cuando corresponda, Jakarta Validation para entrada y validaciones de negocio en servicios. Documentar mediante OpenAPI los esquemas, operaciones, seguridad, códigos de respuesta, filtros y paginación. Los detalles del contrato se sincronizan con las HU; se elige una herramienta compatible con las versiones del stack al implementarla.

**Consecuencias positivas.** Se evita exponer persistencia, credenciales y campos internos; se facilita integración, pruebas y reutilización del backend con diferentes frontends.

**Compromisos.** Aumenta el código de transformación y se requiere mantener alineados DTOs, documentación y pruebas. La documentación interactiva debe protegerse o limitarse en producción. Las reglas de negocio y autorización no se delegan al esquema OpenAPI ni a Bean Validation.

**Referencia:** [8.3. Contrato REST, validación y tratamiento de errores](08_conceptos_transversales.md#83-contrato-rest-validación-y-tratamiento-de-errores).

<a name="adr-006"></a>
## ADR-006 — Manejo centralizado de errores

**Estado:** Aceptada. Conserva y amplía la decisión original.

**Contexto.** La API debe devolver errores coherentes y evitar que excepciones internas revelen información sensible. Las HU especifican códigos para diferentes situaciones de negocio y seguridad.

**Alternativas consideradas.** Capturar errores individualmente en controladores; manejo centralizado de excepciones MVC; manejo centralizado complementado con manejadores de seguridad.

**Decisión.** Mantener `CartflowException`, `GlobalExceptionHandler` mediante `@RestControllerAdvice` y `ErrorResponse` como mecanismo conceptual de errores de negocio y validación, junto con manejadores equivalentes para la cadena de filtros de Spring Security. Clasificar los errores por semántica HTTP y sanitizar fallos de dependencias; devolver `429` por límites y no confundirlos con indisponibilidad temporal (`503`).

**Consecuencias positivas.** Respuestas uniformes, menor repetición de código, contratos verificables y menor exposición de detalles internos.

**Compromisos.** Los manejadores deben cubrir errores de distintos niveles; se requiere conservar información útil para el operador mediante logs sanitizados y correlación. Los códigos específicos de cada HU prevalecen sobre convenciones generales.

**Referencia:** [8.3](08_conceptos_transversales.md#83-contrato-rest-validación-y-tratamiento-de-errores).

<a name="adr-007"></a>
## ADR-007 — Wompi Web Checkout hospedado

**Estado:** Aceptada. Sustituye Stripe Checkout del ADR original.

**Contexto.** El alcance inicial opera en COP y requiere una pasarela integrada para el mercado colombiano, sin que CartFlow reciba ni almacene datos sensibles de tarjetas.

**Alternativas consideradas.** Mantener Stripe Checkout; integrar una pasarela mediante captura directa de datos de pago; utilizar Wompi Web Checkout hospedado.

**Decisión.** Utilizar Wompi Colombia Web Checkout. El backend crea previamente un pedido con reserva, calcula el importe exacto y genera parámetros firmados; el cliente completa el pago en la pasarela. El estado económico se obtiene mediante eventos autenticados y verificación de transacciones en la API de Wompi, no mediante el retorno del navegador. Separar Sandbox y producción. No crear una sesión Stripe ni utilizar su SDK como parte del diseño objetivo.

**Consecuencias positivas.** Ajuste al dominio inicial en COP, integración con métodos del proveedor, menor exposición a datos de tarjeta y responsabilidades de pago más acotadas.

**Compromisos.** Dependencia del comportamiento, disponibilidad y condiciones comerciales de Wompi. Se requiere comprobar en Sandbox expiración, reintentos y eventos, así como habilitar credenciales productivas propias de cada comercio. Delegar la captura de tarjetas reduce exposición pero no elimina obligaciones de seguridad ni cumplimiento aplicables.

**Referencias:** [HU-013](../epicas-y-hu.md#hu-013), [ADR-012](#adr-012), [ADR-014](#adr-014), [Wompi Web Checkout](https://docs.wompi.co/docs/colombia/widget-checkout-web/).

<a name="adr-008"></a>
## ADR-008 — Carrito persistente único por cliente

**Estado:** Aceptada. Actualiza la decisión original de un carrito activo y unicidad por producto.

**Contexto.** Un cliente necesita mantener su selección entre sesiones y poder modificarla mientras existe un pedido pendiente. Un producto puede tener múltiples variantes seleccionables.

**Alternativas consideradas.** Carrito en memoria o Redis; carritos históricos con estados; un carrito persistente por usuario con ítems únicos por variante.

**Decisión.** Usar MariaDB con una fila `cart` por cliente (clave única `user_id`), creación perezosa al añadir el primer ítem exitosamente y conservación de la fila al vaciarla. `cart_item` es único por `(cart_id, variant_id)`; la cantidad y su `version` permiten modificaciones concurrentes coordinadas y limpieza selectiva después del pago. Los precios son vigentes, no snapshots del carrito. No se reserva inventario ni se crean pedidos al editarlo.

**Consecuencias positivas.** Estado durable compartido entre réplicas, ausencia de duplicados de variante, operación simple y conservación de cambios efectuados después de iniciar checkout.

**Compromisos.** Se requieren bloqueos/coordinación por usuario y carrito para no perder incrementos concurrentes, y revalidación comercial en checkout. Las selecciones de carrito no garantizan disponibilidad futura. No existe historial de carritos; los pedidos proporcionan el historial comercial.

**Referencias:** [HU-009](../epicas-y-hu.md#hu-009), [HU-012](../epicas-y-hu.md#hu-012), [ADR-012](#adr-012).

<a name="adr-009"></a>
## ADR-009 — Rate Limiting configurable y protección perimetral

**Estado:** Aceptada. Actualiza la decisión original de Redis como infraestructura obligatoria.

**Contexto.** Login, registro y reenvío requieren protección contra abuso. El producto puede operar con una o varias instancias y con distintas restricciones de infraestructura. Los límites estrictos de negocio deben mantenerse pese a reinicios o pérdida de contadores.

**Alternativas consideradas.** Memoria local JVM; contadores relacionales para todo el tráfico; Redis compartido; limitación exclusivamente en proxy/WAF; combinación de controles perimetrales y de aplicación.

**Decisión.** Adoptar controles perimetrales y un contrato interno de Rate Limiting con proveedor configurable. Redis es la opción preferida en producción y el proveedor compartido para límites distribuidos de CartFlow; la memoria local es válida en desarrollo o instalaciones de una instancia que acepten sus limitaciones. No se almacenan carritos, inventario, pedidos o sesiones en Redis. Los límites estrictos (tres tickets exitosos por hora, un pedido pendiente y límite de reenvío durable) se coordinan en MariaDB. La limitación combina IP confiable y cuenta según operación. La política propuesta ante fallo del proveedor en endpoints que lo requieren es rechazo temporal `503`, sin cambio silencioso a memoria local; los detalles se validan con pruebas. La biblioteca y umbrales no definidos por las HU quedan pendientes de selección.

**Consecuencias positivas.** Defensa en profundidad, contadores coherentes entre réplicas y flexibilidad de costo sin acoplar el negocio a Redis. No requiere un API Gateway dedicado ni registrar cada intento de login en MariaDB.

**Compromisos.** Redis añade costos operativos y una dependencia de disponibilidad; la opción local pierde contadores al reiniciar y multiplica límites entre instancias. Se necesitan actualizaciones atómicas con expiración, manejo de claves, confianza explícita en proxies y prevención de bloqueo abusivo de cuentas. El control durable del límite de reenvío utiliza `email_verification_token`, coordinado por cuenta; exige retención de evidencia y pruebas de concurrencia y recuperación SMTP. La indisponibilidad del limitador puede impedir temporalmente el login; no se presenta como protección completa de DDoS.

**Referencias:** [8.2. Protección contra abusos](08_conceptos_transversales.md#82-protección-contra-abusos-y-rate-limiting), [HU-018](../epicas-y-hu.md#hu-018), [HU-021](../epicas-y-hu.md#hu-021), [Redis: rate limiter](https://redis.io/docs/latest/develop/use-cases/rate-limiter/).

<a name="adr-010"></a>
## ADR-010 — Catálogo basado en atributos y variantes

**Estado:** Aceptada.

**Contexto.** El código base debe adaptarse a distintos comercios y productos con características diferentes, sin introducir una columna por cada atributo (talla, color u otros).

**Alternativas consideradas.** Precio/stock directamente en producto; columnas fijas por tipo de atributo; datos JSON sin integridad relacional; modelo relacional de producto, atributos, valores y variantes.

**Decisión.** Una categoría por producto y una o más variantes, incluso para productos simples (variante sin atributos). Precio, SKU único e inmutable, stock y reservas pertenecen a `product_variant`. Los atributos permitidos se configuran por producto y cada variante selecciona exactamente un valor de cada atributo; `combination_key` canónica identifica una combinación única dentro del producto. Las FK compuestas impiden asociaciones incompatibles. La desactivación de atributos/valores impide nuevas asignaciones según las HU, sin invalidar automáticamente variantes existentes.

**Consecuencias positivas.** Catálogo adaptable sin migraciones por cada nueva característica; inventario y precios precisos por unidad comercial y consistencia de asociaciones.

**Compromisos.** Consultas, validaciones y creación más complejas; la integridad del conjunto completo de atributos exige validación de servicio además del DDL. Se deben respetar los límites y reglas de modificación del catálogo. No se implementa un motor genérico de filtros dinámicos ni subcategorías fuera de alcance.

**Referencias:** [Épica 2](../epicas-y-hu.md#epica-2), [8.4. Modelo de datos](08_conceptos_transversales.md#84-modelo-de-datos-y-persistencia).

<a name="adr-011"></a>
## ADR-011 — Imágenes en Cloudflare R2

**Estado:** Aceptada.

**Contexto.** Las imágenes de productos pueden ser compartidas entre variantes; deben permanecer disponibles entre reinicios y réplicas sin cargar el almacenamiento relacional con los binarios.

**Alternativas consideradas.** BLOB en MariaDB; archivos en disco local; almacenamiento externo de objetos compatible con S3.

**Decisión.** Utilizar Cloudflare R2 para objetos y MariaDB para metadatos, orden y asociaciones. Las imágenes generales pertenecen al producto y las específicas pueden asociarse a varias variantes del mismo producto. Aplicar límites y formatos de HU-045. Coordinar cargas, bajas y metadatos con transacciones locales y compensaciones; no se presume atomicidad distribuida entre R2 y MariaDB. Las URLs de entrega y credenciales se externalizan por comercio y entorno.

**Consecuencias positivas.** Almacenamiento independiente de instancias, catálogo flexible, separación de binarios y datos de negocio y posibilidad de entrega eficiente de imágenes.

**Compromisos.** Introduce costo y dependencia externa; una operación interrumpida puede generar objetos huérfanos. Es necesario diseñar limpieza persistente, políticas de acceso/retención, backups o recuperación de objetos y validar el tipo real del archivo. Una URL pública puede seguir accesible aunque el producto deje de mostrarse en la API.

**Referencias:** [HU-045](../epicas-y-hu.md#hu-045), [HU-056](../epicas-y-hu.md#hu-056), [8.7. Almacenamiento](08_conceptos_transversales.md#87-almacenamiento-y-ciclo-de-vida-de-imágenes).

<a name="adr-012"></a>
## ADR-012 — Reservas transaccionales de inventario

**Estado:** Aceptada.

**Contexto.** El pago ocurre fuera de la aplicación y puede permanecer pendiente. Dos clientes pueden intentar adquirir simultáneamente una variante con stock limitado; descontar solo después del pago puede producir una sobreventa.

**Alternativas consideradas.** Descontar al confirmar sin reserva; reservar al agregar al carrito; reserva temporal en Redis; reserva relacional al crear el pedido.

**Decisión.** Reservar en MariaDB al crear el pedido `PENDING_PAYMENT` y no durante la gestión del carrito. La disponibilidad es `stock - reserved_stock`; validar cantidades y estado dentro de la transacción y coordinar variantes en orden estable. El pedido y sus ítems definen las cantidades reservadas; `reservation_status` controla la reserva. Consumir ambas cantidades al confirmar, o liberar solo la reserva cuando exista evidencia suficiente de finalización sin pago. Un pedido pendiente por usuario, garantizado por restricción única sobre columna generada. No liberar automáticamente al expirar los 30 minutos de inicio de pago ni tras el primer rechazo de una transacción.

**Consecuencias positivas.** Evita sobreventas, preserva la consistencia bajo concurrencia y mantiene las reservas ante reinicios, sin almacén adicional.

**Compromisos.** Puede retener existencias ante incertidumbre del proveedor; requiere conciliación, alertas y revisión administrativa. Las operaciones administrativas de stock y checkout deben respetar los mismos invariantes. Se necesitan pruebas concurrentes en MariaDB y control de deadlocks. No constituye un sistema logístico de reserva de almacenes múltiples.

**Referencias:** [HU-013](../epicas-y-hu.md#hu-013), [HU-015](../epicas-y-hu.md#hu-015), [ADR-014](#adr-014).

<a name="adr-013"></a>
## ADR-013 — Snapshots históricos de pedidos

**Estado:** Aceptada.

**Contexto.** El catálogo, perfil y direcciones pueden cambiar después de una compra. El cliente y el administrador deben poder consultar el pedido tal como fue creado, sin que las modificaciones posteriores alteren sus condiciones económicas o de entrega.

**Alternativas consideradas.** Consultar siempre entidades vigentes; mantener historiales de versiones completas del catálogo y usuarios; copiar los datos necesarios al pedido.

**Decisión.** Conservar snapshots en `order`, `order_item` y `order_address`: correo, importe y moneda, nombre de producto, SKU, atributos, cantidad y precio unitario, dirección de entrega. Los identificadores/versiones de ítems originales permiten retirar únicamente selecciones no modificadas del carrito. Los ítems del pedido conservan su referencia de variante, pero su representación histórica no depende de los atributos ni precios vigentes.

**Consecuencias positivas.** Historial económico y de entrega estable, consultas simples y conservación de cambios posteriores del carrito.

**Compromisos.** Duplica datos y requiere definir límites de retención y privacidad para información personal histórica. La aplicación debe generar los snapshots a partir de datos autorizados y vigentes dentro de la coordinación de checkout; no acepta los importes del cliente como autoridad. No se conserva imagen histórica en el esquema actual.

**Referencias:** [HU-013](../epicas-y-hu.md#hu-013), [HU-014](../epicas-y-hu.md#hu-014), [HU-058](../epicas-y-hu.md#hu-058).

<a name="adr-014"></a>
## ADR-014 — Procesamiento idempotente de pagos y conciliación

**Estado:** Aceptada.

**Contexto.** Los webhooks pueden llegar repetidos, simultáneamente, fuera de orden o no llegar a tiempo. Una referencia comercial puede tener múltiples transacciones, incluidas aprobaciones tardías o duplicadas.

**Alternativas consideradas.** Confiar en la redirección del cliente; procesar cada webhook como una operación nueva; aceptar solo una transacción por pedido; verificar el proveedor y coordinar efectos idempotentes con conciliación.

**Decisión.** Validar checksum, estructura y ambiente de los eventos Wompi, consultar transacción por ID externo y comprobar referencia, importe, moneda, estado e integración. Persistir cada transacción con clave única `(provider, environment, provider_transaction_id)`. Confirmar como máximo una transacción por pedido mediante restricción de confirmación, bloqueos y estado de reserva. Registrar incidencias deduplicadas para discrepancias, referencia desconocida, segunda aprobación, aprobación tardía o anulación posterior. Conciliación programada y administrativa reutilizan la lógica idempotente. No se reconoce un evento antes de persistir el resultado o incidencia; se responde `5xx` en fallos temporales.

**Consecuencias positivas.** Evita duplicar efectos económicos e inventario; permite reconciliar pagos inciertos y preservar evidencia operativa.

**Compromisos.** Mayor complejidad de estados y recuperación; depende de la evidencia del proveedor, no de presunciones sobre una referencia. Se necesita comprobar comportamiento Sandbox ante expiración/reintentos y definir recuperación de checkout perdido y conciliación sin ID conocido. No se asume API de búsqueda por referencia ni se introducen reembolsos automáticos en el alcance actual.

**Referencias:** [HU-014](../epicas-y-hu.md#hu-014), [HU-015](../epicas-y-hu.md#hu-015), [HU-061](../epicas-y-hu.md#hu-061), [Wompi Eventos](https://docs.wompi.co/docs/colombia/eventos/).

<a name="adr-015"></a>
## ADR-015 — Transactional Outbox para notificaciones

**Estado:** Aceptada.

**Contexto.** Las confirmaciones de compra y los eventos de soporte deben persistirse aunque el proveedor de correo falle. La aplicación podrá ejecutar varias réplicas, que deben coordinar el procesamiento de trabajos pendientes.

**Alternativas consideradas.** Enviar SMTP dentro de la transacción; enviar después del commit sin persistir el trabajo; broker de mensajería dedicado; outbox relacional con trabajador programado.

**Decisión.** Usar la tabla `notification` como outbox para eventos de pedidos y soporte, con inserción atómica junto al cambio de negocio, `event_key` única, estado e intentos. Procesar después del commit con reclamos persistentes (`claim_token`, `lease_expires_at`), reintentos y actualización final condicionada al reclamo vigente. No usar Redis como cola ni introducir un broker inicialmente. El módulo Notificaciones centraliza SMTP; los correos de registro/verificación conservan su flujo específico y necesitan una política de recuperación separada.

**Consecuencias positivas.** Evita perder la intención de notificar tras confirmar el negocio; permite reintentos y recuperación tras caída de una instancia, utilizando la base existente.

**Compromisos.** Añade procesamiento periódico, tablas e índices de trabajo y necesidad de monitorizar `FAILED`. La entrega SMTP exactamente una vez no es garantizable con el mecanismo; pueden existir duplicados. Deben definirse backoff, máximo de intentos, reclamos, retención y contenido histórico de los mensajes cuando aplique.

**Referencias:** [HU-020](../epicas-y-hu.md#hu-020), [Épica 5](../epicas-y-hu.md#epica-5), [8.6. Notificaciones transaccionales](08_conceptos_transversales.md#86-notificaciones-transaccionales).

<a name="adr-016"></a>
## ADR-016 — Instalación independiente por comercio

**Estado:** Aceptada.

**Contexto.** CartFlow se desarrolla inicialmente como proyecto académico y de portafolio, con intención de reutilizar el mismo producto para distintos comercios reales. El alcance actual no contiene administración de tenants ni datos asociados a varias tiendas dentro de una instalación.

**Alternativas consideradas.** Código y fork independiente por cliente; una plataforma multi-tenant compartida; un código base con instalaciones independientes configurables.

**Decisión.** Una instalación lógica por comercio, con datos, credenciales y configuración aislados, reutilizando el código base. Externalizar identidad del negocio, dominios, configuración de pago, correo y almacenamiento. No incorporar `tenant_id` al esquema actual. Si se ofrece como servicio gestionado por suscripción, podrá operar con instancias dedicadas sin que eso implique multi-tenancy.

**Consecuencias positivas.** Aislamiento de datos más sencillo, adaptación por configuración y posibilidad de reutilizar correcciones y versiones sin mantener forks divergentes.

**Compromisos.** Multiplica tareas operativas, migraciones, respaldos y costos por instalación; las personalizaciones requieren disciplina para evitar divergencias del código. La facturación, logística, cumplimiento normativo y requisitos de cada negocio deberán revisarse antes de una operación comercial. Una plataforma multi-tenant requerirá una decisión y diseño separados.

**Referencias:** [Introducción y objetivos](01_introduccion_y_objetivos.md), [Vista de despliegue](07_vista_de_despliegue.md).

<a name="adr-017"></a>
## ADR-017 — Despliegue portable con escalamiento horizontal

**Estado:** Aceptada. La plataforma concreta de alojamiento continúa abierta.

**Contexto.** El producto debe poder comenzar con una operación de bajo costo y crecer cuando se justifique por demanda o disponibilidad. No existen todavía requisitos cuantificados de infraestructura ni proveedor contratado.

**Alternativas consideradas.** Desplegar exclusivamente en un VPS; depender de una PaaS específica; exigir Kubernetes desde el inicio; empaquetar una aplicación portable y seleccionar infraestructura según necesidades.

**Decisión.** Empaquetar el monolito como imagen Docker, utilizar Docker Compose para infraestructura local y comenzar con una instancia comercial. Diseñar las réplicas para compartir MariaDB, configuración de seguridad y Redis cuando se utiliza limitación distribuida; coordinar procesos programados y migraciones. Preferir evaluar una PaaS compatible para la primera instalación comercial, con VPS y Kubernetes como alternativas. Exigir HTTPS, servicios internos no expuestos directamente, gestión externa de secretos, backups verificables, salud y operación documentada. Adoptar Actuator y logging básico, pruebas reproducibles con Testcontainers y un contrato OpenAPI; no introducir Istio, Kubernetes, broker ni una plataforma completa de métricas como requisitos iniciales.

**Consecuencias positivas.** Portabilidad, despliegue simple inicial y escalamiento sin rediseñar módulos ni recurrir a microservicios. Se aprovecha infraestructura existente y se facilita una transición a operación comercial.

**Compromisos.** Una sola instancia no proporciona redundancia; varias réplicas no garantizan alta disponibilidad sin considerar almacenes, red y recuperación. Se requiere evaluar soporte real de MariaDB, Redis, almacenamiento, costos, procesos en segundo plano y backups. Se dimensionan recursos y pools de conexiones por réplica. Los SLO, RPO/RTO, alertas y runbooks se concretan con el comercio y la plataforma.

**Referencias:** [Vista de despliegue](07_vista_de_despliegue.md), [8.10–8.12. Procesos, observabilidad y pruebas](08_conceptos_transversales.md#810-procesos-programados-y-escalamiento).

## Antecedentes de decisiones sustituidas o ampliadas

El registro original se conserva mediante el historial de Git; esta tabla permite interpretar referencias antiguas sin confundirlas con decisiones vigentes. Los ADR actuales mantienen su numeración para no romper referencias previas a la lista de nueve decisiones.

| Registro anterior | Estado del enfoque anterior | Diseño vigente |
| --- | --- | --- |
| ADR-001: JWT sin versión persistente explícita | Ampliada | JWT con `token_version` y rol/estado vigentes. |
| ADR-003: JPA/Hibernate con `ddl-auto=update` | Sustituida | Flyway + `ddl-auto=validate`. |
| ADR-004: organización por features | Ampliada | Monolito modular y contratos internos. |
| ADR-005: DTOs y Bean Validation | Ampliada | Contrato documentado mediante OpenAPI. |
| ADR-006: excepciones MVC centralizadas | Ampliada | Manejo coherente también en la cadena de seguridad. |
| ADR-007: Stripe Checkout | Sustituida | Wompi Web Checkout. |
| ADR-008: un carrito activo y unicidad por producto | Sustituida | Un carrito persistente y unicidad por variante. |
| ADR-009: Redis obligatorio para contadores de tráfico | Sustituida | Redis preferido y proveedor local configurable, controles perimetrales y límites estrictos en MariaDB. |

## Decisiones de implementación aún abiertas

| Tema | Criterio para decidir |
| --- | --- |
| Implementación concreta del limitador | Compatibilidad de biblioteca, algoritmo, atomicidad, concurrencia y recuperación; umbrales de abuso no establecidos por las HU. |
| Implementación de verificación y reenvíos | Aplicar el historial definido en el esquema, validar cuota, política de fallos SMTP y retención compatible con HU-017; migrar bases existentes sin afirmar que se puede recuperar evidencia histórica perdida. |
| Conciliación y recuperación de checkout | Validación de Wompi Sandbox, evidencia económica suficiente, recuperación de respuesta perdida y coordinación de tareas. |
| Compensación R2 y notificaciones | Mecanismo de limpieza persistente, retención, tiempos de espera, reintentos y recuperación de fallos. |
| Proveedor y operación | Requisitos comerciales, soporte del stack, costo total, privacidad, backups, RPO/RTO y disponibilidad. |

Estas cuestiones no son decisiones ya implementadas ni justificaciones para relajar los criterios de aceptación. Si cambian el alcance funcional, deben actualizarse explícitamente las HU. Si implican un cambio arquitectónico relevante, se documentará un ADR nuevo con sus consecuencias y referencias al anterior.
