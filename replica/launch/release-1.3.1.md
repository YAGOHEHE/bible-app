# Biblia 1.3.1

Lector de la Biblia para Mac, gratuito y sin conexión.

## Qué descargar

- **Chip Apple y macOS 14 o posterior:** `Biblia-1.3.1.dmg`
- **Mac Intel, o macOS 10.13 a 13:** `Biblia-Clasica-1.3.1.dmg`

## Novedades

**En las dos apps**

- Desliza con dos dedos en el trackpad para cambiar de capítulo: a la izquierda, el siguiente; a la derecha, el anterior.

**En Biblia, el asistente con Claude** (opcional y apagado por defecto)

- Explica los pasajes con un enfoque histórico-gramático-literal: qué quiso decir el autor, según el contexto, la gramática y el género, y después cómo se aplica.
- En los temas debatidos nombra las perspectivas, con la razón bíblica de cada una, y dice cuál encaja mejor con ese enfoque. En el bautismo, la elección, los dones, el momento del arrebatamiento y el gobierno de la iglesia las expone sin elegir.
- Las citas de sus respuestas se pulsan para abrir el pasaje.
- Corregido: algunas respuestas largas podían cortarse a medias.

**El código** está ahora bajo la licencia MIT. Los textos bíblicos, el léxico y los demás materiales conservan la suya.

## Instalar o actualizar

Cierra la app si la tienes abierta y arrastra la nueva a Aplicaciones, reemplazando la anterior. Tus notas, resaltados y planes se conservan. La primera vez, macOS la bloquea:

- **macOS 15 o posterior:** intenta abrirla, ve a Ajustes del Sistema → Privacidad y seguridad y pulsa **Abrir igualmente** (pide la contraseña).
- **macOS 14 o anterior:** clic derecho → Abrir.

## Límites conocidos

- La app no está notarizada.
- Los widgets no vienen en la descarga. Se compilan con Xcode y un Apple ID (`scripts/make_app_widgets.sh`).
- Biblia funciona solo en Mac con chip Apple.
- Las respuestas del asistente pueden tener errores. Compruébalas con el texto.

SHA-256:
- `Biblia-1.3.1.dmg`: {{SHA_BIBLIA}}
- `Biblia-Clasica-1.3.1.dmg`: {{SHA_CLASICA}}

## 中文摘要

下载：Apple 芯片且 macOS 14 以上用 `Biblia-1.3.1.dmg`；Intel 或旧系统用 `Biblia-Clasica-1.3.1.dmg`。
新功能：触控板双指左右滑动切换章节（两个应用均支持）；Biblia 的 Claude 助手采用历史-文法-字面解经法，列出不同观点的名称和经文依据，回答中的经文引用可点击打开。
更新：退出应用，把新版拖到「应用程序」替换旧版，笔记和计划会保留。第一次打开：macOS 15 以上，先打开一次，再到「系统设置」→「隐私与安全性」点「仍要打开」；更早版本右键 → 打开。
代码采用 MIT 许可证；圣经文本等内容保留各自的许可。
