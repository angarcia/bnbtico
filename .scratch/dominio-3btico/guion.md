# Cambio completo de 3bstays a 3btico · 2026-12-06

Status: ready-for-human

Continuación de [la operación anterior](../nombre-nuevo/guion-cambio-de-dominio.md), adaptada al estado de `origin/develop` en `af1ef608`. Las tres migraciones de noviembre ya forman parte del historial: no se repiten.

## Estado de preparación

- Logo y lema (2026-12-07): Ana ejecuta typecheck, unitarias de portada y aviso de giro, build, size y E2E. La suite completa se ejecutó por un separador de argumentos incorrecto: 430 correctas, 30 omitidas y un fallo de Airbnb a las 00:09 de Costa Rica. Las tres pruebas de portada pasan. El caso de Airbnb retrocede las lecturas 16 minutos (la inicial, dos veces), pasando al día anterior a esa hora; al repetir solo `airbnb-management.spec.ts:148`, pasa (1 correcta, 9 s). Total entre ambas ejecuciones: 431 correctas y 30 omitidas. Se conserva la prueba y no se modifica la lógica de Airbnb. El límite de tamaño se mantiene: la cabecera reutiliza BrandLogo. No se ha verificado visualmente la app desde las herramientas: el navegador bloqueó la apertura local mediante file://.

- A1: Ana aporta captura de la zona `3btico.com` activa en Cloudflare. Sigue registrada en GoDaddy.
- A2: Ana aporta captura de la principal independiente `3btico pruebas`, solo `pruebas.3btico.com`, con Emails; la principal `pruebas 3bstays` conserva solo su dominio anterior. Confirma los destinos nuevos de las excepciones compartidas.
- A4: Ana confirma Zone ID y secretos actualizados en GitHub. La captura del token de despliegue muestra todas las zonas de la cuenta: no requiere ampliación.
- A5: captura de Site URL `https://pruebas.3btico.com` y de las dos Redirect URLs nuevas, conservando las viejas. Confirmar que se guardaron.
- Código del dominio validado en local; migración `20261207042850_marca_3btico.sql` creada con la CLI y aplicada en local y en `bnbtico-pruebas`. El 2026-12-07 Ana autoriza aplicar el logo opción 11 en app y portada, con «Bueno, bonito y bien tico!» bajo el logo de la portada. Los SVG están preparados y comprobados automáticamente; revisión visual manual e integración de este ajuste pendientes. Se conservan todas las propuestas en `design/logo/`.
- Ana confirma retirar los dos cron triggers de `3bstays-pruebas`: `17 */3 * * *` y `17 * * * *`, documentados en su captura. La versión HTTP anterior que muestra Cloudflare es `6a5095a84176ad95f029af84464836ee570b25962`.
- Ana fusiona el PR #97 en `develop`, tras corregir su base que apuntaba a main, y confirma correcto el despliegue del commit `312625b601d141e86688bdb956e33733e2c6474e`: [run 47754886604](https://github.com/angarcia/bnbtico/actions/runs/47754886604). Confirma Access, login, ficha pública y ambos cron triggers, y después la purga mediante el dominio nuevo. Stripe no está en uso. La integración real con iCal queda pendiente de su comprobación. Las herramientas no siguen el despliegue por petición de Ana.
- Evidencia de Ana: `pnpm typecheck` pasa. La primera ejecución de unitarias da 149 archivos correctos y 2503 pruebas correctas; dos suites (`overlay` y `private-sheets`) no arrancaron por falta del Chromium descargado. Ana repite solo esas dos con `CHROMIUM_PATH` apuntando al Chrome instalado: 2 archivos y sus 25 pruebas pasan. Cobertura total entre las dos ejecuciones: 151 archivos y 2528 pruebas correctas.
- Tras corregir el acceso a cron.job, Ana ejecuta la cadena `db:al-dia`, `db:types`, `typecheck` y `test:db`: 68 archivos correctos, uno omitido; 617 pruebas correctas y una omitida. La cadena con `&&` llega al final.
- Ana ejecuta `dev:vars`, `build` y `size`: las variables locales apuntan a `http://127.0.0.1:54321`; build correcto, 15 pruebas de arquitectura correctas y todos los presupuestos de tamaño pasan. JS inicial privado: 156,97 kB gzip de 161 kB. No se aumentó ningún límite.
- Ana ejecuta E2E con Chrome instalado, un worker y puerto 4289: 431 pruebas correctas y 30 omitidas. Lighthouse pasa: mediana de tres ejecuciones en móvil simulado, LCP de la ficha fría 1,70 s (< 2,0 s), shell instalado 0,60 s (< 2,5 s), puntuaciones 99 y 100. Son medidas locales, no medición de usuarios reales en Costa Rica.
- Ana crea la rama `codex/dominio-3btico`, vincula `bpxiggdzgzolcazaaboj` y aporta dry-run con únicamente `20261207042850_marca_3btico.sql`. Después autoriza y ejecuta `supabase db push --linked`: la CLI muestra aplicación de esa migración y finaliza correctamente. Esto acredita aplicación del esquema, no el despliegue del código ni la comprobación funcional remota.

## A · Completar antes de publicar

### A2 · Access

La principal va en una aplicación Self-hosted nueva, `3btico pruebas`, únicamente con `pruebas.3btico.com`, sin path. Reutilizar la política Emails y la configuración de login y sesión vigente. Guardar y quitar ese destino de `pruebas 3bstays`, conservando allí su dominio antiguo. La guía corregida de noviembre documenta un retorno al dominio antiguo cuando ambos compartían la aplicación de login.

Las excepciones sí comparten aplicación: añadir en cada una `pruebas.3btico.com` con los mismos paths que en `pruebas.3bstays.com`:

- Fichas y recursos públicos: `casa/*`, `assets/*`, `fonts/*`, `icons/*`, `favicon.ico`, `logo-horizontal.png`, `sw.js`, `manifest.webmanifest` y `og.jpg`.
- Exportación: `ical/*`.
- Purga: `_purge/*`.

Política Bypass para todos solo en esas excepciones. Sin Bypass general de la app, ni excepciones nuevas para pagos o reloj. Si se usa refactor, preparar también su aplicación independiente en `refactor.3btico.com` antes de desplegarlo.

### A3 · Turnstile

Sigue el pendiente del rediseño de login en `docs/antes-de-produccion.md`. Si ya existe un widget activo, añadir los dominios nuevos antes del corte; no habilitar ni cambiar la exigencia de captcha por esta migración.

### A4 · Cloudflare y GitHub

Zone ID de `3btico.com` en `CLOUDFLARE_ZONE_ID`; token limitado a Cache Purge de esa zona en `CLOUDFLARE_PURGE_TOKEN`. Mantener los nombres de secretos de GitHub. El token de despliegue `bnbtico-github-actions` incluye todas las zonas de la cuenta según la captura de Ana: conservar su valor y permisos. No compartir valores de tokens en el chat.

Estos secretos pueden ser de repositorio o de entorno: confirmar que el valor efectivo para `pruebas` y, más adelante, `production` es el nuevo, sin sobrescrituras antiguas en los entornos de GitHub.

### A5 · Supabase y migración

Se conserva el proyecto `bnbtico-pruebas` (`bpxiggdzgzolcazaaboj`). Site URL `https://pruebas.3btico.com`; Redirect URLs nuevas `https://pruebas.3btico.com` y `https://3btico.com`, conservando las anteriores hasta comprobar el corte.

Ana instaló las dependencias con `pnpm install --frozen-lockfile` y creó `supabase/migrations/20261207042850_marca_3btico.sql` con la CLI. El agente completó su contenido. Para repetir esta preparación en otro checkout, primero instalar dependencias y después crear una migración nueva desde su raíz. Si pnpm solicita aprobar scripts de instalación, revisar el aviso; no cambiar políticas globales por defecto.

```sh
pnpm exec supabase migration new marca_3btico < /dev/null
```

El archivo creado incorpora las once funciones vigentes y el renombrado de correos técnicos, cron jobs y reloj. Sin cambiar firmas ni permisos; no se borran datos ni factores MFA. El reloj pasa a `3btico_test_clock`, conservando su valor. Los jobs de Postgres se sustituyen en la misma transacción mediante `cron.schedule_in_database` y `cron.unschedule`, conservando horario, comando, base, usuario y estado activo. Cambia su jobid; el historial anterior conserva el id antiguo. Si hay jobs de ambas marcas, la migración se detiene para revisarlos. No se escribe directamente en `cron.job`: Ana aportó un fallo 42501 del intento inicial de UPDATE, corregido antes de aplicar esta migración.

Verificación local, con dependencias instaladas y el Supabase ya reservado por el proyecto (sin start/reset/stop):

```sh
pnpm db:al-dia
pnpm --filter app db:types
pnpm typecheck
export CHROMIUM_PATH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
pnpm test
pnpm --filter app test:db
pnpm build
pnpm size
```

El cambio de marca actualiza muchos contratos de texto: se necesita la suite de base además de las unitarias. Probar también los recorridos de `3btico`, navegación, portada, cuenta, contacto, administración, suscripción e iCal con el navegador móvil, y las puertas de hidratación y Lighthouse existentes. Ana ejecuta los comandos; no marcar como verificado sin sus resultados.

Antes del push, confirmar el proyecto vinculado y revisar **la lista completa** de migraciones alojadas pendientes. No copiar secretos, archivos `.env.local`, `.dev.vars` ni `.temp` del checkout antiguo.

```sh
pnpm exec supabase link --project-ref bpxiggdzgzolcazaaboj
pnpm exec supabase db push --linked --dry-run
```

Solo con la lista revisada y autorización para ese destino, Ana ejecuta `pnpm exec supabase db push --linked`. Comprobar mensajes nuevos y acceso admin con TOTP. **Todavía no cambiar `worker_purge_url`.**

### A6 · Evitar crons duplicados y comprobar cuota

Antes del despliegue, anotar los cron triggers y sus horarios reales de `3bstays-pruebas`, y retirar sus triggers en Cloudflare → Worker → Settings → Trigger Events. Mantener el worker, dominio y secretos anteriores para volver atrás. Se conserva el servicio HTTP; el nuevo worker asumirá los trabajos.

La configuración actual usa dos triggers en pruebas y dos en producción; crear otro worker sin liberar los anteriores podría superar el cupo gratuito de cinco triggers de la cuenta ([límite oficial de Cloudflare](https://developers.cloudflare.com/workers/platform/limits/)). Comprobar el total real (incluidos otros workers). Al cambiar producción, repetir el relevo con `3bstays-production`. Refactor no programa cron. No desplegar si no hay capacidad para los horarios previstos.

## B · Integrar y desplegar

Solo después de A y pruebas con evidencia. Los logos quedan pendientes por indicación de Ana; el cambio técnico no acredita una sustitución visual completa. Checkout aislado, sin cambios del checkout original. Crear la rama `codex/dominio-3btico` antes de publicar el trabajo. Revisar diff y documentación; commit local en español. Push, PR, merge y despliegues se hacen cuando Ana los autorice.

1. Integrar en `develop`, sin otro push mientras corre su CI. Conservar todas las puertas del workflow.
2. CI genera `dist/3btico/wrangler.json`, valida nombre y ruta y crea `3btico-pruebas` en `pruebas.3btico.com`.
3. Comprobar en Cloudflare el dominio y certificado activos, la URL exacta de workers.dev, los secretos esperados y los cron triggers, sin duplicados con el worker antiguo.
4. Producción se cambia en otro paso, mediante `main`, después de validar pruebas. El destino será `3btico-production` en `3btico.com`, con `LAUNCHED=false`: únicamente portada. Preparar el DNS del apex antes del despliegue y revisar por separado la redirección de `www.3btico.com`.

## C · Comprobaciones y ajustes posteriores

Ana o Daniel comprueban desde el teléfono y una ventana privada:

- `/` pide Access y el login vuelve a `pruebas.3btico.com`; después se ve 3btico. Volver a ingresar con WhatsApp: las cuentas y las casas existentes se conservan.
- `/casa/CT-####` y sus recursos públicos se ven sin Access; la vista previa de WhatsApp usa imagen y marca nuevas.
- El antiguo path `/que-es-3bstays` redirige a `/que-es-3btico` dentro de la app.
- El feed `ical/<token>.ics`, sin cookies, devuelve calendario, no el login. Los tokens existentes se conservan. En Airbnb, cambiar la URL importada por la nueva, sin regenerar el token; conservar los UID evita cambiar la identidad de los eventos. Comprobar ocupaciones reales, sin prometer una demora de sincronización.

### C2 · Purga

Después de comprobar la ficha nueva, cambiar solo el valor de Vault:

```sql
select vault.update_secret(id, new_secret => 'https://pruebas.3btico.com')
from vault.secrets where name = 'worker_purge_url';
```

Comprobar el valor de esta URL (no otros secretos) y editar una casa: la ficha pública debe reflejar el cambio. Conservar `worker_purge_secret`.

### C2b · Stripe de prueba

Editar el destino existente para que apunte a `https://<URL-exacta-de-3btico-pruebas-en-workers.dev>/webhooks/stripe`. Mantener eventos y signing secret si Stripe conserva el mismo destino. Si se crea otro destino, actualizar `STRIPE_WEBHOOK_SECRET` y redesplegar. Comprobar guardado de tarjeta de prueba, evento 200 y un único procesamiento. No usar claves de producción ni cambiar identificadores de clientes existentes.

### C3 · Marca externa y limpieza

Actualizar Twilio Verify, perfiles de WhatsApp Business y nombre público de Stripe cuando se usen, conservando servicios, números y cuenta. Los factores TOTP actuales siguen funcionando; no dar de baja factores como requisito del cambio de nombre.

Solo tras comprobar el nuevo destino se decide cuándo retirar workers, destinos Access y Redirect URLs antiguas. No borrar la zona anterior ni sus tokens de purga hasta cerrar la reversión. Las redirecciones de los dominios anteriores y los dominios alternativos requieren una decisión separada sobre su destino; no se activa ninguna por defecto.

## Volver atrás

Antes del corte, registrar la versión/commit anterior, horarios, Site URL, Zone ID y referencias a los tokens antiguos en el gestor de secretos. No guardar tokens en el repositorio.

Si falla el destino nuevo: desactivar sus triggers antes de reactivar los del worker anterior; restaurar Site URL, URL de purga, endpoint de Stripe y secretos de zona anteriores, según los pasos que se hayan ejecutado. Confirmar el acceso por el dominio antiguo y la versión HTTP anterior. El esquema nuevo conserva las firmas y el candado; **no borrar ni recrear la base para revertir**. Los mensajes SQL y los nombres técnicos pueden seguir siendo 3btico con la app anterior; no ejecutar migraciones de noviembre ni borrar factores MFA para restaurarlos.

Las páginas ya abiertas y la PWA del dominio antiguo no se trasladan al nuevo: abrir o reinstalar la PWA desde el dominio nuevo, verificando acceso y versión. No hay traslado automático de datos locales entre orígenes.
