# 11. Riesgos y deuda técnica

Esta sección identifica los riesgos derivados de los requisitos y las decisiones arquitectónicas de CartFlow, así como la deuda técnica documentada en la revisión anterior. No constituye un tablero de avance ni afirma que los mecanismos de mitigación ya estén implementados. Las decisiones aceptadas se describen en [ADR](09_decisiones_arquitectonicas.md) y sus criterios de comprobación en [Requisitos de calidad](10_requisitos_de_calidad.md).

## 11.1. Criterio de evaluación

El impacto se clasifica como **crítico** cuando puede comprometer operaciones económicas o acceso a información sensible; **alto** cuando puede causar pérdida de datos, indisponibilidad significativa o incumplimiento de una regla esencial; **medio** cuando afecta principalmente mantenimiento, recuperación o experiencia sin comprometer por sí solo la integridad esencial. Son estimaciones cualitativas del impacto si el riesgo se materializa, no probabilidades medidas ni incidentes observados.

Se distinguen riesgos de diseño/implementación, riesgos de operación y deuda identificada anteriormente. Una mitigación aprobada en arquitectura no cierra el riesgo hasta contar con evidencia de implementación y verificación.

## 11.2. Riesgos de diseño e implementación

| ID | Riesgo y consecuencia | Impacto | Mitigación objetivo | Verificación |
| --- | --- | --- | --- | --- |
| R-01 | Reutilización de JWT emitidos antes de desactivar una cuenta; la reactivación podría restaurar acceso antiguo. | Alto | Migrar `token_version`, incrementar al desactivar, validar estado, rol y versión actuales; rechazar tokens anteriores incompatibles. | Q-S03; ADR-001 |
| R-02 | Acceso a recursos ajenos o privilegios indebidos por comprobaciones incompletas. | Crítico | Validar rol y propiedad en servicios, no confiar en IDs de usuario enviados por clientes; pruebas de autorización y cambios de rol. | Q-S01–03 |
| R-03 | Fuerza bruta, enumeración de cuentas o abuso de correos. | Alto | Límites por IP/cuenta, protección perimetral, claves de contador normalizadas y acotadas, respuestas cuidadosas; revisar el contrato que distingue cuentas existentes sin cambiar las HU unilateralmente. | Q-S04; ADR-009 |
| R-04 | El esquema solo conserva el token de verificación vigente; al invalidarlo se pierde información necesaria para distinguir usado/expirado de inexistente. | Alto | Diseñar evidencia limitada de tokens usados/expirados, preferiblemente mediante huellas no reversibles y retención definida, o revisar explícitamente HU-017 antes de cambiar códigos. | HU-017; 8.1, 8.13 |
| R-05 | Reinicios, pérdida de contadores o concurrencia permiten superar la cuota de reenvíos; un fallo SMTP puede dejar una cuenta pendiente sin correo. | Alto | Control durable coordinado por cuenta, definir semántica de intentos admitidos y fallos SMTP; recuperación del registro/reenvío sin anular las reglas de verificación. | HU-001, HU-018; Q-S04 |
| R-06 | Sobreventa, inventario negativo o reserva duplicada durante checkout. | Crítico | Reserva previa transaccional en `product_variant`, bloqueos en orden estable, constraints y único pendiente por cliente. Validar disponibilidad dentro de la transacción. | Q-I01–02, Q-I05; ADR-012 |
| R-07 | Confirmación fraudulenta por webhook falsificado o datos incompatibles. | Crítico | Validar autenticidad según Wompi, consultar transacción, contrastar referencia, importe, moneda, ambiente y comercio; registrar discrepancias. | Q-S05; ADR-014 |
| R-08 | Eventos repetidos o fuera de orden, aprobaciones múltiples o tardías provocan efectos económicos duplicados. | Crítico | Procesamiento idempotente, identificador de transacción único, un pago aplicado por pedido, transacciones coordinadas e incidencias auditables. | Q-R01, Q-R03; ADR-014 |
| R-09 | Liberar inventario prematuramente o mantener reservas indefinidamente ante resultados de pago inciertos. | Alto | No liberar por expiración local ni primer rechazo; validar comportamiento de Wompi Sandbox, conciliar IDs conocidos y revisar evidencia cuando no se conozca la transacción. Alertar por antigüedad; liberar solo cuando sea seguro. | Q-R02; HU-015, HU-061 |
| R-10 | Se pierde la respuesta de inicio de checkout y el cliente no puede recuperar su pedido pendiente. | Alto | Definir recuperación de parámetros para el mismo pedido/referencia y preservar expiración e importe; no crear una segunda reserva para eludir el pendiente. Revisar el contrato de HU-013 antes de añadir endpoint o respuesta nueva. | HU-013; 6, 8.13 |
| R-11 | Pérdida de actualizaciones del carrito o eliminación de ítems añadidos/modificados durante el pago. | Alto | Serializar mutaciones del carrito, versión por ítem y eliminación condicionada a ID/versión del snapshot. | Q-I03; ADR-008 |
| R-12 | Alterar información histórica al editar productos, variantes, correo o direcciones. | Alto | Snapshots inmutables en pedido, ítems y dirección; impedir eliminaciones físicas incompatibles con historial. | Q-I04; ADR-013 |
| R-13 | Inconsistencias entre R2 y MariaDB, imágenes huérfanas o eliminación de objetos referenciados. | Alto | Compensación recuperable, reconciliación/limpieza persistente, validar referencias antes de eliminar; controlar acceso a credenciales y política de entrega de URLs. | Q-R06; ADR-011 |
| R-14 | Pérdida de notificaciones, envíos duplicados o reintentos ilimitados. | Alto | Outbox transaccional, clave de evento, reclamo temporal con token, reintentos acotados y estado `FAILED` observable. Reconocer ventana de duplicación SMTP; definir contenido histórico y tratamiento operativo. | Q-R04–05; ADR-015 |
| R-15 | Asignaciones contradictorias, respuestas posteriores al cierre o exceso de cuota de tickets por concurrencia. | Alto | Coordinación transaccional sobre usuario/ticket, verificar administrador activo y estado/propiedad, guardar notificación en la misma transacción. | Q-I06, Q-I08 |
| R-16 | Variantes, asociaciones de imágenes o direcciones predeterminadas inconsistentes por validación incompleta. | Alto | Claves y constraints SQL, validar conjunto de atributos, pertenencia y cardinalidad, serializar operaciones de direcciones y asociaciones cuando corresponda. | Q-I05, Q-I07; ADR-010 |

## 11.3. Riesgos de despliegue y operación

| ID | Riesgo y consecuencia | Impacto | Mitigación objetivo | Verificación |
| --- | --- | --- | --- | --- |
| RO-01 | Caída de Redis afecta operaciones protegidas contra abuso; pérdida de claves debilita límites temporales. | Alto | Redis privado, timeouts, monitorización y política explícita de `503` propuesta para operaciones dependientes; sin fallback silencioso. Cuotas estrictas persistidas en MariaDB. | Q-R07, Q-E01; ADR-009 |
| RO-02 | Réplicas con configuración distinta o contadores locales permiten eludir límites; claves JWT incompatibles invalidan peticiones legítimas. | Alto | Misma configuración por instalación, Redis compartido al escalar, validación de arranque y pruebas entre instancias. | Q-E01; ADR-017 |
| RO-03 | Procesos `@Scheduled` ejecutados simultáneamente generan trabajos duplicados o conflictos. | Alto | Reclamos persistentes de notificaciones, coordinación de conciliación, idempotencia y recuperación tras reinicios. | Q-E02, Q-R05 |
| RO-04 | Pérdida de MariaDB o de objetos R2, backups inutilizables o restauración incoherente. | Crítico | Backups protegidos y probados, estrategia de recuperación de objetos y referencias, RPO/RTO acordados, runbook de restauración. | Q-R08; 7.7 |
| RO-05 | Exposición de secretos, servicios internos, cabeceras de IP no confiables o detalles sensibles de Actuator. | Crítico | Secretos externos, TLS, acceso privado, restricciones de proxy y CORS, configuración segura de Actuator y rotación de credenciales. | Q-S06; 7.7, 8.9 |
| RO-06 | Configuración compartida accidentalmente entre comercios o ambientes. | Crítico | BD y permisos independientes, claves JWT y Wompi por instalación/ambiente, aislamiento de R2, Redis y SMTP; pruebas de aislamiento antes de habilitar tráfico. | Q-M04; ADR-016 |
| RO-07 | Saturación del monolito, MariaDB o pools al incrementar réplicas; caída de instancia única. | Alto | Pruebas de carga, health checks, límites de recursos, dimensionamiento de pools y escalamiento basado en métricas. Una instancia inicial no implica alta disponibilidad. | Q-E01–03; 7.4, 10.3 |
| RO-08 | Una migración incompatible o un despliegue fallido interrumpe el servicio o altera datos. | Alto | Flyway coordinado, prueba de actualización, backup previo cuando corresponda, estrategia de compatibilidad y recuperación; no presumir reversión automática de DDL. | Q-M03; ADR-003 |
| RO-09 | Dependencia de proveedor de alojamiento, cuotas SMTP, pasarela de pagos o almacenamiento externo. | Alto | Evaluar compatibilidad, límites, costos, timeouts y recuperación; conservar portabilidad del artefacto y aislar adaptadores. Verificar Wompi y SMTP antes de producción. | Q-R02, Q-R04, Q-E03; 7.5 |
| RO-10 | Incidentes económicos o trabajos pendientes pasan inadvertidos por falta de observabilidad. | Alto | Actuator, logs correlacionados y métricas de antigüedad de reservas, incidencias y notificaciones; umbrales y responsables operativos definidos por instalación. | 8.11, 10.3 |
| RO-11 | Comercializar la solución sin requisitos específicos del negocio o sin revisar obligaciones aplicables. | Alto | Antes de activar pagos reales, evaluar privacidad, protección al consumidor, facturación, devoluciones, logística, términos y políticas del comercio; ampliar requisitos cuando corresponda. No asumir que el alcance académico cubre la operación comercial. | 1, 2, 7.6 |

## 11.4. Deuda técnica y hallazgos anteriores

La versión anterior de esta sección registraba hallazgos de una revisión del código y configuración. Se conservan como antecedentes **pendientes de revalidación contra la rama vigente**: esta revisión es documental y no incluye una nueva auditoría del repositorio Java. Si un hallazgo ya fue corregido, deberá actualizarse su estado con evidencia en lugar de volver a introducir el problema.

| ID | Hallazgo documentado anteriormente | Impacto | Acción objetivo |
| --- | --- | --- | --- |
| TD-01 | `ddl-auto=update`, esquema sin migraciones versionadas. | Alto | Definir baseline de Flyway compatible con la BD existente, migraciones versionadas y `ddl-auto=validate`; comprobar constraints y recuperación. |
| TD-02 | Pruebas limitadas a `@SpringBootTest` dependiente del entorno local, sin tests unitarios aislados documentados. | Alto | Incorporar pruebas JUnit/Mockito, contrato HTTP, Testcontainers y concurrencia; automatizar regresiones. |
| TD-03 | Nombre `expiracionMinutos` inconsistente con el uso en milisegundos de `jwt.expiration`. | Medio | Verificar código vigente; utilizar duración tipada o nombre explícito, validar una hora y probar expiración. |
| TD-04 | Orígenes CORS de localhost codificados en `SecurityConfig`. | Medio | Externalizar orígenes por instalación/ambiente y comprobar política efectiva. |
| TD-05 | Revisión formal de seguridad pendiente en la documentación anterior. | Alto | Revisar JWT, BCrypt, roles, propiedad, errores, secretos, límites y webhooks; incorporar pruebas de seguridad y revisión de dependencias. |

El esquema de referencia sustituye el token único de `user` por un historial `email_verification_token`. La retención de resúmenes y fechas debe preservar la distinción requerida por HU-017 y la cuota de HU-018; no se realiza purga arbitraria sin acordar el contrato y los requisitos de privacidad. Las incidencias y mitigaciones de la pasarela anterior se sustituyen por las relativas a Wompi.

## 11.5. Decisiones y trabajos pendientes de concreción

Los siguientes trabajos están derivados de decisiones aprobadas y de los límites documentados en [8.13](08_conceptos_transversales.md#813-detalles-técnicos-pendientes-de-concreción). No son funcionalidades nuevas ni deuda automáticamente atribuible al código existente.

| Tema | Entregable o condición de cierre | Momento recomendado | Riesgos relacionados |
| --- | --- | --- | --- |
| Migraciones y JWT | Baseline o migración de `token_version` y `activation_blocked`, validación de estado/rol/versión; pruebas de reactivación. | Antes de implementar o completar administración de cuentas. | TD-01, R-01 |
| Verificación de correo | Implementar el historial y bloqueo administrativo del SQL, probar consumo único, cuota, recuperación SMTP y retención; migrar tokens existentes si se conservan datos. | Antes de completar los flujos de verificación. | R-04, R-05 |
| Rate Limiting | Elegir biblioteca/algoritmo, límites de abuso, TTL, claves, IP confiable y validar política de fallo; configurar modos `local`/`redis`. | Antes de exponer autenticación públicamente. | R-03, RO-01, RO-02 |
| Checkout y conciliación | Validación Sandbox de expiración, reintentos y eventos; contrato de recuperación del pendiente, coordinación y evidencia para resolución sin ID conocido. | Antes de habilitar pagos. | R-06–10 |
| Almacenamiento R2 | Mecanismo durable de compensación o reconciliación, control de referencias y entrega de imágenes. | Antes de publicar gestión de imágenes. | R-13 |
| Notificaciones | Timeouts, duración de reclamos, máximo y backoff de reintentos, contenido necesario por evento y tratamiento de `FAILED`. | Antes de habilitar trabajos de correo de pedidos/soporte. | R-14, RO-03 |
| Contrato y pruebas | OpenAPI consistente, regresiones, pruebas de concurrencia y aislamiento sobre servicios reales de prueba. | A medida que se implementa cada módulo. | TD-02, TD-05 |
| Infraestructura comercial | Seleccionar proveedor y SMTP, aislamiento, backups, restauración, RPO/RTO, alertas, runbook, capacidad y requisitos del comercio. | Antes del primer despliegue comercial. | RO-04–11 |

## 11.6. Criterios de revisión y salida a producción

Antes de habilitar pagos reales y acceso comercial, se requiere evidencia de que los escenarios críticos de seguridad, inventario, confirmación/conciliación y recuperación se satisfacen; que el esquema se puede reproducir y restaurar; y que los secretos y datos se encuentran aislados por instalación. Los riesgos residuales deben registrarse y ser aceptados de manera explícita por el responsable de operación y del comercio, sin tratar una mitigación escrita como prueba de su eficacia.

Los riesgos deben revisarse al modificar las HU, el esquema, las integraciones, la topología de despliegue o los ADR correspondientes. El seguimiento de tareas concretas permanece en GitHub Projects; esta sección conserva la explicación arquitectónica y las condiciones de verificación.
