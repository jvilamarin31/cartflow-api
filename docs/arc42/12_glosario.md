# 12. Glosario

Términos del dominio y de la arquitectura objetivo, ordenados alfabéticamente. Las referencias apuntan a las secciones donde se desarrollan sus reglas; no sustituyen las historias de usuario ni el esquema SQL.

| Término | Definición en CartFlow | Referencia |
| --- | --- | --- |
| Actuator | Módulo de Spring Boot previsto para exponer comprobaciones de salud y métricas operativas con acceso controlado. | [8](08_conceptos_transversales.md) |
| ADMIN | Rol de cuenta que autoriza operaciones administrativas sobre usuarios, catálogo, inventario, pedidos, incidencias y soporte, según las HU. | [3](03_contexto_y_alcance.md) |
| ADR (Architectural Decision Record) | Registro del contexto, alternativas, decisión y consecuencias de una elección arquitectónica. | [9](09_decisiones_arquitectonicas.md) |
| API REST | Interfaz HTTP/JSON mediante la que los consumidores acceden a los recursos y operaciones del backend. | [3](03_contexto_y_alcance.md) |
| arc42 | Plantilla de documentación arquitectónica organizada en doce secciones. | [Resumen](00_resumen.md) |
| Atributo | Característica configurable de un producto, como color o talla, cuyos valores permiten distinguir variantes. | [8](08_conceptos_transversales.md) |
| Auditoría | Registro de fechas y, donde corresponde, responsables de creación o modificación. No equivale a un historial completo de todos los cambios. | [8](08_conceptos_transversales.md) |
| Autenticación | Comprobación de identidad de una cuenta o de una credencial presentada en una solicitud. | [8](08_conceptos_transversales.md) |
| Autorización | Determinación de las operaciones permitidas según rol, estado de cuenta y reglas de propiedad y negocio. | [8](08_conceptos_transversales.md) |
| Backoff | Estrategia de espaciar reintentos para evitar saturar una dependencia que está fallando. Los intervalos concretos quedan por definir. | [8](08_conceptos_transversales.md) |
| Backup | Copia de seguridad que permite recuperar datos; su utilidad debe comprobarse mediante restauraciones. | [7](07_vista_de_despliegue.md) |
| Balanceador de carga | Elemento de infraestructura que distribuye solicitudes entre réplicas de la API. | [7](07_vista_de_despliegue.md) |
| BCrypt | Algoritmo de hash de contraseñas con salt y costo configurable; no es cifrado reversible. | [8](08_conceptos_transversales.md) |
| Bloqueo administrativo (`activation_blocked`) | Marca interna que impide que la verificación de correo active una cuenta deshabilitada administrativamente. | [8](08_conceptos_transversales.md) |
| Bean Validation / Jakarta Validation | Validación declarativa de datos de entrada mediante restricciones, complementada por reglas de negocio en los servicios. | [8](08_conceptos_transversales.md) |
| Bloqueo transaccional | Mecanismo de coordinación de operaciones concurrentes en MariaDB para proteger invariantes como inventario y asignaciones. | [8](08_conceptos_transversales.md) |
| Bucket4j | Biblioteca Java candidata para implementar limitación de peticiones; su adopción concreta no está decidida. | [8](08_conceptos_transversales.md) |
| C4 | Modelo de visualización arquitectónica. CartFlow utiliza contexto, contenedores y componentes. | [5](05_vista_de_componentes.md) |
| Carrito (`cart`) | Selección persistente única por cliente; puede estar vacía y no reserva inventario. | [5](05_vista_de_componentes.md) |
| Checkout | Proceso que valida carrito y dirección, crea un pedido pendiente y reserva inventario antes de dirigir al cliente al pago hospedado. | [6](06_vista_de_tiempo_de_ejecucion.md) |
| Claim de JWT | Dato incluido en un token firmado. Las autoridades de acceso se obtienen del rol vigente en MariaDB, no de una claim de rol antigua. | [8](08_conceptos_transversales.md) |
| `claim_token` | Identificador de reclamo de un trabajo de notificación que permite reconocer al procesador autorizado durante su concesión temporal. | [8](08_conceptos_transversales.md) |
| Cliente (USER) | Cuenta con rol `USER` que puede gestionar sus recursos propios, carrito, compras y soporte conforme a las reglas de acceso. | [3](03_contexto_y_alcance.md) |
| Cloudflare R2 | Servicio de almacenamiento de objetos compatible con API S3 para imágenes del catálogo. | [8](08_conceptos_transversales.md) |
| Combinación de variante | Conjunto de valores de atributos de una variante. `combination_key` representa canónicamente esos valores para garantizar unicidad dentro del producto. | [8](08_conceptos_transversales.md) |
| `common` | Paquete de infraestructura y utilidades compartidas, incluida configuración, seguridad, errores y abstracción del limitador; no es otro módulo funcional del negocio. | [5](05_vista_de_componentes.md) |
| Compensación | Acción correctiva ante un fallo entre sistemas sin transacción compartida, por ejemplo limpiar un objeto R2 cuya persistencia de metadatos falló. | [8](08_conceptos_transversales.md) |
| Componente | Unidad lógica de responsabilidad dentro de la API REST; no implica un proceso desplegable independiente. | [5](05_vista_de_componentes.md) |
| Conciliación de pagos | Comprobación de estados y evidencia de transacciones con Wompi para resolver resultados inciertos o discrepancias sin aplicar efectos económicos incorrectos. | [6](06_vista_de_tiempo_de_ejecucion.md) |
| Contenedor C4 | Aplicación o almacén de datos ejecutable dentro de un sistema; no debe confundirse con un contenedor Docker. | [5](05_vista_de_componentes.md) |
| COP | Código de moneda del peso colombiano, única moneda del alcance inicial. | [2](02_restricciones.md) |
| CORS | Política del navegador y servidor que controla solicitudes desde otros orígenes; se configura por instalación y entorno. No sustituye autorización. | [8](08_conceptos_transversales.md) |
| DDL / `ddl-auto` | DDL define estructuras de base de datos. En el diseño objetivo, Flyway modifica el esquema y Hibernate usa `validate` para validar sus mapeos. | [9](09_decisiones_arquitectonicas.md) |
| Dirección histórica (`order_address`) | Copia de los datos de entrega del pedido, independiente de cambios o eliminación de la dirección del perfil. | [8](08_conceptos_transversales.md) |
| Docker / Docker Compose | Empaquetado de aplicaciones en imágenes de contenedor y configuración reproducible de servicios, respectivamente. | [7](07_vista_de_despliegue.md) |
| DTO (Data Transfer Object) | Objeto de entrada o salida del contrato REST, separado de las entidades JPA; se emplean records según el diseño adoptado. | [4](04_estrategia_de_solucion.md) |
| Email Service | Proveedor SMTP externo configurable; los correos de pruebas y producción se mantienen separados. | [3](03_contexto_y_alcance.md) |
| Épica | Agrupación de historias de usuario que comparten un objetivo funcional. | [Requisitos](../epicas-y-hu.md) |
| ErrorResponse | Representación uniforme de errores HTTP prevista para el contrato REST, incluida la integración con los errores de seguridad. | [8](08_conceptos_transversales.md) |
| Escalamiento horizontal | Aumento del número de réplicas de la misma aplicación, compartiendo los servicios y la configuración necesarios. | [7](07_vista_de_despliegue.md) |
| Estado de pedido | Ciclo económico del pedido: `PENDING_PAYMENT`, `PAID`, `PAYMENT_FAILED`, `EXPIRED` o `CANCELLED`; distinto del estado de cada transacción de Wompi. | [6](06_vista_de_tiempo_de_ejecucion.md) |
| Flyway | Herramienta de migraciones versionadas de base de datos; su línea base y adopción efectiva están pendientes. | [9](09_decisiones_arquitectonicas.md) |
| GlobalExceptionHandler | Mecanismo centralizado de tratamiento de excepciones MVC; los errores de seguridad requieren además su tratamiento en la cadena de filtros. | [8](08_conceptos_transversales.md) |
| Health check | Comprobación de salud de una aplicación o dependencia. Readiness determina si una instancia puede recibir tráfico y liveness si requiere reinicio. | [7](07_vista_de_despliegue.md) |
| HU (Historia de Usuario) | Requisito funcional identificado como `HU-XXX`, con criterios de aceptación. El alcance consolidado abarca HU-001 a HU-064. | [Requisitos](../epicas-y-hu.md) |
| Idempotencia | Propiedad por la que repetir una operación identificada no vuelve a aplicar sus efectos de negocio; esencial al procesar pagos y trabajos recuperables. | [8](08_conceptos_transversales.md) |
| Incidencia de pago (`payment_incident`) | Registro de una discrepancia o resultado económico que requiere investigación y resolución con evidencia. | [6](06_vista_de_tiempo_de_ejecucion.md) |
| Instalación independiente por comercio | Modelo de reutilización del mismo código base con datos y configuración aislados para cada negocio; no equivale a una plataforma multi-tenant. | [7](07_vista_de_despliegue.md) |
| Ítem de carrito (`cart_item`) | Selección de una variante y su cantidad, única por carrito y variante. La versión permite identificar cambios posteriores al inicio del checkout. | [8](08_conceptos_transversales.md) |
| JPA / Hibernate | Estándar de persistencia Java y su implementación ORM utilizada para mapear entidades a MariaDB. | [4](04_estrategia_de_solucion.md) |
| JWT (JSON Web Token) | Credencial firmada HMAC-SHA256 con vigencia de una hora y versión de token en el diseño objetivo. No es un contenedor de sesión ni debe incluir secretos. | [8](08_conceptos_transversales.md) |
| Kubernetes | Plataforma de orquestación de contenedores considerada como alternativa futura de despliegue, no requisito del producto. | [7](07_vista_de_despliegue.md) |
| Lease (`lease_expires_at`) | Concesión temporal de procesamiento de un trabajo, cuya expiración permite recuperar reclamos abandonados. | [8](08_conceptos_transversales.md) |
| MariaDB | Motor relacional y fuente de verdad de los datos persistentes de negocio. | [2](02_restricciones.md) |
| Mermaid | Lenguaje textual de diagramas utilizado en secuencias, despliegue y modelo entidad-relación de esta documentación. | [8](08_conceptos_transversales.md) |
| Monolito modular | Una aplicación desplegable con módulos funcionales cohesionados y dependencias internas explícitas. | [4](04_estrategia_de_solucion.md) |
| MoSCoW | Priorización de requisitos mediante Must, Should, Could y Won't. | [Requisitos](../epicas-y-hu.md) |
| Multi-tenant | Modelo en que una plataforma sirve a varios comercios con aislamiento lógico explícito; fuera del alcance inicial. | [9](09_decisiones_arquitectonicas.md) |
| Notificación (`notification`) | Registro persistente de un evento de correo de pedidos o soporte que permite procesar y reintentar el envío. | [8](08_conceptos_transversales.md) |
| Observabilidad | Capacidad de comprender el comportamiento y fallos de la aplicación mediante registros, métricas y señales de salud. | [8](08_conceptos_transversales.md) |
| OpenAPI | Especificación del contrato HTTP de la API, que debe mantenerse alineada con sus operaciones y respuestas. | [8](08_conceptos_transversales.md) |
| PaaS (Platform as a Service) | Plataforma de alojamiento que gestiona parte de la infraestructura de ejecución; alternativa pendiente de selección. | [7](07_vista_de_despliegue.md) |
| Package by Feature | Organización de paquetes por funcionalidad de negocio con capas técnicas internas, en vez de agrupar todas las clases por capa global. | [5](05_vista_de_componentes.md) |
| Pedido (`order`, `order_item`) | Registro persistente de una compra iniciado antes del pago, con líneas que conservan el precio y otros datos históricos. | [6](06_vista_de_tiempo_de_ejecucion.md) |
| Producto (`product`) | Entidad del catálogo con información general y categoría; tiene al menos una variante y no contiene el stock ni precio de venta propios de la variante. | [8](08_conceptos_transversales.md) |
| Rate Limiting | Limitación de frecuencia de peticiones para reducir abusos. Se distingue de las cuotas estrictas de negocio, que se coordinan en MariaDB. | [8](08_conceptos_transversales.md) |
| Redis | Almacén en memoria preferido para contadores distribuidos de limitación; configurable, no fuente de verdad del negocio ni almacén de sesiones JWT. | [8](08_conceptos_transversales.md) |
| Reserva de inventario | Cantidad comprometida temporalmente por un pedido pendiente; solo se consume al confirmar el pago o se libera con evidencia suficiente de finalización sin pago. | [8](08_conceptos_transversales.md) |
| RPO / RTO | Pérdida máxima de datos admisible expresada en tiempo y tiempo objetivo de recuperación, respectivamente; valores pendientes de definir por comercio. | [7](07_vista_de_despliegue.md) |
| Runbook | Procedimiento operativo de diagnóstico, recuperación y gestión de incidentes. | [7](07_vista_de_despliegue.md) |
| S3 API | Interfaz compatible utilizada para las operaciones de almacenamiento de objetos en R2. | [3](03_contexto_y_alcance.md) |
| Sandbox | Entorno de pruebas de una integración, separado de las credenciales y transacciones reales de producción. | [7](07_vista_de_despliegue.md) |
| SKU (Stock Keeping Unit) | Identificador único e inmutable de una variante del catálogo. | [8](08_conceptos_transversales.md) |
| SMTP / TLS | Protocolo de envío de correo y mecanismo de protección del transporte, respectivamente. | [3](03_contexto_y_alcance.md) |
| Snapshot | Copia histórica de datos relevantes al crear el pedido; no se recalcula a partir del catálogo o perfil vigente. | [8](08_conceptos_transversales.md) |
| Stateless | Diseño sin sesión HTTP persistida por instancia; cada solicitud presenta sus credenciales y consulta el estado compartido necesario. | [8](08_conceptos_transversales.md) |
| Stock total (`stock`) | Unidades de una variante aún no vendidas, incluidas las reservadas. | [8](08_conceptos_transversales.md) |
| Stock reservado (`reserved_stock`) | Subconjunto del stock total comprometido en pedidos pendientes. No puede ser negativo ni superar el stock total. | [8](08_conceptos_transversales.md) |
| Stock disponible | Diferencia entre stock total y reservado; cantidad potencialmente comprable si la variante y su catálogo cumplen las demás condiciones. | [8](08_conceptos_transversales.md) |
| Testcontainers | Biblioteca prevista para ejecutar dependencias reales de prueba en contenedores, especialmente MariaDB y Redis cuando corresponda. | [8](08_conceptos_transversales.md) |
| Ticket de soporte (`support_ticket`) | Solicitud de atención con categoría, conversación, responsable y estados `OPEN`, `IN_PROGRESS`, `RESOLVED` y `CLOSED`. | [6](06_vista_de_tiempo_de_ejecucion.md) |
| Token de verificación | Credencial aleatoria de un solo uso y vigencia de ocho horas para verificar el correo. Se conserva su resumen criptográfico y fechas en `email_verification_token` para distinguir uso, sustitución, expiración y desconocimiento. | [8](08_conceptos_transversales.md) |
| `token_version` | Versión persistente de credencial que se incrementa al desactivar la cuenta e impide reutilizar JWT antiguos incluso después de reactivarla; incorporada al esquema de referencia, implementación y migración de BD existente pendientes. | [8](08_conceptos_transversales.md) |
| Transacción de pago (`payment`) | Registro de una transacción externa de Wompi asociada a un pedido; un pedido puede tener varios intentos, pero solo una confirmación aplicada. | [8](08_conceptos_transversales.md) |
| Transactional Outbox | Patrón que persiste una solicitud de notificación junto con el cambio de negocio en una transacción local y la procesa después del commit; no garantiza envío SMTP exactamente una vez. | [9](09_decisiones_arquitectonicas.md) |
| TTL (Time To Live) | Tiempo de vida de datos temporales, por ejemplo contadores de limitación en Redis. | [8](08_conceptos_transversales.md) |
| USER | Rol persistido del cliente de la tienda, sujeto a verificación, activación y reglas de propiedad. | [3](03_contexto_y_alcance.md) |
| Variante (`product_variant`) | Unidad comercial de un producto con SKU, precio, inventario y combinación de atributos propios; incluso un producto simple tiene una variante. | [8](08_conceptos_transversales.md) |
| Ventana móvil | Intervalo temporal que se calcula respecto al instante de la operación; se usa para la cuota de tickets por cliente durante la última hora. | [8](08_conceptos_transversales.md) |
| Visitante | Actor no autenticado que puede consultar catálogo y acceder al registro o login; no es un rol persistido. | [3](03_contexto_y_alcance.md) |
| VPS (Virtual Private Server) | Servidor virtual cuyo sistema y servicios debe administrar el operador; alternativa de alojamiento. | [7](07_vista_de_despliegue.md) |
| WAF (Web Application Firewall) | Protección perimetral que filtra tráfico HTTP según políticas; complementa, pero no reemplaza, la autorización y validación del backend. | [7](07_vista_de_despliegue.md) |
| Webhook | Notificación HTTP iniciada por un sistema externo; en CartFlow Wompi informa cambios de transacciones y se verifica su autenticidad antes de aplicar efectos. | [6](06_vista_de_tiempo_de_ejecucion.md) |
| Wompi Web Checkout | Checkout hospedado de Wompi Colombia, al que se dirige al cliente con parámetros firmados; CartFlow no procesa directamente datos de tarjetas. | [9](09_decisiones_arquitectonicas.md) |
