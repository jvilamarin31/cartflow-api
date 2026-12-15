# 6. Vista de tiempo de ejecución

Esta vista describe interacciones representativas de la arquitectura objetivo. Se seleccionan los escenarios con mayor relevancia para la seguridad, consistencia, concurrencia e integración con sistemas externos. Los diagramas muestran servicios conceptuales y límites transaccionales, no nombres definitivos de clases ni un contrato exhaustivo de endpoints. Los criterios completos de cada operación se encuentran en [Épicas e historias de usuario](../epicas-y-hu.md).

En las secuencias se simplifican las validaciones comunes de entrada, autenticación y autorización cuando no constituyen el propósito central del escenario. Las operaciones SQL relacionadas con una misma modificación de negocio se ejecutan atómicamente; las llamadas a Wompi, R2 y SMTP no forman parte de la transacción SQL.

## 1. Registro y verificación de cuenta

**HU:** [HU-001](../epicas-y-hu.md#hu-001), [HU-017](../epicas-y-hu.md#hu-017).

El registro crea una cuenta aún no habilitada para iniciar sesión, almacena la contraseña con BCrypt y genera un token de verificación de un solo uso con vigencia de ocho horas. El correo se solicita una vez persistida la cuenta. La verificación válida actualiza la cuenta e invalida el token de forma atómica.

```mermaid
sequenceDiagram
    actor C as Visitante
    participant A as Autenticación
    participant U as Usuarios
    participant DB as MariaDB
    participant N as Notificaciones
    participant SMTP as Servicio SMTP
    C->>A: Registrar email, contraseña y nombre
    A->>A: Validar datos y límite de abuso
    A->>U: Crear cuenta no verificada y token
    U->>DB: Insertar cuenta y resumen del token INITIAL (transacción)
    alt Email duplicado
        DB-->>U: Conflicto de unicidad
        U-->>A: Registro rechazado
        A-->>C: 409 Conflict
    else Registro persistido
        DB-->>U: Commit
        U-->>A: Cuenta creada
        A->>N: Solicitar correo de verificación
        N->>SMTP: Enviar enlace
        SMTP-->>N: Resultado del envío
        N-->>A: Resultado
        alt SMTP acepta el mensaje
            A-->>C: 201 Created
        else Fallo o resultado incierto
            A-->>C: 503 Service Unavailable
        end
        C->>A: Verificar token recibido (si lo recibió)
        A->>U: Validar token y verificar cuenta
        U->>DB: Bloquear cuenta, marcar token usado y verificar sin eludir bloqueo administrativo
        DB-->>U: Commit
        U-->>A: Cuenta verificada
        A-->>C: 200 OK
    end
```

Entrada inválida: `400`; email duplicado: `409`. El resumen SHA-256 identifica el token en `email_verification_token`: token usado, expirado o sustituido → `400`; desconocido → `404`. El token válido se consume y se verifica el correo en una sola transacción. Si existe bloqueo administrativo, no se activa la cuenta. La política técnica propuesta ante fallo SMTP es conservar la cuenta y el token persistidos, devolver `503` y permitir recuperación mediante HU-018 dentro de su cuota. No se promete outbox de verificación ni se mantiene una transacción SQL abierta durante SMTP. Véanse 8.1 y 8.6.

## 2. Inicio de sesión y acceso protegido

**HU:** [HU-002](../epicas-y-hu.md#hu-002), [HU-003](../epicas-y-hu.md#hu-003), [HU-029](../epicas-y-hu.md#hu-029).

El limitador de autenticación comprueba los intentos por IP y cuenta según la política configurada, utilizando Redis o el proveedor local. Si las credenciales son válidas y la cuenta está activa y verificada, se emite un JWT con vigencia de una hora y su versión vigente. Los permisos se obtienen del estado actual de la cuenta en cada solicitud protegida, no de un rol obsoleto incluido en el token.

```mermaid
sequenceDiagram
    actor C as Cliente
    participant A as Autenticación
    participant L as Limitador configurado
    participant S as Seguridad de la API
    participant U as Usuarios
    participant DB as MariaDB
    C->>A: POST /api/auth/login
    A->>L: Evaluar límites por IP y cuenta
    L-->>A: Decisión
    alt Límite superado
        A-->>C: 429 Too Many Requests
    else Permitido
        A->>U: Consultar cuenta
        U->>DB: Leer credenciales, estado y versión
        DB-->>U: Datos vigentes
        U-->>A: Cuenta
        A->>A: Comprobar contraseña BCrypt y estado
        alt Credenciales válidas y cuenta habilitada
            A-->>C: 200 OK con JWT (1 h, token_version)
        else Credenciales incorrectas o cuenta no habilitada
            A-->>C: 401 o 403 según motivo
        end
    end
    C->>S: GET /api/user/profile con Bearer JWT
    S->>S: Validar firma y expiración
    S->>U: Consultar estado, rol y versión vigentes
    U->>DB: Leer cuenta
    DB-->>U: Datos vigentes
    U-->>S: Cuenta
    alt Token y cuenta válidos, acceso autorizado
        S->>U: Ejecutar consulta con identidad autenticada
        U-->>C: 200 OK con perfil
    else Token inválido o versión incompatible
        S-->>C: 401 Unauthorized
    else Rol insuficiente
        S-->>C: 403 Forbidden
    end
```

Las cuentas desactivadas no pueden iniciar sesión ni acceder a recursos protegidos. Los límites de login no fijados por las HU, los códigos concretos para una cuenta desactivada y la respuesta ante indisponibilidad del limitador se concretarán en [Conceptos transversales](08_conceptos_transversales.md) y el contrato OpenAPI. No se almacenan sesiones de servidor.

## 3. Reenvío de correo de verificación

**HU:** [HU-018](../epicas-y-hu.md#hu-018).

```mermaid
sequenceDiagram
    actor C as Usuario no verificado
    participant A as Autenticación
    participant L as Control de reenvíos
    participant U as Usuarios
    participant DB as MariaDB
    participant N as Notificaciones
    participant SMTP as Servicio SMTP
    C->>A: Solicitar nuevo enlace
    A->>L: Evaluar controles de abuso y cuota persistente
    alt Tres reenvíos admitidos en la última hora
        A-->>C: 429 Too Many Requests
    else Permitido
        A->>U: Renovar token de cuenta no verificada
        U->>DB: Bloquear cuenta, revalidar cuota y reemplazar token (transacción)
        alt Cuenta inexistente, verificada o cuota excedida
            U-->>A: Operación rechazada
            A-->>C: 404, 400 o 429
        else Cuenta válida
            DB-->>U: Commit de nuevo token RESEND (8 h)
            U-->>A: Token renovado
            A->>N: Solicitar nuevo correo
            N->>SMTP: Enviar enlace
            SMTP-->>N: Resultado
            N-->>A: Resultado
            alt SMTP acepta el mensaje
                A-->>C: 200 OK
            else Fallo o resultado incierto
                A-->>C: 503 Service Unavailable
            end
        end
    end
```

El token anterior se marca `invalidated_at` y permanece como evidencia; el nuevo se registra con `purpose=RESEND`. Bajo bloqueo de la fila del usuario se cuentan con una lectura actual (sin reutilizar una instantánea anterior al bloqueo) los reenvíos admitidos en la última hora y se comprueba que sean menos de tres antes de insertar el nuevo token. La decisión definitiva de cuota se realiza dentro de esa transacción, incluso si una evaluación preliminar ya fue favorable. Se conserva el intento admitido aunque SMTP falle o su resultado sea incierto; así no se amplía la cuota mediante reintentos. El cuarto recibe `429`. Redis controla abuso, pero MariaDB garantiza el límite durable. Si el envío falla, `503`; el usuario puede solicitar otro enlace cuando tenga cupo. Esta política técnica requiere validación de implementación.

## 4. Desactivación y reactivación de una cuenta

**HU:** [HU-029](../epicas-y-hu.md#hu-029).

```mermaid
sequenceDiagram
    actor A as Administrador
    actor C as Cliente
    participant U as Usuarios
    participant DB as MariaDB
    participant S as Seguridad de la API
    A->>U: Desactivar cuenta de cliente
    U->>DB: Validar, bloquear administrativamente e incrementar token_version (transacción)
    DB-->>U: Commit (versión v+1)
    U-->>A: 200 OK
    C->>S: Solicitud con JWT versión v
    S->>U: Consultar estado y versión
    U-->>S: Inactiva, versión v+1
    S-->>C: Acceso rechazado
    A->>U: Reactivar cuenta
    U->>DB: Retirar bloqueo, activar y conservar versión
    DB-->>U: Commit
    U-->>A: 200 OK
    C->>S: Solicitud con JWT versión v
    S->>U: Consultar estado y versión
    U-->>S: Activa, versión v+1
    S-->>C: 401 Unauthorized
    Note over C,S: Debe iniciar sesión de nuevo
```

El cambio de rol se aplica en la siguiente solicitud protegida. Una desactivación administrativa establece `is_active=false`, `activation_blocked=true` e incrementa `token_version` cuando cambia efectivamente el estado administrativo; reactivar elimina el bloqueo sin reducir la versión. Una cuenta pendiente de verificación nace inactiva y sin bloqueo administrativo. El enlace válido marca `email_verified=true` y activa la cuenta solo si `activation_blocked=false`. Una activación administrativa no sustituye la verificación: login y solicitudes protegidas exigen ambas condiciones. Los campos internos están en el esquema de referencia; falta su implementación y migración en bases existentes.

## 5. Carga de imágenes y compensación de fallos

**HU:** [HU-045](../epicas-y-hu.md#hu-045), relacionada con [HU-046](../epicas-y-hu.md#hu-046) y [HU-056](../epicas-y-hu.md#hu-056).

```mermaid
sequenceDiagram
    actor A as Administrador
    participant P as Catálogo
    participant R2 as Cloudflare R2
    participant DB as MariaDB
    A->>P: Cargar imágenes y asociaciones
    P->>P: Validar formato real, tamaño y datos
    P->>DB: Consultar producto y variantes
    DB-->>P: Datos del catálogo
    P->>R2: Cargar objetos con claves únicas
    alt Error durante la carga
        R2-->>P: Error o carga parcial
        P->>R2: Compensar objetos ya cargados
        P-->>A: 503 si almacenamiento indisponible
    else Objetos almacenados
        R2-->>P: Confirmación
        P->>DB: Bloquear producto, revalidar límites y registrar metadatos y asociaciones
        alt Persistencia y validación correctas
            DB-->>P: Commit
            P-->>A: 201 Created
        else Conflicto o fallo de persistencia
            DB-->>P: Rollback
            P->>R2: Eliminar objetos de la solicitud fallida
            P-->>A: Error correspondiente
        end
    end
    Note over P,R2: Si la compensación falla, conservar evidencia durable para reintentar
```

JPEG, PNG y WebP, máximo 5 MB por archivo; hasta 50 imágenes totales por producto, 8 generales y 8 específicas por variante. La validación final de límites y asociaciones se coordina con operaciones concurrentes; no se acepta persistencia parcial. Las imágenes generales no requieren asociaciones; una específica puede tener cero, una o varias asociaciones del mismo producto. Las referencias históricas, cuando existan, impiden eliminar objetos necesarios. El mecanismo durable de limpieza de objetos huérfanos debe concretarse en la implementación; no se afirma que exista una tabla de trabajos de R2.

## 6. Carrito y disponibilidad vigente

**HU:** [HU-009](../epicas-y-hu.md#hu-009), [HU-010](../epicas-y-hu.md#hu-010), [HU-012](../epicas-y-hu.md#hu-012).

```mermaid
sequenceDiagram
    actor C as Cliente
    participant K as Carrito
    participant P as Catálogo
    participant DB as MariaDB
    participant Q as Consulta de pedido pendiente
    C->>K: Agregar variantId y cantidad
    K->>DB: Iniciar transacción y coordinar carrito del usuario
    K->>P: Consultar variante, actividad y disponibilidad
    P->>DB: Leer catálogo e inventario
    DB-->>P: Precio, stock y reservado
    P-->>K: Condiciones comerciales
    alt Variante válida y cantidad resultante disponible
        K->>DB: Crear carrito si falta y agregar/incrementar ítem
        K->>DB: Actualizar versión y actividad según corresponda
        DB-->>K: Commit
        K-->>C: 200 OK
    else Condición comercial incumplida
        K->>DB: Rollback sin cambios
        K-->>C: 409 Conflict
    end
    C->>K: Consultar carrito
    K->>DB: Leer ítems existentes sin crear carrito
    K->>P: Consultar precios y disponibilidad actuales
    K->>Q: Consultar pedido pendiente del cliente
    K->>K: Calcular subtotales, total, disponibilidad y canCheckout
    K-->>C: 200 OK
```

El carrito es único y persistente por cliente. El primer agregado válido crea carrito e ítem en una transacción; no se crea un carrito al consultarlo vacío. La cantidad se valida contra `stock - reserved_stock`; agregar no reserva inventario. La actualización de cantidad es absoluta: los aumentos requieren disponibilidad, las reducciones pueden realizarse aunque el ítem esté inactivo o continúe excediendo el stock; un no-op conserva versión y fechas. Eliminar o vaciar mantiene el carrito padre y no cancela pedidos pendientes. La consulta incluye ítems no disponibles sin modificarlos y deshabilita `canCheckout` si existe un pedido pendiente o condiciones inválidas. Cantidad inválida: `400`; variante o ítem inexistente/ajeno: `404`; stock insuficiente o inactividad al agregar/aumentar: `409`.

## 7. Creación de pedido y reserva de inventario

**HU:** [HU-013](../epicas-y-hu.md#hu-013).

```mermaid
sequenceDiagram
    actor C as Cliente
    participant O as Pedidos y Pagos
    participant U as Usuarios
    participant K as Carrito
    participant P as Catálogo
    participant DB as MariaDB
    participant W as Wompi Web Checkout
    C->>O: Iniciar compra con dirección propia y revisión del carrito
    O->>DB: Iniciar transacción y coordinar usuario/carrito
    O->>U: Consultar dirección propia y correo
    O->>K: Obtener ítems y versiones
    O->>P: Bloquear variantes en orden estable y validar condiciones vigentes
    P->>DB: Leer disponibilidad y precios bajo coordinación transaccional
    alt Carrito válido, sin pedido pendiente y revisión vigente
        O->>DB: Crear pedido PENDING_PAYMENT y snapshots
        O->>P: Reservar cantidades de todas las variantes
        P->>DB: Incrementar reserved_stock
        O->>DB: Confirmar transacción
        DB-->>O: Commit (reserva RESERVED)
        O->>O: Preparar parámetros firmados y expiración
        O-->>C: 201 Created con referencia y parámetros
        C->>W: Acceder al checkout alojado
    else Validación o persistencia falla
        O->>DB: Rollback
        O-->>C: Error correspondiente
    end
```

La lectura de datos relevantes, revalidación y reserva deben ser coherentes con las modificaciones concurrentes; los snapshots definitivos se construyen con los datos validados dentro de la operación. El pedido conserva nombre, SKU, atributos, cantidades, precios, correo, dirección e identificadores/versiones originales del carrito. El importe se calcula en el backend en COP y se convierte exactamente a centavos para Wompi; se firma la referencia, importe, moneda y expiración según el contrato de checkout. El plazo inicial es de 30 minutos **para iniciar el pago**, no una garantía de finalización de la transacción. No se crea una sesión de pago equivalente a Stripe ni se envían secretos al cliente.

La restricción de un pedido pendiente por cliente y la reserva de todas las variantes se protegen en MariaDB. El carrito queda intacto. Carrito vacío: `400`; dirección inexistente o ajena: `404`; precios/condiciones cambiados, stock insuficiente, inactividad o pedido pendiente existente: `409` (incluye referencia del pendiente cuando corresponda). Un fallo al devolver los parámetros tras el commit no debe crear otro pedido; el cliente puede consultar el pedido pendiente. El contrato concreto para recuperar el checkout vigente queda por definir.

## 8. Confirmación idempotente de pago

**HU:** [HU-014](../epicas-y-hu.md#hu-014), [HU-020](../epicas-y-hu.md#hu-020).

```mermaid
sequenceDiagram
    participant W as Wompi
    participant O as Pedidos y Pagos
    participant P as Catálogo
    participant K as Carrito
    participant N as Notificaciones
    participant DB as MariaDB
    W->>O: Evento transaction.updated
    O->>O: Validar estructura, checksum y ambiente
    alt Evento inválido
        O-->>W: 400 o 401
    else Evento auténtico
        O->>W: Consultar transacción por ID externo
        W-->>O: Datos verificados
        O->>DB: Iniciar transacción y coordinar pedido/transacción
        alt Aprobación compatible y reserva vigente sin confirmación previa
            O->>DB: Registrar pago y marcar pedido PAID
            O->>P: Consumir reserva
            P->>DB: Reducir stock y reserved_stock
            O->>K: Retirar ítems originales no modificados
            K->>DB: Eliminar por ID y versión coincidentes
            O->>N: Registrar ORDER_CONFIRMATION
            N->>DB: Insertar notificación única
        else Evento repetido sin nuevos efectos
            O->>DB: Conservar confirmación ya aplicada
        else Transacción pendiente o resultado no exitoso
            O->>DB: Registrar resultado y aplicar reglas de finalización segura
        else Inconsistencia, segunda aprobación o aprobación tardía
            O->>DB: Registrar transacción si corresponde e incidencia
        end
        O->>DB: Commit
        DB-->>O: Resultado durable
        O-->>W: 200 OK
    end
```

El backend comprueba ID, referencia, importe, moneda, estado, ambiente y pertenencia a la integración configurada. Una referencia puede tener varias transacciones; solo una confirma el pedido. El estado obtenido del proveedor y las reglas del pedido impiden revertir automáticamente un pago por eventos antiguos. La confirmación, consumo de inventario, limpieza selectiva del carrito y registro de notificación son atómicos; la notificación se procesa fuera de esa transacción. Una segunda aprobación, discrepancia, referencia desconocida, aprobación tras liberar reservas o anulación posterior se registra para conciliación sin duplicar efectos. Ante fallo temporal de verificación o persistencia se conserva un estado consistente y se responde `5xx`, no `200`. El retorno del navegador nunca confirma la compra por sí mismo.

## 9. Finalización sin pago y conciliación

**HU:** [HU-015](../epicas-y-hu.md#hu-015), [HU-061](../epicas-y-hu.md#hu-061).

```mermaid
sequenceDiagram
    actor A as Administrador
    participant J as Proceso de conciliación
    participant O as Pedidos y Pagos
    participant W as Wompi
    participant P as Catálogo
    participant DB as MariaDB
    alt Revisión programada
        J->>O: Revisar pedidos pendientes y transacciones conocidas
    else Revisión administrativa
        A->>O: Conciliar pedido y aportar ID externo/evidencia
    end
    O->>DB: Consultar estado y referencias conocidas
    opt Existe ID externo conocido o proporcionado
        O->>W: Verificar transacción
        W-->>O: Resultado o indisponibilidad
    end
    alt Pago aprobado verificable
        O->>O: Aplicar confirmación idempotente o registrar incidencia
    else Evidencia suficiente de finalización sin pago
        O->>DB: Coordinar pedido y reserva en transacción
        O->>P: Liberar reserva vigente una sola vez
        P->>DB: Reducir solamente reserved_stock
        O->>DB: Estado terminal y reserva RELEASED, commit
    else Pago pendiente o posibilidad de reintento
        O->>DB: Conservar PENDING_PAYMENT y RESERVED
    else Resultado incierto o inconsistente
        O->>DB: Conservar estado y registrar incidencia cuando corresponda
    end
    O-->>J: Resultado de revisión programada, si aplica
    O-->>A: Resultado administrativo, si aplica
```

Los resultados `DECLINED`, `ERROR` y `VOIDED` se registran por transacción. Un intento fallido, el cierre del navegador o el vencimiento del plazo de inicio no autorizan por sí solos a liberar inventario. Solo se finaliza sin pago cuando se verifica que no existen aprobaciones, transacciones pendientes ni nuevos intentos posibles; el estado será `PAYMENT_FAILED`, `EXPIRED` o `CANCELLED` según la evidencia. La liberación reduce exclusivamente el stock reservado y conserva el carrito.

Cuando no se conoce un ID de transacción y no existe un mecanismo automático confiable de búsqueda, se conserva la reserva y se admite revisión administrativa con evidencia del panel de Wompi. No se presupone una API de búsqueda por referencia. Las incidencias resueltas conservan justificación, evidencia, fecha y responsable; no se realizan reembolsos automáticos. Las consultas externas se realizan fuera de la transacción; la aplicación del resultado vuelve a comprobar el estado bajo coordinación transaccional. Los procesos concurrentes no pueden consumir y liberar la misma reserva. Si Wompi no está disponible, se preserva el estado y la operación manual devuelve `503`.

## 10. Creación, asignación y conversación de tickets

**HU:** [HU-021](../epicas-y-hu.md#hu-021), [HU-023](../epicas-y-hu.md#hu-023), [HU-025](../epicas-y-hu.md#hu-025), [HU-026](../epicas-y-hu.md#hu-026), [HU-064](../epicas-y-hu.md#hu-064).

```mermaid
sequenceDiagram
    actor C as Cliente
    actor A as Administrador
    participant S as Soporte
    participant U as Usuarios
    participant O as Pedidos y Pagos
    participant N as Notificaciones
    participant DB as MariaDB
    C->>S: Crear ticket
    S->>O: Validar propiedad del pedido si corresponde
    S->>DB: Coordinar usuario y contar creaciones exitosas de última hora
    alt Límite de tres tickets alcanzado
        S->>DB: Rollback sin crear ticket
        S-->>C: 429 Too Many Requests
    else Solicitud válida
        S->>DB: Crear OPEN sin responsable
        S->>N: Registrar TICKET_CREATED
        N->>DB: Persistir notificación en la misma transacción
        S->>DB: Commit
        S-->>C: 201 Created
    end
    A->>S: Tomar ticket libre
    S->>U: Comprobar administrador activo
    S->>DB: Asignar y pasar a IN_PROGRESS atómicamente
    S-->>A: 200 OK
    A->>S: Responder o resolver ticket asignado
    S->>DB: Bloquear ticket, comprobar responsable y persistir cambio
    S->>N: Registrar evento de respuesta o resolución
    N->>DB: Persistir notificación
    S->>DB: Commit
    S-->>A: Resultado exitoso
    C->>S: Responder en ticket propio
    S->>DB: Bloquear ticket y validar estado y propiedad
    alt Ticket CLOSED
        S-->>C: 409 Conflict
    else Ticket no cerrado
        S->>DB: Registrar respuesta y reabrir si RESOLVED
        S->>U: Comprobar disponibilidad del responsable
        S->>N: Registrar TICKET_CUSTOMER_REPLY
        N->>DB: Persistir notificación
        S->>DB: Commit
        S-->>C: 201 Created
    end
```

El límite de creación es una ventana móvil de una hora por cliente, cuenta solo creaciones exitosas y se coordina en MariaDB, independientemente del proveedor de rate limiting. El índice de usuario y fecha permite consultar las creaciones recientes; el bloqueo por usuario evita que dos solicitudes excedan el máximo simultáneamente. Las categorías de pedido y pago requieren un pedido propio, mientras que la categoría de cuenta admite una referencia opcional.

El ticket comienza `OPEN`, pasa a `IN_PROGRESS` al tomarlo y puede resolverse (`RESOLVED`), reabrirse o cerrarse desde `RESOLVED` (`CLOSED`, terminal). Una respuesta administrativa a un ticket libre lo toma atómicamente; una respuesta administrativa en `RESOLVED` no lo reabre por sí sola. Una respuesta del cliente en `RESOLVED` lo reabre, conservando responsable y limpiando la fecha de resolución. La transferencia explícita a un ADMIN activo mantiene estado y conversación; puede recuperar tickets con responsable desactivado o sin rol administrativo. Se coordinan respuestas, asignaciones y cambios de estado concurrentes; un responsable distinto no puede responder ni cambiar estado salvo reasignación autorizada. Las notificaciones a soporte emplean el correo compartido cuando no hay un responsable disponible. Ninguna operación de soporte modifica datos económicos.

## 11. Procesamiento de notificaciones persistentes

**HU:** [HU-020](../epicas-y-hu.md#hu-020), [HU-021](../epicas-y-hu.md#hu-021), [HU-023](../epicas-y-hu.md#hu-023), [HU-025](../epicas-y-hu.md#hu-025), [HU-026](../epicas-y-hu.md#hu-026).

```mermaid
sequenceDiagram
    participant B as Pedidos o Soporte
    participant DB as MariaDB
    participant N as Procesador de notificaciones
    participant SMTP as Servicio SMTP
    B->>DB: Persistir operación y notificación PENDING única
    DB-->>B: Commit
    loop Procesar notificaciones elegibles
        N->>DB: Reclamar trabajo con claim_token y lease_expires_at
        alt Reclamo obtenido
            DB-->>N: PROCESSING y datos necesarios
            N->>N: Construir correo desde información autorizada/histórica
            N->>SMTP: Enviar fuera de transacción SQL
            alt Envío exitoso
                SMTP-->>N: Aceptado
                N->>DB: Marcar SENT si conserva el reclamo
            else Error de envío
                SMTP-->>N: Error
                N->>DB: Registrar error y programar reintento o FAILED
            end
        else Sin trabajo o reclamo de otra instancia
            DB-->>N: No procesar
        end
    end
    Note over N,DB: Reclamos vencidos se recuperan mediante coordinación persistente
```

La tabla `notification` conserva una clave única de evento, destinatario, estado, intentos y datos de reclamo. Para la confirmación de compra se utiliza exclusivamente la información histórica del pedido; para soporte se emplea la notificación correspondiente a cada respuesta o transición efectiva. Los enlaces requieren autenticación y autorización al consultar el recurso. El fallo de SMTP no revierte el negocio. Si una instancia cae, otra puede recuperar el reclamo vencido; la actualización final comprueba que el trabajador sigue siendo propietario del reclamo. No se promete entrega exactamente una vez: una caída entre la aceptación SMTP y el registro de `SENT` puede provocar un reenvío. La política de intervalos, máximos de reintento y tratamiento de `FAILED` se definirá como concepto transversal.
