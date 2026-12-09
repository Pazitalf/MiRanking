# Revisión de necesidades web — MiRanking

Estado del paquete preparado el 8 de diciembre de 2026.

| # | Necesidad | Estado y notas |
|---|---|---|
| 1 | Página de privacidad | Ya existe en `privacidad.html`; se actualizó el texto de cookies según el flujo actual. |
| 2 | Términos y condiciones | Ya existen en `terminos.html`; se actualizó la descripción de la carga de anuncios. |
| 3 | Secretos fuera del front | No se encontró una clave `service_role` ni otra clave privada. La clave Supabase `publishable` y el ID del editor de AdSense son identificadores públicos que el navegador necesita. Revisá permisos y políticas RLS en el proyecto Supabase. |
| 4 | Forzar HTTPS | Se añadieron reglas para Apache (`.htaccess`) y hosts estáticos compatibles con `_redirects`. El dominio debe tener SSL habilitado en el proveedor. |
| 5 | Aviso de cookies | Se muestra en todas las páginas y se oculta al aceptar o rechazar. No queda ningún botón flotante. AdSense y analítica solo se cargan si se aceptan las opciones. |
| 6 | Títulos para Google | Las nueve páginas existentes ya tienen título y descripción únicos. |
| 7 | Imagen al compartir | Se añadió una imagen PNG 1200×630 y metadatos Open Graph y Twitter a cada página. |
| 8 | Favicon | Ya existía en SVG; el PNG se redujo de 1254×1254 a 128×128. |
| 9 | Sitemap y robots | Ya existían. La página de error nueva lleva `noindex` y no se incluye en el sitemap. |
| 10 | Texto alternativo | Las imágenes de contenido tienen `alt`; las portadas decorativas llevan `alt=""` cuando el título visible ya las identifica. |
| 11 | Comprimir imágenes | Se optimizó el favicon PNG. El resto de las portadas se sirve desde proveedores externos, por lo que su compresión depende de esos proveedores. |
| 12 | Velocidad de carga | El proyecto ya usa preconexiones, carga diferida de portadas y catálogo separado. Se añadieron cabeceras de caché para recursos estáticos en `_headers`. |
| 13 | Contraste | Se revisaron los colores principales de texto, enlaces y controles; el tema oscuro mantiene texto claro y foco visible. |
| 14 | Versión móvil | Ya hay diseño adaptable y navegación móvil en la aplicación y las páginas informativas. |
| 15 | Página 404 propia | Añadida. La configuración de cada proveedor debe servirla como error 404. |
| 16 | Enlaces rotos | Revisión local de los nueve HTML: no se encontraron rutas locales rotas. |
| 17 | Validar formularios | El registro tiene `required`, longitudes y patrón; el código también valida usuario, contraseña y confirmación. |
| 18 | Antispam | La web no envía un formulario de contacto a un servidor. Las protecciones contra abuso de cuentas requieren límites y, si se desea, CAPTCHA configurados en Supabase; no se simulan con un control solo del navegador. |
| 19 | Analítica | Preparada para GA4 en `analytics-config.js`, sin cargar hasta aceptar cookies. Falta pegar allí un ID de medición `G-…` de una propiedad existente. |
| 20 | Un botón claro | Ya existe la acción principal “Empezar a puntuar” y acciones “Puntuar nuevos” en la aplicación. La página 404 también ofrece volver a MiRanking. |

Los cambios de listas públicas usan `MiRanking_1.123_global_lists.sql`. Aplicalo en Supabase después de la migración existente de listas para habilitar el listado global y los likes.

## Publicación

- Netlify y Cloudflare Pages pueden usar `_redirects`; Apache puede usar `.htaccess`.
- Activá un certificado SSL en el proveedor antes de publicar. Para Vercel, activá el dominio y HTTPS en el panel del proyecto.
- Para activar GA4, copiá el ID `G-…` en `analytics-config.js`. Es un identificador público, no una clave privada.
- Revisá en Supabase las políticas RLS, límites de solicitudes y opciones CAPTCHA para autenticación antes de abrir el registro a público.
