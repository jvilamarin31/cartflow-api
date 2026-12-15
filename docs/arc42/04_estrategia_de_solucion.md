# 4. Estrategia de solución

Las estrategias siguientes describen la arquitectura objetivo y su relación con los objetivos de calidad. Las justificaciones y compromisos de las decisiones se desarrollan en [Decisiones arquitectónicas](09_decisiones_arquitectonicas.md).

| Estrategia | Enfoque | Objetivo principal |
| --- | --- | --- |
| Monolito modular | Una aplicación Spring Boot organizada por funcionalidades (`auth`, `user`, `product`, `cart`, `order`, `support`, `notification`) con capas internas y utilidades transversales. Los módulos se comunican mediante servicios e interfaces internos. | Mantenibilidad |
| Seguridad stateless | JWT con expiración, autoridades derivadas del rol vigente, comprobación de cuenta activa y verificada y versión de token persistente (`token_version`) para invalidar credenciales antiguas tras una desactivación. | Seguridad |
| Contrato REST | DTOs mediante records, Jakarta Validation, respuestas de error homogéneas y documentación OpenAPI. La API no expone entidades JPA directamente. | Mantenibilidad, seguridad |
| Protección contra abusos | Controles perimetrales y un limitador desacoplado de su almacenamiento. Redis es la opción distribuida preferida y la memoria local una alternativa para desarrollo o una instancia que acepte sus limitaciones. Los límites estrictos de negocio se coordinan en MariaDB. | Seguridad, escalabilidad |
| Persistencia relacional | MariaDB, Spring Data JPA, restricciones relacionales, transacciones y migraciones Flyway; Hibernate valida el esquema. | Integridad, reproducibilidad |
| Catálogo flexible | Productos con una o varias variantes, atributos dinámicos, SKU y stock por variante. Las imágenes se almacenan en R2 con metadatos relacionales. | Reutilización, mantenibilidad |
| Checkout y reservas | Creación de pedido pendiente y reserva atómica de inventario antes del pago; un pedido pendiente por cliente. El inventario disponible se calcula como stock total menos reservado. | Integridad |
| Información histórica | Copias del precio, SKU, nombre, atributos y dirección de entrega en los pedidos, independientes de posteriores cambios del catálogo o perfil. | Integridad |
| Pagos verificados e idempotentes | Wompi Web Checkout; validación de eventos y consulta de transacciones. La confirmación consume la reserva una sola vez; la incertidumbre mantiene la reserva hasta conciliación suficiente. | Confiabilidad, integridad |
| Notificaciones persistentes | Registro transaccional de notificaciones de pedidos y soporte mediante outbox, procesamiento posterior al commit y reintentos coordinados. El fallo SMTP no revierte una operación de negocio confirmada. | Confiabilidad |
| Portabilidad y escalamiento | Empaquetado Docker, configuración por entorno e instalación y estado durable compartido. Una instancia inicial, ampliable a varias sin duplicar efectos de negocio. | Portabilidad, escalabilidad |
| Calidad y operación | Pruebas unitarias y de integración con Testcontainers (MariaDB y Redis cuando corresponda); Actuator, logs sin secretos y métricas de operaciones críticas. | Mantenibilidad, recuperabilidad |

## Coordinación de operaciones críticas

Las transacciones de MariaDB protegen las modificaciones del carrito, reservas de stock, pedidos, límites estrictos de negocio y asignación de tickets. Las integraciones externas no forman parte de la transacción SQL: se emplean operaciones idempotentes, acciones compensatorias y conciliación según el proceso. Al confirmar una compra, solo se retiran del carrito los ítems originales cuya versión no haya cambiado.

Los procesos programados deben coordinar sus ejecuciones entre réplicas. Para las notificaciones se utilizan reclamos persistentes con vencimiento y reintentos; para la conciliación se requiere coordinación e idempotencia en el procesamiento. No se presupone entrega exactamente una vez por SMTP.

## Estrategia de evolución comercial

La configuración específica del comercio se separa del código base: nombre e identidad del comercio, dominios permitidos, credenciales de pago, correo y almacenamiento. Cada instalación mantiene datos aislados y sus propias credenciales. Se evita introducir una arquitectura multi-tenant o microservicios sin requisitos que lo justifiquen.

La infraestructura inicial podrá ser una plataforma gestionada o un servidor con contenedores. La selección concreta depende de las necesidades operativas, costos, disponibilidad y capacidad de recuperación del comercio; Kubernetes no es un requisito de la arquitectura.

Las responsabilidades de cada bloque se describen en [Vista de bloques de construcción](05_vista_de_componentes.md) y los mecanismos comunes en [Conceptos transversales](08_conceptos_transversales.md).
