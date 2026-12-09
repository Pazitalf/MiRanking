# Informe de auditoría y reclasificación de géneros — MiRanking

Fecha: 3 de diciembre de 2026  
Catálogo: `catalog-ce2bc7c01079.json`  
Base de comparación: `MiRanking-original-2026-12-02.zip`

## Resumen

La auditoría estructural cubrió los **4.453 registros** y **3.379 sagas**. Todos los registros tenían un género principal válido y cada saga tenía una sola categoría antes de esta reclasificación. La revisión editorial realizada para Shoujo confirmó **43 sagas / 61 registros**; las otras **3.336 sagas / 4.392 registros** siguen marcadas como pendientes de investigación semántica. No se presenta esa parte como auditada.

Se añadió **Shoujo** a la taxonomía porque fue solicitado expresamente. La lista del proyecto queda en 16 categorías. La categoría se aplica con un criterio verificable de fuente editorial, no por las etiquetas secundarias del JSON.

## Criterio aplicado

- Para adaptaciones de manga, se asigna **Shoujo** cuando una fuente editorial o la revista oficial confirma que el manga de origen fue serializado en una revista shōjo. La decisión se aplica a todos los registros vinculados al mismo `sagaId`, incluidas temporadas, OVAs y remakes identificados como adaptaciones de ese manga.
- No se infiere Shoujo a partir de romance, personajes femeninos, ni de los valores de `genres`. Las obras originales y las basadas en novelas o videojuegos no reciben esta categoría sin evidencia editorial de manga shōjo.
- En registros no investigados, se conserva el género vigente solo como valor provisional y se etiqueta el estado como **Pendiente**.
- Confianza **Alta** significa que la fuente editorial citada sustenta el origen en una revista shōjo; no equivale a una revisión del contenido narrativo de los 3.379 títulos.

## Auditoría estructural completa

| Control | Resultado |
|---|---:|
| Registros en el catálogo original y final | 4453 / 4453 |
| Sagas distintas | 3379 |
| Registros sin género principal | 0 |
| Géneros fuera de la taxonomía final | 0 |
| Sagas con géneros distintos entre sus registros | 0 |
| IDs de temporada duplicados | 0 |
| Registros eliminados o añadidos frente al original | 0 / 0 |
| Registros con otro campo diferente al comparar IDs | 0 |
| Listas secundarias `genres` vacías | 295 |
| Sagas reclasificadas con fuente editorial | 43 |
| Sagas pendientes de revisión semántica | 3336 |

La comprobación de agrupación usa los `sagaId` existentes. Esta entrega no cambia `sagaId` ni `seasonId`; por eso no afirma que las relaciones entre obras independientes, spin-offs o adaptaciones alternativas sean correctas. Esa revisión requiere una auditoría relacional independiente.

## Distribución final

| Categoría | Registros | Sagas |
|---|---:|---:|
| Romcom | 232 | 191 |
| Shonen | 925 | 672 |
| Seinen | 93 | 49 |
| Romance | 146 | 131 |
| Militar | 48 | 39 |
| Mecha | 212 | 148 |
| Idol | 60 | 50 |
| Deportes | 163 | 103 |
| Ecchi | 237 | 176 |
| Drama | 1211 | 973 |
| Comedia | 84 | 76 |
| Infantil | 60 | 42 |
| Isekai | 165 | 115 |
| Casi H | 9 | 8 |
| Slice of Life | 747 | 563 |
| Shoujo | 61 | 43 |
| **Total** | **4453** | **3379** |

## Sagas reclasificadas y evidencia

- **Cardcaptor Sakura; Cardcaptor Sakura: Clear Card-hen** (MR-003fefc42e; 2 registros; Drama → Shoujo). Cardcaptor Sakura — Kodansha / Nakayoshi: [fuente editorial](https://nakayosi.kodansha.co.jp/c/CCsakura_cc.html).
- **Skip Beat!** (MR-091e4c0158; 1 registro; Romance → Shoujo). Skip Beat! — Hakusensha / Hana to Yume: [fuente editorial](https://www.hakusensha.co.jp/novels/series/skipbeat/).
- **Special A** (MR-0a5f0d6163; 1 registro; Romance → Shoujo). Special A — Hakusensha / Hana to Yume: [fuente editorial](https://www.hakusensha.co.jp/comicslist/41297/).
- **Hana yori Dango** (MR-0c32aa1882; 1 registro; Shonen → Shoujo). Hana yori Dango — Shueisha; Margaret magazine guide: [fuente editorial](https://www.shueisha.co.jp/books/items/contents.html?jdcn=08848028848028315501&rf=ak).
- **Kaichou wa Maid-sama!** (MR-0f7120397c; 1 registro; Romance → Shoujo). Kaichou wa Maid-sama! — Hakusensha / LaLa: [fuente editorial](https://www.hakusensha.co.jp/news/79897/).
- **Kaitou Saint Tail** (MR-125ae41481; 1 registro; Shonen → Shoujo). Kaitou Saint Tail — Kodansha / Nakayoshi: [fuente editorial](https://nakayosi.kodansha.co.jp/c/sainttail.html).
- **Natsume Yuujinchou; Natsume Yuujinchou San; Natsume Yuujinchou Shi; Natsume Yuujinchou Go; Natsume Yuujinchou Roku; Natsume Yuujinchou Shichi** (MR-12db3a440b; 6 registros; Slice of Life → Shoujo). Natsume Yuujinchou — Hakusensha; serialized in LaLa: [fuente editorial](https://www.hakusensha.co.jp/en/).
- **Ouran Koukou Host Club** (MR-239b89b778; 1 registro; Slice of Life → Shoujo). Ouran Koukou Host Club — Hakusensha / LaLa: [fuente editorial](https://www.hakusensha.co.jp/benefits_event/78838/).
- **Magic Knight Rayearth** (MR-2a35a559c6; 1 registro; Shonen → Shoujo). Magic Knight Rayearth — Kodansha / Nakayoshi: [fuente editorial](https://nakayosi.kodansha.co.jp/c/rayearth/).
- **Akagami no Shirayuki-hime** (MR-32cd0a1d9f; 1 registro; Romance → Shoujo). Akagami no Shirayuki-hime — Hakusensha / Hana to Yume: [fuente editorial](https://www.hakusensha.co.jp/comicslist/44169/).
- **Ao Haru Ride** (MR-3e668195fa; 1 registro; Romance → Shoujo). Ao Haru Ride — Shueisha Manga IP Guide / Bessatsu Margaret: [fuente editorial](https://mangaipguide.shueisha.co.jp/mangaip/%E3%82%A2%E3%82%AA%E3%83%8F%E3%83%A9%E3%82%A4%E3%83%89/).
- **Fruits Basket** (MR-45b882157e; 1 registro; Shonen → Shoujo). Fruits Basket — Hakusensha / Hana to Yume: [fuente editorial](https://www.hakusensha.co.jp/comicslist/41197/).
- **Daa! Daa! Daa!** (MR-498f3f05b4; 1 registro; Shonen → Shoujo). Daa! Daa! Daa! — Kodansha / Nakayoshi: [fuente editorial](https://nakayosi.kodansha.co.jp/content/special/nakayosi65th/goods.html).
- **Kimi ni Todoke; Kimi ni Todoke 2nd Season; Kimi ni Todoke: From Me to You Season 3** (MR-53caf954cf; 3 registros; Romance → Shoujo). Kimi ni Todoke — Shueisha / Bessatsu Margaret: [fuente editorial](https://betsuma.shueisha.co.jp/memories/series/author/shiina/kiminitodoke.html).
- **Shugo Chara!; Shugo Chara!! Doki; Shugo Chara! Party!** (MR-565c8befaf; 3 registros; Slice of Life → Shoujo). Shugo Chara! — Kodansha / Nakayoshi: [fuente editorial](https://nakayosi.kodansha.co.jp/c/shugochara.html).
- **Vampire Knight** (MR-580a151814; 1 registro; Shonen → Shoujo). Vampire Knight — Hakusensha / LaLa archive: [fuente editorial](https://www.hakusensha.co.jp/comicslist/page/18/?read=lala).
- **Yumeiro Patissiere** (MR-587f204542; 1 registro; Romcom → Shoujo). Yumeiro Patissiere — Shueisha / Ribon: [fuente editorial](https://ribon.shueisha.co.jp/festa2025/goods/index.html).
- **Fruits Basket 1st Season (remake); Fruits Basket 2nd Season (remake); Fruits Basket: The Final (remake)** (MR-63ed801921; 3 registros; Drama → Shoujo). Fruits Basket (2019 remake) — Hakusensha / Hana to Yume: [fuente editorial](https://www.hakusensha.co.jp/comicslist/41197/).
- **Gokinjo Monogatari** (MR-65426bd12a; 1 registro; Romance → Shoujo). Gokinjo Monogatari — Shueisha Manga IP Guide: [fuente editorial](https://mangaipguide.shueisha.co.jp/mangaip/%E3%81%94%E8%BF%91%E6%89%80%E7%89%A9%E8%AA%9E/).
- **Aishiteruze Baby★★** (MR-6917828a82; 1 registro; Romance → Shoujo). Aishiteruze Baby — Shueisha / Ribon; Yoko Maki editorial profile: [fuente editorial](https://ribon.shueisha.co.jp/ym20th/).
- **Itazura na Kiss** (MR-6e2511eb55; 1 registro; Romance → Shoujo). Itazura na Kiss — Shueisha / Bessatsu Margaret: [fuente editorial](https://betsuma.shueisha.co.jp/memories/series/author/tada/itakiss.html).
- **Akazukin Chacha** (MR-7d70c01ae8; 1 registro; Drama → Shoujo). Akazukin Chacha — Shueisha Girls’ IP Guide: [fuente editorial](https://mangaipguide.shueisha.co.jp/mangaip/%E8%B5%A4%E3%81%9A%E3%81%8D%E3%82%93%E3%83%81%E3%83%A3%E3%83%81%E3%83%A3/).
- **Sailor Moon; Bishoujo Senshi Sailor Moon S; Bishoujo Senshi Sailor Moon SuperS; Bishoujo Senshi Sailor Moon: Sailor Stars** (MR-8d9d39d971; 4 registros; Drama → Shoujo). Sailor Moon — Kodansha / Nakayoshi: [fuente editorial](https://www.kodansha.co.jp/titles/1000000115).
- **Hime-chan no Ribbon** (MR-927398cc09; 1 registro; Slice of Life → Shoujo). Hime-chan no Ribbon — Shueisha / Ribon (editorial Ribon references): [fuente editorial](https://ribon.shueisha.co.jp/festa2025/goods/index.html).
- **Sora wa Akai Kawa no Hotori** (MR-9ddcdb5f06; 1 registro; Romance → Shoujo). Sora wa Akai Kawa no Hotori — Shogakukan / Sho-Comi: [fuente editorial](https://www.cheese.shogakukan.co.jp/fc/15897/).
- **Banana Fish** (MR-a889c1d6ce; 1 registro; Drama → Shoujo). Banana Fish — Shogakukan / Betsucomi: [fuente editorial](https://e-comi.shogakukan.co.jp/books/091324510000d0000000).
- **Tokyo Mew Mew** (MR-b4fedb382c; 1 registro; Shonen → Shoujo). Tokyo Mew Mew — Kodansha / Nakayoshi: [fuente editorial](https://nakayosi.kodansha.co.jp/c/tokyomewmew.html).
- **Fushigi Yuugi; Fushigi Yuugi: Eikoden** (MR-b5da24ddfd; 2 registros; Drama → Shoujo). Fushigi Yuugi — Shogakukan; manga serialized in Shōjo Comic: [fuente editorial](https://flowers.shogakukan.co.jp/17692/).
- **Peach Girl** (MR-be756980da; 1 registro; Romance → Shoujo). Peach Girl — Kodansha / Bessatsu Friend: [fuente editorial](https://www.kodansha.co.jp/comic/products/0000028867).
- **Kareshi Kanojo no Jijou** (MR-c40098d103; 1 registro; Shonen → Shoujo). Kareshi Kanojo no Jijou — LaLa serialization; LaLa editorial archive: [fuente editorial](https://www.hakusensha.co.jp/magazine/).
- **D.N.Angel** (MR-c7d5864303; 1 registro; Shonen → Shoujo). D.N.Angel — Kadokawa; Monthly Asuka shōjo manga magazine: [fuente editorial](https://www.kadokawa.co.jp/product/322002000449/).
- **Marmalade Boy** (MR-c9b28a7a70; 1 registro; Romance → Shoujo). Marmalade Boy — Shueisha; Ribon editorial guide: [fuente editorial](https://www.shueisha.co.jp/books/items/contents.html?isbn=978-4-08-618731-2).
- **Chibi Maruko-chan (1995)** (MR-cbc9cdee16; 1 registro; Shonen → Shoujo). Chibi Maruko-chan — Shueisha / Ribon: [fuente editorial](https://ribon.shueisha.co.jp/70th/index.html).
- **Yamato Nadeshiko Shichihenge♥** (MR-ce9dfa400d; 1 registro; Slice of Life → Shoujo). Yamato Nadeshiko Shichihenge — Kodansha / Bessatsu Friend: [fuente editorial](https://www.kodansha.co.jp/comic/products/0000037194).
- **Hanasakeru Seishounen** (MR-d4daed993d; 1 registro; Romance → Shoujo). Hanasakeru Seishounen — Hakusensha / Hana to Yume: [fuente editorial](https://www.hakusensha.co.jp/comicslist/46234/).
- **Magic Knight Rayearth (2026) (remake)** (MR-d91ecce876; 1 registro; Isekai → Shoujo). Magic Knight Rayearth (2026 remake) — Kodansha / Nakayoshi; adaptation of the same manga: [fuente editorial](https://nakayosi.kodansha.co.jp/c/rayearth/).
- **Zoku Natsume Yuujinchou** (MR-d97fe69ce8; 1 registro; Drama → Shoujo). Zoku Natsume Yuujinchou — Hakusensha; same LaLa manga source: [fuente editorial](https://www.hakusensha.co.jp/en/).
- **Kamisama Hajimemashita** (MR-df6ffaa8c8; 1 registro; Romance → Shoujo). Kamisama Hajimemashita — Hakusensha / Hana to Yume: [fuente editorial](https://www.hakusensha.co.jp/comicslist/44345/).
- **Akatsuki no Yona; Akatsuki no Yona OVA** (MR-e961796527; 2 registros; Drama → Shoujo). Akatsuki no Yona — Hakusensha / Hana to Yume: [fuente editorial](https://www.hakusensha.co.jp/comicslist/44999/).
- **Kodomo no Omocha (TV)** (MR-f45e38d1ee; 1 registro; Slice of Life → Shoujo). Kodomo no Omocha — Shueisha / Ribon: [fuente editorial](https://ribon.shueisha.co.jp/festa2025/goods/index.html).
- **Mizuiro Jidai** (MR-fb7c53fea4; 1 registro; Shonen → Shoujo). Mizuiro Jidai — Shogakukan / Ciao: [fuente editorial](https://e-comi.shogakukan.co.jp/books/091341310000d0000000).
- **Tokyo Mew Mew New ♡ (remake); Tokyo Mew Mew New ♡ 2nd Season (remake)** (MR-fbce56500c; 2 registros; Romcom → Shoujo). Tokyo Mew Mew New — Kodansha / Nakayoshi; adaptation of the same shōjo manga: [fuente editorial](https://nakayosi.kodansha.co.jp/c/tokyomewmew.html).
- **Lovely★Complex** (MR-ffce0e7422; 1 registro; Shonen → Shoujo). Lovely Complex — Shueisha / Bessatsu Margaret: [fuente editorial](https://betsuma.shueisha.co.jp/memories/series/author/nakahara/lovecom.html).

## Casos pendientes

El archivo [AUDITORIA-GENEROS-CATALOGO.csv](./AUDITORIA-GENEROS-CATALOGO.csv) contiene los 4.453 registros, género original, valor final, estado, confianza, motivo y fuente cuando existe. Para los pendientes, no se inventa un género propuesto: se deja vacío el cambio y se conserva la categoría anterior provisionalmente. Hay **3336 sagas pendientes**; requieren investigación del género narrativo predominante y, cuando corresponda, revisión de relaciones entre adaptaciones, películas, OVAs, ONAs y spin-offs.

## Validación del cambio

- El JSON se volvió a analizar correctamente.
- Se compararon los catálogos original y final por `seasonId`.
- Se modificó `mainGenre` en 61 registros distribuidos en 43 sagas.
- No se añadieron ni eliminaron registros y no hay cambios en otros campos.
- Todos los 4.453 registros tienen una categoría de las 16 admitidas.
- Todas las sagas siguen teniendo una categoría común.
- El filtro y las listas de categorías de la aplicación y del catálogo incluyen Shoujo; se actualizó la versión de caché del JSON.
- Los 16 scripts JavaScript en línea de `index.html` y `catalogo.html` pasaron la comprobación de sintaxis; las 16 categorías coinciden entre las listas de la aplicación y el filtro del catálogo.
- No se completó una prueba interactiva en navegador: la herramienta de automatización se detuvo antes de navegar porque no pudo verificar la URL activa con suficiente certeza.
- No se modificó Supabase, puntuación ni publicación.

## Límite de alcance

La revisión semántica exhaustiva que pidió el proyecto no está terminada: las 3.336 sagas pendientes no se marcaron como correctas y no se les asignaron categorías nuevas sin evidencia. Por lo tanto, el catálogo puede cargarse y su taxonomía es válida, pero esta entrega no debe describirse como una reclasificación semántica completa de todas las sagas.
