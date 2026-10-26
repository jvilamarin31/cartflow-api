# 5. Vista de Bloques de Construcción

## Descripción General

La Vista de Bloques de Construcción proporciona una descomposición estática de CartFlow API, mostrando la estructura jerárquica de sus componentes. Esta sección desglosa el sistema en "cajas blancas" (contenedores de alto nivel) que contienen "cajas negras" (componentes) y describe cómo se organizan.

## Nivel 1: Contenedores (C4 - Nivel 2)

En el nivel más alto, CartFlow API se compone de los siguientes bloques desplegables y de datos:

- **CartFlow Backend**: aplicación Spring Boot 4 / Java 21 que contiene la lógica de negocio, la seguridad y los controladores REST.
- **Base de Datos MariaDB**: almacena usuarios, productos, carritos, pedidos y tickets de soporte. Accedida por JDBC desde el backend.
- **Redis**: almacén de datos en memoria utilizado para gestionar estados efímeros y límites de peticiones (Rate Limiting). Accedido vía TCP/RESP desde el backend.
- **Stripe Payment Gateway**: sistema externo de procesamiento de pagos; el backend crea sesiones y recibe webhooks.
- **Email Service**: sistema externo de envío de correos transaccionales vía SMTP.

<div align="center">
    <img src="../diagrams/DiagramaContenedor.svg" alt="Diagrama de contenedores C4 de CartFlow API" width="800"/>
</div>

> Fuente editable: [`docs/diagrams/DiagramaContenedor.drawio`](../diagrams/DiagramaContenedor.drawio).

## Nivel 2: Componentes (C4 - Nivel 3)

El contenedor **API REST** se descompone en componentes organizados por dominio funcional y por módulos transversales.

### Identidad y Acceso

**Módulo de Auth** 
- *Responsabilidad*: registro, login y generación de JWT.
- *Depende de*: `UserRepository`, `PasswordEncoder`, `JwtService`, `RateLimiterService`, `EmailService`.

**Módulo de Usuario** 
- *Responsabilidad*: gestión de la tabla `user`.

### Catálogo y Ventas

**Módulo de Producto** 
- *Responsabilidad*: CRUD de productos, catálogo público activo y detalle.
- *Depende de*: tabla `product` (con `is_active`, auditoría `created_by`/`updated_by`).

**Módulo de Carrito** 
- *Responsabilidad*: gestión de `cart` y `cart_item`, validación de stock y cálculo de totales.
- *Depende de*: módulo de Producto (precio y stock) y seguridad JWT.

**Módulo de Pedidos y Pagos** 
- *Responsabilidad*: gestión de `order` y `order_item`, creación de sesiones de Stripe (Stripe SDK) y procesamiento de webhooks.
- *Depende de*: módulo de Carrito (para vaciar/leer), módulo de Producto (descuento de stock), Stripe y `EmailService`.

### Atención al Cliente

**Módulo de Soporte** 
- *Responsabilidad*: gestión de `support_ticket` y `support_ticket_reply`; conversación bidireccional cliente-admin, asignación y cambio de estados.
- *Depende de*: módulo de Usuario (autor), módulo de Pedidos (validar `order_id`), seguridad JWT y `EmailService`.

### Módulos Transversales

Estos módulos no pertenecen a un dominio funcional de negocio, sino que proveen infraestructura y servicios compartidos a toda la API.

**Módulo de Notificaciones** 
- *Responsabilidad*: envío de correos transaccionales (verificación de cuenta, confirmación de compra, notificaciones de tickets) vía `JavaMailSender`.
- *Depende de*: Email Service (SMTP).
- *Consumido por*: Módulos de Auth, Pedidos y Soporte.

<div align="center">
    <img src="../diagrams/DiagramaComponente.svg" alt="Diagrama de componentes C4 de CartFlow API" width="850"/>
</div>

> Fuente editable: [`docs/diagrams/DiagramaComponente.drawio`](../diagrams/DiagramaComponente.drawio).

> **Nota sobre el diagrama de componentes:** Por claridad visual, se omitieron las flechas hacia la infraestructura (MariaDB y Redis). Sin embargo, los componentes acceden a MariaDB vía JDBC/JPA (a través de sus repositorios) y el módulo transversal `common` accede a Redis vía TCP/RESP (para el control de límites de peticiones). La persistencia y el almacenamiento en memoria se detallan en el Nivel 1 (Contenedores).

**`common` (Utilidades Base)** 
- *Responsabilidad*: configuración, manejo de errores y control de tráfico.
- *Contiene*: `SecurityConfig`, `ApplicationConfig`, `JwtService`, `JwtAuthenticationFilter`, `CartflowException`, `ErrorResponse`, `GlobalExceptionHandler`, `RateLimiterService`.
- *Nota*: no se representa como una caja independiente en el diagrama para no saturar, pero provee la base técnica para el resto de módulos.

## Jerarquía de Bloques

```mermaid
graph TD
    CartFlow["CartFlow API"]

    CartFlow --> Api["API REST"]

    Api --> Identity["Identidad y Acceso"]
    Identity --> Auth["Módulo de Auth"]
    Identity --> User["Módulo de Usuario"]

    Api --> Catalog["Catálogo y Ventas"]
    Catalog --> Product["Módulo de Producto"]
    Catalog --> Cart["Módulo de Carrito"]
    Catalog --> Orders["Módulo de Pedidos y Pagos"]

    Api --> Support["Atención al Cliente"]
    Support --> SupportModule["Módulo de Soporte"]

    Api --> Transversal["Módulos Transversales"]
    Transversal --> Notifications["Módulo de Notificaciones"]
    Transversal --> Common["Módulo Común (common)"]

    %% Infraestructura Externa
    Api -.-> DB[("MariaDB")]
    Common -.-> Cache[("Redis")]
    Notifications -.-> Email["Email Service"]
```

## Motivación

Descomponer CartFlow API en bloques de construcción permite una mejor modularidad, mantenibilidad y escalabilidad. Al organizar el sistema en módulos por feature y separar claramente los módulos transversales (como Notificaciones y utilidades comunes) de los dominios de negocio (Identidad, Ventas, Soporte), se evita el acoplamiento innecesario y se refleja fielmente la estructura del código.
