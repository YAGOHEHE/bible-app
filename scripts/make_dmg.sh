#!/bin/bash
# Empaqueta build/Biblia.app en build/Biblia-<versión>.dmg (UDZO) con enlace a /Applications y LÉEME.txt.
# Reconstruye la app siempre: en build/ puede haber quedado la compilación personal de make_app_widgets.sh, firmada con
# el certificado del autor.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d ' \n' < "$ROOT/VERSION")"
APP="$ROOT/build/Biblia.app"
"$ROOT/scripts/make_app.sh"
codesign --verify --deep --strict "$APP"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
cp -R "$APP" "$STAGE/Biblia.app"
ln -s /Applications "$STAGE/Applications"
cat > "$STAGE/LÉEME.txt" <<TXT
BIBLIA $VERSION  -  Primera apertura / 首次打开

ES
Requiere macOS 14 (Sonoma) o posterior y un Mac con chip Apple (M1 o posterior).
En un Mac Intel usa Biblia Clásica.
1. Arrastra Biblia.app a la carpeta Aplicaciones (Applications).
2. La primera vez macOS la bloquea (la app no está notarizada):
   - macOS 15 o posterior: intenta abrirla y cierra el aviso sin moverla a la Papelera.
     Ve a Ajustes del Sistema -> Privacidad y seguridad, baja hasta "Biblia",
     pulsa "Abrir igualmente" y escribe la contraseña del Mac.
   - macOS 14: clic derecho (o Control + clic) sobre Biblia -> Abrir -> Abrir.
3. Solo es necesario la primera vez.
Textos bíblicos de dominio público (ver "Acerca de Biblia" dentro de la app).

中文
需要 macOS 14 (Sonoma) 或更高版本，以及 Apple 芯片（M1 及以后）的 Mac。
Intel 芯片的 Mac 请用 Biblia Clásica。
1. 把 Biblia.app 拖到「应用程序」(Applications) 文件夹。
2. 第一次打开时，macOS 会拦截（应用未经公证）：
   - macOS 15 及以后：先打开一次，关掉提示（不要移到废纸篓），再到「系统设置」->「隐私与安全性」，
     往下找到 "Biblia"，点「仍要打开」，并输入 Mac 密码。
   - macOS 14：右键（或按住 Control 点击）Biblia -> 打开 -> 打开。
3. 只需第一次这样操作。
圣经经文均为公有领域（详见应用内「Acerca de Biblia」）。
TXT
OUT="$ROOT/build/Biblia-$VERSION.dmg"
rm -f "$OUT"
hdiutil create -volname "Biblia $VERSION" -srcfolder "$STAGE" -ov -format UDZO "$OUT"
ls -lh "$OUT"
