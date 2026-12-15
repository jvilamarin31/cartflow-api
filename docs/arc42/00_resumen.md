# Arquitectura de CartFlow API — Resumen de arc42

## Propósito

CartFlow API es el backend REST de una tienda en línea desarrollado con Java 21 y Spring Boot. Surge como proyecto académico y de portafolio, con el objetivo de servir como base reutilizable para instalaciones comerciales independientes. Esta documentación utiliza arc42 para comunicar el diseño, sus decisiones, los escenarios de ejecución y las condiciones de calidad y operación.

La arquitectura descrita es la **arquitectura objetivo**. Una decisión aceptada no implica que esté implementada o probada. El estado de desarrollo se gestiona en GitHub Projects; el código, las migraciones y las pruebas proporcionarán evidencia de la implementación efectiva.

## Alcance y enfoque arquitectónico

La especificación funcional de referencia comprende seis épicas y 64 historias de usuario (53 Must y 11 Should): autenticación, catálogo, carrito, pedidos y pagos, soporte y gestión de usuarios. El visitante es un actor no autenticado; `USER` y `ADMIN` son los roles persistidos. El frontend y la ampliación a una plataforma multi-tenant quedan fuera del alcance inicial.

| Aspecto | Diseño objetivo |
| --- | --- |
| Aplicación | Monolito modular stateless, paquetes por funcionalidad y capas internas; API REST con DTOs, validación y OpenAPI. |
| Seguridad | Spring Security, BCrypt, JWT HMAC-SHA256 y validación de estado, rol y versión vigente de credenciales. |
| Persistencia | MariaDB como fuente de verdad, Spring Data JPA, transacciones y Flyway; Hibernate con `ddl-auto=validate`. |
| Protección contra abusos | Controles perimetrales y limitación configurable en la API. Redis es preferido en producción y para límites distribuidos; memoria local es una alternativa explícita para una instancia. Los límites estrictos de negocio se coordinan en MariaDB. |
| Catálogo | Variantes con SKU, atributos, precios e inventario propios; imágenes en Cloudflare R2. |
| Pagos | Wompi Web Checkout en COP, pedido y reserva antes del pago, verificación de transacciones, idempotencia y conciliación. |
| Notificaciones | SMTP configurable y outbox persistente para pedidos y soporte, con procesamiento posterior al commit y reintentos. |
| Despliegue | Empaquetado portable mediante Docker, una instancia comercial inicial y diseño preparado para réplicas; datos, secretos y configuración aislados por comercio. |
| Calidad y operación | Pruebas unitarias, HTTP, integración con Testcontainers y concurrencia; observabilidad básica con Actuator, registros y métricas. |

Los objetivos prioritarios son seguridad, integridad de datos, confiabilidad y recuperabilidad, mantenibilidad y reutilización, y escalabilidad y portabilidad.

## Contenidos

| Sección | Contenido |
| --- | --- |
| [01. Introducción y objetivos](01_introduccion_y_objetivos.md) | Propósito, alcance, partes interesadas y prioridades de calidad. |
| [02. Restricciones](02_restricciones.md) | Límites de negocio, compromisos técnicos y condiciones operativas. |
| [03. Contexto y alcance](03_contexto_y_alcance.md) | Actores, sistemas externos, interfaces y diagrama C4 de contexto. |
| [04. Estrategia de solución](04_estrategia_de_solucion.md) | Estrategias de alto nivel y coordinación de operaciones críticas. |
| [05. Vista de bloques de construcción](05_vista_de_componentes.md) | Contenedores, ocho componentes, dependencias y organización del código. |
| [06. Vista de tiempo de ejecución](06_vista_de_tiempo_de_ejecucion.md) | Once escenarios clave y diagramas de secuencia. |
| [07. Vista de despliegue](07_vista_de_despliegue.md) | Entornos, topologías inicial y escalada, alternativas de alojamiento y operación. |
| [08. Conceptos transversales](08_conceptos_transversales.md) | Seguridad, datos, concurrencia, integraciones, observabilidad y pruebas; modelo entidad-relación. |
| [09. Decisiones arquitectónicas](09_decisiones_arquitectonicas.md) | Diecisiete ADR, alternativas, consecuencias y decisiones abiertas. |
| [10. Requisitos de calidad](10_requisitos_de_calidad.md) | Escenarios verificables, indicadores y estrategia de verificación. |
| [11. Riesgos y deuda técnica](11_riesgos_y_deuda_tecnica.md) | Riesgos de diseño y operación, mitigaciones, hallazgos por revalidar y condiciones de salida a producción. |
| [12. Glosario](12_glosario.md) | Vocabulario técnico y del dominio. |

## Recursos y mantenimiento

- [Épicas e historias de usuario](../epicas-y-hu.md): referencia funcional; el seguimiento del desarrollo permanece en GitHub Projects.
- [Diagramas C4](../diagrams): archivos editables Draw.io y exportaciones SVG de contexto, contenedores y componentes.
- [Esquema SQL de referencia](../../database/init.sql): modelo relacional de partida. Las migraciones Flyway serán la fuente de evolución del esquema una vez establecida la línea base.
- El modelo entidad-relación se conserva en Mermaid en la sección 8.4; podrá sustituirse por un diagrama Draw.io si mejora la claridad y se mantiene sincronizado con el SQL.

Cuando cambie un requisito o una decisión arquitectónica, se revisarán las vistas, conceptos, escenarios de calidad y riesgos afectados. No se duplicará el seguimiento de tareas en esta documentación.

## Decisiones pendientes

El proveedor de alojamiento, dimensionamiento, SMTP productivo, objetivos de rendimiento y recuperación, y requisitos de cada comercio se determinarán antes de su despliegue comercial. Kubernetes es una alternativa, no una exigencia. El esquema de referencia incorpora `token_version`, el bloqueo administrativo y el historial de verificación (22 tablas). La preparación de la línea base Flyway y la implementación y pruebas de autenticación, la recuperación del checkout, la limpieza de objetos y los parámetros de reintento y limitación se concretarán según las secciones 8, 9 y 11. No se presupone que estas decisiones estén implementadas ni que el sistema esté listo para producción.
