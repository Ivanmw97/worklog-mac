<div align="center">

<img src="App/Worklog/Assets.xcassets/AppIcon.appiconset/icon_256x256@1x.png" width="128" alt="Worklog icon">

# Worklog

**Your hours, suggested from your commits. You review them.**

Native macOS app · *working name*

[Español](README.md) · **English**

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)
[![Proprietary license](https://img.shields.io/badge/license-proprietary-8A2BE2)](LICENSE)

</div>

---

> [!NOTE]
> The app's interface is currently in Spanish only. Reports can be exported in Spanish, English, French, Portuguese or Italian.

## 📸 Screenshots

<div align="center">

<img src="docs/images/borrador.png" width="900" alt="Draft of hours with the editor open">

<br><br>

<img src="docs/images/menu.png" width="300" alt="Menu bar summary">

<br><br>

<img src="docs/images/informe.png" width="800" alt="Pro forma builder with preview">

<br><br>

<img src="docs/images/ajustes.png" width="600" alt="Project settings">

<br>

<sub>Made-up data from <code>make demo</code>.</sub>

</div>

## ✨ Features

| | |
|---|---|
| 🔍 **Automatic draft** | Reads your local Git repos and estimates what you worked on and for how long. |
| ✏️ **You decide** | Every estimate can be reviewed, fixed or removed. |
| ⏱️ **Timer and manual entries** | For research, meetings and any work that leaves no commits. |
| 📊 **At a glance** | The menu bar shows today's and this week's hours. |
| 📁 **Projects** | Group several repos into one project. |
| 📄 **Reports and proformas** | PDF in two layouts, with color, logo and several languages, or CSV. |

Estimated hours are a **draft**. A proforma is **not an invoice**.

## 🔒 Your data stays on your Mac

- The app has no networking code and no third-party dependencies, and it does not upload your code.
- It reads repos with the installed Git and never runs `fetch`.
- Data is stored in `~/Library/Application Support/Worklog/`.

> [!IMPORTANT]
> Before using work repositories, check that your employer allows it.

## 🚀 Development

Requires macOS 14 or later, Xcode 16 or later and Git.

| Command | What it does |
|---|---|
| `make run` | Builds and opens the app |
| `make demo` | Opens it with made-up repos and data, leaving yours untouched |
| `make test` | Runs the package and app tests |
| `make install` | Builds in Release mode and copies the app to Applications |
| `make format` | Formats the code with `swift format` |
| `make screenshots` | Generates the images in `docs/images/` from the demo data |

## 🧱 Architecture

The rules live in a Swift package, separate from the UI. The app follows an MV pattern with `@Observable`, and the report builder has its own view model.

```mermaid
graph TD
    App["App · SwiftUI"] --> Git["WorklogGit · reads repos"]
    App --> Core["WorklogCore · rules and data"]
    CLI["worklog-cli"] --> Git
    CLI --> Core
    Git --> Core
```

More details, in Spanish: [how it works](docs/funcionamiento.md), [how hours are estimated](docs/estimacion.md) and the [changelog](CHANGELOG.md).

## ⚖️ License

Copyright © 2026 **Ivan Mendez Westlund** and **Modulum Studio**. All rights reserved.

The source code is public so it can be read, but this is not open source: using, copying or distributing it requires written permission. See [LICENSE](LICENSE).
