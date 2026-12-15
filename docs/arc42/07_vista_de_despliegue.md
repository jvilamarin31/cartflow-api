# 7. Vista de despliegue

Esta vista describe la topología objetivo de CartFlow y su evolución operativa, independientemente del proveedor de alojamiento. No representa infraestructura comercial ya contratada o desplegada. La primera instalación pública se plantea con una instancia de la API, preparada para incorporar réplicas cuando lo justifiquen la demanda o la disponibilidad requerida.

## 7.1. Entorno de desarrollo local

El desarrollador puede ejecutar Spring Boot desde el IDE, Maven o un contenedor. Docker Compose proporciona los servicios de infraestructura locales y facilita reproducir la configuración de desarrollo. MariaDB conserva los datos de prueba en un volumen; Redis se levanta cuando se utiliza o se prueba el limitador distribuido.

```mermaid
flowchart TB
    subgraph LOCAL[Equipo de desarrollo]
        CLIENT[Cliente HTTP / frontend local]
        API[CartFlow API - JVM Java 21]
        subgraph DOCKER[Docker Compose]
            DB[(MariaDB de desarrollo)]
            REDIS[(Redis opcional)]
        end
        CLIENT -->|HTTP local| API
        API -->|JDBC| DB
        API -.->|RESP si está habilitado| REDIS
    end
    W[Wompi Sandbox]
    R2[Cloudflare R2 - bucket de pruebas]
    SMTP[Mailtrap / SMTP de pruebas]
    T[Entrada HTTPS de pruebas]
    API -->|HTTPS| W
    API -->|HTTPS / S3| R2
    API -->|SMTP / TLS| SMTP
    W -->|Webhook HTTPS| T
    T -->|Reenvío controlado| API
```

La recepción de webhooks desde Wompi requiere un endpoint HTTPS accesible por el proveedor, mediante un túnel temporal controlado o un entorno de integración. No se exponen los puertos de MariaDB o Redis a Internet. Las credenciales, objetos y transacciones de prueba se mantienen separados de producción. El limitador local puede utilizarse para desarrollo, y el distribuido debe verificarse también antes de los despliegues con Redis.

## 7.2. Entorno de pruebas e integración

| Recurso | Uso |
| --- | --- |
| Pruebas unitarias | Ejecución aislada de reglas y servicios sin depender de infraestructura externa. |
| Testcontainers | Instancias efímeras de MariaDB y, cuando corresponda, Redis para pruebas de integración, restricciones, transacciones y concurrencia. |
| Flyway | Reconstrucción reproducible del esquema de prueba y validación de mapeos JPA. |
| Integraciones simuladas | Respuestas, fallos y eventos controlados de Wompi, R2 y SMTP para pruebas automatizadas. |
| Entorno de integración/staging | Validación adicional del artefacto desplegable, Wompi Sandbox, almacenamiento y correo de prueba. Se habilitará según necesidad. |

Las pruebas automatizadas no deben depender de credenciales productivas ni generar cobros reales. Las verificaciones de integración contra los servicios reales de prueba complementan, pero no sustituyen, los escenarios reproducibles automatizados.

## 7.3. Despliegue comercial inicial

Cada comercio cuenta con una instalación independiente, que ejecuta el mismo código base con configuración y datos aislados. La topología inicial requiere una entrada HTTPS, una instancia de CartFlow, MariaDB persistente y las integraciones externas. Redis es la opción preferida para la protección de autenticación en producción; solo se permite el proveedor local en instalaciones de una instancia que acepten explícitamente su limitación operativa.

```mermaid
flowchart TB
    C[Clientes de la API / frontend]
    W[Wompi]
    R2[Cloudflare R2]
    MAIL[Proveedor SMTP]
    EDGE[Entrada pública HTTPS - proxy o plataforma gestionada]
    C -->|HTTPS| EDGE
    W -->|Webhook HTTPS| EDGE
    C -->|Web Checkout| W
    subgraph PRIVATE[Infraestructura de acceso restringido]
        API[CartFlow API - una instancia]
        DB[(MariaDB persistente)]
        REDIS[(Redis - preferido en producción)]
        API -->|JDBC| DB
        API -.->|RESP| REDIS
    end
    EDGE -->|Tráfico autorizado| API
    API -->|REST / HTTPS| W
    API -->|API S3 / HTTPS| R2
    API -->|SMTP / TLS| MAIL
    DB -.-> BACKUP[Copias de seguridad protegidas]
```

Los límites del diagrama representan zonas lógicas de acceso, no servidores físicos concretos. La entrada puede estar gestionada por una PaaS o por un reverse proxy administrado en un servidor. MariaDB y Redis pueden residir en la misma infraestructura privada o contratarse como servicios externos accesibles mediante conexiones protegidas. La entrada perimetral filtra abuso por IP, volumen y tamaño de peticiones cuando la plataforma lo permita; el backend conserva el control de acceso, límites por cuenta y reglas de negocio.

| Elemento | Asignación de despliegue |
| --- | --- |
| Entrada HTTPS | Proxy inverso, balanceador o servicio de entrada del proveedor; certificados y controles de tráfico. |
| API REST | Imagen Docker versionada, JVM Java 21, configuración inyectada en ejecución. |
| MariaDB | Servicio gestionado compatible o contenedor/servidor con almacenamiento persistente, credenciales restringidas y copias de seguridad. |
| Redis | Servicio privado gestionado o autoadministrado; contadores temporales compartidos, autenticación y conexión protegida. No almacena los pedidos ni el inventario. |
| Wompi | Servicio externo, credenciales y ambiente propios del comercio; webhook público y autenticado por su mecanismo de firma. |
| Cloudflare R2 | Bucket y credenciales aislados por instalación/entorno; almacenamiento de objetos independiente del disco de la API. |
| SMTP | Proveedor transaccional configurable con TLS y credenciales protegidas. |

El frontend se considera consumidor externo del backend; su alojamiento no se impone en esta vista. La estrategia de publicación de imágenes debe permitir las lecturas previstas sin exponer las credenciales de R2. La selección del proveedor SMTP, del alojamiento y de la capacidad inicial permanece abierta.

## 7.4. Despliegue con múltiples instancias

El escalamiento horizontal consiste en ejecutar varias réplicas de la misma aplicación. No requiere separar los módulos en microservicios. Todas las réplicas de un comercio comparten el estado persistente y la configuración de seguridad y de integraciones necesaria para funcionar como una sola instalación lógica.

```mermaid
flowchart TB
    C[Clientes de la API]
    W[Wompi]
    LB[Entrada HTTPS / balanceador de carga]
    C -->|HTTPS| LB
    W -->|Webhook HTTPS| LB
    subgraph PRIVATE[Infraestructura de acceso restringido]
        A1[CartFlow API - réplica 1]
        A2[CartFlow API - réplica 2]
        A3[CartFlow API - réplica N]
        DB[(MariaDB compartida)]
        REDIS[(Redis compartido)]
        A1 -->|JDBC| DB
        A2 -->|JDBC| DB
        A3 -->|JDBC| DB
        A1 -->|RESP| REDIS
        A2 -->|RESP| REDIS
        A3 -->|RESP| REDIS
    end
    LB --> A1
    LB --> A2
    LB --> A3
    A1 --> EXT[Integraciones Wompi / R2 / SMTP]
    A2 --> EXT
    A3 --> EXT
```

El número de réplicas es ilustrativo. La infraestructura puede balancear tráfico mediante una PaaS, Docker con un balanceador configurado o Kubernetes. Redis compartido es necesario para conservar la política de rate limiting distribuido adoptada en esta topología; no se utiliza un contador local por réplica como sustituto silencioso. Un servicio Redis compartido no implica necesariamente un clúster de Redis.

### Condiciones de escalamiento

| Aspecto | Condición |
| --- | --- |
| JWT | Clave de firma y configuración coherentes entre réplicas de una instalación; estado, rol y `token_version` consultados en MariaDB. |
| Datos y archivos | Sin sesiones, carritos, pedidos ni imágenes persistidos exclusivamente en disco o memoria de una réplica. |
| Inventario y pagos | Restricciones, bloqueos y transacciones de MariaDB; confirmación y conciliación idempotentes. |
| Rate Limiting | Proveedor Redis compartido, claves aisladas por instalación y política explícita de indisponibilidad. |
| Trabajos programados | Reclamos persistentes o coordinación equivalente para notificaciones; conciliación coordinada e idempotente. No se presupone un único ejecutor de `@Scheduled`. |
| Migraciones | Ejecución coordinada de Flyway antes de habilitar tráfico a una versión compatible. No se ejecutan cambios de esquema manuales no versionados. |
| Recursos | Dimensionamiento del pool de conexiones por réplica, capacidad de MariaDB y Redis, límites de recursos y comprobaciones de salud. |

El escalamiento horizontal no garantiza alta disponibilidad por sí solo. La tolerancia a fallos depende también de la distribución de réplicas, balanceador, disponibilidad de los almacenes y recuperación de los servicios externos. La primera instalación acepta una sola instancia; los objetivos de disponibilidad y recuperación se definirán con los requisitos del comercio.

## 7.5. Alternativas de alojamiento

| Alternativa | Ventajas | Costos y compromisos |
| --- | --- | --- |
| PaaS | Simplifica despliegues, TLS, registros, salud y, según plataforma, escalamiento. | Verificar soporte real de MariaDB, Redis, almacenamiento persistente, backups, redes privadas, límites, costos y procesos en segundo plano. |
| VPS con Docker Compose | Control sobre el stack y la configuración; permite ejecutar servicios propios. | Requiere mantenimiento del sistema operativo, proxy, seguridad, monitorización, actualizaciones, copias de seguridad y recuperación. |
| Kubernetes | Permite administrar réplicas, recursos, probes, rollouts y escalamiento según métricas. | Mayor complejidad operativa y costo; no es necesario para una primera instalación ni garantiza resiliencia de la base de datos. |

La opción preferente para evaluar el primer despliegue comercial es una PaaS compatible con el stack y los requisitos de operación. Si no satisface persistencia, red, recuperación o costos, se considerará un VPS u otra infraestructura. No se selecciona una plataforma concreta ni se exige Kubernetes, Istio o un broker de mensajería. PaaS describe el alojamiento; ofrecer CartFlow como un servicio administrado por suscripción es una decisión comercial distinta y no obliga a adoptar una arquitectura multi-tenant.

## 7.6. Configuración y aislamiento por comercio

- Una base de datos lógica independiente por instalación, con credenciales de acceso propias y backups aislados. Si se comparte infraestructura física, se conserva el aislamiento lógico y de permisos.
- Clave JWT independiente por instalación y ambiente, compartida solo entre sus réplicas; secretos de Wompi, R2 y SMTP específicos de cada instalación.
- Parámetros del negocio externalizados: identidad del comercio, dominios y orígenes CORS, URL del frontend y redirección de checkout, correo compartido de soporte y configuración de integraciones.
- Redis con credenciales, permisos y espacio de claves aislados; no se comparten contadores de comercios distintos. El modo local se limita a las condiciones descritas en la estrategia de solución.
- Variables de entorno o gestor de secretos del proveedor en producción; archivos `.env` ignorados por Git para uso local. Los secretos no se incluyen en imágenes, logs ni documentación.

No se introducen identificadores de tenant en el esquema actual. La incorporación de capacidades comerciales adicionales deberá evaluarse según requisitos de cada cliente, incluyendo obligaciones de privacidad, facturación y protección al consumidor que queden fuera del alcance funcional inicial.

## 7.7. Operación y recuperación

| Área | Requisito operativo objetivo |
| --- | --- |
| Entrega de versiones | Construir y probar una imagen versionada, ejecutar migraciones coordinadas, desplegar y verificar salud; definir reversión de versión compatible con el esquema. |
| Salud y recursos | Actuator para comprobaciones de vida y disponibilidad. La comprobación de vida no debe reiniciar la API por fallos temporales de dependencias externas; la disponibilidad debe reflejar su capacidad de atender tráfico. No exponer detalles sensibles de Actuator públicamente. |
| Logs y métricas | Registrar errores HTTP, latencia, incidencias de pago, reservas pendientes, notificaciones fallidas y disponibilidad de dependencias; correlación sin registrar tokens, secretos ni datos sensibles innecesarios. |
| Backups | Copias periódicas y protegidas de MariaDB; comprobar restauración. Definir recuperación y retención de objetos en R2 y asegurar que las referencias restauradas conserven sus archivos. |
| Fallos de integraciones | Mantener reservas mientras no exista evidencia económica suficiente; reintentar conciliación, recuperar reclamos de notificaciones y realizar compensaciones de R2. |
| Seguridad | HTTPS, acceso restringido a servicios internos, CORS por entorno, límites de tráfico, actualizaciones de dependencias y rotación de secretos. La entrada no debe confiar en cabeceras de IP reenviadas por clientes no autorizados. |
| Runbook | Documentar despliegue, recuperación de base de datos, indisponibilidad de dependencias, conciliación manual y fallos de notificación cuando se defina la plataforma. |

Los objetivos de capacidad, latencia, disponibilidad, RPO (pérdida de datos admisible) y RTO (tiempo de recuperación admisible), las alertas, periodicidad de backups y dimensionamiento se definirán antes de un despliegue comercial según los requisitos y presupuesto del comercio. No se garantiza un SLA sin verificar la infraestructura y las pruebas correspondientes.

La política detallada de protección contra abusos, errores de Redis, secretos y observabilidad se desarrolla en [Conceptos transversales](08_conceptos_transversales.md). Los criterios verificables y riesgos se consolidarán en [Requisitos de calidad](10_requisitos_de_calidad.md) y [Riesgos y deuda técnica](11_riesgos_y_deuda_tecnica.md).
