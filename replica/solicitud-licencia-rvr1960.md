# Licencia de la Reina-Valera 1960 (RVR1960) — gestión

> Estado: **borrador listo para enviar, a falta de tus datos de contacto.** Última revisión de los
> hechos: **2026-12-22** (ABS actualizó su política el 2024-09-05). Verifica los términos antes de
> enviar, porque pueden cambiar.

La RVR1960 **no es de dominio público** (a diferencia de las ocho versiones que ya incluye la app, ver
[`data/SOURCES.md`](../data/SOURCES.md)). Incluir su texto completo en la app requiere **permiso escrito**.

## Resumen de la decisión

- **Solicitante:** proyecto personal (persona voluntaria / desarrollador). Ver el riesgo en «Avisos» más abajo.
- **Distribución:** gratis, sin tienda, sin pago, sin anuncios ni donaciones (caso **no comercial**). Desde el
  2026-12-23 la app es una **descarga pública en GitHub**, con el código bajo licencia MIT. La RVR1960 **no está** en
  ninguna versión publicada ni en el repositorio.
- **Qué se pide:** la descarga pública o, si ABS prefiere un reparto limitado, una edición aparte solo para los
  miembros de la iglesia. La carta ofrece las dos opciones.
- **Vía elegida:** **permiso escrito a American Bible Society (ABS)** para incluir el texto **empaquetado y
  offline** dentro de la app. Es la única vía que encaja con esta app (nativa macOS, 100 % sin conexión,
  `bible.sqlite` dentro del `.app`).

## Lo que hay que saber (verificado)

1. **Quién licencia.** American Bible Society (ABS) gestiona los derechos de la RVR60. Marca registrada
   atribuida a Sociedades Bíblicas Unidas (SBU). Contacto: `licensing@americanbible.org`;
   American Bible Society, Copyrights & Permissions, 101 N. Independence Mall East FL8,
   Philadelphia, PA 19106-2155.
2. **El uso libre NO cubre este caso.** Hasta 500 versículos sin permiso, y siempre < 50 % de un libro y
   < 25 % de la obra nueva. Una app con el texto completo (100 %) queda fuera. Además, ABS exige
   explícitamente **permiso escrito para cualquier uso electrónico, incluida la integración en una
   aplicación de software** (su FAQ nombra las apps de estudio bíblico).
3. **Coste.** No hay tarifa publicada: «Costs are evaluated individually». Puede haber **royalties u otras
   tasas**. Se valora el beneficio ministerial (sirve que sea gratis y para una iglesia).
4. **Licencian a organizaciones, no a individuos** (guía general de la SBU para textos en español). Por eso,
   aunque el solicitante seas tú, la carta nombra a la iglesia como destinataria del uso, para reforzar el
   valor ministerial. **Riesgo real:** pueden pedir que solicite una organización inscrita; si ocurre, habrá
   que pasar a solicitante = iglesia.
5. **Almacenamiento offline.** La política de ABS **no menciona** descarga/caché/almacenamiento local, así que
   hay que **preguntarlo expresamente**. Hoy `bible.sqlite` viaja **sin cifrar** dentro del `.app`: es muy
   probable que exijan protección (p. ej. cifrar la tabla de la RVR1960). No prometas nada sin preguntar.
6. **API.Bible no sirve para esta app.** Exige red, clave en servidor, refresco al menos cada 30 días y DRM
   (términos §11–§12). Choca con una app totalmente offline; solo valdría para pruebas personales. Por eso se
   descarta como vía de producción.

## Avisos de copyright y marca obligatorios (texto literal de ABS)

- **En cada pantalla que muestre texto RVR1960:** «Citas bíblicas tomadas de la Reina-Valera 1960.»
- **En «Acerca de» / créditos y en la página de descarga:**
  «El texto bíblico ha sido tomado de la versión Reina-Valera © 1960 Sociedades Bíblicas en América Latina;
  © renovado 1988 Sociedades Bíblicas Unidas. Utilizado con permiso.»
- **Marca:** «Reina-Valera 1960® es una marca registrada de Sociedades Bíblicas Unidas, y se puede usar
  solamente bajo licencia.» (El logo de la marca se pide a `licensing@americanbible.org`.)
- **Hasta tener permiso, no etiquetes ninguna versión de la app como «Reina-Valera 1960».**

## Qué me falta de ti para cerrar la carta

Rellena los `[corchetes]` del borrador de abajo. En concreto:

- [ ] Nombre y apellidos
- [ ] Email y teléfono de contacto
- [ ] Nombre, ciudad y país de la iglesia/grupo
- [ ] Número aproximado de personas que usarán la app el primer año
- [ ] Confirmar el nombre con que se presenta la app (por defecto: **«Biblia» / «Biblia Clásica»**)

## Cómo enviarla (cuando esté completa)

1. Descarga el **Permission Request Form** (PDF) de ABS:
   `https://www.dropbox.com/scl/fi/n9q9wivxm43fdirhmi2mf/Permission%20Request%20Form_RE_7.2015.pdf?rlkey=r9161anpdl26yaxzrmgwxv600&dl=0`
2. Rellénalo y envíalo por email a **`licensing@americanbible.org`** pegando además el texto de abajo, o por
   correo postal a la dirección de Philadelphia de arriba.
3. **Guarda la respuesta por escrito** y anótala en [`data/SOURCES.md`](../data/SOURCES.md) cuando llegue.

---

## Borrador de la carta (enviar a `licensing@americanbible.org`)

**Asunto:** Permission request — Reina-Valera 1960 full text in a free, offline macOS Bible-reading app (non-commercial)

Dear American Bible Society Licensing Team,

I am writing to request written permission to include the full text of the **Reina-Valera 1960®** in a free
Bible-reading application that I develop for my local church community and that is also available to the public as a
free download. **No published version contains the RVR1960 text**, and none will until we have your written permission.

**Applicant**
- Name: [Nombre y apellidos]
- Role: volunteer developer for our church group
- Church / community served: [Nombre de la iglesia o grupo, ciudad, país]
- Email / phone: [email] / [teléfono]

**Product**
- Name: «Biblia» (a variant, «Biblia Clásica», runs on older Macs)
- Platform: native macOS desktop application (macOS 10.13 and later).
- Published version: 1.3.0, 23 December 2026, https://github.com/YAGOHEHE/bible-app/releases
- Source code: public in the same repository under the MIT License. That license covers only our code. The RVR1960 text
  would **not** be placed in the public repository, and we would state clearly that it is not covered by the MIT License.
- Description: a reading and study app with chapter reading, side-by-side comparison of several translations
  (Spanish, Chinese, English), keyword search, and a Strong's Greek/Hebrew lexicon linked to the KJV. The
  reading core works **offline**, with no user accounts and no telemetry. The other texts it includes are
  already in the public domain (Reina-Valera 1909, Chinese Union Version, KJV with Strong's numbers, ASV,
  Berean Standard Bible, World English Bible, and the Biblia Libre).
- Optional study assistant: the app has an **optional** feature, **turned off by default**, that lets a user
  connect their own Anthropic (Claude) API key to ask study questions and generate reading plans. It is the
  only part that uses the network, and only when the user chooses to use it. The app sends what the user types in that
  conversation and the reference of the open chapter (for example, "John 3"), **never the Bible text itself**. The
  bundled Scripture database is never uploaded. We can disable this feature for the RVR1960 entirely if you prefer.

**Requested use**
- Portion: the complete Old and New Testaments (100 %), including section headings and paragraph/poetry
  formatting if available.
- Medium: the text is stored in the application's **local database, bundled inside the app, and shown on
  screen offline**. Users can copy individual verses or passages with their reference; there is **no feature to
  export the whole text**.
- Preferred delivery format for the text: USFM, USX, or any structured format you provide.

**Distribution and income**
- Price: free of charge. No advertising, in-app purchases, subscriptions, or donation requests.
- Current distribution: free public download from GitHub, which we also share with the members of our church. It is not
  sold and is not on the Mac App Store.
- Distribution requested for the RVR1960, whichever you are able to license:
  (a) as part of the free public download; or
  (b) in a separate edition given only to the members of our church, with the public download remaining without it.
- Estimated users: approximately [número] in our church in the first year. The public download is new and has no usage
  figures yet.
- Purpose: to help our congregation read and study Scripture in Spanish, Chinese, and English.

**Copyright and trademark notices we will display**
- On every screen showing RVR1960 text: «Citas bíblicas tomadas de la Reina-Valera 1960.»
- On the About/Credits screen and on the download page: «El texto bíblico ha sido tomado de la versión
  Reina-Valera © 1960 Sociedades Bíblicas en América Latina; © renovado 1988 Sociedades Bíblicas Unidas.
  Utilizado con permiso.»
- «Reina-Valera 1960® es una marca registrada de Sociedades Bíblicas Unidas, y se puede usar solamente bajo
  licencia.»

We are glad to follow any other wording, placement, or technical requirement you specify.

Could you please let us know:
1. whether this use can be licensed, for distribution (a) or (b) above, and under what terms and fees (if any) for a
   free, non-commercial app;
2. whether **offline storage** of the text inside the app's local database is permitted, and what text-protection
   measures you require (for example, encrypting the RVR1960 data within the app);
3. whether you can provide the text directly, or whether we should obtain it through API.Bible — and, if so,
   whether API.Bible permits storing the text for fully offline use;
4. whether a separate agreement would be needed if we later publish the app on the Mac App Store or iOS;
5. whether this request may be granted to an individual volunteer, or whether it must be made by our church as
   an organization.

Thank you for your time and for your work making Scripture available.

Kind regards,
[Nombre]
[Iglesia / grupo]
[Email · teléfono]

---

## Notas internas (no enviar)

- **Por qué en inglés:** ABS está en EE. UU. Puede enviarse en español; atienden a Latinoamérica.
- **No lo presentes como comercial si no lo es.** Hoy es gratis y sin tienda. Si eso cambia, el acuerdo es distinto
  (pregunta 4 de la carta).
- **Si solo conceden la opción (b):** hará falta un instalador aparte para la iglesia, que no se suba a GitHub.
- **Implicación de ingeniería:** si conceden la licencia con exigencia de protección, habrá que cifrar la tabla de
  la RVR1960 en `bible.sqlite` (hoy va en claro dentro del `.app`). Es trabajo de la capa `BibliaCore`.
- **Alternativa si rechazan al solicitante personal:** reenviar la solicitud a nombre de la iglesia como
  organización.
