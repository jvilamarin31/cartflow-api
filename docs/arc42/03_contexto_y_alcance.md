# 3. Contexto y alcance

## Contexto de negocio

CartFlow API delimita las responsabilidades del backend de comercio electrónico y sus interacciones con actores y sistemas externos.

| Actor o sistema externo | Interacción con CartFlow |
| --- | --- |
| Visitante | Consulta el catálogo público y accede al registro o inicio de sesión. |
| Cliente (USER) | Gestiona perfil, direcciones, carrito, pedidos, pagos y tickets propios. Completa el pago en el checkout alojado por Wompi. |
| Administrador (ADMIN) | Gestiona usuarios, catálogo, inventario, pedidos, conciliación y soporte. |
| Wompi | Procesa pagos electrónicos mediante Web Checkout, permite consultar transacciones y notifica eventos de pago. |
| Cloudflare R2 | Almacena los objetos correspondientes a las imágenes del catálogo. |
| Servicio de correo | Entrega correos de verificación, confirmación de compra y soporte. |

### Diagrama de contexto (C4 — nivel 1)

<div align="center">
    <img src="../diagrams/DiagramaContexto.svg" alt="Diagrama de contexto C4 de CartFlow API" width="800"/>
</div>

> Fuente editable: [DiagramaContexto.drawio](../diagrams/DiagramaContexto.drawio).

## Contexto técnico

| Contraparte | Canal y formato | Protección |
| --- | --- | --- |
| Consumidores de la API | HTTPS / REST / JSON | JWT Bearer en recursos protegidos; autorización por rol y propiedad. |
| Wompi Web Checkout | HTTPS / parámetros de checkout | Firma de integridad generada por el backend; sin exponer secretos al cliente. |
| API de Wompi | HTTPS / REST / JSON | Credenciales y verificación según la operación y el ambiente. |
| Webhooks de Wompi | HTTPS / JSON | Validación de checksum del evento y comprobación de la transacción mediante la API de Wompi. |
| Cloudflare R2 | HTTPS / API compatible con S3 | Credenciales de acceso con permisos limitados; el acceso de lectura se configura según la estrategia de publicación de imágenes. |
| Servicio de correo | SMTP / TLS | Autenticación según el proveedor. |
| MariaDB (contenedor interno) | JDBC / SQL | Credenciales de base de datos; acceso restringido a la infraestructura autorizada. |
| Redis (contenedor interno configurable) | TCP / RESP | Conexión privada y autenticación/TLS según el entorno. |

### Límites de responsabilidad

- **CartFlow** mantiene el estado de negocio, valida la disponibilidad, reserva inventario y crea el pedido pendiente antes de iniciar el pago. Genera los parámetros firmados del checkout y determina el resultado económico a partir de evidencia verificable de Wompi.
- **Wompi** procesa el pago. El retorno del navegador no es una confirmación de pago; los eventos y consultas de transacciones se verifican antes de actualizar el pedido.
- **Cloudflare R2** conserva los objetos de imagen; sus metadatos, orden y asociaciones con productos y variantes pertenecen a MariaDB. Las credenciales de escritura permanecen en el backend.
- **Servicio de correo** realiza la entrega; las notificaciones persistentes de pedidos y soporte, su estado y reintentos pertenecen a CartFlow.
- **MariaDB** conserva el estado durable del negocio. **Redis**, cuando está habilitado, comparte contadores temporales de protección contra abusos; no contiene el estado autoritativo del carrito, inventario o pedidos.

Las aplicaciones cliente y el procesamiento de tarjetas se encuentran fuera del límite del backend. Las vistas internas de contenedores y componentes se documentan en [Vista de bloques de construcción](05_vista_de_componentes.md); los entornos y la infraestructura se detallan en [Vista de despliegue](07_vista_de_despliegue.md).
