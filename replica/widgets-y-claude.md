# Widgets y funciones de Claude

Dos añadidos a la app moderna (**solo macOS 14+**; la Clásica no los lleva).

## 1. Portafolio de widgets (WidgetKit)

Extensión `BibliaWidgets.appex` incrustada en `Biblia.app/Contents/PlugIns/`. Seis widgets, estilo
«Nocturno + Lumen» (mismos tokens que la app, `replica/design/tokens.json`): azul para lo que se pulsa, latón para la
Escritura y el progreso de lectura.

| Widget | Tamaños | Qué muestra | Toque abre |
|---|---|---|---|
| Versículo del día | S · M · L | Versículo que rota a diario (95 curados, texto BLM/dominio público) | `biblia://goto?ref=…` |
| Continuar leyendo | S · M | Última posición de lectura + vista previa | ese capítulo |
| Racha de lectura | S · M | Días seguidos y actividad de la semana | historial |
| Calendario de rachas | S · M · L | El mes con los días leídos; los seguidos se unen en una cinta | historial |
| Progreso del plan | S · M | Avance del plan activo (anillo con un segmento por día, y la lectura de hoy) | planes |
| Accesos de Biblia | S · M | Reanudar · Buscar · Ir a… · Versículo del día | cada acción (en S, fuera de los cuatro botones: «Reanudar») |

### Arquitectura
- **Datos app↔widget por App Group** `<equipo>.org.biblia.lector` (lo pone `make_app_widgets.sh` en los
  *entitlements* y en la clave `BibliaAppGroup` de ambos Info.plist). Con el prefijo del equipo no hace falta perfil de
  aprovisionamiento; con `group.…`, macOS 15 pide permiso y bloquea el arranque hasta que se responde. La app escribe un JSON compacto
  (`WidgetSharedState`) en el contenedor del grupo; el widget solo lee ese fichero, así que **no necesita** ni
  `user.sqlite` ni la base bíblica de 229 MB. El escritor es `BibliaCore/Widget/WidgetSync.swift` (Foundation
  puro, sin WidgetKit, para no romper la app Clásica de 10.13). `AppState.syncWidgets()` lo llama al navegar y
  tras cambios de plan, y recarga las *timelines*. Solo publica la app: `AppState(publishesWidgets: true)`; por
  defecto está apagado para que los tests no pisen los datos reales.
- **Cambio de día**: `SharedStateProvider` crea una entrada para ahora y otra para cada una de las tres medianoches
  siguientes con `WidgetSharedState.asOf(_:)`, que recalcula «hoy», la semana y la racha aunque la app no se abra.
  Sin datos guardados, el plan de ejemplo solo aparece en la galería de widgets.
- **Tipografía**: Literata va dentro de la extensión (`Resources/Fonts`, `ATSApplicationFontsPath`) y la registra
  `WidgetFonts`; si faltara, se usa la serif del sistema.
- **Versículo del día**: `verses-of-day.json` (generado con `scripts/make_verses_of_day.py` desde `bible.sqlite`)
  va incrustado en la extensión; se elige por día del año (determinista, sin red).
- **Registro**: el Info.plist de la extensión necesita `CFBundleIdentifier` y `CFBundleExecutable`; sin ellos macOS no la
  registra. Se comprueba con `pluginkit -mAv -i org.biblia.lector.widgets` (debe listar una ruta; sale con código 0 aunque
  no encuentre nada).
- **Deep links** `biblia://`: esquema `CFBundleURLTypes` en el Info.plist de la app; `onOpenURL` en
  `BibliaApp.swift` (`goto?ref=`, `search`, `history`, `plans`).
- **Firma**: la extensión y la app se firman con una identidad **Apple Development** (equipo real) y el
  *entitlement* del App Group. Por eso los widgets usan `scripts/make_app_widgets.sh` (necesita Xcode), no
  `scripts/make_app.sh` (firma ad-hoc, solo Command Line Tools, sin widgets).

### Construir e instalar con widgets
```
scripts/make_app_widgets.sh        # compila app + extensión, firma con tu identidad, instala en /Applications
# (opcional) SIGN_ID="Apple Development: tu@correo (TEAMID)" scripts/make_app_widgets.sh
```
Abre la app una vez para que el sistema registre la extensión; luego añade los widgets desde el Centro de
Notificaciones o el escritorio. Previsualización sin instalar: `tools/widget_snapshots/main.swift` renderiza las
vistas reales a PNG con `ImageRenderer` (claro y oscuro, en `build/widget-snapshots`).

## 2. Asistente y planes con Claude (opcional)

Módulo **opcional, apagado por defecto**. El núcleo lector sigue sin conexión; nada sale del equipo hasta que el
usuario escribe en el chat o genera un plan.

- **Dos conexiones** (`ClaudeBackend.swift`; el chat y los planes no saben cuál usan):
  - **Clave API** (por defecto, en todas las compilaciones): cada usuario pega **su propia** clave API de Anthropic en
    Ajustes → Claude. Se guarda cifrada en el **Llavero** (`Keychain.swift`), nunca en disco en claro.
  - **Mi cuenta de Claude Code**: usa el Claude Code instalado en este Mac con la sesión del usuario
    (`claude -p`, `ClaudeCodeClient.swift`); el consumo cuenta en su plan de Claude. **Solo existe en la compilación
    personal** (`make_app_widgets.sh` pone `BibliaClaudeCode` en el Info.plist; `make_app.sh` no), porque los
    términos de Anthropic no permiten que una app distribuida use los planes de Claude de sus usuarios sin
    aprobación. Sin esa clave la opción no se muestra y la conexión es siempre la clave API.
- **Sesión de Claude Code**: se inicia en Terminal con `claude auth login`. La app no inicia sesión ni ofrece una
  propia: solo muestra el comando, lo copia y abre Terminal. Vuelve a comprobar la sesión al volver a la app.
- **Claude Code aislado**: se lanza sin herramientas, sin cargar ajustes y sin guardar la sesión. Dos barreras evitan
  que un `@archivo` escrito en el mensaje adjunte un fichero: `CLAUDE_CODE_DISABLE_ATTACHMENTS=1` y la sustitución
  de `@` por `＠`.
- **Modelo** por defecto `claude-sonnet-5-6` (configurable: Sonnet / Haiku / Opus), en las dos conexiones.
- **Cliente de la clave API**: `Claude/ClaudeClient.swift` habla HTTP directo con la API de Mensajes de Anthropic
  (`POST /v1/messages`) por `URLSession` — no hay SDK de Swift oficial. Chat en *streaming* (SSE); generación de
  planes sin *streaming* (se necesita el JSON completo).
- **Chatbot** (`Claude/ChatView.swift` + `ChatModel.swift`): asistente de estudio bíblico. Envía como contexto
  solo la **referencia** del capítulo abierto (no su texto), así que «explícame este capítulo» funciona, y sugiere
  preguntas sobre él. Es un apartado de la barra lateral (`AssistantPanel.swift`; menú **Estudio → Asistente de
  estudio**, ⌘J) y también se abre en su ventana (⌥⌘J).
- **Enfoque de interpretación** (`Claude/InterpretationGuide.swift`): las instrucciones del chat, con el método
  histórico-gramático-literal, sus fuentes y qué se sigue donde esas fuentes no coinciden. Para cambiar el enfoque
  basta con editar ese archivo.
- **Citas pulsables:** `ReferenceFinder` (BibliaCore) localiza las citas con libro en la respuesta y las que las
  continúan («Juan 3:16, 18; 4:24»), y `AnswerText` las enlaza (`passage://libro/capítulo/versículo`). Los enlaces que
  escriba el modelo se quitan: ninguno sale de la app.
- **Creador de planes** (`Claude/PlanGenerator.swift` + `PlansView.swift`): el usuario describe lo que quiere
  («Los Evangelios en 30 días», «un plan sobre la esperanza, 2 semanas») y Claude devuelve un plan estructurado
  (JSON: título, subtítulo, días con referencia y nota) que se guarda en `user.sqlite` (tablas `reading_plans` /
  `reading_plan_days`, migración `v3-plans`). Se marcan días como leídos, se abre la lectura de cada día, y el
  progreso alimenta el widget «Progreso del plan». Borrar un plan pide confirmación. Es un apartado de la barra
  lateral (`PlansPanel.swift`; menú **Estudio → Planes de lectura**, ⇧⌘P) y también se abre en su ventana (⌥⌘P).

### Privacidad
- El texto bíblico empaquetado **no se sube**. A Anthropic solo va lo que el usuario escribe (su pregunta o la
  descripción del plan) y, como contexto, la referencia del capítulo abierto. Ver la nota en la carta de licencia
  de la RVR1960 ([`solicitud-licencia-rvr1960.md`](solicitud-licencia-rvr1960.md)).
