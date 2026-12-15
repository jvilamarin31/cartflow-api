# 2. Restricciones

## Restricciones de alcance y negocio

- CartFlow se limita al backend REST y al alcance funcional definido en [Épicas e historias de usuario](../epicas-y-hu.md).
- Cada instalación corresponde inicialmente a un comercio, con datos y configuración aislados. No se requiere una arquitectura multi-tenant.
- Las operaciones económicas del alcance inicial se expresan en COP. El checkout utiliza Wompi Colombia; los datos de tarjetas se procesan fuera de CartFlow.
- El frontend consume la API mediante un contrato HTTP/JSON; su tecnología y despliegue son independientes del backend.

## Restricciones y compromisos técnicos adoptados

Estas elecciones forman parte del marco técnico del proyecto; no constituyen exigencias de un proveedor externo. Su justificación se registra en [Decisiones arquitectónicas](09_decisiones_arquitectonicas.md).

| Aspecto | Restricción o compromiso |
| --- | --- |
| Plataforma | Java 21 y Spring Boot; las versiones concretas se gestionan en `pom.xml`. |
| Persistencia | MariaDB como fuente de verdad de los datos de negocio, mediante Spring Data JPA y JDBC. |
| Esquema | Migraciones versionadas con Flyway como objetivo; Hibernate valida los mapeos mediante `ddl-auto=validate`, sin modificar automáticamente el esquema. |
| Seguridad | API stateless, Spring Security, JWT firmado con HMAC-SHA256 y contraseñas con BCrypt. Las decisiones de autorización usan el estado vigente de la cuenta. |
| Organización | Monolito modular con paquetes por funcionalidad y capas internas; convenciones de nombres coherentes con el código existente. |
| Archivos | Imágenes del catálogo en Cloudflare R2; MariaDB conserva metadatos y asociaciones. |
| Correo | Proveedor SMTP externo configurable; no se impone un proveedor de producción. |
| Protección contra abusos | Rate Limiting en la aplicación y, en despliegues públicos, controles perimetrales. Redis es el proveedor preferido para límites distribuidos; se permite un proveedor local en instalaciones compatibles con sus limitaciones. |
| Configuración | Parámetros y secretos externos al código y a las imágenes de contenedor. Configuración específica por entorno e instalación. |

## Restricciones operativas

- El entorno público requiere HTTPS. MariaDB y Redis, cuando se utilice, no deben exponerse directamente a Internet.
- Los procesos de negocio y sus datos persistentes no dependen de la memoria local de una instancia. Los límites locales de tráfico son una excepción explícita y no pueden garantizar límites globales entre réplicas.
- Las operaciones críticas deben coordinarse entre instancias mediante mecanismos compartidos; los límites estrictos de negocio se conservan en MariaDB.
- Las credenciales de Wompi, almacenamiento, correo y firma JWT deben aislarse entre instalaciones y entornos; las réplicas de una misma instalación comparten la configuración necesaria.
- Los entornos de pruebas no deben operar sobre datos ni credenciales de producción.

## Decisiones aún abiertas

El proveedor de alojamiento, dimensionamiento, proveedor SMTP de producción y objetivos operativos cuantitativos se seleccionarán según las necesidades del comercio. La arquitectura no exige Kubernetes ni una PaaS específica. La política detallada ante indisponibilidad del limitador y los límites de seguridad no fijados por las HU se concretarán en los conceptos transversales.

La adopción de Flyway implica revisar la base existente antes de establecer la línea base de migraciones. Esta sección expresa el diseño objetivo, no afirma que la migración ya se haya realizado.
