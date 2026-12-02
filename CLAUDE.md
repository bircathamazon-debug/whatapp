# Citas Peluquería — memoria del proyecto

## Qué es esto
Sistema de citas para peluquerías en Israel. Los clientes reservan solos por
WhatsApp o por teléfono (IVR en hebreo, para quienes tienen teléfono kasher),
sin que el peluquero tenga que atender cada llamada. Ver `README.md` para el
detalle técnico completo de arquitectura y setup.

## Cómo está armado (resumen)
- `app/` — app Expo (React Native) para el peluquero: agenda, clientes, lista
  de espera, campañas, horarios, sucursales, servicios, configuración.
- `bot/` — bot de WhatsApp (Baileys, no oficial) que lleva la conversación de
  reserva.
- `functions/` — Cloud Functions de Firebase: motor de reservas (con
  transacción anti-doble-reserva), recordatorios, no-show, fidelidad,
  cumpleaños, campañas, IVR de Twilio, sincronización opcional con Google
  Calendar, modo Shabat.
- `shared/` — tipos y lógica de disponibilidad compartidos entre `bot/` y
  `functions/`.

## Dónde estamos (actualizar esto a medida que avanzamos)
- **Fase actual: Fase 0 — Piloto.** El código del piloto ya está construido
  y compila limpio (TypeScript de `functions/` y `app/`, sintaxis del bot
  verificada). Falta desplegarlo con credenciales reales y probarlo con
  clientes de verdad en una peluquería real (la del usuario o un familiar).
- **Plan completo acordado:**
  1. Fase 0 — Piloto (~2 semanas): desplegar, conectar WhatsApp real, probar
     con clientes reales.
  2. Fase 1 — Multi-tenant + venta (~5-6 semanas): convertir el proyecto de
     "una sola peluquería" a SaaS multi-cliente con registro propio, cobro
     (Stripe) y migración de WhatsApp de Baileys (gratis, no oficial, riesgo
     de bloqueo) a la API oficial de WhatsApp Business (Meta Cloud API).
  3. Fase 2 — Lanzamiento: primeros clientes de pago, iterar.
- **Progreso del despliegue (Fase 0):**
  - ✅ Proyecto de Firebase creado. Nombre: "BOT PARA PELUQUERIA". Project ID:
    `bot-para-peluqueria`. Plan actual: Spark (gratis).
  - ✅ Firestore activado (base de datos creada en `me-west1`, Tel Aviv;
    `firestore.rules` y `firestore.indexes.json` ya desplegados).
  - ✅ Authentication activado (Email/Password). Usuario admin creado:
    `flow613@gmail.com` (login real de acceso al panel del peluquero).
  - ✅ App web registrada en Firebase (App ID
    `1:1017514154625:web:e894e2af37d94deb6b8b80`) y `app/.env` ya configurado
    con las credenciales reales (no se sube a git).
  - ✅ Plan Blaze activo (facturación vinculada: "My Billing Account 1",
    ₪891 de crédito de prueba gratis de Google por 90 días).
  - ✅ `functions/` desplegado (25 funciones activas en
    `bot-para-peluqueria`). URL base:
    `https://us-central1-bot-para-peluqueria.cloudfunctions.net`.
  - ✅ Secreto compartido y Service Account generados y verificados
    (`bot/.env` y `functions/.env` configurados; probado con curl: sin
    secreto da 401, con secreto pasa la autenticación).
  - ✅ Datos reales cargados en Firestore: sucursal "Peluquería"
    (BRANCH_ID `lvR7XmCtJEFm1FDxW7r7`, Jerusalén/`me-west1`, modo Shabat
    silencioso), peluquero יעקב אמסלם (número personal +972543147000, para
    avisos — NO es el número del bot), servicio "Corte de pelo" (15 min,
    ₪60). `bot/.env` ya tiene el `BRANCH_ID` cargado.
  - ✅ Línea nueva de WhatsApp comprada por el usuario (número dedicado
    para el bot, distinto del personal).
  - 🐛 Se encontró y corrigió un bug real: `bot/index.js` llamaba
    `makeWASocket.default(...)` pero la versión instalada de Baileys
    (6.7.21) exporta la función directamente — corregido a
    `makeWASocket(...)`. También se agregó generación de QR como imagen
    PNG (`bot/whatsapp-qr.png`, vía el paquete `qrcode`) además del ASCII
    en consola, para poder mandar el QR como archivo en vez de depender de
    leerlo en una terminal.
  - ✅ ~~Hallazgo de red~~ **CORREGIDO — no era la red.** La falla
    "Connection Failure" en el handshake de Baileys pasaba tanto en este
    sandbox como en Railway (servidor real) — no era una restricción de
    red, era que `@whiskeysockets/baileys` estaba en una versión (6.7.21)
    ya incompatible con el protocolo actual de WhatsApp. Se actualizó a
    `7.0.0-rc14` (única serie 7.x publicada, son release candidates pero
    es lo que exige conectar hoy) y la conexión llegó bien hasta generar
    el QR. También se detectó y arregló que `bot/conversation.js`
    importaba `../shared/availability.js` (afuera de `bot/`), lo que
    rompía el despliegue a Railway porque solo se sube la carpeta `bot/`
    — se movió la lógica a `bot/availability.js` (copia local, ESM) y se
    borró `shared/availability.js` (quedó sin uso, cada carpeta
    desplegable tiene su propia copia: `bot/availability.js` y
    `functions/src/availability.ts`).
  - ✅ Hosting elegido y configurado: **Railway** (proyecto
    "bot-peluqueria", servicio `bot-peluqueria`, project id
    `ef14404f-be0f-471f-bbb5-baf64fd2f064`). Variables de entorno de
    `bot/.env` cargadas correctamente en Railway (ojo: al cargarlas por
    script hay que sacar las comillas que `FIREBASE_PRIVATE_KEY` trae en
    el archivo, si no rompe la clave — ya corregido).
  - ✅ **¡Bot conectado y en producción!** Verificado en los logs de
    Railway: `"Conectado a WhatsApp para la sucursal lvR7XmCtJEFm1FDxW7r7"`.
    La línea nueva de WhatsApp ya está vinculada y el bot corre 24/7.
    Notas para el futuro:
    - Los QR de emparejamiento vencen en ~20s; hay que tener el mail/QR
      generado y a la persona con la cámara YA lista antes de mandarlo
      (aprendido tras varios intentos fallidos por timeout).
    - Si algún día hay que re-vincular (número perdido, sesión corrupta),
      el proceso es: `railway volume delete` + `railway volume add
      --mount-path /app/auth_info_baileys` (sesión limpia) + `railway up`
      para redesplegar, y volver a extraer el QR de los logs con
      `railway logs --service bot-peluqueria | grep QR_DATA` (la app
      también imprime el dato crudo del QR en el log, no solo el ASCII,
      así se puede generar la imagen desde afuera sin necesitar acceso a
      archivos del contenedor — `railway service files`/`railway ssh` no
      funcionaron bien en este entorno).
  - ✅ **Reserva real de punta a punta probada por el usuario** — funcionó.
  - 🐛 Se encontró y corrigió: WhatsApp está migrando chats personales a
    direccionamiento por "LID" (`@lid`) en vez de número de teléfono
    (`@s.whatsapp.net`); el bot ignoraba esos mensajes en silencio. Ahora
    resuelve el número real vía `msg.key.remoteJidAlt`.
  - 🎯 Mejora de UX pedida por el usuario, ya implementada: en la pantalla
    de horarios, el cliente puede escribir la hora directamente (ej.
    "9:30", "930") en vez de tocar un número — si esa hora está ocupada,
    el bot ofrece las 3 más cercanas de todo el día (no solo lo último
    mostrado). También se puede escribir 0️⃣ para volver a elegir otro día
    en vez de quedar trabado con "opción inválida".
  - 📌 Aclarado con el usuario: si abre WhatsApp en el teléfono con la
    línea del bot, va a ver toda la conversación con cada cliente — es el
    comportamiento normal de WhatsApp (dispositivo vinculado). El número
    personal del peluquero solo recibe el aviso corto de "nueva cita",
    salvo que se use el mismo número para probar como cliente y como
    peluquero a la vez (como en las pruebas).
  - 🎯 Más ajustes de UX pedidos por el usuario, ya implementados:
    - Se sacó la pregunta de "¿querés que se repita cada semana?" después
      de confirmar — ahora va directo al menú principal.
    - La lista de servicios muestra solo el precio (con ✂️), no la
      duración.
    - En la pantalla de horarios ahora se invita primero a escribir la
      hora directamente, y recién después se muestra la lista numerada.
    - Se corrigió el nombre del servicio de prueba en Firestore: estaba
      en español ("Corte de pelo"), ahora dice "תספורת (corte de pelo)".
  - 🎯 Ronda de pedidos del usuario (probando en vivo), todos implementados
    y desplegados:
    - Se sacó el menú principal después de "cita confirmada" (queda solo
      la confirmación).
    - Se agregó un recordatorio de "escribí el número" en cada pantalla
      con opciones numeradas (servicio, peluquero, día, cancelar) — los
      emojis 1️⃣2️⃣3️⃣ no se entendían como algo para escribir.
    - Nuevo recordatorio 30 minutos antes de la cita (además de 24h/2h).
    - Nuevo aviso automático al mes de una cita completada, invitando a
      reservar de nuevo (`sendComebackReminders`, cron diario 10:00,
      controla `comebackReminderSentAt` para no repetirse).
    - Confirmado: el reconocimiento de clientes por teléfono ya existía
      (colección `clients` en Firestore, indexada por `phone`), no hizo
      falta tocar nada ahí.
  - ✅ `functions/src/notify.ts` y el nombre por defecto de `ivr.ts` ya
    traducidos a hebreo — esa parte del checklist de traducción quedó
    cerrada.
  - ✅ **Google Calendar conectado — CONFIGURADO Y DESPLEGADO.** El código
    ya estaba construido desde antes (`functions/src/googleCalendar.ts` +
    `oauth.ts`); esta sesión el usuario creó las credenciales OAuth en
    Google Cloud (proyecto "BOT PARA PELUQUERIA", mismo proyecto de
    Firebase) y las pasó — cargadas en `functions/.env`
    (`GOOGLE_OAUTH_CLIENT_ID`/`SECRET`) y **las 29 funciones redesplegadas**
    (no solo `googleCalendarConnect`/`Callback`: también hacía falta
    redesplegar las que crean citas —`botCreateAppointment`,
    `adminCreateAppointment`, `generateRecurringAppointments`, etc.— para
    que tomen la variable nueva, porque cada función de 2ª gen. congela su
    propio entorno al desplegarse).
  - 🐛 **Encontrado y corregido: el botón "Conectar Google Calendar" daba
    `access_denied` (error 403 de Google).** Causa: la pantalla de
    consentimiento de OAuth en Google Cloud (proyecto "BOT PARA
    PELUQUERIA") está en modo "Testing" — en ese modo Google solo deja
    entrar a cuentas de Gmail agregadas a mano como "usuarios de prueba"
    en la sección **Audience** (antes se llamaba "OAuth consent screen",
    Google rediseñó esa pantalla). Se agregó ahí el Gmail del peluquero
    (`flowsivan613@gmail.com`). **Nota para el futuro**: cada peluquero
    nuevo que se sume va a necesitar que su Gmail se agregue igual a esa
    lista mientras el proyecto siga en modo de prueba — cuando se venda a
    muchas peluquerías (Fase 1) va a hacer falta "publicar" la app y
    pasar la verificación de Google para que cualquier cuenta pueda
    conectar sin este paso manual.
  - ✅ **Conectado y probado por el usuario** — el botón ya funciona,
    quedó vinculado el Google Calendar de יעקב אמסלם. Pendiente que el
    usuario confirme con una reserva de prueba que la cita aparece sola
    en el calendario (paso normal de verificación, no bloquea nada).
- ✅ **Bug real encontrado y corregido: la app se veía "desarmada" en
  pantallas anchas (compu) — PROGRAMADO, VERIFICADO Y DESPLEGADO.** El
  usuario reportó que en Inicio los íconos de los accesos rápidos se
  veían simples y chicos "dentro del marco", y pidió que se vea más
  profesional/elegante en general. Causa real encontrada: ninguna
  pantalla (salvo el login) tenía un límite de ancho — en una ventana de
  navegador ancha la app se estiraba borde a borde, así que las tarjetas
  quedaban enormes y vacías con el ícono y el texto perdidos en una
  esquina, en vez de una tarjeta compacta y prolija. No era un problema
  de "los íconos son chicos", sino de que el contenedor era gigante.
  - `app/lib/theme.ts`: nuevo color `shellBg` (claro/oscuro) y constante
    `WEB_SHELL_MAX_WIDTH = 480`; nueva función `coloredGlow()` (como
    `accentGlow` pero para cualquier color, no solo el turquesa).
  - `app/app/_layout.tsx`: en la versión web, toda la app ahora se centra
    en una columna con proporción de celular (ancho máximo 480px), con
    sombra, sobre un fondo neutro alrededor — igual que ya hacía la
    pantalla de login, ahora aplicado a toda la app de una sola vez (no
    pantalla por pantalla). En el celular real no cambia nada, ya usaba
    todo el ancho de la pantalla como corresponde.
  - `app/app/(tabs)/index.tsx`: además, las tarjetas de accesos rápidos
    de Inicio (Calendario/Finanzas/Campañas/Ajustes) se agrandaron un
    poco (ícono de 50→58px) y ganaron su propio "brillo" de color debajo
    del ícono (`coloredGlow`), en vez de quedar planas.
  - Verificado con `tsc --noEmit` sin errores, `expo export` sin errores,
    desplegado a Firebase Hosting y confirmado con capturas reales del
    login en pantalla ancha (antes se estiraba, ahora queda centrado
    como una app) y en celular (sin cambios, seguía bien). **Falta** que
    el usuario confirme en el navegador real cómo se ve ahora la
    pantalla de Inicio con las tarjetas más grandes — el asistente no
    tiene credenciales para entrar y verlo directamente.
- ✅ **App del panel publicada como página web (Firebase Hosting) —
  CONFIGURADO, DESPLEGADO Y PROBADO.** El usuario preguntó cómo descarga
  el peluquero la app (agenda/calendario/ajustes) — hasta ahora nunca se
  había armado una versión instalable, solo se probó corriendo el
  proyecto en una computadora. Se explicaron las 2 opciones (página web
  vs. apps nativas en App Store/Google Play, con sus costos: Apple
  U$S99/año, Google Play U$S25 una vez, más revisión de cada tienda) y
  el usuario eligió empezar con la página web.
  - **URL en producción: https://bot-para-peluqueria.web.app** — el
    peluquero la abre desde cualquier navegador (celular o compu) y
    puede "agregar a la pantalla de inicio" para que quede como un
    ícono, sin pasar por ninguna tienda de aplicaciones.
  - Técnicamente: `npx expo export --platform web` genera un sitio
    estático en `app/dist` (una página HTML por pantalla: agenda, login,
    finanzas, ajustes, etc.), y `firebase.json` ahora tiene un bloque
    `hosting` que lo sirve con `cleanUrls` (para que las direcciones
    queden lindas, sin `.html`) y un `predeploy` que corre el export
    solo, así no hay que acordarse de generarlo a mano antes de cada
    `firebase deploy --only hosting`.
  - Se encontró que faltaban los íconos/splash de `app.json`
    (`./assets/icon.png` y compañía no existían) — el export igual
    funcionó (son opcionales para la versión web), pero **es un
    pendiente de diseño** si más adelante se quiere un ícono propio en
    vez del genérico, y necesario si se pasa a apps nativas.
  - ✅ **Probado en vivo de punta a punta** (navegador real, con
    capturas): login con el usuario real (`flow613@gmail.com`) funciona,
    redirige al panel (Sucursales/Peluqueros/Servicios/Horarios/
    Finanzas/Ajustes, todo en hebreo), y la agenda en línea de tiempo
    carga bien con datos reales de Firestore.
  - Nota para el futuro: cada vez que se cambie algo en `app/`, hay que
    volver a correr `firebase deploy --only hosting` (o el predeploy lo
    hace solo) para que la página web se actualice — no se actualiza
    sola como el bot de Railway.
  - 🐛 **Bug real encontrado y corregido (después de que el usuario
    reportó dos veces "no veo el cambio" con un diseño ya confirmado
    como bien publicado del lado del servidor)**: Firebase Hosting por
    defecto guarda el HTML en el navegador del cliente por 1 hora
    (`cache-control: max-age=3600`) — así que aunque el archivo nuevo ya
    estaba arriba, el navegador del usuario seguía mostrando la página
    vieja hasta que pasaba esa hora o borraba caché a mano. Se agregó un
    bloque `headers` en `firebase.json`: el HTML ahora es `no-cache`
    (siempre revisa si hay versión nueva), y los archivos con
    identificador único en el nombre (JS, fuentes — `_expo/static/` y
    `assets/`) siguen con caché largo, que es seguro porque cualquier
    cambio de contenido les cambia el nombre de archivo. Verificado con
    curl que cada tipo de archivo recibe el cache-control correcto. Con
    esto, un despliegue nuevo se ve solo con refrescar la página, sin
    depender de que el usuario borre caché.
- ✅ **Rediseño "look de app nativa" — PROGRAMADO, DESPLEGADO Y PROBADO.**
  Al ver la página recién publicada, el usuario dijo que no le gustó cómo
  se veía y pidió que se sienta como una app de celular top (referencia:
  Booksy/Fresha, ya investigadas en el estudio de mercado). Cambios:
  - Íconos reales (`@expo/vector-icons`/Ionicons) en vez de emoji: la
    barra de pestañas de abajo (con versión rellena cuando la pestaña
    está activa) y el menú del panel (círculo de color + ícono, estilo
    Ajustes de iOS, con flecha que respeta la dirección RTL).
  - Pantalla de login nueva: insignia circular de marca (tijera), campos
    con ícono, botón redondeado tipo píldora con sombra de color ("efecto
    glow") en vez del botón plano de antes.
  - Nuevos tokens compartidos en `app/lib/theme.ts`: `RADIUS` (radios
    consistentes: sm/md/lg/xl/pill) y `cardShadow()`/`accentGlow()`
    (sombras "flotantes" reutilizables) — todas las tarjetas pasaron de
    borde plano a sombra real, que es lo que hace que se sienta como app
    y no como página web.
  - Se aplicó ya a: barra de pestañas, menú del panel, login, agenda
    (línea de tiempo).
  - ✅ **Extendido a las 10 pantallas restantes — PROGRAMADO, VERIFICADO Y
    DESPLEGADO** (cerraba el pendiente anterior): Sucursales, Servicios,
    Peluqueros, Horarios, Ajustes generales, Finanzas, Clientes, Lista de
    espera, Campañas y Preguntas. Mismo tratamiento mecánico en las 10:
    radios consistentes (`RADIUS` de `app/lib/theme.ts`), sombra flotante
    (`cardShadow(mode,'sm')`) y borde de color sutil (`accentBorder`) en
    cada tarjeta, inputs sin borde plano (relleno `surfaceMuted`) en vez
    de `borderWidth`/`borderColor`. En Ajustes generales se tuvo cuidado
    de no tocar el patrón de borde de color que ya usaban las tarjetas de
    selección (modo Shabat, modo mantenimiento) — ese borde cambia de
    color según si la opción está elegida o no, es intencional y se
    conservó tal cual, solo se les sumó la sombra nueva. El botón único de
    Campañas usa `accentGlow` (el mismo "brillo" de color que el botón de
    login) por ser la única acción de esa pantalla. Verificado con
    `tsc --noEmit` sin errores, `expo export --platform web` sin errores,
    desplegado a Firebase Hosting y confirmado con una captura real de la
    página de login ya en producción (turquesa eléctrico, tarjeta
    flotante, todo cargando bien).
  - 🐛 **Bug real encontrado y corregido de paso**: la pantalla de
    Finanzas no tenía título registrado en el Stack de navegación de
    `admin/_layout.tsx` (se agregó).
  - 🐛 **Bug de dependencias encontrado y corregido**: al agregar
    `@expo/vector-icons`, npm instaló la versión 14.1.0, que trae una
    versión de `expo-font` (55.x) incompatible con este Expo SDK 51 —
    rompía el export a la página web con un error de módulos. Se fijó
    `@expo/vector-icons` en la versión exacta `14.0.4` (compatible) y se
    agregó `expo-font ~12.0.10` como dependencia directa del proyecto
    (antes quedaba como dependencia indirecta sin resolver bien para el
    export estático) — con eso volvió a funcionar.
  - ✅ **Probado en vivo con capturas reales** (login, menú del panel,
    agenda) — se ve y funciona como se pidió.
  - **Pendiente de diseño futuro** (no bloquea nada): sigue faltando un
    ícono/logo propio de la app (`app/assets/icon.png` y compañía no
    existen, se usa el genérico) — hace falta si más adelante se pasa a
    apps nativas de verdad en las tiendas.
  - ✅ **Traducción a hebreo de todo el sistema — COMPLETA** (decisión del
    usuario: "todo en hebreo, panel incluido", el código/comentarios quedan
    en español):
    - ✅ `bot/conversation.js` — mensajes del bot de WhatsApp en hebreo.
    - ✅ `functions/src/notify.ts` (templates) y `functions/src/ivr.ts`
      (nombre por defecto) — en hebreo, desplegado.
    - ✅ `app/` (toda la app del panel) — todas las pantallas traducidas
      (agenda, lista de espera, clientes, campañas, login, panel, sucursales,
      servicios, peluqueros, horarios, ajustes) y RTL activado
      (`I18nManager.forceRTL(true)` en `app/app/_layout.tsx`).
- ✅ **Rediseño visual de `app/` — PROGRAMADO** (antes solo maquetas/Artifacts,
  ahora en el código real, rama `claude/salon-appointment-app-cg11sw`):
  - Agenda (`app/app/(tabs)/index.tsx`) reescrita como **línea de tiempo**:
    horas del día en un costado (08:00-20:00), citas chicas junto a su
    horario, muestra los bloqueos de horario del día.
  - `app/lib/theme.ts`: paleta clara **"gris niebla"** y oscura **"oscuro
    premium"**, azul **zafiro** (`#1d4ed8` claro / `#5b9dff` oscuro) como
    acento, colores de estado vivos (verde esmeralda/naranja/gris-azulado/
    rojo). El modo se guarda en `branch.themeMode` y se elige con un
    interruptor (☀️/🌙) en Ajustes — no hizo falta descartar ninguna opción
    de fondo, quedan las dos disponibles.
  - Nota: no se cargó la tipografía Manrope/Assistant de las maquetas (para
    eso hay que empaquetar fuentes con `expo-font`, se dejó para más
    adelante) — por ahora usa la fuente del sistema, con el mismo esquema
    de colores y layout.
  - ✅ **Bloquear horarios / cerrar el día — PROGRAMADO**: nuevo modelo
    `BlockedTime` en Firestore (`shared/types.ts` /
    `functions/src/types.ts`), CRUD en `app/lib/blockedTimes.ts`, pantalla
    en Ajustes para bloquear una franja horaria o el día completo (por
    peluquero o para todo el equipo), y el motor de disponibilidad
    (`bot/availability.js` + `functions/src/availability.ts`, y los 4
    puntos que ofrecen horarios: `getAvailability`, `botGetAvailability`,
    el IVR y el bot de WhatsApp) ya respeta esos bloqueos.
- ✅ **Reestructuración de navegación (5 pestañas) — PROGRAMADA, DESPLEGADA
  Y VERIFICADA.** El usuario reportó un bug real: al entrar a la app desde
  el celular veía el calendario, pero no había forma de llegar a Ajustes
  (los grupos de navegación `(tabs)` y `admin` no estaban enlazados entre
  sí una vez que ya existía una sucursal). Antes de tocar código se le
  presentaron 3 opciones de rediseño; eligió la más completa (un nuevo
  dashboard "Inicio") y especificó él mismo la barra de abajo que quería:
  **Inicio / Calendario / Ajustes / Finanzas / Más**.
  - **Inicio** (`app/app/(tabs)/index.tsx`, pantalla nueva): dashboard con
    ingresos y cantidad de citas de hoy, alerta si hay preguntas sin
    responder (con acceso directo), próxima cita, accesos rápidos
    (Calendario/Finanzas/Campañas/Ajustes) y vista previa de las próximas
    citas del día. Pedido explícito del usuario: **colores vivos, fondo
    claro — nada de pantalla oscura**; se armó con el acento zafiro y los
    colores de estado (verde/naranja) ya existentes en `app/lib/theme.ts`
    sobre el fondo claro "gris niebla", no con el tema oscuro.
  - **Calendario**: la agenda de siempre, renombrada de `index.tsx` a
    `agenda.tsx` (mismo contenido, solo cambia el archivo/pestaña).
  - **Ajustes**: nueva pestaña con su propio submenú (Sucursales,
    Peluqueros, Servicios, Horarios, Configuración general) — las
    pantallas que antes vivían sueltas en `admin/` se movieron a
    `app/app/(tabs)/settings/`.
  - **Más**: nueva pestaña con Lista de espera, Clientes, Campañas,
    Preguntas y Cerrar sesión, movidas a `app/app/(tabs)/more/`.
  - **Finanzas**: pasó de estar escondida dentro de Ajustes a ser una
    pestaña directa (`app/app/(tabs)/finance.tsx`).
  - `admin/_layout.tsx` quedó reducido a solo envolver `login.tsx`; al
    iniciar sesión ahora redirige a `/` (Inicio) en vez de `/admin`.
  - Nuevas traducciones (hebreo/inglés/español) para las pestañas nuevas y
    los textos del dashboard en `app/lib/i18n.ts`.
  - 🐛 **Detalle técnico aprendido de paso**: expo-router necesita los
    "tipos de rutas" (`.expo/types/router.d.ts`) actualizados para que
    `tsc` reconozca las pantallas nuevas — ese archivo solo se regenera
    corriendo el servidor de desarrollo (`expo start`), no con
    `expo export`. Se corrió brevemente antes de verificar.
  - ✅ **Verificado**: `tsc` sin errores, `expo export --platform web`
    compila las 27 rutas sin errores, y se probó en el navegador real que
    cada ruta nueva (`/`, `/agenda`, `/settings`, `/settings/branches`,
    `/finance`, `/more`, `/more/questions`) carga sin errores de consola y
    redirige correctamente al login si no hay sesión iniciada. **Falta**
    una verificación visual con sesión iniciada de verdad (el asistente no
    tiene ni debe buscar la contraseña real del usuario) — pendiente que
    el usuario la revise él mismo en su celular.
  - ✅ **Desplegado** en Firebase Hosting
    (https://bot-para-peluqueria.web.app).
- 📞 **Hablar con una persona real (WhatsApp y teléfono) — PROGRAMADO.**
  - ✅ **WhatsApp**: opción **4️⃣ "לדבר ישירות עם הספר"** en el menú
    principal de `bot/conversation.js` — el bot le pasa al cliente el
    número personal del peluquero (`staff.phone`) y un link directo de
    WhatsApp (`wa.me/...`).
  - ✅ **Teléfono (IVR)**: ya existía — al presionar **0**,
    `functions/src/ivr.ts` transfiere la llamada a `branch.phone` (hoy el
    mismo número personal del peluquero).
  - ✅ **Voz más humana en el IVR — PROGRAMADO Y DESPLEGADO** (retomado
    después: el usuario pidió que "la persona que habla" suene lo más
    humana posible). Se le presentaron 2 opciones con su costo: (a) solo
    mejorar la voz robótica actual por una voz neuronal, sin agregar
    ningún proveedor nuevo ni tocar el presupuesto — sigue siendo el
    mismo menú "apretá 1, apretá 2"; (b) IA conversacional completa (el
    cliente habla libre, sin menú) — requiere contratar un proveedor
    nuevo (ElevenLabs, OpenAI Realtime) y sube el presupuesto ~$50-150/mes
    más, semanas de trabajo. El usuario eligió la opción (a).
    - `functions/src/ivrStrings.ts`: nuevo campo `twilioVoice` por
      idioma — hebreo usa la voz neuronal de Google
      (`Google.he-IL-Wavenet-C`, Twilio no tiene voces de Amazon Polly en
      hebreo), inglés y español usan voces neuronales de Amazon Polly
      (`Polly.Joanna-Neural` / `Polly.Lucia-Neural`).
    - `functions/src/ivr.ts` y `notify.ts`: todos los `<Say>` (menú
      principal, confirmaciones, cancelaciones, recordatorios
      telefónicos) ahora incluyen `voice="..."` además de `language`.
    - ✅ Desplegado en `bot-para-peluqueria`. **Superado por la migración
      a Telnyx** (ver más abajo): esta voz neuronal era para Twilio, que
      se terminó abandonando — en la reescritura para Telnyx, el hebreo
      pasó a usar `Azure.he-IL-AvriNeural` (voz masculina, elegida
      explícitamente por el usuario). Ya probado con llamadas reales,
      ver el punto "RESUELTO Y EN PRODUCCIÓN" de Telnyx más abajo.
    - Si más adelante se quiere la opción (b) completa (IA conversacional
      libre, sin menú), queda anotada igual para cuando se decida
      avanzar y se acuerde el costo.
  - 🐛 **Encontrado: el teléfono nunca tuvo una línea real conectada.**
    El usuario probó llamar para agendar y no atendió nadie. Causa: en
    `functions/.env`, `TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN` y
    `TWILIO_PHONE_NUMBER` están vacíos — solo `TWILIO_IVR_BASE_URL` tenía
    valor. A diferencia de Firebase/Railway/Stripe/Tranzila (todos
    marcados como configurados en este documento), **Twilio nunca se
    terminó de configurar con una cuenta y un número reales** — el código
    del IVR está listo y probado en código, pero no hay a quién llamar
    todavía.
    - ✅ Cuenta creada en twilio.com por el usuario, `Account SID` y
      `Auth Token` ya cargados en `functions/.env`. Falta el número.
    - 🐛 **Encontrado y en trámite: cuenta nueva bloqueada por
      cumplimiento de Twilio (error 22300 "Account is restricted from
      provisioning new long code Phone Numbers")** al intentar comprar
      un número israelí, tanto desde la consola web (donde además
      apareció un bug aparte: si se dejan tildadas las casillas SMS/MMS
      junto con Israel, la búsqueda no encuentra nada porque los
      números israelíes solo tienen capacidad de Voz, y la página
      muestra números de EE.UU. en su lugar de forma confusa en vez de
      avisar "no hay resultados" — hay que buscar con **solo "Voice"
      tildado**) como directo por la API (probado con curl, mismo
      error). Se confirmó con la cuenta ya en modo "Full" (no trial) y
      con el "Primary Customer Profile" aprobado en Twilio Trust Hub —
      ninguna de esas dos cosas destraba este bloqueo en particular, es
      un trámite de verificación aparte. Se mandó un mail a
      `verifymyaccount@twilio.com` con los datos de la cuenta, quedó
      fusionado en el ticket **#29667195** ("Twilio Account
      Verification - Action Required"). Twilio respondió pidiendo más
      datos del negocio (uso profesional/personal, nombre legal,
      servicios, rol en el negocio, qué productos de Twilio se van a
      usar) — se armó y envió la respuesta con los datos reales:
      negocio "Peluquería de Yaacob" (המספרה של יעקב), Miguel Azulay
      (el usuario) armando el sistema para un familiar, uso: Programmable
      Voice únicamente (sin SMS) para el IVR de reservas.
    - 🐛 **Twilio respondió y negó el desbloqueo — el motivo real es que
      falta una página web pública del negocio.** Su mail literal: "once
      your website is fully developed, please feel free to reach out to
      us" (además ofrecieron reembolso si no se quiere seguir). Se le
      presentaron 3 opciones al usuario (armar una web simple ahora,
      pedir reembolso y probar otro proveedor, o pausar el teléfono por
      ahora) — eligió **armar la web ahora**.
    - ✅ **Página pública del negocio — PROGRAMADA Y DESPLEGADA.**
      **URL: https://peluqueria-yaacob.web.app**. Página de una sola
      pantalla en hebreo (mismo estilo turquesa/marfil que el panel):
      nombre del negocio, servicio y precio (תספורת ₪60), horarios
      reales (domingo-jueves 9-19, viernes 9-14, sábado cerrado),
      ubicación (Jerusalén) y un botón de "קביעת תור בוואטסאפ" que abre
      WhatsApp directo al número dedicado del bot
      (+972 53-398-1227, con un mensaje precargado). Se armó como un
      **sitio nuevo y separado** de Firebase Hosting (`peluqueria-yaacob`,
      creado con `firebase hosting:sites:create`), con su propia carpeta
      `website/index.html` — no toca ni depende del panel (`app/`), así
      que desplegar uno no afecta al otro. `firebase.json` ahora tiene
      un array de 2 sitios de hosting: `bot-para-peluqueria` (el panel,
      como antes) y `peluqueria-yaacob` (esta página nueva).
      Desplegado con `firebase deploy --only hosting:peluqueria-yaacob`
      y verificado con una captura real. **Nota**: no se puso un botón
      de "llamar" todavía porque el número de teléfono del IVR (Twilio)
      no existe aún — solo se prometió lo que ya funciona de verdad
      (WhatsApp).
    - 🐛 **CERRADO — Twilio no funcionó, cuenta en trámite de reembolso.**
      Se mandó el link de la página (peluqueria-yaacob.web.app) y se
      contestaron todas las preguntas del equipo de "Fraud Operations"
      en varias rondas (uso personal/profesional, caso de uso, SMS,
      verificación de identidad) — igual negaron sacar el bloqueo.
      - ⚠️ **Alerta de seguridad real, encontrada en el camino**: en una
        de las rondas, Twilio pidió por mail los últimos 4 dígitos de
        la tarjeta, el nombre del titular, el código postal de
        facturación y el monto de la última transacción, "para
        verificar el pago" — ese patrón (combinación de esos datos
        específicos pedida por mail, insistiendo con una respuesta
        "tranquilizadora" en vez de ofrecer la alternativa de reembolso
        que ya se les había propuesto) es exactamente el de un intento
        de phishing para conseguir datos de tarjeta, independientemente
        de si el resto del hilo es Twilio real o no — ninguna empresa
        legítima necesita que el cliente le repita por mail datos de
        pago que ya tiene guardados en su propio sistema. Se decidió
        con el usuario no mandar nunca el nombre/código postal/monto, y
        solo se compartieron los últimos 4 dígitos solos (de bajo
        riesgo por separado, ya que aparecen en cualquier recibo) como
        único punto medio. **Vale la pena recordar esto** si en el
        futuro llega un pedido parecido de cualquier proveedor.
      - ✅ **Se pidió el reembolso** — Twilio respondió ofreciendo
        procesarlo. Cuenta de Twilio **abandonada para este piloto**.
    - ✅ **Se eligió Telnyx como alternativa — EN TRÁMITE.** Se investigó
      con un sub-agente de research (comparando Telnyx, Plivo, Vonage,
      Bandwidth/Infobip/Bird) — Telnyx ganó porque su propia
      documentación dice que los números locales de Israel para
      **individuos** no piden verificación, y tiene voz en hebreo de
      mejor calidad (NaturalHD) que la única opción que tenía Twilio.
      - ✅ Cuenta creada en telnyx.com, clave de API cargada en
        `functions/.env` (`TELNYX_API_KEY`) y probada por API — funciona.
      - ✅ Cuenta pasada a nivel "Paid" (el usuario cargó una tarjeta
        directo en la página propia de Telnyx — normal y seguro, nada
        que ver con el pedido raro de Twilio por mail). Saldo cargado:
        US$15.
      - 🐛 **Encontrado y en trámite: los números de Israel de Telnyx NO
        están atados a una ciudad** (no hay "Jerusalén"/"Tel Aviv" para
        elegir, como sí tenía Twilio) — vienen de un bloque de prefijos
        compartidos (072/076/043) que usan los operadores alternativos
        en Israel. Suenan igual de israelíes, simplemente no se puede
        elegir la ciudad exacta.
      - ✅ Número comprado: **+972 76-567-1114** (US$3 de alta + US$3/mes,
        ya descontados del saldo). Pedido con ID
        `cb834d67-73a9-46eb-86cc-393940f1928a`, quedó **"pending"**.
      - 🐛 **Encontrado y en trámite: el pedido se armó por error con
        requisitos de EMPRESA** (pide certificado de registro de
        empresa) **en vez de individuo** — contradice la propia
        documentación de Telnyx, que dice que los individuos no
        necesitan ningún documento para números locales de Israel. Se
        completaron por API los 3 requisitos que sí correspondían
        (contacto, descripción de uso, dirección — se creó una
        "Address" en Telnyx con los datos reales del usuario: Miguel
        Menahem Azulay, HaRav Shaulzon 51 Apt 25, Jerusalén 9540052,
        +972543147000). Quedan 2 campos de documento sin poder
        completarse (comprobante de domicilio + certificado de
        empresa) — el panel de Telnyx no mostró dónde subirlos.
      - ✅ **Se contactó al soporte en vivo de Telnyx** (chat, no mail)
        pidiendo que pasen el pedido de "empresa" a "individuo" — lo
        resolvieron y el número quedó activo.
      - ✅ **RESUELTO Y EN PRODUCCIÓN — número activo: +972 76-567-1114
        (0765671114).** `functions/.env` tiene cargados
        `TELNYX_PHONE_NUMBER` y `TELNYX_CONNECTION_ID` (además de
        `TELNYX_API_KEY`, ya probado desde antes). Se configuró el
        webhook del número en el portal de Telnyx (TeXML Application
        apuntando a `ivrIncomingCall?branchId=lvR7XmCtJEFm1FDxW7r7`) y
        se reescribió por completo `functions/src/ivr.ts` para usar
        TeXML de Telnyx (mismas etiquetas `<Gather>`/`<Say>`/`<Dial>`
        que TwiML, Telnyx las traduce igual).
        - El estado de la llamada en curso se guarda en
          `ivrSessions/{CallSid}` (mismo patrón que `waConversations`
          para WhatsApp), porque Telnyx no mantiene estado entre un
          `<Gather>` y el siguiente.
        - Flujo completo: **1** reservar (elegir el día por el nombre
          del día de la semana — domingo=1, lunes=2... sábado=7, igual
          que en hebreo los días ya se nombran así — después escribir
          la hora con el teclado y confirmar antes de agendar), **2**
          cancelar mi próxima cita, **3** escuchar los horarios libres
          de un día sin reservar, **0** hablar directo con la
          peluquería.
        - 🐛 **Encontrado y corregido: la llamada tardaba mucho en
          atender y entre cada paso.** Confirmado en los logs de Cloud
          Functions: cada paso de una llamada real arrancaba de cero
          (más de 25 segundos de demora acumulada en una sola prueba).
          Se agregó `minInstances: 1` **solo** a `ivrIncomingCall`
          (mantiene esa función siempre "despierta") — el usuario
          eligió explícitamente esta opción más barata (~$2/mes) en
          vez de aplicarlo a las 5 funciones del flujo completo
          (~$10/mes); se puede sumar al resto después si todavía se
          siente lento entre pasos.
        - ✅ **Confirmado por el usuario con llamadas reales** — "ya
          probé, atiende rápido ahora", y la reserva pregunta día y
          hora paso a paso correctamente por teléfono.
      - **Alternativa de respaldo que ya no hace falta**: Plivo había
        quedado como segunda opción en la investigación si Telnyx no
        funcionaba — no fue necesario usarla.
- ✅ **Despliegue de esta ronda de cambios — COMPLETO.**
  1. ✅ Firebase: reglas de Firestore (`blockedTimes`) y las 26 funciones
     actualizadas, publicadas en `bot-para-peluqueria` sin errores.
  2. ✅ Railway: bot redesplegado (`railway up`), reconectado a WhatsApp
     limpio, con la opción de hablar con el peluquero y el respeto a
     horarios bloqueados ya en producción.
  3. ✅ App del panel: se corrió de verdad con `npx expo start --web` (la
     primera vez que se llega a ejecutar, no solo compilar) y se probó
     con el login real (`flow613@gmail.com`) — capturas de pantalla
     enviadas al usuario (agenda en línea de tiempo, clientes, ajustes
     con el interruptor claro/oscuro y el bloqueo de horarios), todo
     andando con datos reales de Firestore.
  - 🐛 **Se encontraron y corrigieron 2 bugs reales al hacer esto**, que
    existían desde antes de esta sesión y nunca se habían detectado
    porque nadie había llegado a correr `expo start` (solo se verificaba
    con `tsc`, que no los detecta):
    1. Metro (el empaquetador de la app) no dejaba importar
       `../../../shared/types` por estar fuera de la carpeta `app/` —
       se agregó `app/metro.config.js` con `watchFolders` apuntando al
       monorepo.
    2. `app/lib/branchContext.tsx` pedía las sucursales a Firestore antes
       de que Firebase Auth confirmara la sesión, y como las reglas
       exigen usuario autenticado tiraba "Missing or insufficient
       permissions" en cualquier pantalla — ahora espera a que haya
       sesión iniciada.
  - Para previsualizar en navegador se agregaron `react-native-web` y
    `react-dom` (dependencias que pide Expo para el modo web); no afectan
    la app real en el celular.
  - Nota: la tipografía Manrope/Assistant de las maquetas no se cargó
    (usa la fuente del sistema por ahora) — pendiente si se quiere ese
    detalle más adelante, requiere empaquetar fuentes con `expo-font`.
- ✅ **Soporte multi-idioma (hebreo/inglés/español) — PROGRAMADO Y
  DESPLEGADO.** Pedido del usuario pensando en vender a otros países más
  adelante. Se armó ahora, aprovechando que el código estaba fresco.
  - Nuevo campo `branch.language` (`'he'` por defecto, también `'en'` y
    `'es'`) controla el idioma del bot de WhatsApp, el IVR de Twilio, las
    notificaciones y toda la app del panel — un solo interruptor para
    todo el sistema.
  - Diccionarios por idioma, uno por carpeta desplegable (mismo patrón
    que `availability.js`): `bot/i18n.js`, `functions/src/notify.ts`
    (plantillas) + `functions/src/ivrStrings.ts` (IVR), y
    `app/lib/i18n.ts` (toda la app, con hook `useT()`).
  - Nueva opción en Ajustes (`app/app/admin/settings.tsx`): selector
    עברית / English / Español. Cambia el texto al instante; si cambia
    el sentido de lectura (hebreo RTL ↔ inglés/español LTR) avisa que
    hay que reabrir la app para que el diseño se acomode bien —
    limitación de React Native, no de la implementación.
  - De paso se corrigió un bug real preexistente: `functions/src/campaigns.ts`
    tenía un mensaje de error que había quedado en español sin traducir
    nunca (aunque el resto del sistema ya estaba en hebreo).
  - Probado en vivo con capturas reales cambiando el idioma desde la app
    (agenda, clientes y ajustes en los tres idiomas) — ya desplegado en
    Firebase Functions y Railway.
  - Nota para el futuro: si se agrega otro idioma, solo hace falta sumar
    una entrada más a cada uno de los 3 diccionarios (no hay que tocar
    las pantallas ni la lógica).
- ✅ **Ronda de 4 mejoras pedidas por el usuario — PROGRAMADA Y DESPLEGADA.**
  - ✅ **Reintento automático cuando el horario se ocupa**: al elegir una
    hora que resulta ocupada, el primer intento del día solo avisa
    ("esa hora está ocupada, elegí otra") sin más — recién desde el
    **segundo** intento seguido el bot busca automáticamente y ofrece las
    3 horas libres más cercanas a lo que pidió (o pasa a lista de espera
    si ese día ya no queda nada). Pensado para el estrés de fin de día
    cuando casi todo está lleno, pero sin saturar de mensajes al primer
    intento (el usuario pidió específicamente este matiz).
  - ✅ **Preguntas que el bot no entiende**: si el cliente escribe algo que
    no coincide con ninguna opción esperada, el bot le ofrece hablar
    directo con el peluquero (mismo mecanismo que la opción 4️⃣ del menú)
    y además guarda el mensaje en una colección nueva de Firestore
    (`unansweredMessages`) para que el peluquero la revise — así el
    sistema se va "retroalimentando" con el tiempo. Nueva pestaña
    **"Preguntas"** en la app del panel para verlas y marcarlas como
    resueltas.
  - ✅ **Duración de corte configurable por peluquero**: cada peluquero
    puede tener un tiempo distinto para el mismo servicio (ej. un corte
    le toma 20 min a uno y 30 a otro). Se configura en la pantalla de
    Peluqueros (botón "⏱️ Duración por servicio" en cada tarjeta); si se
    deja vacío, usa la duración por defecto del servicio. El motor de
    disponibilidad ya lo respeta en los 4 lugares que ofrecen horarios:
    bot de WhatsApp, IVR, panel (`getAvailability`/`adminCreateAppointment`)
    y citas recurrentes.
  - ✅ **Modo mantenimiento (botón de emergencia)**: nuevo interruptor en
    Ajustes ("🚨 Modo mantenimiento") que, ante un problema técnico, pausa
    todo el sistema automático — el bot de WhatsApp responde con un aviso
    y pasa el contacto directo del peluquero, y las llamadas por teléfono
    (IVR) se transfieren directo sin pasar por el menú — hasta que se
    desactive el interruptor a mano.
  - Nota: la idea de "nombre del peluquero configurable" que también pidió
    el usuario en el mismo pedido **ya existía** (el campo "Nombre" en la
    pantalla de Peluqueros, ya usado en todos los mensajes) — no hizo
    falta construir nada nuevo ahí.
  - ✅ **Agrupar mensajes seguidos (pedido antes de desplegar)**: si el
    cliente escribe su mensaje dividido en varias burbujas seguidas (ej.
    "Hola" / "quiero reservar" / "un corte para mañana"), el bot
    (`bot/index.js`) ahora espera 4 segundos de silencio desde el último
    mensaje y las junta en una sola consulta, en vez de procesar y
    responder cada una por separado.
  - ✅ **Entender notas de voz (pedido antes de desplegar)**: si el cliente
    manda un audio por WhatsApp, el bot lo descarga y lo transcribe a
    texto con la API de Whisper de OpenAI (`bot/transcribe.js`), y lo
    procesa igual que si lo hubiera escrito. **Requiere una clave nueva,
    `OPENAI_API_KEY`, en `bot/.env` (hoy vacía en Railway)** — se genera en
    platform.openai.com/api-keys, es pago por uso y muy barato (~$0.006 por
    minuto de audio, centavos por mes para el volumen de una peluquería).
    Sin esa clave configurada, el audio no se pierde en silencio: el bot
    simplemente cae en el flujo de "no entendí" que ya existe y le ofrece
    al cliente hablar directo con el peluquero. **Falta que el usuario
    cree la cuenta/clave en OpenAI y la cargue en Railway** para que la
    transcripción funcione de verdad.
  - ✅ **Desplegado** (Firebase Functions + Firestore rules, y Railway
    reconectó a WhatsApp sin pedir QR nuevo, usando la sesión guardada).
  - ✅ **`OPENAI_API_KEY` cargada en Railway y bot redesplegado** (el
    usuario creó la clave en platform.openai.com y la pasó; se cargó con
    `railway variable set --stdin` para no dejarla en el historial de
    comandos, y el bot se reconectó a WhatsApp sin problemas). La
    transcripción de notas de voz ya está activa de verdad — falta
    probarla en vivo mandándole un audio real al bot.
- 🐛 **Bug real encontrado y corregido: el bot tardaba mucho en responder a
  los números del menú.** El usuario probó en vivo: al pedir una cita "en
  el número 1" pareció que la cita se confirmó sola, sin preguntar día y
  hora, y en general notó que tardaba mucho en responder a cualquier
  mensaje o botón. Causa real: el "agrupar mensajes seguidos" de la ronda
  anterior (`bot/index.js`, esperar 4 segundos antes de procesar, pensado
  para cuando alguien escribe una frase en varios globos) se aplicaba a
  **todos** los mensajes, incluidos los números sueltos del menú (1, 2,
  3...) que son respuestas cerradas a una pregunta que el bot ya hizo —
  no había nada que "esperar a que termine de escribir". Con esa demora
  de 4 segundos en cada paso, si el cliente perdía la paciencia y volvía
  a tocar "1" (que en realidad iba avanzando el flujo: servicio → día →
  hora), las respuestas llegaban todas juntas y con retraso, dando la
  sensación de que se había saltado los pasos.
  - ✅ **Corregido**: ahora un mensaje que es un solo dígito (0-9) se
    procesa al instante, sin esperar. La espera de 4 segundos se mantiene
    solo para mensajes que no son un número suelto (texto libre escrito
    en varios globos), que es el caso para el que se había pensado.
  - ✅ **Desplegado** en Railway (`railway up`), el bot se reconectó a
    WhatsApp sin pedir QR nuevo.
- 🐛 **Segundo bug real encontrado y corregido, relacionado con el
  anterior: el bot siempre volvía al menú principal, sin importar lo que
  el cliente escribiera.** El usuario lo notó apenas se probó el arreglo
  de la demora. Causa: al hacer que los números sueltos se procesen al
  instante (sin esperar los 4 segundos), quedó abierta la posibilidad de
  que **dos mensajes seguidos del mismo cliente se procesaran al mismo
  tiempo** (por ejemplo, dos números tocados muy rápido uno después del
  otro). Cuando eso pasa, los dos leen el mismo estado guardado de la
  conversación en Firestore (por ejemplo "esperando que elija un día"),
  cada uno lo procesa por su cuenta, y el que termina de guardar último
  pisa el avance del otro — el cliente ve que el bot "se pierde" y
  siempre termina mostrando el menú principal de nuevo, sin importar qué
  haya escrito.
  - ✅ **Corregido**: ahora los mensajes de un mismo cliente (sea la vía
    rápida de un solo número o el agrupado de texto libre) se encadenan
    y se procesan siempre **uno por vez, en el orden en que llegaron**
    (`runSerialized` en `bot/index.js`) — nunca dos al mismo tiempo para
    el mismo número de teléfono.
  - ✅ **Desplegado** en Railway.
- 🐛 **Tercer bug real encontrado y corregido, mismo origen que los dos
  anteriores: al pedir una cita, el bot mostraba "התור אושר" (cita
  confirmada) de una sola vez, sin preguntar día ni hora.** Causa:
  WhatsApp (multi-dispositivo) a veces reenvía el mismo mensaje
  duplicado por dentro (una sincronización interna, no un mensaje nuevo
  del cliente). Antes no se notaba porque todo pasaba por la espera de 4
  segundos y las copias se juntaban en un solo mensaje sin sentido; pero
  desde que los números sueltos (1, 2, 3...) se procesan al instante
  (corrección anterior), cada copia duplicada de un mismo "1" avanzaba
  un paso más en la reserva por su cuenta — servicio → peluquero → día →
  hora → confirmada — todo en una fracción de segundo, dando la
  sensación de que el bot se saltaba los pasos.
  - ✅ **Corregido** en `bot/index.js`: ahora se ignoran los eventos que
    no son `type: 'notify'` (mensaje nuevo real; Baileys también avisa
    `'append'` para sincronizaciones internas), y además se guarda una
    lista de los últimos IDs de mensaje ya procesados para descartar
    cualquier duplicado que aun así llegue marcado como `'notify'`.
  - ✅ **Desplegado** en Railway (`railway up`), confirmado en los logs
    que se reconectó a WhatsApp sin pedir QR nuevo.
  - ✅ **Confirmado por el usuario en vivo** — probó escribiendo "menu"
    y después "1", y ahora la reserva pregunta día y hora paso a paso
    sin saltarse nada. (Nota de diagnóstico: el primer intento de
    prueba del usuario había fallado porque escribió una frase libre
    tipo "Hola, ¿me puedes hacer una cita?" en vez de tocar un número —
    el bot todavía no entiende pedidos en lenguaje natural, solo el
    menú numerado; no tenía que ver con este bug. Ver el hallazgo de UX
    real anotado más abajo en el backlog.)
  - 📌 **Hallazgo real de este diagnóstico, anotado en el backlog**: si
    un cliente nuevo escribe una frase normal ("hola, quiero una cita")
    en vez de una palabra exacta de saludo ("menu"/"hola"/"hi") o un
    número, el bot no lo entiende y responde "no entendí" (aunque igual
    le muestra el menú a continuación, así que puede seguir desde ahí
    tocando un número). Ver detalle en el backlog más abajo.
- 🐛 **Cuarto bug real encontrado y corregido: el bot decía "esa hora está
  ocupada" cuando en realidad estaba fuera del horario de atención.** El
  usuario probó pedir el viernes a las 14:00 y le dijo "ocupada" — pero
  es mentira, es una cuenta de pruebas sin citas reales ese día a esa
  hora. Causa real (confirmado consultando los datos): יעקב אמסלם tiene
  el viernes de 9:00 a 14:00 — las 14:00 es literalmente la hora de
  cierre, no una cita tomada. El bot no distinguía "cerrado a esa hora"
  de "ocupado por otra cita" — cualquiera de los dos casos devolvía el
  mismo mensaje de "ocupada".
  - ✅ **Corregido**: nueva función `withinWorkingHours()` en
    `bot/conversation.js` que chequea si la hora pedida cae dentro del
    horario configurado de algún peluquero (sin mirar si hay una cita
    puesta ahí). Si la hora pedida está fuera de horario, el bot ahora
    responde con un mensaje distinto ("está cerrado a esa hora — fuera
    del horario de atención") y le muestra los horarios reales
    disponibles ese día — en vez de decirle que está "ocupado". Si la
    hora SÍ está dentro del horario pero coincide con una cita real, se
    mantiene el mensaje de "ocupada" de siempre. Nuevo texto
    `outsideWorkingHours` agregado en los 3 idiomas (`bot/i18n.js`).
  - ✅ **Desplegado** en Railway, reconectado a WhatsApp sin pedir QR
    nuevo (hubo un "Crashed" de un instante durante el redespliegue,
    normal al reiniciar el contenedor — se verificó que quedó estable
    en "Online" después).
- ✅ **Pedido explícito del usuario: sacar la frase de "si no pagás se
  cancela" del mensaje de seña — PROGRAMADO Y DESPLEGADO.** El mensaje
  `depositRequired` (en `functions/src/notify.ts`, los 3 idiomas) tenía
  al final "si no se paga en 30 minutos, el horario se libera" — el
  usuario pidió sacarlo por ahora (probablemente porque, como ya está
  anotado en el backlog, el link de pago prometido en la misma frase
  todavía no se genera ni se envía de verdad, así que amenazar con una
  cancelación automática por no pagar algo que ni siquiera se puede
  pagar todavía es confuso). Se sacó esa oración de las 3 versiones del
  mensaje, quedó solo el aviso del monto de la seña y que se va a
  mandar un link de pago. **Ojo**: el cron que efectivamente libera
  esas citas a los 30 minutos (`releaseDeposits` en
  `functions/src/crons.ts`) sigue activo — esto solo cambió el texto
  del mensaje, no el comportamiento real (que ya existía desde antes).
  Desplegado en `bot-para-peluqueria` (`botCreateAppointment` y el
  resto de funciones).
- ✅ **Finanzas (ingresos, gastos y suscripción de pago) — PROGRAMADA Y
  DESPLEGADA, FALTA CONFIGURAR STRIPE DE VERDAD.** El
  usuario pidió explícitamente cobro automático real con tarjeta (no un
  simple recordatorio), sabiendo que implica crear una cuenta de negocio
  en Stripe.
  - ✅ **Resumen de ingresos**: nueva pantalla "Finanzas" (menú del panel,
    ícono 💰) muestra los ingresos de hoy y del mes, calculados como
    citas completadas × precio del servicio — ya funciona con los datos
    reales de Firestore, no depende de Stripe.
  - ✅ **Gastos**: se pueden cargar gastos (alquiler, agua/luz, empleados,
    insumos, otro) con fecha y descripción; la pantalla muestra el total
    del mes y la ganancia neta (ingresos menos gastos) — nueva colección
    `expenses` en Firestore.
  - ✅ **Suscripción de pago (Stripe) — código construido, NO configurado
    todavía**: `functions/src/stripe.ts` crea una sesión de pago
    hospedada por Stripe (Checkout) para suscribirse, y un portal de
    Stripe para gestionar o cancelar la tarjeta; un webhook
    (`stripeWebhook`) mantiene actualizado el estado en Firestore
    (activa / vencida / cancelada, próximo cobro) cada vez que Stripe
    cobra, falla un cobro, o se cancela. Por seguridad, el campo
    `branch.subscription` ahora solo lo puede escribir el webhook (SDK de
    administrador) — ningún usuario del panel puede marcarse a sí mismo
    como "pagado" sin pagar de verdad.
  - ⬜ **Falta que el usuario cree la cuenta de Stripe y configure 3
    cosas** (no lo puedo hacer yo, requiere datos reales del negocio):
    1. Crear la cuenta en stripe.com (datos del negocio + cuenta bancaria
       para recibir los pagos).
    2. En el Dashboard: Developers → API keys → copiar la "Secret key" →
       pegarla en `STRIPE_SECRET_KEY` (functions/.env).
    3. Crear el producto de la suscripción (Product catalog → Add
       product), con un precio recurrente mensual (ej. ₪X/mes) → copiar
       el "API ID" del precio (empieza con `price_...`) → pegarlo en
       `STRIPE_PRICE_ID`.
    4. Developers → Webhooks → Add endpoint, apuntando a
       `https://us-central1-bot-para-peluqueria.cloudfunctions.net/stripeWebhook`,
       con los eventos `checkout.session.completed`, `invoice.paid`,
       `invoice.payment_failed`, `customer.subscription.deleted` → copiar
       el "Signing secret" (empieza con `whsec_...`) → pegarlo en
       `STRIPE_WEBHOOK_SECRET`.
    5. Cargar también `FUNCTIONS_BASE_URL` (la misma URL base de siempre,
       sin slash final) en `functions/.env` — la usa Stripe para volver a
       una página de "listo" después de pagar.
    Sin esto configurado, el botón "Suscribirse" de la pantalla de
    Finanzas muestra un aviso claro ("los pagos todavía no están
    configurados") en vez de fallar en silencio.
  - ✅ **Desplegado** (las 4 Cloud Functions de Stripe ya están activas en
    `bot-para-peluqueria`: `stripeCreateCheckoutSession`,
    `stripeCustomerPortal`, `stripeCheckoutDone`, `stripeWebhook`).
    Falta cargar las 4 variables de Stripe cuando el usuario tenga su
    cuenta lista, y probar una suscripción de verdad (Stripe tiene modo
    de prueba con tarjetas falsas antes de pasar a cobros reales).
  - ✅ **Resuelto — Tranzila agregado para Israel.** Confirmado en
    stripe.com/global que Stripe no está disponible en Israel ni Venezuela
    (solo México), así que se agregó **Tranzila** (`functions/src/tranzila.ts`)
    como pasarela alternativa:
    - `branch.subscription.provider` (`'stripe'` | `'tranzila'`) decide
      cuál se usa; la pantalla de Finanzas elige sola según el idioma de
      la sucursal (hebreo → Tranzila, el resto → Stripe).
    - `tranzilaCreateCheckoutUrl` arma la página de pago alojada por
      Tranzila (ahí se valida la tarjeta, se cobra el primer mes y se
      genera un token); `tranzilaNotify` recibe el resultado y guarda el
      token; `tranzilaCancelSubscription` cancela.
    - Como Tranzila no gestiona el calendario de cobros solo en la cuenta
      base (eso es un módulo pago aparte, "My Billing"), se armó un cron
      propio (`chargeTranzilaSubscriptions`, diario 08:00) que cobra el
      token guardado cada vez que vence el mes — el "cobro recurrente" lo
      arma el sistema, no Tranzila.
    - ✅ **Ya desplegado** en `bot-para-peluqueria` (5 funciones nuevas).
    - ⚠️ **Se armó con la documentación pública de Tranzila** (algunas
      páginas de su documentación oficial no estaban indexadas al momento
      de programarlo) — **hay que probarlo primero en el terminal de
      pruebas (sandbox) que Tranzila da al crear la cuenta**, antes de
      confiar en él para cobros reales.
    - ⬜ **Falta que el usuario cree la cuenta en tranzila.com** y cargue 3
      variables nuevas en `functions/.env`: `TRANZILA_TERMINAL_NAME`
      (nombre del terminal), `TRANZILA_PASSWORD` (la "contraseña de
      transacciones" del panel del terminal, no la contraseña de acceso),
      y `TRANZILA_SUBSCRIPTION_SUM` (precio mensual en shéquels, sin
      símbolo). `FUNCTIONS_BASE_URL` es la misma que ya se usa para Stripe.
    - Ver el estudio de mercado completo (artifact "Radar Competitivo")
      para el detalle país por país.
- ✅ **Nombre del cliente + CRM con observaciones e historial — PROGRAMADO,
  VERIFICADO, COMMITEADO Y PUSHEADO. Falta desplegar (Railway + Firebase
  Hosting).** Pedido explícito del usuario, de una lista de 3 cambios
  (se le presentó antes un análisis de los 3 puntos — incluyendo que los
  recordatorios de 30 min antes y al mes ya existían de antes, y que el
  tono del bot ya estaba alineado con el mercado, así que no hacía falta
  tocar nada ahí — y aprobó explícitamente "avanza con los 3 puntos").
  - **Bot (`bot/conversation.js`, `bot/i18n.js`)**: al pedir una cita por
    primera vez (opción 1️⃣ del menú), si el teléfono no tiene ficha
    todavía en "clients", el bot pregunta el nombre (con 0️⃣ para no
    dejarlo) antes de mostrar los servicios. Si el teléfono ya es un
    cliente conocido (con o sin nombre — pudo haber elegido no dejarlo
    la primera vez), nunca se le vuelve a preguntar: se lo saluda por su
    nombre (si lo dejó) y va directo a la lista de servicios. Se dejó de
    usar en silencio el nombre de WhatsApp (`pushName`) como antes.
  - **App, pantalla "Clientes" (`app/app/(tabs)/more/clients.tsx`)**: pasó
    de ser de solo lectura a una ficha por cliente (se toca la tarjeta
    para expandir): observaciones editables en texto libre (preferencias,
    alergias, lo que el peluquero quiera anotar — nuevo campo
    `notes?: string` en `Client`, `shared/types.ts` y
    `functions/src/types.ts`) y el historial de sus turnos (fecha,
    servicio, estado) con el total gastado en cortes completados.
    Nuevas funciones `updateClientNotes` (`app/lib/clients.ts`) y
    `getAppointmentsByClientPhone` (`app/lib/appointments.ts`, reutiliza
    un índice de Firestore que ya existía — no hizo falta agregar
    ninguno nuevo). No hizo falta tocar `firestore.rules`: cualquier
    usuario autenticado del panel ya podía leer/escribir "clients".
  - Verificado con `tsc --noEmit` sin errores en `app/` y `functions/`, y
    `node --check` sin errores en los archivos tocados de `bot/`.
    Commiteado y pusheado a la rama.
  - ✅ **Desplegado de verdad** (sesión posterior, ya con acceso a
    Railway y Firebase): bot redesplegado en Railway (reconectó a
    WhatsApp solo, sin pedir QR nuevo) y app redesplegada en Firebase
    Hosting (`https://bot-para-peluqueria.web.app`, verificado que
    responde). El CRM de clientes (nombre al reservar, notas e
    historial en la ficha) ya está en producción.
- 🐛 **Bug real encontrado y corregido de raíz: Google Calendar se
  desconectaba solo cada 7 días (`invalid_grant`).** Se encontró en los
  logs mientras se investigaba otro tema (lentitud del IVR). Causa: el
  proyecto de Google Cloud ("BOT PARA PELUQUERIA") seguía en modo
  **"Prueba" (Testing)** en la pantalla de OAuth — en ese modo, Google
  hace vencer el permiso de cada usuario a los 7 días sin excepción, sin
  importar si se usa seguido. Por eso cada tanto dejaba de sincronizar
  las citas al Google Calendar de יעקב hasta que alguien volvía a
  conectar a mano.
  - ✅ **Resuelto de raíz**: se publicó la app ("Publish app") para
    pasarla a modo **"En producción"** — en ese modo los permisos ya no
    vencen solos. Pasos hechos:
    1. Se creó y desplegó una página pública de política de privacidad
       (`website/privacy.html`, exigida por Google para publicar la
       app) — **https://peluqueria-yaacob.web.app/privacy**.
    2. En Google Cloud Console → Google Auth Platform → Información de
       la marca: se cargó el link de la página principal
       (`https://peluqueria-yaacob.web.app`), el link de la política de
       privacidad de arriba, y se agregó `peluqueria-yaacob.web.app`
       como dominio autorizado (el dominio de las Cloud Functions ya
       estaba).
    3. En la pestaña "Público": se tocó "Publicar la aplicación" → quedó
       **"Estado de publicación: En producción"**.
    4. Se reconectó el Google Calendar de יעקב אמסלם una vez más desde
       Ajustes (para generar un permiso nuevo, ya bajo el modo
       producción) — el usuario confirmó que quedó conectado.
  - Nota para el futuro: como la app todavía no pasó la **verificación
    completa de Google** (opcional, solo hace falta si algún día la usan
    más de 100 cuentas de Google distintas — hoy usa 1), al conectar
    puede seguir apareciendo el aviso "Google no verificó esta app"; hay
    que tocar "Avanzado" → "Ir a ... (no seguro)" para continuar, es
    normal y no afecta el funcionamiento. Si en el futuro se vende a
    muchas peluquerías con cuentas de Google distintas, ahí sí conviene
    completar la verificación formal (Centro de verificación, en el
    mismo menú).
  - ✅ **Confirmado con una reserva real.** El usuario probó y al
    principio "no aparecía" — se verificó directo con la API de Google
    (usando el token guardado) que el evento **sí se había creado bien**
    ("תספורת — Menahem Azulay", miércoles 21/10 13:30, en el calendario
    de `flowsivan613@gmail.com`) — no era un problema del sistema, sino
    que el usuario estaba viendo otra cuenta de Google en la app de
    Calendar de su teléfono. Cambió de cuenta y ya lo vio. **Cerrado.**
- ✅ **Auditoría de seguridad profesional (pedida explícitamente por el
  usuario antes de dar la app a probadores externos) — PROGRAMADA Y
  DESPLEGADA.** Se encontraron y corrigieron 3 problemas reales:
  1. **Grave: las 12 funciones `onCall` de Firebase (el motor de
     reservas, cancelar citas, campañas, Stripe/Tranzila, etc.) no
     chequeaban a qué sucursal pertenecía quien llamaba** — las reglas
     de Firestore que ya separaban los datos de cada sucursal solo
     protegían el acceso directo del cliente a la base, pero estas
     funciones usan un acceso de administrador que se las salta por
     completo. Cualquier usuario logueado podía, en teoría, leer/escribir
     datos de OTRA sucursal. Nuevo `functions/src/access.ts`
     (`requireBranchAccess`) agregado a las 12 funciones. Probado en vivo
     con la cuenta de prueba del amigo: confirmado que ahora da error de
     permiso al intentar tocar otra sucursal, y que el acceso normal
     sigue funcionando.
  2. **El botón "Conectar Google Calendar" no pedía ningún login** —
     cualquiera que adivinara la URL podía secuestrar la conexión de
     calendario de otra persona. Se reescribió `functions/src/oauth.ts`
     para exigir el login real (token de Firebase) y firmar la petición
     con una clave secreta.
  3. Se activó la verificación de firma de los webhooks de Telnyx (antes
     cualquiera podía mandar peticiones falsas simulando ser una llamada
     real) — requirió que el usuario consiga `TELNYX_PUBLIC_KEY` del
     panel de Telnyx.
  - De paso se armó una cuenta de acceso separada para que el amigo
    peluquero probador pruebe con los números reales sin compartir el
    mail/contraseña del usuario — con acceso completo, pero scoped a su
    sucursal, vía `adminProvision.ts` (protegido con secreto).
- ✅ **Ronda de pedidos del usuario tras probar en vivo — PROGRAMADA Y
  DESPLEGADA**:
  - **IVR (llamadas) lento en cada paso**: diagnosticado como
    "cold start" (cada paso de la llamada arrancaba de cero) — se
    presentaron 3 opciones de costo, el usuario eligió la más barata
    (reducir memoria en vez de mantener todas las funciones siempre
    despiertas). Corregido y confirmado por el usuario con llamadas
    reales.
  - **IVR decía "no entendí la hora" en vez de avisar que estaba
    cerrado**: mismo tipo de bug que ya se había corregido antes en el
    bot de WhatsApp — corregido también en el teléfono.
  - **Sábado/Shabat nunca se debe ofrecer como día de reserva** (pedido
    explícito: la clientela es religiosa, no se corta el pelo en
    Shabat) — tanto el bot de WhatsApp como el IVR ahora solo ofrecen
    los días en que algún peluquero tiene horario configurado, así que
    si nadie trabaja los sábados, el sábado directamente no aparece en
    la lista.
  - **Bloqueo de un rango de fechas (vacaciones)**: nuevo campo en
    Ajustes → Horarios para bloquear "del 5 al 10", por ejemplo — si
    alguien intenta reservar en ese rango (por WhatsApp o por teléfono),
    el bot avisa que la peluquería está cerrada esos días y ofrece
    elegir otra fecha, en vez del mensaje genérico de "no hay horarios".
  - **CRM de Clientes**: ahora se ve el número de teléfono de cada
    cliente (antes solo el nombre) y hay un botón de "📞 llamar" directo,
    también agregado en cada cita de la Agenda.
  - **Ícono propio de la app**: se reemplazó el ícono genérico de Expo
    por uno propio (recortado de un video que mandó el usuario), en
    todos los tamaños necesarios (celular, favicon, PWA).
- ✅ **"Agregar a la pantalla de inicio" se ve como una app — PROGRAMADO
  Y DESPLEGADO.** El usuario preguntó si el link se puede ver como una
  app al abrirlo desde el celular — ya estaba armado de una sesión
  anterior (ícono propio, nombre, "modo standalone" sin la barra del
  navegador), solo le faltaba actualizar 3 colores viejos (un verde
  oscuro que ya no se usa) para que coincidan con el diseño actual
  (`app.json`, `public/manifest.json`, `app/+html.tsx`). Se explicó al
  usuario cómo instalarlo: en Android, menú de Chrome → "Instalar
  aplicación"; en iPhone, botón de compartir de Safari → "Agregar a
  pantalla de inicio".
- 🐛 **Bug real encontrado y corregido: un "1" para pedir una cita nueva
  confirmaba por error una cita vieja, sin preguntar día ni hora
  ("התור אושר" de la nada).** El usuario lo reportó, se reprodujo y
  confirmó en vivo con una captura de pantalla real (saludo → menú →
  "1" → "✅ התור אושר. מחכים לך!" en vez de la lista de servicios).
  Causa real: cuando se manda un recordatorio de cita ("apretá 1 para
  confirmar, 2 para cancelar") y el cliente nunca contesta, ese aviso
  quedaba "esperando respuesta" para siempre, sin ningún mecanismo que
  lo diera por vencido — y el bot interceptaba CUALQUIER "1"/"2"
  siguiente como si fuera la respuesta a ese aviso viejo, sin importar
  cuánto tiempo hubiera pasado ni que el cliente ya hubiera saludado de
  nuevo para empezar de cero.
  - ✅ **Corregido en 2 pasos** (`bot/conversation.js`,
    `findAwaitingReply`): primero, un aviso cuya cita ya no está activa
    (se completó/canceló) se da por vencido solo. Segundo —el que
    resolvió el caso real reportado, donde la cita original SEGUÍA
    vigente—: si el cliente volvió a usar el menú (saludó) DESPUÉS de
    que se mandó el aviso, ese "1"/"2" se trata como una opción del
    menú nueva, nunca como respuesta al aviso viejo.
  - ✅ **Desplegado en Railway y confirmado por el usuario en vivo**
    ("probé de nuevo, ahora sí funciona").
  - Nota técnica: este mismo período hubo un **apagón real y prolongado
    de la plataforma Railway** (incidente de seguridad del proveedor,
    21-22/10, con rotación de credenciales y tokens invalidados de su
    lado) que bloqueó CUALQUIER subida nueva del bot durante casi toda
    la sesión anterior — ya se resolvió solo del lado de Railway, sin
    que hiciera falta ninguna acción de este lado más que reintentar.
    Se le recomendó al usuario renovar (rotar) las claves que tiene
    guardadas en Railway (Firebase, OpenAI) por las dudas, ya que
    Railway avisó que hubo que invalidar credenciales por su incidente
    — **pendiente que el usuario lo haga cuando pueda**, no es urgente.
- ✅ **Ronda de 4 pedidos de seguridad/profesionalismo — PROGRAMADA Y
  DESPLEGADA**:
  1. 🐛 **La alerta automática de "bot caído" ya estaba construida
     (late desde antes: el bot manda un latido cada 3 minutos a
     Firestore, y un cron cada 10 minutos avisa si dejó de llegar) pero
     NUNCA llegó a funcionar de verdad** — se mandaba por SMS, y el
     número de Telnyx nunca tuvo un "Messaging Profile" asignado en el
     portal (hace falta para poder mandar SMS, aparte de la voz).
     Fallaba en silencio: quedaba solo en los logs, nadie se enteraba.
     **Corregido**: se cambió a una llamada de voz (el mismo mecanismo
     ya probado del IVR, sin depender de configurar nada nuevo en
     Telnyx) — probado el camino técnico end-to-end antes de
     desplegar.
  2. ✅ **"Olvidé mi contraseña" en el login del panel** — usa el envío
     de mail de recuperación propio de Firebase (ya incluido, no hace
     falta ninguna cuenta ni configuración nueva). El peluquero puede
     recuperar el acceso solo si se olvida la contraseña, sin depender
     de que alguien se la resetee a mano.
  3. ✅ **Copia de seguridad semanal automática de toda la base de
     datos**, a un bucket privado separado del proyecto
     (`gs://bot-para-peluqueria-backups`, en la misma región que la
     base de datos) — se borran solas las de más de 60 días. Probada
     de punta a punta con una copia real (182 documentos) antes de
     dejarla en automático. Cómo restaurar si alguna vez hiciera falta
     queda documentado en el comentario de
     `functions/src/backup.ts` (es un trámite manual a propósito,
     nunca automático, porque restaurar pisa los datos actuales).
  4. ✅ **Política de privacidad ampliada**
     (https://peluqueria-yaacob.web.app/privacy) — ya cubría la
     recolección de datos por WhatsApp/teléfono; se agregaron
     secciones de pagos (la tarjeta nunca pasa por nuestros
     servidores), seguridad (aislamiento entre sucursales, login
     personal, firma verificada del IVR, copias de seguridad),
     retención/eliminación de datos más concreta, menores de edad y
     fecha de última actualización.
  - **Sobre la "auditoría externa certificada" del backlog**: se buscó
    si existía alguna skill de Claude Code para eso — no hay ninguna
    (confirmado con `SearchSkills`). Se corrió en cambio la skill de
    revisión de seguridad de código ya disponible, como chequeo
    adicional — aclarado con el usuario que esto NO reemplaza una
    auditoría certificada por una empresa externa (eso sigue siendo un
    trámite de negocio aparte, no algo que una skill pueda hacer).
  - 🐛 **Esa revisión encontró un hallazgo CRÍTICO real, corregido de
    inmediato**: `tranzilaNotify` (el aviso de pago de Tranzila) no
    verificaba que el pedido viniera de verdad de Tranzila —
    cualquiera que supiera un `branchId` podía activar una suscripción
    paga gratis para esa sucursal con un simple POST a mano,
    saltándose el bloqueo de `firestore.rules` que deja "subscription"
    solo en manos del SDK de administrador (esta función corre
    justo con ese SDK). Se agregó un token firmado (HMAC) al link de
    notificación, verificado antes de tocar la base de datos — mismo
    patrón ya usado en `oauth.ts`. **Confirmado con una petición de
    prueba real**: antes daba 200 (hubiera activado el pago gratis),
    ahora da 401 sin el token correcto. También se corrigieron 2
    hallazgos menores de la misma revisión: la verificación de firma
    de Telnyx y la firma del "state" de Google OAuth fallaban
    ABIERTAS si faltaba la clave/secreto (dejaban pasar sin verificar
    en vez de rechazar) — ahora fallan CERRADAS. Desplegado y
    verificado.
- ✅ **2 últimos pedidos del checklist "nivel profesional" — PROGRAMADOS Y
  DESPLEGADOS**:
  1. ✅ **Registro de auditoría ("quién cambió qué y cuándo")**: nueva
     colección `auditLog` (`functions/src/audit.ts`), de solo lectura
     desde el panel — solo el backend puede escribir, así nadie puede
     borrar ni falsificar su propio rastro. Por ahora cubre las
     acciones que ya pasan por una Cloud Function con sesión
     verificada (las más consecuentes): crear/cancelar/confirmar una
     cita, marcar que no vino o que se completó, y cancelar la
     suscripción. Nueva pantalla **"Registro de actividad"** en el
     menú Más. **Aclarado con el usuario (no es un "completo" sin
     matices)**: las pantallas que escriben directo a Firestore desde
     la app (Horarios, Sucursales, Servicios, Campañas, Ajustes
     generales) todavía NO quedan registradas acá — haría falta
     pasarlas por una Cloud Function para poder confiar en quién hizo
     el cambio, que es un trabajo aparte más grande, no se construyó
     todavía.
  2. ✅ **Alertas automáticas de "función fallando"** (la mitad que le
     faltaba a la alerta del bot caído, ya resuelta antes): se usó
     Google Cloud Monitoring (nativo del proyecto, sin código propio
     que mantener) — un canal de email a `flow613@gmail.com` y una
     política de alerta que avisa cuando una función devuelve un error
     5xx real (no un rechazo esperado como 401/404/409, que ya pasa
     seguido en el uso normal: pedidos sin el secreto correcto,
     horarios ocupados, etc.). **Falta que el usuario confirme el mail
     de verificación** que Google le mandó a esa casilla — sin
     confirmarlo, las alertas no llegan todavía aunque la política ya
     esté creada y activa.
- ✅ **3 últimos pedidos del checklist — PROGRAMADOS Y DESPLEGADOS**:
  1. ✅ **Modo "solo lectura" para cuentas de invitado/prueba**: cualquier
     cuenta se puede marcar como `readOnly` (vía `adminSetUserAccess`,
     la misma herramienta que ya se usó para la cuenta del amigo
     probador) — entra y ve todo, pero no puede crear/cambiar/cancelar
     nada de verdad. Bloqueado tanto en `firestore.rules` (pantallas
     que escriben directo a Firestore) como en los callables de Cloud
     Functions (`requireBranchWriteAccess`, nueva en `access.ts`). La
     app muestra un aviso arriba ("modo solo lectura") para que no
     quede confuso si algo no se puede guardar. **Probado de punta a
     punta** prendiendo y apagando el flag en la cuenta real del
     amigo — se la dejó con acceso completo (`readOnly: false`), como
     corresponde, ya que él necesita probar de verdad.
  2. **Cobro automático del depósito con tarjeta**: el usuario decidió
     que no hace falta — alcanza con el completado automático de la
     cita (cuenta como ingreso sola) + la corrección manual ya
     construidos. Backlog cerrado por decisión, sin cambios de código.
  3. **Doble factor de autenticación**: el usuario decidió que no hace
     falta, ya que "olvidé mi contraseña" (agregado antes) cubre el
     caso real que le preocupaba (quedarse afuera del panel). Backlog
     cerrado por decisión — se respondió el comentario abierto en el
     checklist imprimible.
- 🐛 **WhatsApp desvinculó el bot (5-11-2026) — RESUELTO Y RECONECTADO
  (6-11-2026).** WhatsApp mandó `conflict / device_removed` y el bot quedó
  prendido pero sin conexión (no respondía "Shalom"; el IVR seguía bien).
  Al revincular aparecieron 3 problemas reales, todos corregidos en
  `bot/index.js`:
  1. Los QR (20 s) llegaban vencidos al usuario → ahora hay **código de
     vinculación de 8 letras** (`PAIRING_PHONE=972533981227` en Railway,
     se imprime como `[bot] PAIRING_CODE:` en el log) y cada ronda de QR/
     código dura 10 min (`qrTimeout`).
  2. La vinculación "andaba" en el celular pero WhatsApp rechazaba el login
     siguiente con **401**: Baileys traía una versión vieja de WhatsApp Web
     y se presentaba como "Mac OS / Chrome". Ahora usa
     `fetchLatestWaWebVersion()` y el perfil **Ubuntu/Chrome**
     (`BOT_BROWSER=ubuntu` en Railway). Con eso vinculó a la primera. OJO:
     el perfil `macOS('Desktop')` NO sirve (WhatsApp corta la conexión al
     instante).
  3. Reconexión sin pausa (llegó a martillar WhatsApp varias veces por
     segundo) → ahora espera creciente de 2 s a 2 min. Y si WhatsApp
     desvincula (401), el bot borra la sesión sola y pide código nuevo: ya
     no hace falta recrear el volumen de Railway.
  - Para revincular en el futuro: mirar el log (`railway logs --service
    bot-peluqueria | grep PAIRING_CODE`) y en el celular del bot:
    Dispositivos vinculados → Vincular un dispositivo → "Vincular con número
    de teléfono". El log ahora anota el código exacto de cada desconexión.
  - 🐛 También: **la alerta de "bot caído" nunca podía llamar** — el perfil de
    llamadas salientes de Telnyx solo permitía EE.UU./Canadá. Se agregó
    Israel (con permiso del usuario) y la alerta ya llamó de verdad.
  - ⚠️ Saldo de Telnyx bajo (US$6,37 el 5-11): si llega a 0 el IVR deja de
    atender — el usuario tiene que cargar saldo.
  - Los mails de Railway de "deploy crashed" de ese día fueron los apagados
    normales (SIGTERM) de cada redespliegue, no caídas reales.
- 🚀 **Migración a la API oficial de WhatsApp (Meta Cloud API) — EN CURSO
  (8-11-2026). Primera reserva completa ya probada con el número de prueba.**
  Pedido del usuario para que el bot no se vuelva a desvincular. Plan: UN
  solo número (el de Telnyx, 076-567-1114) para WhatsApp por la API y para
  las llamadas del IVR (un número registrado en la API sigue recibiendo
  llamadas comunes).
  - Meta: portafolio **Azulay Digital** (business_id `1471646231739516`),
    app **BOT DE CITAS** (app_id `2260806938036566`, publicada), cuenta de
    WhatsApp de prueba (WABA `2040541386653584`), número de prueba
    **+1 555 146-5767** (phone_number_id `1442363928960584` — ojo, al
    principio se cruzaron los dos IDs y el bot ignoraba los mensajes).
    Usuario del sistema **bot-citas** (Admin, control total de la app y la
    cuenta) con **token permanente**. El webhook de la app apunta a
    `https://bot-oficial-prueba-production.up.railway.app/webhook` (campo
    `messages` suscrito; la cuenta suscrita a la app vía `subscribed_apps`).
  - Código: `bot/cloudApi.js` (webhook con firma `X-Hub-Signature-256`
    verificada con la clave secreta de la app, envío por Graph API, descarga
    de notas de voz) y `bot/index.js` elige el transporte con
    `WA_TRANSPORT=cloud|baileys` — la conversación (`conversation.js`) es la
    misma. `WA_TEST_MODE=1` apaga recordatorios y latido para probar en
    paralelo sin pisar al bot real.
  - Railway: servicio aparte **`bot-oficial-prueba`** (el bot real
    `bot-peluqueria` sigue con Baileys, sin tocar). Variables secretas
    (`WA_ACCESS_TOKEN`, `WA_APP_SECRET`) las cargó el usuario en el panel de
    Railway; las de Firebase/OpenAI son referencias `${{bot-peluqueria.X}}`.
    Se arma con `bot/Dockerfile.cloud` (`RAILWAY_DOCKERFILE_PATH`) porque el
    armador de Railway (railpack) fallaba al bajar herramientas de GitHub
    (504) — **el bot de producción también usa railpack**: si un `railway up`
    de producción falla igual, usar el mismo Dockerfile.
  - ⚠️ El bot de prueba usa la misma base de datos: las citas de prueba
    quedan de verdad en la agenda de יעקב (cancelarlas desde el panel).
  - 🟡 **Registro del 076 (8-11-2026): el número SE VERIFICÓ por llamada**
    (Meta lo aceptó), pero el último paso del alta ("información comercial
    de los nuevos activos": nombre, categoría, país, web) falló con el
    error **2494070** "tu negocio no cumple los requisitos de la política
    de WhatsApp". Estado de la cuenta y del portafolio: sin restricciones.
    Probable desconfianza de Meta con un portafolio recién creado → se
    reintenta UNA vez el 10-11 (recordatorio programado en esta sesión); si
    falla de nuevo, Paso 3: verificación del negocio. No repetir el intento
    seguido (Meta puede endurecer el bloqueo).
    - Cómo se desvió la llamada de verificación: Telnyx **no permite**
      `call_forwarding` en números que usan TeXML; se cambió un rato el
      `voice_url` de la TeXML app `3074130028892522349` a un XML estático
      con `<Dial>` al celular del usuario (publicado en
      peluqueria-yaacob.web.app con nombre aleatorio, `voice_method: get`)
      y después se restauró `ivrIncomingCall` (POST) y se borró el archivo.
  - ✅ **Reintento del 9-11-2026 — el 076 quedó AGREGADO y VERIFICADO.**
    Se agregó desde el Administrador de WhatsApp (no desde el flujo de la
    app) a la cuenta **"Azulay Digital"** (WABA `992568343309292`, creada
    sola el 8-11 en el intento cortado). phone_number_id del 076:
    **`1454497257742771`**. Verificación por llamada pedida por API
    (`request_code` VOICE + `verify_code`), con el mismo desvío temporal
    del IVR (ya restaurado). bot-citas tiene control total de la cuenta y
    la cuenta ya está suscrita a la app (`subscribed_apps`).
    - 🟡 **Falta el `register`**: Meta lo rechaza mientras la cuenta esté
      en revisión (`account_review_status: PENDING`, error "cuenta de
      WhatsApp Business no aprobada"). El PIN de 2 pasos ya está generado
      y guardado en Railway (`WA_REGISTRATION_PIN`, bot-oficial-prueba).
      El chequeo automático cada 6 h se **detuvo el 22-11 por pedido del
      usuario** (seguía PENDING; un `register` de prueba el 19-11 dio
      "cuenta de WhatsApp Business no verificada"). Retomar cuando el
      usuario tenga el עוסק פטור / verificación del negocio.
    - ✅ **עוסק פטור obtenido (registro 17-11-2026)**: שם העוסק "אזולאי
      מיגל מנחם", **כינוי העסק "אזולאי דיגיטל"** (= "Azulay Digital", el
      nombre del portafolio de Meta — coinciden), domicilio HaRav
      Shaulzon 51 dpto 25, Jerusalén. Siguiente: verificación del negocio
      en Meta (Centro de seguridad) con ese papel + página web propia de
      "Azulay Digital" (a armar). Al 1-12 la WABA seguía PENDING y
      `business_verification_status: not_verified`. Como es עוסק פטור,
      los planes se cobran sin IVA.
    - ✅ **Página del negocio publicada (1-12-2026): https://azulay-digital.web.app**
      (+ `/privacy`), sitio nuevo de Firebase Hosting `azulay-digital`,
      carpeta `website-azulay/`. Hebreo + inglés: qué hace el sistema,
      nombre legal, dirección, tel. +972 54-314-7000 y mail
      flowsivan613@gmail.com — los mismos datos que van en Meta.
    - 🌐 **Dominio propio (2-12-2026): https://usarinteligencia.com** (+ `/privacy`)
      sirve la misma página `azulay-digital` (www redirige al dominio raíz).
      Meta rechazó `azulay-digital.web.app` en la verificación ("dominio
      común"). El dominio es del usuario (Namecheap); DNS: A @ 199.36.158.100,
      TXT @ hosting-site=azulay-digital, CNAME www azulay-digital.web.app.
      Conectado por la API de Firebase Hosting (customDomains).
    - ⏸️ **Verificación del negocio en Meta — EN CURSO, sin enviar (2-12-2026).**
      Datos cargados: Israel · "Sociedad unipersonal" · nombre
      `אזולאי מיגל מנחם` + alternativo `אזולאי דיגיטל` · dirección del
      certificado · web https://usarinteligencia.com. Documento 1: אישור
      עוסק פטור como "Registro o licencia del negocio" (nombre + dirección,
      SIN teléfono). Meta pide un 2º documento con nombre legal + teléfono:
      el 054-314-7000 está a nombre de la esposa → NO sirve. Plan: usar la
      línea kosher de Hot Mobile **053-417-2122** (a nombre del usuario).
      La factura de julio dice "מנחם אזולאי" (falta "מיגל") → riesgo de
      rechazo por nombre. Siguiente: revisar la factura de este mes; si el
      nombre sigue incompleto, que llame a Hot Mobile para poner el nombre
      completo. Si se usa ese número: cambiarlo también en la web
      (website-azulay) y pedir el código por LLAMADA (kosher, sin SMS).
      Quedan los 3 intentos.
- ✅ **Deploy de planes/cobro/"Mis clientes"/pedidos de cambio — HECHO
  (1-12-2026).** `firebase login` con flowsivan613@gmail.com (tiene acceso
  al proyecto). `functions/.env` reconstruido desde las variables de las
  funciones publicadas (API de Cloud Functions v2), sin
  `FUNCTION_REGION` (reservada) ni `TRANZILA_SUBSCRIPTION_SUM`. Node 20
  fue dado de baja por Google el 30-10 → `functions/package.json` pasó a
  **Node 22**. 53 funciones ACTIVE (2 en me-west1: lealtad y lista de
  espera), reglas e índices publicados, panel publicado (41 rutas).
  `flow613@gmail.com` ya tiene `isSuperAdmin: true`. Recordatorio único
  45 min antes ya en producción. Falta solo el bot (Railway) con el
  multi-número y el arreglo de "cancelar".
    - El nombre visible quedó "Azulay Digital" — cambiarlo a
      "המספרה של יעקב" cuando la cuenta esté aprobada (Meta lo revisa).
  - ⬜ Falta: (1) `register` del 076 y nombre visible (ver arriba) y
    método de pago; (2)
    plantillas aprobadas para los recordatorios (fuera de las 24 h desde el
    último mensaje del cliente, Meta solo deja mandar plantillas —
    `notificationsWatcher` hoy manda texto libre); (3) pasar producción a
    `WA_TRANSPORT=cloud` y apagar Baileys; (4) verificación del negocio
    para pasar el límite de 250 destinatarios/día.
- 💳 **Planes y cobro a las barberías (12-11-2026) — PROGRAMADO, FALTA
  DESPLEGAR Y CONFIGURAR TRANZILA.** Decisión del usuario: vender el bot a
  barberías con **1 mes gratis**, plan **Básico ₪99/mes** y **Pro ₪150/mes**
  (la barbería cambia de plan cuando quiere), **cobro automático**, mail +
  contraseña por barbería, y poder **bloquear** a quien no paga.
  - Defaults elegidos por el asistente (el usuario no contestó las
    preguntas; se pueden cambiar en `functions/src/plans.ts`): Básico hasta
    **250 citas/mes** (sale del estudio de precios: con más el margen cae);
    si un Básico se pasa, se avisa al 80 % y **ese período se cobra ₪150** —
    el bot nunca deja de atender por pasarse. IVA: pendiente de saber si el
    usuario es עוסק פטור o מורשה (recomendado cobrar "+ IVA").
  - Backend: `plans.ts` (precios/límites/uso), `billing.ts` (callables
    `billingStatus`, `billingSetPlan`, `ownerUpdateBilling`,
    `ownerCreateBarbershop` + cron `billingDaily` 09:00 con avisos y
    bloqueos), Tranzila cobra según plan y uso y el pago desbloquea solo.
    Bloqueada = bot e IVR derivan al peluquero (mismo camino que modo
    mantenimiento) y el panel muestra "cuenta en pausa" con botón de pago.
    Sucursales sin `billing` (la de יעקב, el piloto) no se tocan nunca.
  - App: Ajustes → **Mi plan** y **Pedidos de cambio** (la barbería pide
    cambios de su menú: tipos de corte, peluqueros); Más → **Mis clientes**
    (solo `isSuperAdmin`): estado, uso, notas privadas (`accountNotes`),
    pedidos abiertos con respuesta, bloquear/desbloquear, +30 días, alta de
    barbería nueva con mail y contraseña.
  - ⬜ Falta: desplegar (functions + rules + indexes + hosting — requiere
    `firebase login` de nuevo, el reinicio del servidor borró el login),
    confirmar que `flow613@gmail.com` tenga `isSuperAdmin: true`, cuenta de
    Tranzila (`TRANZILA_TERMINAL_NAME`/`TRANZILA_PASSWORD`; ya no se usa
    `TRANZILA_SUBSCRIPTION_SUM`, el monto sale del plan), y comprar el
    número de Telnyx de la primera barbería (el usuario tiene que cargar
    saldo y dejar `TELNYX_API_KEY` en Railway).
  - 📊 Estudio de precios Israel/Venezuela/España:
    `reports/Precio del bot Israel Venezuela España.md`. Hallazgos para
    arreglar: el bot manda 5 mensajes de WhatsApp por cita (duplica el
    costo); quien reserva por teléfono recibe los recordatorios por WhatsApp
    (`getOrCreateClient` pone `preferredChannel: 'whatsapp'` siempre); y
    falta probar si un teléfono kasher puede llamar a un 076.
  - ⚠️ El reinicio del servidor de la sesión (10-11) borró `functions/.env`,
    `bot/.env` y los logins de Railway/Firebase. `app/.env` se reconstruyó
    con la config pública del sitio publicado. Railway se volvió a loguear
    (`railway login --browserless`).
- 🧰 **Skill `/nuevo-cliente` (13-11-2026) — PROGRAMADA, sin usar todavía.**
  Pedido del usuario: "te digo tengo un nuevo cliente y me generás todo".
  `.claude/skills/nuevo-cliente/` (SKILL.md + `crear-cuenta.mjs` +
  `conectar-whatsapp.mjs`): cuenta del panel con mes gratis, peluquero y
  servicios → número de Telnyx con IVR propio (pide permiso antes de comprar)
  → el mismo número en la API oficial → mensaje de bienvenida para copiar.
  - El bot oficial (`bot/index.js` + `bot/cloudApi.js`) ahora atiende VARIOS
    números desde un solo servidor: reparte cada mensaje por
    `branches.whatsappPhoneNumberId` (en vivo, sin redesplegar; campo
    bloqueado en `firestore.rules`). Conversaciones separadas por barbería
    (`waConversations/{branchId}:{phone}`; la del piloto sigue en
    `{phone}`), y "cancelar" solo muestra citas de esa barbería (antes un
    cliente de 2 barberías veía las citas de las dos — arreglado).
  - ⬜ Falta redesplegar `bot-oficial-prueba` (y el de producción para el
    arreglo de "cancelar") — ninguno es urgente con una sola barbería.
  - Límite de Meta a recordar: sin verificación del negocio, máximo 2
    números por cuenta; y `register` exige la cuenta aprobada (sigue
    PENDING al 16-11).
  - 📌 Explicado al usuario (15/16-11): recomendación = sacar עוסק פטור →
    verificación del negocio en Meta (el nombre del documento tiene que
    coincidir EXACTO con el portafolio "Azulay Digital"; 3 intentos) +
    ticket al soporte de Meta. Con la verificación: hasta 20 números por
    portafolio (a veces hay que pedirlo) y cada número nuevo se activa en
    minutos, pero su nombre visible lo revisa Meta y puede rechazar un
    nombre de barbería que no coincide con el negocio verificado. Plan
    acordado: primeras 1-3 barberías en la cuenta propia (/nuevo-cliente);
    antes de ~5, inscribirse como **Tech Provider** de Meta y programar el
    "registro integrado" (cada barbería con su propia cuenta de WhatsApp
    conectada a la app) — sin tope de 20 ni problemas de nombre.
- 🗺️ **PLAN DE ACCIÓN "alta de barberías de la A a la Z" — ACORDADO
  (1-12-2026), esperando que el usuario diga "actúa".** Ver
  `docs/plan-alta-barberias.md`. Resumen: lotes de números virtuales de
  Telnyx (llamadas + WhatsApp oficial en el mismo número), **pre‑verificados
  en Meta** (función de Tech Provider, 90 días), y el barbero conecta su
  propia cuenta con el botón "Conectar WhatsApp" (Embedded Signup **v4** —
  v2/v3 murieron el 15‑10‑2026). Requiere: verificación del negocio (el
  usuario la sube el 2-12), Tech Provider + App Review, permiso
  `business_management` para `bot-citas`. Todavía no se programó nada de
  este plan.
- 📊 **Panel simulado de 80 compradores — COMPLETO (12-11-2026).** Resumen
  en `reports/Panel simulado 4 segmentos.md`: España 4/20 (€29 entra),
  barberías religiosas 0/20 (el freno es el modelo sin turnos, no el
  precio), manicuristas de Israel 4/20 (₪99 entra), Venezuela 1/20 (US$19
  queda arriba; probar US$9-12 con barberías de US$10+). Son simulados, no
  clientes — sirven para elegir qué probar.
- **Ideas para el backlog (más adelante, el usuario lo aclaró
  explícitamente — no bloquean el piloto):**
  - Página web y video publicitario explicando el ahorro de tiempo/dinero
    del sistema para el peluquero, más una campaña de publicidad y
    marketing "aprendiendo de los mejores" (competidores/casos de éxito).
  - Los servicios hoy son una sola línea plana (nombre+duración+precio). El
    usuario pidió poder tener "variantes" dentro de un mismo servicio (ej.
    corte adulto/niño/con barba) en vez de crear servicios sueltos por cada
    combinación. Repensar el modelo de datos (categorías + variantes) antes
    de escalar a Fase 1 — también dejaría la puerta abierta a otros rubros
    (uñas, etc.) más adelante.
  - Separar el número personal del peluquero (recibe avisos) del número de
    WhatsApp del bot (línea de trabajo nueva, la que hablan los clientes) —
    ya soportado por el modelo de datos actual (`staff.phone` vs el número
    conectado al bot), confirmado como el enfoque correcto para el piloto.
  - ⬜ **CRM — base de datos completa de clientes con sus datos** (pedido
    explícito del usuario, todavía sin arrancar). Ojo: ya existe una base
    de esto — la colección `clients` en Firestore (teléfono, nombre,
    cumpleaños, cortes completados, ausencias) y la pestaña "Clientes" del
    panel — pero hay que revisar con el usuario qué le falta para que sea
    un CRM de verdad (¿historial completo de citas por cliente?, ¿notas
    del peluquero sobre cada cliente?, ¿exportar la lista?, ¿algo más?)
    antes de construir nada nuevo.
  - ⬜ **Plan de respuesta ante errores** (pedido explícito del usuario,
    todavía sin arrancar): tener listas las herramientas para detectar y
    arreglar un problema lo antes posible si el sistema falla. Ya existe
    una pieza suelta de esto (el "Modo mantenimiento" en Ajustes, que
    pausa el bot/IVR a mano y deriva todo al peluquero), pero falta lo
    importante: **algo que avise automáticamente** cuando algo se cae
    (ej. el bot se desconecta de WhatsApp, una Cloud Function empieza a
    fallar) en vez de enterarse porque un cliente se queja. Pensar con el
    usuario: ¿alertas por mail/WhatsApp al propio peluquero o al
    desarrollador?, ¿qué tan rápido hay que reaccionar?, ¿alcanza con los
    logs de Firebase/Railway o conviene un servicio de monitoreo aparte?
  - ✅ **RESUELTO — Bot: entender un pedido de cita en lenguaje natural
    (texto o nota de voz) — PROGRAMADO, PROBADO Y DESPLEGADO.** Se
    retomó porque el usuario probó la transcripción de audio real ("רוצה
    לעשות הזמנה ביום חמישי בשעה 3") y el bot solo le mostró el menú — la
    transcripción funcionaba bien, pero el bot no entendía frases
    completas, solo números/saludos exactos (con voz esto importa mucho
    más: casi nadie dice "uno" hablando natural).
    - `bot/nlu.js` (nuevo): le pasa el texto a un modelo de OpenAI
      (`gpt-4o-mini`, barato — fracciones de centavo por mensaje) que
      devuelve JSON estricto: intención (reservar/cancelar/hablar con el
      peluquero/otra cosa), día (nombre del día de semana o "hoy"/
      "mañana" — a propósito el modelo NO calcula la fecha, evita que
      se equivoque con la cuenta; el código la resuelve a partir de
      hoy) y hora. Si no hay `OPENAI_API_KEY` o la llamada falla,
      devuelve `null` y el bot se comporta exactamente como antes (cae
      al menú) — no rompe nada si algún día se queda sin la clave.
    - `bot/conversation.js`: al principio de una conversación (no
      interrumpe una reserva ya empezada — mismo límite ya acordado
      antes con el usuario), si el mensaje no es un número ni un
      comando exacto, ahora se lo pasa a `interpretFreeText` antes de
      mostrar el menú. Según lo que entienda: "cancelar" → va directo a
      elegir qué cita cancelar; "hablar con el peluquero" → le pasa el
      contacto directo; "reservar" → entra directo a elegir
      servicio/peluquero/día/hora, saltándose cualquier paso que ya se
      haya podido resolver solo (si hay un solo servicio y un solo
      peluquero activos — como en esta peluquería hoy — y entendió el
      día y la hora, prácticamente no hace falta tocar nada más que
      confirmar). Si el pedido es ambiguo en algo (ej. varios servicios
      y no quedó claro cuál), sigue preguntando normalmente en vez de
      adivinar. Nunca reserva sin que el cliente llegue a un horario
      concreto — reusa exactamente la misma función que ya validaba
      horas escritas a mano (`resolveTypedTime`), así que una hora
      pedida por voz se busca/confirma igual que si la hubiera tecleado.
    - Probado antes de desplegar con el mensaje real del usuario
      (entendió correctamente "jueves a las 15:00") y varios casos más
      (cancelar, hablar con el peluquero, pedido vago sin día/hora,
      un saludo random que no es una intención real, y en inglés) — 
      todos clasificados bien.
    - ✅ **Desplegado y confirmado por el usuario en vivo** — probó de
      nuevo con una nota de voz real y esta vez entendió el pedido
      correctamente (antes fallaba por esto mismo).
    - 🎯 **Pedido del usuario al probar, ya implementado**: el mensaje
      final de "cita confirmada" (tanto reservando paso a paso como con
      el pedido en lenguaje natural) solo decía la fecha y la hora
      ("23/10/2026 15:00") — faltaba el día de la semana. Nueva función
      `formatDateWithWeekday()` en `bot/conversation.js`, usada en
      `bookChosenSlot` — ahora dice, por ejemplo, "jueves, 23/10/2026 a
      las 15:00" (en el idioma de la sucursal). Desplegado en Railway,
      reconectado a WhatsApp sin pedir QR nuevo.
  - ✅ **RESUELTO — pedido explícito del usuario, PROGRAMADO Y
    DESPLEGADO.** Antes de tocar el código se le preguntó el alcance
    exacto (¿solo al arrancar la charla, o también interrumpiendo una
    reserva ya empezada?) — eligió **solo al arrancar la charla**, para
    no perder el avance de alguien que ya está eligiendo servicio/día/
    hora. Cambio en `bot/conversation.js` (`handleMainMenu`): cuando el
    cliente no está en medio de ninguna reserva (recién arranca, o ya
    terminó/canceló una) y escribe cualquier cosa que no sea una opción
    del menú (frase libre, emoji, lo que sea), el bot ya no dice "no
    entendí" — directamente le muestra el menú principal para que
    pueda seguir. El mensaje se sigue guardando en "Preguntas" para que
    el peluquero lo revise. Si el cliente ya está en medio de elegir
    servicio/peluquero/día/hora, sigue como antes (le pide corregir con
    un número válido, no lo saca del flujo) — eso no se tocó.
    Verificado con `node --check`, desplegado en Railway, reconectado a
    WhatsApp sin pedir QR nuevo.
  - ✅ **RESUELTO — pedido explícito del usuario: citas "completadas"
    automáticas + corrección manual + historial mensual de Finanzas —
    PROGRAMADO Y DESPLEGADO.** Pedido: que una cita quede marcada sola
    como "vino" (y cuente como ingreso), y que solo haga falta tocar algo
    a mano si el cliente no vino o si él mismo canceló; un botón para
    corregir un caso puntual; y una tabla con el ingreso de cada mes.
    - 🐛 **Hallazgo real mientras se investigaba**: el sistema tenía una
      función automática (`markNoShows`, cada 15 min) que hacía
      exactamente lo contrario de lo pedido — marcaba **sola** como
      "no vino" cualquier cita 20 minutos después de la hora de inicio.
      Y lo más importante: **nunca existió, ni automático ni manual,
      ningún camino para que una cita llegara a "completada"** — por
      eso la pantalla de Finanzas, construida hace tiempo, siempre
      mostró ₪0 (no era un error de cálculo, el estado que necesitaba
      nunca se usaba). De paso esto también significa que el premio de
      fidelidad cada 10 cortes (`onAppointmentCompletedUpdateLoyalty`)
      tampoco se había disparado nunca en la práctica — con este
      arreglo debería empezar a funcionar solo.
    - ✅ `functions/src/crons.ts`: la función que corría cada 15 min se
      dio vuelta — ahora se llama `autoCompleteAppointments` y marca
      **"completada"** (no "no vino") a una cita confirmada una vez que
      pasaron 10 minutos de su hora de **fin** (antes miraba la hora de
      *inicio*, lo cual marcaba una cita como terminada mientras el
      corte todavía podía estar en curso).
    - ✅ `functions/src/api.ts`: dos funciones nuevas para la Agenda —
      `adminMarkNoShow` (marcar que no vino) y `adminMarkCompleted`
      (revertir a completada) — con un ajuste en `markNoShow()`
      (`booking.ts`) para permitir corregir una cita ya "completada" a
      "no vino" (antes lo bloqueaba).
    - ✅ `app/app/(tabs)/agenda.tsx`: en cada cita confirmada aparece un
      botón **"marcar que no vino"** junto al de cancelar; en una ya
      "completada" o "no vino" aparece el botón para revertirlo — ese es
      el "botón para corregir algo puntual" que pediste.
    - ✅ Un turno cancelado por el mismo cliente (ya funciona desde
      antes, vía WhatsApp o el panel) sigue aparte, sin tocar nada —
      nunca pasa a "completada" ni cuenta como ingreso.
    - ✅ `app/app/(tabs)/finance.tsx`: nueva tabla **"Historial mensual"**
      con los 5 meses anteriores (ingresos, gastos y neto de cada uno) —
      "hoy" y "este mes" arriba ya se recalculan solos cada mes porque
      se filtran por fecha, no hacía falta ningún botón de "resetear".
    - Nuevo índice compuesto en Firestore (`status` + `endsAt`) para que
      la consulta de `autoCompleteAppointments` funcione — agregado a
      `firestore.indexes.json` y desplegado (tarda unos minutos en
      terminar de construirse solo la primera vez).
    - Verificado con `tsc --noEmit` sin errores en `functions/` y `app/`,
      y `expo export --platform web` sin errores. Desplegado: Cloud
      Functions (se borró `markNoShows` antes de desplegar, por el
      cambio de nombre) y Firebase Hosting del panel.
    - ⬜ Falta ver en una cita real, dentro de unos días, que la
      "completada" automática funcione sola (no bloquea nada, es el
      paso normal de verificación).
  - ✅ **RESUELTO — pedido explícito del usuario: campaña de "días
    flojos" (domingo/lunes) con descuento — PROGRAMADO Y DESPLEGADO.**
    Pedido: como la mayoría se corta el pelo antes de Shabat (viernes), el
    domingo y el lunes suelen quedar vacíos — poder armar una campaña con
    10% (o el % que elija) esos días, configurable/prendible desde
    Campañas. Antes de programar se le preguntaron 3 cosas al usuario
    (confirmadas): (1) el descuento se aplica **de verdad** en el sistema
    (no es solo un cartel — el precio se calcula solo y ya se ve así en
    Finanzas), (2) el mensaje a los clientes se manda **a mano** con un
    botón (no automático todas las semanas), (3) sin la idea de "regalo"
    aparte — solo un número de porcentaje configurable.
    - `branch.weekdayDiscount` (nuevo, en `shared/types.ts` y
      `functions/src/types.ts`): `{ enabled, weekdays: number[]
      (0=domingo..6=sábado), percent }` — se prende/apaga y se ajusta
      desde la pantalla de Campañas.
    - `functions/src/booking.ts`: nueva `priceForAppointment()` — si el
      descuento está prendido y el día de la cita (en el huso horario de
      la sucursal) es uno de los elegidos, calcula el precio con el %
      aplicado; si no, el precio normal del servicio. Se guarda en la
      cita (`Appointment.price` + `discountPercent`, campos nuevos) al
      momento de reservar — es una "foto" del precio cobrado, no se
      recalcula después aunque cambie el precio del servicio o se
      apague el descuento más adelante (así el historial no se altera
      solo). Se aplica automáticamente sin importar por dónde se
      reserve (WhatsApp, panel, recurrentes), porque todas pasan por la
      misma función.
    - `app/(tabs)/finance.tsx`, `app/(tabs)/index.tsx`,
      `app/(tabs)/more/clients.tsx`: los 3 lugares que suman ingresos
      ahora usan `appointment.price` (el precio ya cobrado) en vez de
      recalcular siempre el precio de lista del servicio — con respaldo
      al precio del servicio para citas de antes de este cambio, que no
      tienen ese campo guardado.
    - `functions/src/campaigns.ts`: nueva función `broadcastWeekdayDiscount`
      — solo manda el mensaje si el descuento está prendido (si no, avisa
      que hay que activarlo primero); arma el texto con los días
      (ej. "domingo y lunes") usando `Intl.ListFormat` para que quede
      bien redactado en los 3 idiomas, y lo manda por WhatsApp a los
      últimos 50 clientes — mismo patrón que la campaña de "turno libre
      hoy" que ya existía.
    - `app/app/(tabs)/more/campaigns.tsx`: nueva sección "Campaña de días
      flojos" debajo de la campaña existente — interruptor ON/OFF, chips
      para elegir los días (domingo-sábado, reutiliza los nombres que ya
      existían para la pantalla de Horarios), campo de porcentaje,
      botón Guardar, y botón para mandar el mensaje promocional.
    - Verificado con `tsc --noEmit` sin errores en `functions/` y `app/`,
      y `expo export --platform web` sin errores. Desplegado: Cloud
      Functions y Firebase Hosting del panel.
    - ⬜ Falta que el usuario configure el descuento de verdad (días +
      %, prenderlo) desde Campañas y pruebe una reserva en uno de esos
      días para confirmar que el precio sale con el descuento aplicado.
    - 🎯 **Pedido del usuario al probar, ya implementado**: el mensaje
      promocional no debía mandarse a los últimos 50 clientes sin más,
      sino solo a los que **hace más de 30 días que no vienen** (o que
      nunca vinieron) — para atraer justamente a los que se alejaron,
      siempre por WhatsApp (único canal que se usa por ahora). Nueva
      función `lastVisitOf()` en `functions/src/campaigns.ts`: busca el
      último turno realmente completado de cada cliente (reusa el
      índice `clientPhone + status + startsAt` que ya existía) y
      descarta a quien vino hace menos de 30 días. La pantalla de
      Campañas ahora avisa este criterio arriba del botón de enviar.
      Verificado con `tsc --noEmit`, desplegado.
  - ⬜ **Cobro automático real del depósito (hallazgo de la comparación
    con la competencia)** — el usuario dijo explícitamente "lo hacemos
    más adelante", queda anotado, todavía sin arrancar. Hoy el bot le
    dice al cliente "te vamos a mandar un link de pago" cuando un
    servicio requiere depósito, pero **ese link nunca se genera ni se
    envía** (`functions/src/booking.ts`) — el peluquero tiene que marcar
    a mano "depósito recibido" en la Agenda, confiando en que el cliente
    pagó por otro medio (efectivo, Bit, transferencia). Investigación de
    mercado (Booksy/Fresha/Vagaro): cobrar el depósito al momento de
    reservar, integrado, es el feature de pagos #1 de la industria. Con
    Tranzila ya conectado para las suscripciones, se podría reusar el
    mismo mecanismo para generar un link de pago real por depósito.
    Cuando se retome, también revisar si conviene corregir el texto del
    mensaje mientras tanto (no prometer un link que no se manda).
- 🎓 **Marketing digital — el asistente es MENTOR del usuario (pedido
  explícito, 27-10-2026).** Objetivo principal: que el usuario aprenda
  marketing digital profesional (anuncios en Meta, SEO local en Google
  Maps, SEO web y posicionamiento en IA/GEO); secundario: tantear el
  mercado de México/Panamá para el software. Reglas: explicar cada
  concepto antes de cada tarea, revisar lo que hizo, nunca inventar datos,
  reseñas ni testimonios, y no tocar el número del bot de la peluquería
  para anuncios (usar uno aparte).
  - Plan de Meta (6 módulos): https://claude.ai/artifact/AGqBdLkZKsQQXfkE4uvU2C
  - Plan de Google e IA (7 módulos): https://claude.ai/artifact/KVYpNh4NNkrCunzFQntngE
  - **Ruta de Marketing Digital** (mapa mental + 10 reglas + checklist de
    8 semanas + diccionario): https://claude.ai/artifact/GkpvW8iv5okvKxP1BEcTkn
    — el usuario tilda las tareas ahí y el progreso queda en la base de
    datos del artifact (colección `tasks`, un documento por tarea con
    `done`/`doneAt`); leerlo con `ArtifactData list` al empezar cada
    sesión de marketing para saber en qué paso está.
  - ⚠️ **Aclarado por el usuario (27-10-2026): el marketing es del BOT
    (el software), NO de la peluquería de Yaacob.** No hacerle SEO ni
    perfil de Google a la peluquería. El SEO local (Google Maps, reseñas)
    se aprende para entenderlo, usarlo como herramienta de venta
    (auditar barberías de México = lista de posibles clientes) y quizás
    ofrecerlo más adelante como servicio a los clientes del bot. El plan
    de Google e IA y la Ruta ya se reescribieron con este foco.
  - 🇻🇪 **Decisión del usuario (27-10-2026): primer mercado = Caracas,
    Venezuela** (nació ahí y tiene familia: aliado local para demos cara a
    cara). México queda para después. Los 3 artifacts (Meta, Google/IA,
    Ruta) ya se adaptaron. Contexto honesto ya explicado al usuario: el
    estudio de mercado le dio 3/10 a Venezuela (cobro manual, luz,
    competencia gratis — ReservaSimple gratis hasta 30 reservas/mes y
    US$13,99 con WhatsApp —, costo de mensajes de la API oficial
    ~US$0,013 c/u). La familia confirmó que se puede cobrar mensualidad
    (Pago Móvil, débito inmediato/domiciliación en algunos bancos, Zelle,
    Binance USDT) — al principio a mano. El precio es lo que el test tiene
    que responder (estudio sugería ≥ US$29/mes).
  - 🔎 **Skill propia `investigar-palabras-clave`** (`.claude/skills/`):
    autocompletado de Google + Google Trends (pytrends, `retries` sin
    usar por un bug de urllib3) + intención de búsqueda; acepta el CSV del
    Planificador de Google Ads para volúmenes reales. Primera corrida para
    Venezuela en `research_notes/palabras-clave/` (lo más buscado del
    nicho: "app para barberos" 143 y "software para barbería" 93 contra
    "bot de whatsapp" = 100; "whatsapp business" 39.050). El usuario no
    está en Venezuela: la skill y el Planificador (que permite elegir
    país) reemplazan la búsqueda manual.
  - 📏 **Preferencia del usuario (27-10-2026): decidir con datos reales,
    NO preguntándole a la gente** ("es muy relativo"). No proponer
    tareas de "preguntale a tu familia/conocidos": usar Google Trends,
    autocompletado, estadísticas oficiales (BCV), precios publicados y,
    sobre todo, el comportamiento medido en el test (quién paga). Datos
    de Caracas en `research_notes/palabras-clave/` y en el plan de Meta
    (sección "Los datos de Venezuela"): decir "barbería" y "pedir cita"
    (nunca "turno"); Pago Móvil = 41,6 % de los pagos (BCV abr-2026);
    corte en barberías establecidas US$8–18; cliente ideal = barbería
    de US$10+ (US$29/mes = 2 cortes a US$15).
  - Pendientes que dependen del usuario: elegir y justificar 8 palabras
    clave, definir el precio a probar, nombre comercial del bot +
    dominio .com. Tareas
    "Mentor" (las hace el asistente con visto bueno): programar y
    publicar la web del bot en español (inicio, precios, una página por
    función y por rubro, comparación honesta, guías; schema
    `SoftwareApplication` SIN calificaciones inventadas), conectar Search
    Console y Bing Webmaster Tools, y —si el usuario lo aprueba— sumar al
    bot el pedido automático de reseñas en Google a TODOS los clientes
    (sin premio, una vez por cliente) como función vendible.
- **Decisiones ya tomadas con el usuario:**
  - El piloto se hace en la peluquería propia o de un familiar.
  - Se arranca con Baileys (gratis) y se migra a la API oficial de WhatsApp
    antes de vender a muchas peluquerías.
  - Mercado inicial: solo peluquerías (no barberías/spas todavía).
  - Dedicación: medio tiempo, presupuesto moderado (~$50-150/mes) para
    herramientas de pago (Twilio, dominio, Stripe, hosting) desde el piloto.

## Cómo trabajar con este usuario (importante, pedido explícito)
El usuario no tiene mucho conocimiento técnico. Reglas fijas para cada paso
del proyecto, sin excepción:
1. **Antes** de hacer algo, explicar en simple qué se va a hacer y para qué
   sirve — sin dar por sabido nada técnico.
2. Hacerlo (o guiar al usuario paso a paso si requiere que él haga algo,
   como crear una cuenta o pegar una clave).
3. **Después**, verificar/confirmar que quedó bien hecho antes de pasar al
   siguiente paso — nunca acumular pasos sin confirmar.
4. Si conviene agregar una skill de Claude Code o ajustar el flujo de
   trabajo para evitar errores futuros, proponerlo sin esperar a que lo
   pida.
