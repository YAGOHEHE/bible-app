# Theme.swift: guía de implementación

Fuente de verdad: `replica/design/tokens.json`. **Los colores son constantes Swift copiadas de los tokens, no un Asset Catalog**: hay tres temas y el sepia no es una apariencia del sistema. Si cambia un token, se cambia `ThemePalette` (`App/Sources/BibliaApp/UI/Theme/Theme.swift`) y, si lo usan los widgets, `App/Sources/BibliaWidgets/Theme/WidgetTheme.swift`.

## Piezas

| Archivo (`App/Sources/BibliaApp/UI/Theme/`) | Contenido |
| --- | --- |
| `Theme.swift` | `ThemePalette` (los roles de color), `Theme` (fuentes y tamaños), `ThemedRoot` (elige la paleta y la pone en el entorno) |
| `Components.swift` | Botones, campos, tarjetas, cápsulas, selector segmentado, marcas de día, anillo y barra de progreso |
| `SegmentedRing.swift` | Anillo por segmentos; sin dependencias del tema porque también lo compila la extensión de widgets |

## Reglas

1. **Nunca** colores literales ni `Color.primary`/`.secondary` en una vista: `@Environment(\.theme) var theme` y `theme.palette.*`. Los únicos literales están en `ThemePalette` y en la paleta de los widgets.
2. Azul (`accent`) = lo que se pulsa o está seleccionado. Latón (`brass*`) = la Escritura y el progreso. Ante la duda: si al pulsarlo pasa algo, azul.
3. `brass` es para texto e iconos; `brassFill`, para rellenos, con `onBrassFill` encima; `brassSoft`, para fondos suaves.
4. `themedRoot` se aplica una vez en la raíz de cada ventana. Fija también `.tint(accent)`, así los controles nativos no usan el color de acento del sistema.
5. `ThemeChoice.system` sigue `colorScheme`. Sepia es claro para los controles nativos.
6. Fuentes: `readingFont(latin:)` para la Escritura (Literata, y Songti SC para el chino), `serifFont` para números y referencias destacados, `uiFont` para la interfaz.
7. Tamaños: el lector multiplica por `theme.fontScale`; no usar `.dynamicTypeSize` en él. Al cambiar la escala se conserva el versículo ancla.
8. Nada depende solo del tono: selección, progreso y racha se distinguen también por relleno, contorno o texto.
9. Animaciones: respetar `accessibilityReduceMotion`.
10. Tras cambiar la paleta, `swift test` (`CodiceThemeTests`): comprueba que coincide con los tokens y que el contraste cumple.
