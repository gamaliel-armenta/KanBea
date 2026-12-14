# Configurar Resend para los magic links de Supabase

FlowDesk usa el login por **magic link** de Supabase Auth. Resend se configura como el
**SMTP personalizado de Supabase**, no en el código del frontend ni del backend. El backend
seguirá usando la API de Resend en FASE 2 para notificaciones, pero eso es independiente.

> Requisito previo: el correo del usuario debe ser un dominio real. Supabase rechaza
> direcciones como `usuario@flowdesk.local`; Resend tampoco puede entregar ahí.

## Si no tienes dominio

No necesitas dominio para probar el login, pero sí para que Resend entregue al equipo:

- **Supabase SMTP integrado:** no requiere dominio y entrega a correos reales, pero tiene un
  límite muy bajo (del orden de 2 correos por hora). Para dos personas alcanza si no se piden
  enlaces en bucle.
- **Resend en modo prueba:** el remitente `onboarding@resend.dev` solo entrega al correo
  dueño de la cuenta de Resend. Sirve para una prueba tuya, no para el practicante.
- **Supabase local con Inbucket:** no envía correos reales; los captura en
  `http://localhost:54324`. Es la mejor opción para desarrollo si tienes Docker.
- **Login por contraseña solo en desarrollo:** evita el correo por completo, pero es un
  cambio de código y no representa el flujo real de producción.

Para el equipo, lo sostenible es verificar un dominio (puede ser barato) o quedarse con el
SMTP integrado mientras el volumen sea bajo.

## 1. Verificar el dominio en Resend

1. Crea una cuenta en <https://resend.com>.
2. Entra a **Domains → Add Domain** y agrega el dominio desde el que enviarás, por ejemplo
   `flowdesk.tudominio.com` o `tudominio.com`.
3. Resend mostrará los registros DNS (SPF, DKIM y, opcionalmente, DMARC). Agrégalos en tu
   proveedor de DNS.
4. Espera a que el dominio quede en estado **Verified**.

No inventes los registros: usa exactamente los que muestre Resend para tu dominio.

## 2. Crear la API key

1. En Resend, abre **API Keys → Create API Key**.
2. Nombre: `FlowDesk Supabase Auth`.
3. Permiso: **Sending access**.
4. Copia la clave (`re_...`) una sola vez.

No la pegues en el chat, no la subas al repositorio y no la pongas en variables
`PUBLIC_*`. Si se filtra, revócala y crea otra.

## 3. Configurar el SMTP en Supabase

En el dashboard de Supabase:

1. Abre **Authentication → Emails → SMTP Settings** (en algunos proyectos aparece como
   **Project Settings → Authentication → SMTP Settings**).
2. Activa **Enable custom SMTP**.
3. Completa:

| Campo | Valor |
|---|---|
| Host | `smtp.resend.com` |
| Port | `465` (SSL) o `587` (STARTTLS) |
| Username | `resend` |
| Password | tu API key `re_...` |
| Sender email | una dirección del dominio verificado, por ejemplo `no-reply@flowdesk.tudominio.com` |
| Sender name | `FlowDesk` |

4. Guarda y usa **Send test email** si el dashboard lo ofrece.

Supabase guarda la contraseña cifrada; no necesitas ponerla en `frontend/.env` ni en
`appsettings.json`.

## 4. Configurar las URLs de Auth

En **Authentication → URL Configuration**:

- **Site URL:** `http://localhost:5173` para desarrollo.
- **Redirect URLs:** agrega `http://localhost:5173/auth/callback`.

En producción cambia ambos por el dominio de Cloudflare Workers, por ejemplo
`https://flowdesk.tu-subdominio.workers.dev` y
`https://flowdesk.tu-subdominio.workers.dev/auth/callback`.

No mezcles `localhost` y `127.0.0.1` en el mismo flujo: la cookie PKCE se guarda por host y
el callback falla si el enlace se abre en otro origen.

## 5. Probar el login

1. Edita el usuario en **Authentication → Users** para que tenga un correo real y esté
   confirmado.
2. Abre `http://localhost:5173/login` en el navegador donde vas a abrir el enlace.
3. Pide el enlace y espera el correo.
4. Ábrelo en el mismo navegador. No uses el navegador interno de Gmail/Outlook ni el
   **Generate link** del dashboard: con PKCE, ese enlace no tiene el verificador del
   navegador y el callback falla con "El enlace no se pudo validar".
5. Si falla, revisa **Supabase → Authentication → Logs** y **Resend → Emails**. El log de
   Vite también muestra el error real del callback.

## Límites y diagnóstico

| Síntoma | Causa | Solución |
|---|---|---|
| `Email address ... is invalid` | Dominio `.local` o correo inválido | Usa un correo real |
| `email rate limit exceeded` | Límite de Supabase o de Resend | Espera; no reintentes en bucle |
| El correo no llega | Dominio sin verificar o remitente no permitido | Revisa Resend → Domains y el remitente |
| `El enlace no se pudo validar` | PKCE sin verificador, enlace vencido o abierto en otro navegador | Pide uno nuevo desde la app y ábrelo en el mismo navegador |
| Resend responde `403` | API key sin permiso de envío o dominio no verificado | Revisa la key y el dominio |

Resend free permite 100 correos/día (3.000/mes). Los límites de Supabase Auth siguen
aplicando; para un equipo de dos personas son más que suficientes si no se piden enlaces en
bucle.
