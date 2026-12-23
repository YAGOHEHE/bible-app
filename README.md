# Biblia

Biblia es un lector de la Biblia para Mac, gratuito, que funciona sin conexión a internet. Incluye ocho versiones en chino, español e inglés, con notas, resaltados y búsqueda.

![Biblia mostrando un capítulo, con la lista de libros en la barra lateral](replica/screens/v13-lectura.png)

Proyecto independiente: **no está afiliado a ninguna otra aplicación bíblica** y es una implementación propia (clean-room). La interfaz está en español. [中文说明在本页末尾](#简体中文).

## Descargar e instalar

Descarga desde la [página de la última versión](https://github.com/YAGOHEHE/bible-app/releases/latest). Elige **un** archivo según tu Mac. Para saber cuál tienes: menú Apple (arriba a la izquierda) → **Acerca de este Mac**.

| Tu Mac | Archivo |
|---|---|
| Chip Apple (M1 o posterior) con macOS 14 (Sonoma) o posterior | `Biblia-1.3.0.dmg` |
| Procesador Intel, con macOS 10.13 o posterior | `Biblia-Clasica-1.3.0.dmg` |
| macOS 10.13 a 13, con cualquier procesador | `Biblia-Clasica-1.3.0.dmg` |

**Biblia** solo funciona en Mac con chip Apple. **Biblia Clásica** funciona en Intel y en chip Apple.

1. Abre el archivo descargado.
2. Arrastra la app a la carpeta **Aplicaciones**.
3. Ábrela desde Aplicaciones.

### La primera apertura

La app no está notarizada por Apple (lleva una firma local). Por eso macOS la bloquea la primera vez. Solo hay que hacer esto una vez.

- **macOS 15 o posterior:** intenta abrir la app y cierra el aviso sin moverla a la Papelera. Ve a **Ajustes del Sistema → Privacidad y seguridad**, baja hasta el mensaje sobre la app y pulsa **Abrir igualmente**. Te pedirá la contraseña del Mac.
- **macOS 14 o anterior:** en Aplicaciones, haz clic derecho (o Control + clic) sobre la app → **Abrir** → **Abrir**.

Más detalle: [instalar Biblia](replica/INSTALAR.md) · [instalar Biblia Clásica](replica/INSTALAR-CLASICA.md).

## Qué hace

En las dos apps:

- **Leer** por libro y capítulo, con párrafos, poesía y títulos. Temas claro, sepia y oscuro. Tamaño de letra ajustable.
- **Cambiar de capítulo** deslizando con dos dedos en el trackpad: a la izquierda, el siguiente; a la derecha, el anterior. También con las flechas ← y →.
- **Versiones:** 和合本 (CUV) y 和合本繁體 (CUVT), Reina-Valera 1909 (RV1909), Biblia Libre (BLM), King James (KJV), American Standard (ASV), Berean Standard Bible (BSB) y World English Bible (WEB). La RVR1960 no está incluida.
- **Comparar** versiones: hasta tres en columnas, o una principal con otras debajo de cada versículo.
- **Buscar** en todo el texto (⌘F) e **ir a una referencia** (⌘L), por ejemplo `Juan 3:16` o `约3:16`.
- **Anotar:** resaltados en cinco colores, marcadores y notas. Pulsa un versículo para ver las opciones. Se ven en todas las versiones.
- **Estudiar:** números Strong con léxico hebreo y griego (sobre la KJV) y referencias cruzadas.
- **Historial** de lectura (⌘Y) y copia de versículos con su referencia (⌥⌘C).

Solo en **Biblia** (no en la Clásica):

- Diseño nuevo «Nocturno + Lumen».
- Barra lateral con Libros, Buscar, Notas, Planes y Asistente.
- Planes de lectura (⇧⌘P). Para crear un plan hace falta el asistente con Claude; los planes ya creados funcionan sin él.

![Barra lateral con un plan de lectura y la lectura de hoy](replica/screens/v13-planes.png)

## Widgets

Biblia tiene seis widgets de escritorio: versículo del día, continuar leyendo, racha de lectura, calendario de rachas, progreso del plan y accesos.

**La versión para descargar no los incluye.** macOS exige que la app esté firmada con una identidad de desarrollador de Apple. Si tienes Xcode y un Apple ID, puedes compilarlos tú (ver [Compilar desde el código](#compilar-desde-el-código)).

![Widgets de Biblia, en claro y en oscuro](replica/screens/v13-widgets.png)

## Asistente con Claude y privacidad

Es opcional y viene **apagado**. Solo está en Biblia. Sirve para hacer preguntas de estudio y para crear planes de lectura.

- Necesitas tu propia clave API de Anthropic y conexión a internet. El uso se cobra en tu cuenta de Anthropic.
- Actívalo en **Ajustes → Claude** y pega la clave. Se guarda en el Llavero de tu Mac.
- El asistente se abre con ⌘J.
- A Anthropic se envía lo que escribes, los mensajes anteriores de esa conversación y la referencia abierta (libro, capítulo y versión). Al crear un plan, tu descripción. La app no envía el texto bíblico.
- Explica la Biblia con un enfoque **histórico-gramático-literal**: qué quiso decir el autor a sus primeros lectores, según el contexto, la gramática y el género, y después cómo se aplica. En los temas debatidos nombra las perspectivas (por ejemplo, premilenialismo, amilenialismo y posmilenialismo) con la razón bíblica de cada una, y dice cuál encaja mejor con ese enfoque: entiende en sentido literal las promesas a Israel y los mil años de Apocalipsis. En el bautismo, la elección, los dones, el momento del arrebatamiento y el gobierno de la iglesia las expone sin elegir.
- Las citas de sus respuestas, como «Romanos 5:8», se pulsan para abrir el pasaje.
- Las respuestas pueden tener errores. Compruébalas con el texto.

Todo lo demás funciona sin conexión. No hay cuentas ni anuncios.

## Dónde están tus datos

Se guardan en tu Mac.

| App | Carpeta (historial, notas, resaltados, marcadores) | Ajustes |
|---|---|---|
| Biblia (también los planes) | `~/Library/Application Support/Biblia/` | `org.biblia.lector` |
| Biblia Clásica | `~/Library/Application Support/Biblia Clásica/` | `org.biblia.clasica` |

Las dos apps no comparten datos. Al actualizar la app, los datos se conservan.

## Compilar desde el código

El texto bíblico no está en el repositorio: el primer paso lo descarga de fuentes públicas y genera la base de datos. Para las apps bastan las Command Line Tools de Xcode.

```
python3 data/build_bibles.py      # genera App/Resources/bible.sqlite
cd App && swift build && swift test
cd .. && scripts/make_app.sh      # build/Biblia.app (para la arquitectura de tu Mac)
scripts/make_dmg.sh               # build/Biblia-<versión>.dmg
scripts/make_classic_app.sh       # build/Biblia Clásica.app (universal)
scripts/make_classic_dmg.sh       # build/Biblia-Clasica-<versión>.dmg
```

- La versión sale del archivo `VERSION`.
- La app clásica necesita las librerías Swift 5.0 de las Command Line Tools (variable `SWIFT5_LIBS`).
- **Con widgets:** `scripts/make_app_widgets.sh`. Necesita Xcode, [XcodeGen](https://github.com/yonaskolb/XcodeGen) y una identidad «Apple Development» (vale la de tu Apple ID). Sustituye la `Biblia.app` que haya en Aplicaciones.
- Esta compilación personal permite además conectar el asistente con tu propio Claude Code; la versión para descargar no.

Más detalle técnico: [widgets y Claude](replica/widgets-y-claude.md). Biblia Clásica comparte con Biblia la capa de datos (`BibliaCore`) y la misma base de textos.

## Licencias y atribuciones

El código de este proyecto está bajo la [licencia MIT](LICENSE). Lo demás conserva su propia licencia, que se indica aquí: textos bíblicos, léxico, referencias cruzadas, tipografía y software de terceros. El formulario de `replica/abs-form` es de American Bible Society.

Todos los textos bíblicos incluidos son de dominio público (fuentes y detalle en [`data/SOURCES.md`](data/SOURCES.md)): CUV, CUVT, RV1909, BLM, KJV 1769, ASV 1901, BSB y WEB, obtenidos de eBible.org mediante la API HelloAO.

- KJV con números Strong: eBible.org / Crosswire Bible Society. En el Reino Unido hay una restricción sobre la impresión en papel de la KJV (letters patent); no afecta al uso digital.
- Referencias cruzadas: [OpenBible.info](https://www.openbible.info/labs/cross-references/), licencia **CC BY 4.0** (atribución: openbible.info; se muestra en «Acerca de»).
- Léxico Strong: OpenScriptures (dominio público).
- Estructura de párrafos y poesía de la RV1909: adaptada de la Berean Standard Bible (dominio público).
- Tipografía Literata: SIL Open Font License 1.1, © 2017 The Literata Project Authors ([texto de la licencia](App/Resources/Fonts/OFL.txt)).
- Software: GRDB.swift (MIT) y SQLite 3.54 (dominio público, incluido en la app clásica).

## 简体中文

这是一款免费的 Mac 圣经阅读应用，可离线使用，内含和合本（简体和繁体）以及西班牙语、英语译本。应用界面为西班牙语。本项目独立开发，与其他任何圣经应用无关。

**下载哪个文件**（[下载页面](https://github.com/YAGOHEHE/bible-app/releases/latest)）：

- Apple 芯片（M1 及以后）且 macOS 14 或更高：`Biblia-1.3.0.dmg`
- Intel 芯片的 Mac，或 macOS 10.13–13：`Biblia-Clasica-1.3.0.dmg`

**第一次打开**：把应用拖到「应用程序」。应用未经 Apple 公证，第一次会被拦截。

- macOS 15 及以后：先打开一次，关掉提示（不要移到废纸篓），再到「系统设置」→「隐私与安全性」，点「仍要打开」，并输入 Mac 密码。
- macOS 14 及以前：在「应用程序」里右键（或按住 Control 点击）应用 → 打开 → 打开。
