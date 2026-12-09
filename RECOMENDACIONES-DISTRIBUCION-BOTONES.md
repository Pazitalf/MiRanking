# Revisión de botones y navegación

Revisión del HTML y CSS de la interfaz. Las recomendaciones de abajo son un análisis; no hice cambios adicionales al reparto de botones.

## Mi Ranking

- La barra reúne búsqueda, abrir/cerrar grupos, restablecer y puntuar nuevos. Dejá “Puntuar nuevos” como acción principal y mantené “Restablecer” separado o en un menú con confirmación.
- En móvil, “Puntuar nuevos” se oculta, aunque la navegación inferior conserva la entrada “Puntuar”. Podría quedar más claro si el botón principal siguiera visible o si el acceso inferior indicara explícitamente que abre el catálogo para puntuar.
- El botón “Abrir/cerrar grupos” podría cambiar su etiqueta según el estado para que siempre describa la acción siguiente.

## Puntuar

- La vista combina Lista, Aleatorio y Recomendaciones. Mantené esas vistas como pestañas visibles y dejá un botón principal dentro de cada una.
- La Lista tiene búsqueda, género, año, trimestre, orden y controles de paginación. En pantallas estrechas, agrupá los filtros menos usados bajo “Más filtros” y dejá búsqueda, orden y el resultado principal a la vista.
- En Aleatorio, “Nuevos 3” es la acción principal. Conviene mantenerla en el mismo lugar aunque cambien los filtros.

## Viendo

- “Abrir todo” funciona como control global. En cada tarjeta, destacá primero el avance del episodio y dejá editar, quitar o cambiar el estado como acciones secundarias.
- Si una tarjeta tiene varias acciones, mostrarlas con texto o iconos con etiqueta evita que queden escondidas en controles pequeños.

## Amigos

- Las pestañas Siguiendo, Tus amigos y Opiniones están separadas. En “Tus amigos”, Buscar amigo, Solicitudes y Bloqueados compiten por el mismo espacio.
- Priorizá “Buscar amigo”, mostrá “Solicitudes” como botón con contador y pasá “Bloqueados” a una zona secundaria identificada. Mantené “Ver perfil” como acción principal en cada tarjeta y las acciones menos frecuentes dentro de un menú visible.

## Global

- Global combina podio de perfiles, listas públicas y ranking de animes. La sección nueva de listas incluye orden por likes o fecha, actualizar, abrir lista y Me gusta.
- Para evitar una página larga, usá una navegación interna visible entre Perfiles, Listas y Animes, con el orden y la búsqueda al lado de la lista activa. El control del podio debe comunicar claramente si lo va a mostrar o esconder.

## Configuración

- Idioma, apariencia, inicio, datos y cuenta ya están agrupados. Datos y mantenimiento concentra exportar, importar, limpiar cachés y empezar de cero.
- Separá visualmente las acciones de exportar/importar, mantenimiento y borrado. “Empezar de cero” debe quedar aislado y conservar una confirmación clara.

## Navegación general

- La barra lateral de escritorio quedó un poco más ancha, de 232 a 252 px. Conservá visibles los nombres de las cinco secciones y el indicador de la sección activa.
- En móvil, la barra inferior muestra las entradas principales. Evitá esconder acciones necesarias para completar una tarea; reservá menús secundarios para ajustes y operaciones poco frecuentes.
