# Plan de acción: alta de barberías de la A a la Z (lotes de números)

> Acordado con el usuario el 1-12-2026. Cuando el usuario diga **"actúa"**,
> se ejecuta este plan en orden. Cada fase dice qué hace el usuario (👤) y
> qué hace el asistente (🤖). No se compra nada ni se toca una línea que ya
> atiende sin permiso explícito en esa conversación.

## La idea en una frase
El usuario compra **lotes de números virtuales** (Telnyx, Israel). Cada número
sirve para **las dos cosas a la vez**: atiende **llamadas** (bot "Shalom",
también para teléfonos kasher) y es el **WhatsApp oficial** de la barbería.
Los números quedan **pre‑verificados en Meta** (hasta 90 días) y, cuando entra
una barbería, el barbero solo toca **"Conectar WhatsApp"** en su panel, entra
con su Facebook, elige el número que ya le reservamos y listo: su WhatsApp
queda **a su nombre, en su propia cuenta**, y el bot atiende desde ese momento.

## Por qué este camino (y no otro)
| | Cuenta propia (Azulay Digital) | **Cada barbería con su cuenta (Tech Provider)** |
|---|---|---|
| Tope | 20 números por portafolio | Sin tope |
| Si Meta bloquea una cuenta | Se caen todas | Solo esa barbería |
| Nombre visible | Meta puede rechazarlo | Es su negocio: sin problema |
| Costo de Meta | Igual | Igual (sin cargo extra por ser Tech Provider) |

Las primeras 1–2 barberías pueden ir en la cuenta propia mientras Meta aprueba
el Tech Provider (`/nuevo-cliente` ya lo soporta).

## Lo que se descubrió investigando (1-12-2026)
- **Números pre‑verificados** (función de Meta para Tech Providers): se agrega
  el número al portafolio (`POST /<BUSINESS_ID>/add_phone_numbers`), se pide el
  código por **SMS o llamada** (`request_code`), se confirma (`verify_code`) y
  queda **verificado 90 días**. En el botón de alta se le pasa a Meta el id del
  número (`extras.setup.preVerifiedPhone.ids`), así el barbero no tiene que
  recibir ningún código. Hay que verificarlo dentro de 30 días de agregarlo, y
  re‑verificar los no usados (se puede desde 45 días antes de vencer).
- Requisitos: ser **Tech Provider aprobado**, permiso **`business_management`**
  (el token actual de `bot-citas` NO lo tiene) y acceso avanzado (App Review) a
  `whatsapp_business_management` y `whatsapp_business_messaging`.
- **Embedded Signup v2/v3 dejaron de existir el 15‑10‑2026: hay que usar v4.**
- Después de que el barbero termina el alta, nuestro servidor tiene que:
  1. canjear el código por el token de esa barbería
     (`GET /oauth/access_token?client_id&client_secret&code`);
  2. suscribir nuestra app a su cuenta (`POST /<WABA_ID>/subscribed_apps`);
  3. registrar el número con un PIN de 6 dígitos (`POST /<PHONE_ID>/register`);
  4. el barbero **agrega un método de pago en su WhatsApp Manager** (Meta le
     cobra directo los mensajes: ~US$1–3/mes). Sin esto no queda completo.
- **Telnyx, números locales de Israel a nombre de negocio**: piden nombre y
  teléfono del representante, nombre del negocio, **certificado de registro**
  (la תעודת עוסק פטור) y descripción del uso. Ya está todo eso.
- Los números de Israel de Telnyx **no reciben SMS** → el código de Meta llega
  por **llamada** → el bot de llamadas tiene que "escuchar" el código solo.

## Fases

### Fase 1 — Verificación del negocio en Meta 👤 (mañana)
- 👤 business.facebook.com → Configuración → Centro de seguridad → Verificación
  del negocio. Datos: Israel · אזולאי דיגיטל · הרב שאולזון 51 דירה 25 ירושלים ·
  +972 54‑314‑7000 · https://azulay-digital.web.app · documento: תעודת עוסק פטור.
- 🤖 Revisar la captura del resumen **antes** de enviar (3 intentos en total).
- Resultado esperado: negocio verificado → se destraba el 076 (`register`),
  sube el tope a 20 números y se puede pedir Tech Provider.

### Fase 2 — Inscripción como Tech Provider 👤🤖 (en paralelo, apenas haya verificación)
- 🤖 Preparar la app "BOT DE CITAS" (app_id 2260806938036566): producto
  WhatsApp + "Facebook Login for Business" con una **configuración de Embedded
  Signup v4**, URLs de privacidad (azulay-digital.web.app/privacy), de borrado
  de datos e ícono.
- 🤖 Grabar el video que pide App Review mostrando el alta (con una barbería de
  prueba) y redactar los textos de cada permiso.
- 👤 Enviar la App Review desde su cuenta (es su negocio) pidiendo acceso
  avanzado a `whatsapp_business_management`, `whatsapp_business_messaging` y
  `business_management`.
- 🤖 Darle al usuario del sistema `bot-citas` el permiso `business_management`.

### Fase 3 — Construir el sistema 🤖 (mientras Meta revisa; ~1–2 semanas de trabajo)
1. **Bodega de números** (`numberPool/{+972...}` en Firestore, solo backend):
   estado `comprado → preverificado → reservado → conectado`, ids de Telnyx y
   de Meta, vencimiento de la pre‑verificación, barbería asignada.
2. **Un solo bot de llamadas para todos los números**: `ivrIncomingCall`
   reconoce la barbería por el **número al que llamaron** (`To`), no por un
   `branchId` en la URL. Así todos los números usan la misma app TeXML de
   Telnyx y no hay que configurar nada por número. Un número sin barbería
   todavía contesta "línea aún no activa".
3. **Lectura automática del código de Meta**: cuando el sistema pide el código
   por llamada, ese número entra en "modo verificación": el bot graba la
   llamada, la transcribe (Whisper, ya lo usamos) y saca los 6 dígitos, y
   manda `verify_code` solo. Plan B: desviar esa llamada al celular del usuario
   (lo que se hizo con el 076).
4. **Script de lote** (`/lote-numeros`): con permiso del usuario, compra N
   números en Telnyx (con el documento del negocio), los asocia a la app de
   llamadas y los pre‑verifica en Meta. Muestra precio y saldo **antes** de
   comprar. Repetible para lotes de 5, 10…
5. **Botón "Conectar WhatsApp" en el panel del barbero** (Embedded Signup v4,
   con el número pre‑verificado que le reservamos) + función que completa los
   4 pasos de arriba y guarda el token de esa barbería en un lugar al que solo
   accede el backend.
6. **Bot de WhatsApp por cuenta**: hoy envía con un solo token; pasa a usar el
   token de cada barbería (`cloudApi.sockFor`). El webhook es el mismo (llega
   todo a nuestra app).
7. **Plantillas aprobadas por barbería** (recordatorio 45 min, confirmación,
   etc.): fuera de las 24 h Meta solo deja mandar plantillas. Se crean solas
   por API al conectar cada barbería, en el idioma de la barbería.
8. **Panel del dueño (Más → Mis clientes)**: sección "Números" con la bodega
   (cuántos libres, cuándo vence cada pre‑verificación) y "asignar a una
   barbería". Aviso diario si un número está por vencer (re‑verificación
   automática desde 45 días antes).
9. **`/nuevo-cliente` actualizado**: crear cuenta y mes gratis → asignar un
   número libre de la bodega → dejar las llamadas funcionando al instante →
   armar el mensaje de bienvenida con los 3 pasos del barbero.
10. **Prueba de punta a punta** con una barbería de prueba antes de la primera
    real (llamada, WhatsApp, recordatorio, panel).

### Fase 4 — Primer lote de 5 números 👤🤖
- 👤 Cargar saldo en Telnyx (5 números ≈ US$15 de alta + US$15/mes; conviene
  US$40–50 con margen para minutos) y dar el OK de compra.
- 🤖 Comprar, conectar al bot de llamadas, pre‑verificar en Meta, dejarlos en
  la bodega.
- ⚠️ Antes de vender a barberías religiosas: **probar que un teléfono kasher
  puede llamar a esos números** (072/076/077). Si alguno bloquea, se ve qué
  prefijo funciona antes de comprar más.

### Fase 5 — Alta de cada barbería (rutina) 👤🤖
- 👤 "Tengo un nuevo cliente" + datos (nombre del negocio, mail, nombre y
  celular del barbero, cortes con minutos y precio, horario).
- 🤖 `/nuevo-cliente`: cuenta + mes gratis + número de la bodega + llamadas
  activas + mensaje de bienvenida listo para copiar.
- 👤 Le pasa el mensaje al barbero. El barbero:
  1. entra al panel con su mail y contraseña provisoria (y la cambia);
  2. toca **"Conectar WhatsApp"**, entra con su Facebook, elige el número;
  3. agrega una tarjeta en su WhatsApp Manager para los mensajes de Meta.
- 🤖 Verifica que llegue un "שלום" de prueba y una llamada, y avisa.

## Costos estimados por barbería por mes
Número ~US$3 · minutos de llamadas unos pocos US$ · mensajes de Meta ~US$1–3
(los paga el barbero directo a Meta). **Total para nosotros ≈ US$5–8**, contra
₪99 de plan.

## Riesgos y cómo se cubren
- **Meta tarda o rechaza la verificación** → la Fase 3 se programa igual; las
  primeras barberías van por la cuenta propia (hasta 2 números sin verificar).
- **App Review rechazada** → se corrige lo que pidan y se reenvía; mientras,
  cuenta propia.
- **El barbero no tiene Facebook** → se crea uno en el momento (requisito de
  Meta, no hay forma de evitarlo en este modelo).
- **Pre‑verificación vence a los 90 días** → no comprar muchos más números de
  los que se van a usar en ~3 meses; re‑verificación automática.
- **Saldo de Telnyx en 0 = se caen todas las llamadas** → aviso automático al
  dueño cuando el saldo baje de un mínimo (a agregar en la Fase 3).
- **Teléfonos kasher** → prueba real antes de vender (Fase 4).
