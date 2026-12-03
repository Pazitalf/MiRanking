# Informe de auditoría y optimización de MiRanking

**Fecha:** 2 de diciembre de 2026  
**Alcance:** ZIP entregado, versión preparada localmente y comprobaciones de solo lectura en el sitio público. No se publicó ningún cambio ni se envió una solicitud a AdSense.

## Auditoría inicial

### Confirmado en el ZIP y el código

- Es una aplicación de una sola página. El HTML inicial entrega principalmente la interfaz; el catálogo se solicita después con JavaScript desde `catalog-ce2bc7c01079.json`. Google puede ejecutar JavaScript, aunque los enlaces HTML rastreables ayudan a descubrir URLs. La aplicación no tenía páginas independientes de información ni enlaces HTML entre secciones.
- El ZIP no incluía `robots.txt`. El sitemap sólo enumeraba la portada. No hay datos estructurados.
- Tamaños sin comprimir: `index.html` ≈ 1,04 MB, catálogo ≈ 3,01 MB e imagen PNG del favicon ≈ 1,39 MB. No se midieron transferencia comprimida ni Core Web Vitals.
- El catálogo contiene 4.453 registros. El filtro usa 15 etiquetas de `mainGenre`; la lista adicional `genres` presenta variantes de idioma/capitalización y 295 registros sin géneros. No es una taxonomía completamente normalizada. No se alteraron los registros.
- El código confirma puntuaciones de 1–100. Cero no participa en los promedios; las temporadas pueden derivarse de episodios; las sagas usan una media ponderada con parámetro 10. Las notas manuales directas de saga prevalecen. Las reglas detalladas están en `puntuacion.html`.
- La política de privacidad decía que la integración publicitaria aún no estaba activa y los términos decían que no había anuncios propios, mientras que la página carga la biblioteca de Google AdSense.
- No se incluyeron archivos de configuración de Cloudflare Pages ni esquema o políticas de Supabase; esas partes del servidor no pueden auditarse desde este ZIP.

### Observado en el sitio público el 2 de diciembre de 2026

- `/ads.txt` mostró la misma línea que el archivo del ZIP y el identificador presente en el código: `pub-5566935665697181`. El texto transcrito en el pedido usa `pub-556693566597181`, un valor distinto. No cambié el identificador: hay que cotejarlo con el ID que muestra la cuenta de AdSense. La URL HTTP del dominio raíz redirigió a HTTPS. `www.miranking.com.ar` no resolvió por DNS durante la comprobación; el canonical publicado usa el dominio sin `www`.
- `/robots.txt` mostró directivas administradas por Cloudflare y, a continuación, gran parte del HTML de la aplicación. Es probable que una ruta ausente caiga en el fallback de la SPA y que Cloudflare agregue sus directivas; no pude comprobar el estado HTTP ni el `Content-Type` de esa respuesta, así que la causa exacta sigue siendo una inferencia.
- El sitemap público sólo incluía la portada.

### Causas probables y límites

El motivo “contenido de bajo valor” no se puede atribuir con certeza sin el informe detallado de AdSense. Las causas técnicas plausibles son una portada centrada en una interfaz cuyo contenido aparece tras JavaScript, poca información propia rastreable en URLs independientes y navegación interna sin enlaces HTML. La documentación de Google aclara que AdSense evalúa el contenido y la experiencia del sitio; tener JavaScript o un `ads.txt` visible no determina por sí solo la aprobación. [Políticas de contenido de AdSense](https://support.google.com/adsense/answer/81904?hl=es) · [Páginas aptas para AdSense](https://support.google.com/adsense/answer/7299563?hl=es)

El aviso de `ads.txt` no significa que el archivo falte hoy en el dominio raíz: el archivo fuente y la URL pública coinciden. La diferencia entre el ID transcrito y el ID publicado, el DNS de `www`, una redirección/host distinto en la propiedad de AdSense o el tiempo de rastreo son posibilidades que deben comprobarse en la cuenta. [Guía de rastreo de ads.txt](https://support.google.com/adsense/answer/7679060?hl=es) · [Problemas habituales de ads.txt](https://support.google.com/adsense/answer/12171244?hl=es)

## Cambios preparados

- Añadí guías estáticas con contenido en el HTML inicial: cómo funciona la app, puntuación, géneros y sagas, y sobre MiRanking.
- Añadí una página consultable del catálogo con búsqueda por nombre/alias, filtro por año, trimestre y género principal, paginación y una muestra HTML inicial. Es una sola URL; no se generaron miles de páginas por anime.
- Publiqué privacidad, términos y contacto en URLs independientes, conservando el contenido legal existente y corrigiendo la discrepancia sobre AdSense. La fecha de actualización quedó en 2 de diciembre de 2026.
- Añadí enlaces internos a las guías y páginas legales desde el pie de la app, metadatos únicos y canónicos, Open Graph, estilos responsivos compartidos, sitemap de nueve URLs, `robots.txt` y referencias a las guías en `llms.txt`.
- No modifiqué las reglas de puntuación, Supabase, el catálogo original, `ads.txt` ni el ID de AdSense. No agregué dependencias.

## Pruebas

- **HTTP local:** 14 rutas (app, nueve páginas, robots, sitemap, ads.txt, CSS y catálogo JSON) respondieron `200` con tipos de contenido acordes.
- **HTML y SEO:** títulos, descripciones y canónicos presentes; una etiqueta H1 en cada página informativa/legal; enlaces internos válidos; nueve URLs en sitemap; `robots.txt` referencia el sitemap.
- **JavaScript del catálogo:** sintaxis válida. Prueba aislada del código con el catálogo real: 4.453 registros, búsqueda, filtro combinado, estado vacío y navegación de páginas aprobados; el selector de año genera 36 opciones.
- **Sin probar:** registro, acceso, sincronización o políticas de Supabase; no se usaron credenciales ni se modificó la base remota. Tampoco se obtuvo una captura visual en navegador. Los breakpoints móvil/desktop se revisaron en CSS, pero no son una prueba visual. No se midieron LCP, INP, CLS ni rendimiento móvil real.
- La página de catálogo descarga el JSON completo de 3,01 MB cuando se abre. Es una petición de esa página, no un aumento de carga de la portada; revisar compresión y tiempos reales en la vista previa antes de publicar.

## Publicación y comprobaciones

1. Revisá `MiRanking-optimizado-2026-12-02.zip` y desplegalo primero como **preview** de Cloudflare Pages. La raíz del proyecto es el contenido de la carpeta `MiRanking-optimizado`; no reemplaces ni borres la configuración del repositorio.
2. En el preview abrí `/`, las ocho páginas nuevas, `/robots.txt`, `/sitemap.xml` y `/ads.txt`. Confirmá que `/robots.txt` devuelve sólo directivas y sitemap, sin HTML añadido; si Cloudflare sigue inyectando o reescribiendo el contenido, revisá su función de robots/fallback. Confirmá el estado, `Content-Type` y redirecciones de cada ruta.
3. Confirmá en AdSense cuál es el ID de editor correcto y que la propiedad del sitio sea `miranking.com.ar` (sin `www`, salvo que la cuenta use otra variante). Verificá que `https://miranking.com.ar/ads.txt` responda con la línea exacta de esa cuenta. Si necesitás `www`, corregí el DNS antes de solicitar revisión. No edites pagos.
4. En Search Console, inspeccioná la portada y las nuevas URLs con “Probar URL publicada”, revisá que se renderice el contenido, y envía `https://miranking.com.ar/sitemap.xml`. Después del despliegue, solicitá indexación de las páginas principales. La prueba de robots debe confirmar que no haya bloqueos involuntarios. [SEO con JavaScript](https://developers.google.com/search/docs/crawling-indexing/javascript/javascript-seo-basics) · [Introducción a robots.txt](https://developers.google.com/search/docs/crawling-indexing/robots/intro)
5. Tras confirmar políticas, navegación, consentimiento/publicidad y el estado actualizado de `ads.txt` en la cuenta, solicitá manualmente una nueva revisión desde AdSense. El rastreo puede tardar; no hay garantía de aprobación. [Contenido útil y centrado en personas](https://developers.google.com/search/docs/fundamentals/creating-helpful-content)

## Entregables

- `MiRanking-optimizado-2026-12-02.zip`: proyecto completo preparado.
- `MiRanking-original-2026-12-02.zip`: copia del ZIP original recibido.
- Esta carpeta contiene el proyecto extraído y editable.

**No se desplegó, no se conectó AdSense, no se cambiaron pagos y no se solicitó una revisión.**
