#!/bin/bash
# Quita de un ejecutable las rutas del Mac donde se compila, para no publicar el nombre de usuario.
# Uso: strip_paths.sh <ejecutable>. Llamar ANTES de codesign: cambiar el fichero invalida la firma.
set -euo pipefail
BIN="$1"

# Entradas de depuración: apuntan a los .o de la carpeta de compilación.
strip -S "$BIN" 2>/dev/null

# Cadenas de #file y #filePath (casi todas de GRDB). Se sustituye el nombre por otro de la MISMA longitud:
# el código guarda la longitud de cada cadena, así que no puede cambiar.
case "$HOME" in
  /Users/?*)
    LC_ALL=C perl -0777 -pi -e '
      BEGIN { $old = "$ENV{HOME}/"; $new = "/Users/" . ("x" x (length($old) - length("/Users//"))) . "/"; }
      s/\Q$old\E/$new/g' "$BIN" ;;
esac

if LC_ALL=C grep -qaF "$HOME" "$BIN"; then
  echo "ERROR: $BIN todavía contiene $HOME" >&2
  exit 1
fi
