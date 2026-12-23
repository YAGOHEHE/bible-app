# Instalar Biblia

Biblia es gratuita. Necesita **macOS 14 (Sonoma) o posterior** y un Mac con **chip Apple** (M1 o posterior). En un Mac Intel o con un macOS anterior usa [Biblia Clásica](INSTALAR-CLASICA.md).

## Instalación

1. Descarga `Biblia-1.3.0.dmg` de la [página de la última versión](https://github.com/YAGOHEHE/bible-app/releases/latest) y ábrelo.
2. Arrastra **Biblia** a la carpeta **Aplicaciones**.
3. Ábrela desde Aplicaciones.

## Primera apertura (solo una vez)

La app no está en la App Store ni notarizada por Apple. macOS la bloquea la primera vez.

**macOS 15 o posterior**

1. Intenta abrir Biblia. Cierra el aviso sin moverla a la Papelera.
2. Ve a **Ajustes del Sistema → Privacidad y seguridad**.
3. Baja hasta el mensaje sobre «Biblia» y pulsa **Abrir igualmente**.
4. Escribe la contraseña del Mac.

**macOS 14**

En Aplicaciones, haz clic derecho (o Control + clic) sobre Biblia → **Abrir** → **Abrir**.

## Así se ve

![Biblia mostrando un capítulo, con la lista de libros en la barra lateral](screens/v13-lectura.png)

![Barra lateral con un plan de lectura y la lectura de hoy](screens/v13-planes.png)

Los widgets **no vienen en la versión para descargar**. Hay que compilarlos con Xcode y un Apple ID (ver el [README](../README.md#compilar-desde-el-código)).

![Widgets de Biblia, en claro y en oscuro](screens/v13-widgets.png)

## Lo básico

- **Cambiar de capítulo:** desliza con dos dedos en el trackpad (a la izquierda, el siguiente; a la derecha, el anterior) o usa las flechas ← y →.
- **Ir a un pasaje:** ⌘L. **Buscar:** ⌘F.
- **Anotar:** pulsa un versículo y aparecen las opciones (copiar, nota, marcador, referencias, comparar y cinco colores). Atajos: ⌥⌘C copiar con referencia, ⌥⌘H resaltar, ⌥⌘N anotar, ⌘D marcador.
- **Quitar la selección:** ⇧⌘A.
- **Historial:** ⌘Y. **Versiones:** ⌥⌘V.

## Novedades de la 1.3

- Diseño nuevo «Nocturno + Lumen», con temas claro, sepia y oscuro.
- Barra lateral con Libros, Buscar, Notas, Planes y Asistente.
- Planes de lectura (⇧⌘P).
- Asistente con Claude (⌘J) y creador de planes. Vienen apagados. Se activan en **Ajustes → Claude** con tu propia clave API de Anthropic, que se guarda en el Llavero. Se envía lo que escribes (con la conversación en curso) y la referencia abierta, no el texto bíblico. Para crear un plan hace falta activarlo.

## Actualizar

Cierra Biblia, descarga el DMG nuevo y arrastra la app a Aplicaciones, reemplazando la anterior. Tus datos se conservan. Puede que tengas que repetir la primera apertura. Si habías compilado la versión con widgets, al reemplazarla dejas de tenerlos.

## Dónde se guardan tus datos

- Historial, notas, resaltados, marcadores y planes: `~/Library/Application Support/Biblia/user.sqlite`
- Ajustes: preferencias `org.biblia.lector` (`~/Library/Preferences/org.biblia.lector.plist`)
- Clave de Anthropic, si la añades: Llavero del Mac.

## Desinstalar

Arrastra Biblia de Aplicaciones a la Papelera. Para borrar también los datos, elimina la carpeta `~/Library/Application Support/Biblia` y el archivo de preferencias. Si añadiste una clave, pulsa antes **Quitar** en Ajustes → Claude.

## 中文说明

需要 macOS 14 或更高版本，以及 Apple 芯片（M1 及以后）。Intel 芯片的 Mac 请用 [Biblia Clásica](INSTALAR-CLASICA.md)。

1. 打开 `Biblia-1.3.0.dmg`，把 Biblia 拖到「应用程序」。
2. 第一次打开（macOS 15 及以后）：先打开一次，关掉提示（不要移到废纸篓），再到「系统设置」→「隐私与安全性」，找到 Biblia，点「仍要打开」，并输入 Mac 密码。
3. 第一次打开（macOS 14）：右键（或按住 Control 点击）Biblia → 打开 → 打开。
4. 更新：下载新版 DMG，替换旧版，数据会保留。
5. 数据位置：`~/Library/Application Support/Biblia`。

### 1.3 新功能

- 全新设计，有浅色、棕褐色和深色主题。
- 侧边栏：书卷、搜索、笔记、读经计划、助手。
- 读经计划。
- 可选的 Claude 助手和计划生成器，默认关闭；需要自己的 Anthropic API 密钥。只发送你输入的内容（含当前对话）和打开的经文出处，不发送经文内容。
- 下载版不包含桌面小组件。
