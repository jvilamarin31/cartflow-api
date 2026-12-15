# 1. Introducción y objetivos

## Propósito

CartFlow API es el backend REST de una tienda en línea, desarrollado con Java 21 y Spring Boot. Su propósito es proporcionar una base reutilizable para soluciones de comercio electrónico, inicialmente desarrollada como proyecto académico y de portafolio, con posibilidad de evolucionar hacia instalaciones comerciales.

La arquitectura objetivo contempla una instalación independiente por comercio, reutilizando el mismo código base y externalizando la configuración específica de cada negocio. No se contempla inicialmente una plataforma multi-tenant. La aplicación se diseña para poder ejecutarse en una o varias instancias, sin exigir escalamiento horizontal desde el primer despliegue.

## Alcance funcional

La especificación de referencia es [Épicas e historias de usuario](../epicas-y-hu.md). El alcance se organiza en seis áreas:

| Épica | Alcance |
| --- | --- |
| 1. Autenticación y Gestión de Usuarios | Registro, inicio de sesión, verificación y reenvío de correo. |
| 2. Gestión del Catálogo de Productos | Categorías, productos, atributos, variantes, imágenes, inventario y catálogo público. |
| 3. Gestión del Carrito de Compras | Carrito persistente, cantidades, disponibilidad y totales vigentes. |
| 4. Gestión de Pedidos y Procesamiento de Pagos | Checkout con Wompi, reservas de inventario, transacciones, historial, conciliación y confirmación de compra. |
| 5. Gestión de Tickets de Soporte | Tickets, conversaciones, asignación, reasignación y estados. |
| 6. Gestión de Usuarios | Perfil, direcciones y administración de cuentas. |

El frontend no forma parte del alcance de este backend. Tampoco se incluyen inicialmente la gestión logística, los reembolsos automáticos, la facturación electrónica ni el soporte de múltiples monedas. La evolución comercial podrá requerir ampliar estos requisitos según las necesidades del negocio y las obligaciones aplicables.

## Partes interesadas

| Parte interesada | Expectativas |
| --- | --- |
| Visitante | Consultar el catálogo sin autenticarse y acceder al registro o inicio de sesión. |
| Cliente (USER) | Gestionar su cuenta, direcciones, carrito, compras y soporte de forma segura. |
| Administrador (ADMIN) | Gestionar cuentas, catálogo, inventario, pedidos, incidencias de pago y tickets. |
| Propietario del comercio | Disponer de una solución configurable, confiable y adaptable al negocio. |
| Desarrollador y mantenedor | Evolucionar el código con cambios controlados, pruebas reproducibles y documentación coherente. |
| Responsable de operación | Desplegar, configurar, monitorizar y recuperar la instalación con procedimientos claros. |

Los roles persistidos de la aplicación son `USER` y `ADMIN`; el visitante representa un actor no autenticado. El propietario del comercio y el responsable de operación son partes interesadas, no nuevos roles de autorización.

## Objetivos de calidad

| Prioridad | Objetivo | Motivación |
| ---: | --- | --- |
| 1 | Seguridad | Proteger cuentas, recursos, credenciales y operaciones económicas; no almacenar datos de tarjetas. |
| 2 | Integridad de datos | Evitar sobreventas, cobros aplicados varias veces y modificaciones retroactivas de pedidos. |
| 3 | Confiabilidad y recuperabilidad | Gestionar fallos de integraciones sin perder pedidos, reservas ni notificaciones. |
| 4 | Mantenibilidad y reutilización | Facilitar la evolución del producto y las instalaciones por comercio sin duplicar innecesariamente el código. |
| 5 | Escalabilidad y portabilidad | Permitir ampliar réplicas y cambiar de infraestructura sin rediseñar los módulos de negocio. |

La API debe ofrecer además respuestas consistentes y comprensibles para sus consumidores. Los criterios verificables y los objetivos de rendimiento se desarrollan en [Requisitos de calidad](10_requisitos_de_calidad.md).
