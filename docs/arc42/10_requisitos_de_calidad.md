# 10. Requisitos de calidad

Esta sección concreta los objetivos de calidad de la [sección 1](01_introduccion_y_objetivos.md) mediante escenarios verificables. Describe la arquitectura objetivo: los criterios son condiciones de aceptación, no resultados de pruebas ya ejecutadas. Las reglas funcionales completas se mantienen en [Épicas e historias de usuario](../epicas-y-hu.md).

## 10.1. Objetivos y prioridades

| Prioridad | Atributo | Resultado esperado |
| ---: | --- | --- |
| 1 | Seguridad | Proteger identidad, permisos, recursos, información personal y operaciones económicas. |
| 2 | Integridad de datos | Preservar invariantes de inventario, pedidos, carrito y demás datos bajo concurrencia. |
| 3 | Confiabilidad y recuperabilidad | Mantener un estado económico consistente ante fallos, duplicados y reinicios; recuperar el trabajo pendiente. |
| 4 | Mantenibilidad y reutilización | Facilitar cambios por módulo, pruebas reproducibles e instalaciones independientes por comercio. |
| 5 | Escalabilidad y portabilidad | Ejecutar el mismo backend en una o varias instancias, sin dependencia de un proveedor de alojamiento específico. |

La claridad del contrato REST es un objetivo complementario aplicable a todos los módulos. Ante un resultado de pago incierto, se prioriza la integridad económica sobre liberar inmediatamente una reserva o completar una respuesta satisfactoria.

## 10.2. Escenarios de calidad

Cada escenario identifica la condición de ejecución, el estímulo, la respuesta esperada y su criterio de verificación. Los valores numéricos proceden de las HU o de decisiones aceptadas; las cantidades de solicitudes de prueba son ejemplos mínimos de verificación, no compromisos de capacidad productiva.

### Seguridad

| ID | Contexto y estímulo | Respuesta esperada y criterio de aceptación | Referencia |
| --- | --- | --- | --- |
| Q-S01 | Consumidor sin JWT válido o con rol insuficiente accede a un endpoint protegido. | `401` para autenticación ausente/inválida; `403` para rol insuficiente. Ningún dato protegido ni cambio persistente. Verificar la matriz de endpoints públicos y protegidos. Probar HU-017: token usado, sustituido o expirado retorna `400`, desconocido `404`; consumo único atómico. | HU-003, HU-009, HU-017, HU-027; ADR-001 |
| Q-S02 | Un cliente intenta consultar o modificar un recurso de otro cliente. | `404` en operaciones de recursos propios que así lo establezcan las HU; ninguna lectura o modificación ajena. Probar direcciones, ítems, pedidos y tickets con dos cuentas. | HU-010, HU-032–035, HU-058, HU-062 |
| Q-S03 | Un administrador cambia el rol o desactiva y posteriormente reactiva una cuenta con JWT vigente. | El rol vigente se refleja en la siguiente petición; los JWT anteriores a la desactivación se rechazan durante y después de ella; solo un nuevo login válido permite acceso tras reactivación. La desactivación propia o pérdida del propio rol administrativo se rechaza según HU-029. Verificar además que consumir un enlace de correo no reactive una cuenta bloqueada administrativamente. | HU-002, HU-029; ADR-001 |
| Q-S04 | Se supera un umbral configurado de login o registro, o el límite de reenvío de verificación. | `429` al superar el límite aplicable; máximo tres reenvíos por hora por cuenta, incluso ante reinicios y pérdida de contadores temporales. En reenvío, el cuarto se rechaza conforme al contrato de HU-018. Probar cuota persistente y concurrencia con historial de tokens; un reenvío admitido cuyo SMTP falla conserva el cupo consumido. Umbrales de abuso distintos de la cuota funcional quedan por calibrar. | HU-018; ADR-009; 8.2 |
| Q-S05 | Llega un evento de pago con firma inválida, referencia, importe, moneda o ambiente incompatibles. | No se confirma ningún pedido ni se consume inventario por el evento inválido. Firma inválida: `401`; discrepancias autenticadas se registran y gestionan según HU-014/HU-061, sin aplicar un pago no verificado. | HU-014, HU-061; ADR-014 |
| Q-S06 | Se inspeccionan respuestas HTTP, logs, imagen de despliegue y configuración. | No aparecen contraseñas, hashes, tokens completos, secretos de integraciones ni datos de tarjeta; BCrypt protege las contraseñas persistidas; secretos fuera del repositorio y de la imagen. | ADR-001, ADR-002, ADR-016; 8.9 |

### Integridad de datos

| ID | Contexto y estímulo | Respuesta esperada y criterio de aceptación | Referencia |
| --- | --- | --- | --- |
| Q-I01 | Dos clientes intentan comprar simultáneamente la última unidad disponible de la misma variante. | Como máximo un pedido obtiene la reserva de esa unidad. En todos los estados confirmados de la BD se cumple `0 <= reserved_stock <= stock`; el competidor recibe conflicto si no dispone de unidades. | HU-013; ADR-012 |
| Q-I02 | Dos peticiones concurrentes del mismo cliente intentan iniciar checkout. | Como máximo un pedido `PENDING_PAYMENT` por cliente; no existen reservas duplicadas ni pedidos parciales; la segunda petición recibe el conflicto y referencia previstos si ya existe un pendiente. | HU-013; ADR-012 |
| Q-I03 | Un cliente modifica su carrito mientras está pagando, o dos peticiones agregan la misma variante. | Las adiciones se acumulan sin perder actualizaciones; existe un único ítem por carrito/variante. La confirmación elimina solo ítems cuyo ID y versión coinciden con el snapshot del pedido. Los ítems nuevos o modificados permanecen. | HU-009, HU-010, HU-014; ADR-008 |
| Q-I04 | Se cambia precio, nombre, atributos o dirección después de crear un pedido. | Los datos históricos del pedido no cambian. Verificar igualdad del precio unitario, atributos, nombre, SKU, correo y dirección almacenados antes y después de la modificación. | HU-013, HU-016, HU-058, HU-060; ADR-013 |
| Q-I05 | Se intenta crear una variante con combinación duplicada, valor ajeno al atributo o conjunto incompleto de atributos; o se intenta reducir stock por debajo del reservado. | La operación inválida se rechaza según su HU y no deja registros parciales. Las restricciones SQL y validaciones de servicio preservan combinaciones únicas, pertenencia de valores y stock válido. | HU-004, HU-041, HU-044; ADR-010, ADR-012 |
| Q-I06 | Se crean tickets en paralelo para el mismo cliente dentro de una hora. | Con cero creaciones previas, como máximo tres creaciones exitosas dentro de la ventana móvil; las restantes reciben `429`. Un rollback no consume cuota. Ticket y notificación inicial se confirman juntos. | HU-021; 8.2, ADR-015 |
| Q-I07 | Se registran, eliminan o cambian direcciones predeterminadas concurrentemente. | Un usuario con direcciones conserva exactamente una predeterminada; con cero direcciones no existe predeterminada. Al eliminar la predeterminada se aplica la selección estable prevista en HU-034. No se modifican direcciones ajenas. | HU-031, HU-034, HU-035 |
| Q-I08 | Dos administradores toman simultáneamente un ticket o se intenta responder mientras se cierra. | Una sola asignación válida; las operaciones respetan el estado y responsable vigentes de forma serializada. No existen respuestas aceptadas después del cierre. Los cambios y notificaciones correspondientes se confirman juntos. | HU-023, HU-025, HU-026, HU-064 |

### Confiabilidad y recuperabilidad

| ID | Contexto y estímulo | Respuesta esperada y criterio de aceptación | Referencia |
| --- | --- | --- | --- |
| Q-R01 | Se entrega varias veces el mismo evento de aprobación de Wompi, incluso en paralelo. | Un único pago aplicado por pedido, un único consumo de la reserva y una única notificación lógica de confirmación si se implementa HU-020. Los duplicados no alteran nuevamente stock ni carrito. | HU-014, HU-020; ADR-014, ADR-015 |
| Q-R02 | El checkout vence, el cliente abandona el navegador o Wompi devuelve un resultado no definitivo. | No se libera la reserva por tiempo transcurrido, cierre de navegador o primer rechazo si aún existe incertidumbre. Se conserva el pendiente y se concilia; solo se libera con evidencia suficiente de que no existe aprobación ni pago pendiente y no puede iniciarse otro pago por esa referencia. | HU-015, HU-061; ADR-012, ADR-014 |
| Q-R03 | Se recibe una aprobación tardía, duplicada con otra transacción, o una anulación posterior a confirmación. | Registrar incidencia con evidencia, sin consumir/liberar inventario por segunda vez ni revertir automáticamente la venta. Las decisiones de conciliación quedan auditadas. | HU-014, HU-061; ADR-014 |
| Q-R04 | SMTP falla después de confirmar un pedido o crear/responder un ticket. | Los datos de negocio permanecen confirmados; la notificación pendiente es recuperable mediante reintentos y queda observable si falla definitivamente. No se garantiza entrega SMTP exactamente una vez. | HU-020, HU-021, HU-023, HU-026; ADR-015 |
| Q-R05 | Una instancia se detiene tras reclamar una notificación; otra intenta procesarla. | No existe más de un reclamo vigente por trabajo; al vencer la concesión se recupera la notificación; un ejecutor con token de reclamo obsoleto no puede sobrescribir el estado posterior. Se admite duplicación SMTP ante resultado de envío incierto. | ADR-015, ADR-017; 8.6 |
| Q-R06 | R2 almacena un objeto y falla la transacción SQL, o se confirma la eliminación lógica y falla la eliminación física. | No quedan referencias publicadas a cargas fallidas; se registra o detecta trabajo de compensación recuperable. La limpieza no elimina objetos todavía referenciados. La reconciliación de huérfanos debe demostrarse una vez definido su mecanismo. | HU-045, HU-046; ADR-011 |
| Q-R07 | Redis deja de responder en el modo distribuido. | Conforme a la política propuesta en 8.2, las operaciones de autenticación/reenvío que requieren el limitador fallan temporalmente con `503`, no con `429`, sin fallback silencioso. Las operaciones independientes continúan si sus dependencias funcionan. Probar recuperación de conexión y tiempos de espera acotados. | ADR-009; 8.2 |
| Q-R08 | Se restaura una copia de seguridad en un entorno aislado. | La aplicación inicia con esquema compatible; los datos restaurados cumplen invariantes y las referencias de imágenes conservadas se verifican. Medir pérdida efectiva y tiempo de recuperación frente a RPO/RTO acordados. | 7.7; ADR-003, ADR-017 |

### Mantenibilidad, contrato y reutilización

| ID | Contexto y estímulo | Respuesta esperada y criterio de aceptación | Referencia |
| --- | --- | --- | --- |
| Q-M01 | Se agrega o modifica una funcionalidad de catálogo. | La lógica permanece en su módulo; otros módulos consumen contratos definidos, no replican sus reglas. Revisar dependencias y evitar ciclos; las pruebas de regresión de módulos afectados pasan. | ADR-004, ADR-010 |
| Q-M02 | Un consumidor envía datos inválidos o provoca un conflicto funcional. | Código HTTP y estructura de error coherentes con la HU y OpenAPI; no se exponen excepciones internas ni entidades JPA. Probar validaciones, conflictos y errores de seguridad. | ADR-005, ADR-006; 8.3 |
| Q-M03 | Se instala una versión sobre MariaDB vacía o se actualiza una instalación existente. | Flyway ejecuta migraciones reproducibles; `ddl-auto=validate` valida el mapeo y la aplicación arranca solo con esquema compatible. Pruebas específicas comprueban CHECK, claves y columnas generadas; Hibernate validate no sustituye estas pruebas. | ADR-003 |
| Q-M04 | Se configura CartFlow para un segundo comercio. | El mismo artefacto se ejecuta con configuración propia, credenciales y BD aisladas. No hay acceso cruzado a datos, imágenes, contadores ni credenciales de pago; no se requiere modificar el código para cambiar parámetros contemplados. | ADR-016; 7.6 |

### Escalabilidad y portabilidad

| ID | Contexto y estímulo | Respuesta esperada y criterio de aceptación | Referencia |
| --- | --- | --- | --- |
| Q-E01 | Se distribuyen peticiones de una misma cuenta entre dos instancias con Redis compartido. | El límite efectivo es el configurado para toda la instalación, no el doble; una petición protegida válida puede atenderse en cualquiera de las réplicas sin afinidad de sesión. | ADR-001, ADR-009, ADR-017 |
| Q-E02 | Dos instancias ejecutan procesos programados o reciben webhooks simultáneamente. | Se mantienen los invariantes de Q-R01 y Q-R05; la conciliación coordina sus trabajos y no aplica efectos económicos duplicados. | ADR-014, ADR-015, ADR-017 |
| Q-E03 | Se despliega la misma imagen Docker en otra infraestructura compatible. | La aplicación se configura externamente, conecta con sus dependencias y supera las pruebas de humo y salud; no depende de almacenamiento local de sesión o imágenes ni de APIs propias de una PaaS. | ADR-016, ADR-017; 7.5 |

## 10.3. Objetivos operativos y medición

Los criterios anteriores permiten comenzar las pruebas sin fijar cifras de rendimiento arbitrarias. Los siguientes objetivos cuantitativos se acordarán para cada instalación comercial a partir del volumen previsto, los recursos contratados, las condiciones de los proveedores externos y una línea base medida.

| Indicador | Medición prevista | Objetivo |
| --- | --- | --- |
| Latencia HTTP | Percentiles p50/p95/p99 por operación, diferenciando consultas, login y checkout. | Definir con pruebas de carga representativas. |
| Capacidad | Peticiones por segundo, usuarios concurrentes y tasa de errores bajo carga; registrar réplicas, CPU/RAM, dataset y pool JDBC. | Definir según demanda del comercio. |
| Disponibilidad | Proporción de solicitudes válidas atendidas correctamente o disponibilidad sintética, por flujo; distinguir fallos propios y externos. | Acordar SLI/SLO y ventana de evaluación. |
| Antigüedad de reservas | Tiempo de pedidos pendientes e incidencias abiertas; registrar pendientes que requieren conciliación. | Definir alertas y tiempos de intervención; nunca liberar solo por superar una alerta. |
| Entrega de notificaciones | Antigüedad de pendientes, tasa de fallos, intentos y reclamos vencidos. | Definir intervalos, máximo de intentos y alertas. |
| Recuperación de datos | RPO (pérdida admisible) y RTO (tiempo de recuperación admisible), medidos en restauraciones. | Acordar antes de producción. |
| Calidad del código | Resultados de pruebas, cobertura de ramas relevantes, dependencias cíclicas y hallazgos de seguridad. | Priorizar flujos críticos; fijar umbrales tras línea base, sin sustituir pruebas significativas por porcentaje. |

La observabilidad se apoya en Actuator y logging según [8.11](08_conceptos_transversales.md#811-observabilidad-y-operación). Las métricas deben evitar identificadores personales o etiquetas de cardinalidad no acotada. No se afirma un SLA, una capacidad máxima ni una latencia garantizada antes de medir y validar el entorno real.

## 10.4. Estrategia de verificación

| Nivel | Evidencia esperada |
| --- | --- |
| Unitario y contrato HTTP | JUnit/Mockito, validaciones, transiciones de estados, autorización y códigos definidos en OpenAPI. |
| Integración | Testcontainers con MariaDB y Redis cuando corresponda; esquema Flyway, restricciones, consultas y comportamiento real de transacciones. |
| Concurrencia | Solicitudes simultáneas con barreras y verificación de estado final; stock, carrito, tickets, direcciones, pagos, límites y reclamos. |
| Integraciones externas | Wompi Sandbox para expiración, reintentos y conciliación; bucket R2 y correo de pruebas; simulación de respuestas erróneas, timeouts y duplicados. |
| Operación y escalamiento | Dos instancias contra almacenes compartidos, reinicios controlados, fallos de dependencias, pruebas de humo y restauración. |

Las pruebas deben verificar efectos persistentes y ausencia de cambios indebidos, no solo códigos HTTP. Para reproducibilidad, registrar versión de la aplicación, migraciones, configuración no sensible, entorno, estímulos y resultados. Los hallazgos se trasladan a [Riesgos y deuda técnica](11_riesgos_y_deuda_tecnica.md); los resultados de pruebas se conservan fuera de esta especificación estable.
