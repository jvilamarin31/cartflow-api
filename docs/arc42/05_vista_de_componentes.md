# 5. Vista de bloques de construcción

Esta vista describe la estructura estática de la arquitectura objetivo. La aplicación se organiza como un monolito modular: los componentes son unidades lógicas dentro de la misma API REST, no servicios desplegables independientemente.

## Nivel 1 — Contenedores (C4, nivel 2)

| Contenedor | Tecnología | Responsabilidad |
| --- | --- | --- |
| API REST | Java 21, Spring Boot, Spring Security | Expone el contrato HTTP/JSON, ejecuta las reglas de negocio, coordina transacciones, integra servicios externos y ejecuta procesos programados. |
| MariaDB | MariaDB, SQL, JDBC/JPA | Fuente de verdad de cuentas, catálogo, carritos, pedidos, pagos, soporte y notificaciones. |
| Redis | Redis, RESP | Almacén configurable para límites de peticiones distribuidos y contadores temporales. Es la opción preferida en producción; el proveedor local es admisible en configuraciones de una instancia que acepten sus limitaciones. |

Wompi, Cloudflare R2 y el servicio SMTP son sistemas externos, no contenedores internos de CartFlow. Sus interfaces se describen en [Contexto y alcance](03_contexto_y_alcance.md).

<div align="center">
    <img src="../diagrams/DiagramaContenedor.svg" alt="Diagrama de contenedores C4 de CartFlow API" width="800"/>
</div>

> Fuente editable: [DiagramaContenedor.drawio](../diagrams/DiagramaContenedor.drawio). Redis representa una capacidad configurable; el diagrama no impone su uso en todos los entornos.

## Nivel 2 — Componentes de la API REST (C4, nivel 3)

<div align="center">
    <img src="../diagrams/DiagramaComponente.svg" alt="Diagrama de componentes C4 de CartFlow API" width="850"/>
</div>

> Fuente editable: [DiagramaComponente.drawio](../diagrams/DiagramaComponente.drawio).

### Identidad y acceso

| Componente | Responsabilidad |
| --- | --- |
| Módulo de Autenticación (`auth`) | Registro, login, verificación y reenvío de correo; validación de credenciales y emisión de JWT. Aplica límites de abuso a las operaciones sensibles. |
| Módulo de Usuarios (`user`) | Perfil, direcciones de entrega, consultas y administración de cuentas, roles y activación. Mantiene el estado de verificación y la versión de token. |

### Catálogo y ventas

| Componente | Responsabilidad |
| --- | --- |
| Módulo de Catálogo (`product`) | Categorías, productos, atributos, valores, variantes, SKU, imágenes y disponibilidad. Administra el inventario por variante y sus reservas mediante operaciones transaccionales. Coordina el almacenamiento de objetos en R2 y los metadatos en MariaDB. |
| Módulo de Carrito (`cart`) | Carrito persistente por cliente, cantidades, versiones de ítems, disponibilidad y totales vigentes. No reserva ni descuenta existencias. |
| Módulo de Pedidos y Pagos (`order`) | Orquesta el checkout, conserva snapshots históricos, coordina las reservas y el consumo de inventario, verifica transacciones de Wompi, procesa eventos idempotentemente y concilia inconsistencias económicas. |

### Atención al cliente

| Componente | Responsabilidad |
| --- | --- |
| Módulo de Soporte (`support`) | Creación y consulta de tickets, respuestas, asignaciones, reasignaciones y ciclo de vida. Valida propiedad del pedido y disponibilidad del responsable. No modifica pagos ni inventario. |

### Componentes transversales

| Componente | Responsabilidad |
| --- | --- |
| Seguridad de la API | Intercepta solicitudes, valida JWT, comprueba versión, estado y rol vigentes, establece el contexto de autenticación y aplica autorización. Las reglas de propiedad se comprueban también en los servicios de negocio. El webhook de Wompi tiene verificación propia. |
| Módulo de Notificaciones (`notification`) | Centraliza la integración SMTP y la generación de correos. Para pedidos y soporte, persiste solicitudes de envío en la misma transacción del negocio, procesa trabajos después del commit y coordina reintentos y recuperación entre instancias. La verificación de cuenta conserva su flujo específico de autenticación. |

El paquete `common` agrupa utilidades de infraestructura: configuración, filtros y servicios de seguridad compartidos, validación, excepciones, respuestas de error y abstracción del limitador de peticiones. No se representa como otro módulo funcional. La ubicación exacta de las clases internas podrá evolucionar manteniendo las responsabilidades anteriores.

## Dependencias principales

| Origen | Destino | Propósito |
| --- | --- | --- |
| Autenticación | Usuarios | Registrar cuentas y consultar credenciales y estado. |
| Autenticación | Notificaciones | Solicitar correos de verificación. |
| Seguridad de la API | Usuarios | Consultar rol, activación, verificación y versión de token. |
| Carrito | Catálogo | Consultar precios, variantes y stock disponible. |
| Pedidos y Pagos | Carrito | Obtener ítems y retirar únicamente los originales no modificados al confirmar una compra. |
| Pedidos y Pagos | Catálogo | Reservar, consumir o liberar inventario de forma coordinada. |
| Pedidos y Pagos | Usuarios | Consultar el correo y la dirección propia que se conservarán en el pedido. |
| Pedidos y Pagos | Notificaciones | Registrar la confirmación de compra. |
| Soporte | Pedidos y Pagos | Consultar el pedido y validar su propiedad. |
| Soporte | Usuarios | Validar clientes y administradores responsables, incluida su activación y rol. |
| Soporte | Notificaciones | Registrar notificaciones de tickets. |
| Catálogo | Cloudflare R2 | Cargar y eliminar objetos y gestionar referencias de imágenes. |
| Pedidos y Pagos | Wompi | Consultar y verificar transacciones por HTTPS/REST. |
| Wompi | Pedidos y Pagos | Notificar actualizaciones mediante webhooks HTTPS. |
| Notificaciones | Servicio de correo | Enviar correos mediante SMTP/TLS. |

La consulta del pedido pendiente requerida por el carrito (HU-012) se resuelve mediante un contrato de lectura que evite una dependencia circular entre las implementaciones de Carrito y Pedidos. Su ubicación definitiva se establecerá durante el diseño de código.

Por claridad visual, el diagrama C4 omite MariaDB, Redis y algunas dependencias funcionales (Soporte → Usuarios y Pedidos y Pagos → Usuarios). La tabla anterior conserva estas relaciones. Los módulos con datos persistentes acceden a MariaDB mediante repositorios; Autenticación y Seguridad usan el limitador configurado, que accede a Redis cuando se selecciona ese proveedor. No se realizan llamadas HTTP entre los componentes internos del monolito.

## Organización del código y persistencia

La estructura por funcionalidades permite que cada módulo mantenga sus controladores, servicios, DTOs, entidades y repositorios según sus necesidades. Las dependencias entre módulos deben pasar por contratos o servicios definidos y evitar el acceso indiscriminado a repositorios ajenos. Las transacciones que abarcan varios módulos se coordinan dentro de la aplicación y de MariaDB.

| Área | Tablas principales del esquema consolidado |
| --- | --- |
| Identidad y acceso | `user`, `email_verification_token`, `address` |
| Catálogo | `category`, `product`, `attribute`, `attribute_value`, `product_attribute`, `product_variant`, `variant_attribute_value`, `product_image`, `variant_image` |
| Carrito | `cart`, `cart_item` |
| Pedidos y pagos | `order`, `order_item`, `order_address`, `payment`, `payment_incident` |
| Soporte | `support_ticket`, `support_ticket_reply` |
| Notificaciones | `notification` |

La agrupación identifica responsabilidades lógicas, no bases de datos separadas. El esquema de referencia se encuentra en [database/init.sql](../../database/init.sql); la evolución del esquema se gestionará mediante Flyway. El modelo entidad-relación y las convenciones de datos se desarrollan en [Conceptos transversales](08_conceptos_transversales.md).

Los diagramas de clases o de código se elaborarán únicamente para componentes que requieran un nivel de detalle adicional.
