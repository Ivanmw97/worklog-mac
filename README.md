<div align="center">

<img src="App/Worklog/Assets.xcassets/AppIcon.appiconset/icon_256x256@1x.png" width="128" alt="Icono de Worklog">

# Worklog

**Tus horas, propuestas a partir de tus commits. Tú las revisas.**

App nativa para macOS · *nombre provisional*

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)

[Qué hace](#-qué-hace) · [Puesta en marcha](#-puesta-en-marcha) · [Arquitectura](#-arquitectura) · [Documentación](#-documentación)

</div>

---

## ✨ Qué hace

| | |
|---|---|
| 🔍 **Borrador automático** | Lee tus repos Git locales y estima en qué has trabajado y cuánto tiempo. |
| ✏️ **Tú decides** | Cada estimación se puede revisar, corregir o borrar. |
| ⏱️ **Cronómetro y horas a mano** | Para investigación, reuniones y trabajo que no deja commits. |
| 📊 **De un vistazo** | La barra de menús muestra las horas de hoy y de la semana. |
| 📁 **Proyectos** | Agrupa varios repos en un mismo proyecto. |
| 📄 **Informes y proformas** | PDF en dos diseños, con color, logo y varios idiomas, o CSV. |

> [!NOTE]
> Las horas estimadas son un **borrador**. La proforma **no es una factura**.

## 🔒 Tus datos se quedan en tu Mac

- La app no tiene código de red ni dependencias externas, y no sube tu código.
- Lee los repos con el Git instalado y no hace `fetch`.
- Tus datos se guardan en `~/Library/Application Support/Worklog/`, fuera del repo:

| Archivo | Contenido |
|---|---|
| `entries.json` | Horas guardadas y correcciones |
| `settings.json` | Repos, proyectos, emails y datos de facturación |
| `timer.json` | Cronómetro en marcha |

> [!IMPORTANT]
> Antes de usar repos del trabajo, comprueba que tu empresa lo permite.

## 🚀 Puesta en marcha

**Necesitas** macOS 14 o posterior, Xcode 16 o posterior y Git.

```sh
git clone https://github.com/Ivanmw97/worklog-mac.git
cd worklog-mac
open App/Worklog.xcodeproj
```

En Xcode, elige el esquema **Worklog** y pulsa <kbd>⌘</kbd> <kbd>R</kbd>. La primera vez, la app te pide tus repos y tus emails.

<details>
<summary><b>Compilar desde la terminal</b></summary>

```sh
xcodebuild -project App/Worklog.xcodeproj -scheme Worklog \
  -destination 'platform=macOS' -derivedDataPath build build
open build/Build/Products/Debug/Worklog.app
```

</details>

<details>
<summary><b>Pruebas y herramienta de terminal</b></summary>

```sh
swift test --package-path WorklogKit
swift run --package-path WorklogKit worklog-cli --email tu@email.com ruta/al/repo
```

Sin `--email` lista los autores de los repos y cuántos commits tiene cada uno.
Con `--email` muestra las sesiones estimadas; con `--commits`, la lista de commits.

Las pruebas cubren el paquete `WorklogKit`; las pantallas de la app todavía no tienen pruebas propias.

</details>

## 🧱 Arquitectura

Las reglas viven en un paquete de Swift, separadas de la interfaz. La app usa un patrón MV con `@Observable`, y el generador de informes tiene su propio ViewModel.

```mermaid
graph TD
    App["App · SwiftUI"] --> Git["WorklogGit · lectura de repos"]
    App --> Core["WorklogCore · reglas y datos"]
    CLI["worklog-cli"] --> Git
    CLI --> Core
    Git --> Core
```

```text
App/Worklog/
├── App/          Arranque y estado central (AppModel)
├── Features/     Menu · Timer · Draft · Report (y PDF) · Settings
└── Shared/       Formatos y piezas comunes

WorklogKit/Sources/
├── WorklogCore/  Models · Estimation · Reports · Persistence (solo Foundation)
├── WorklogGit/   Lectura de Git
└── worklog-cli/  Herramienta de terminal
```

## 📚 Documentación

- **[Cómo funciona](docs/funcionamiento.md):** proyectos, horas a mano, cronómetro, menú e informes.
- **[Estimación de horas](docs/estimacion.md):** sesiones, márgenes, qué se lee, correcciones y avisos.

## 🗺️ Estado

La primera versión es **solo para macOS**, con Git local. No usa sandbox y no está en la Mac App Store.

Posibles siguientes pasos:

- [ ] Abrir al iniciar sesión
- [ ] Aviso si el cronómetro sigue contando tras dormir el Mac
- [ ] Diseño de PDF «Resumen»
- [ ] Calendario como segunda fuente de horas
- [ ] App para iPhone sincronizada con iCloud
- [ ] Android y Windows
