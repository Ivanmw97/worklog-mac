<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/hero-en-dark.svg">
  <img src="docs/images/readme/hero-en-light.svg" width="840" alt="Worklog. Your hours, suggested from your commits.">
</picture>

<p><a href="README.md">Español</a> &nbsp;·&nbsp; <b>English</b></p>

<p><a href="#features">Features</a> &nbsp;·&nbsp; <a href="#privacy">Privacy</a> &nbsp;·&nbsp; <a href="#architecture">Architecture</a> &nbsp;·&nbsp; <a href="LICENSE">License</a> &nbsp;·&nbsp; <a href="https://github.com/Ivanmw97/worklog-mac/releases/latest">Version 0.2.0</a></p>

<br>

<img src="docs/images/borrador.png" width="840" alt="Draft of hours with the editor open">

<img src="docs/images/reuniones.png" width="840" alt="Week of meetings, each one in its project color">

</div>

The app's interface is currently in Spanish only. Reports can be exported in Spanish, English, French, Portuguese or Italian.

## Features

<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/features-en-dark.svg">
  <img src="docs/images/readme/features-en-light.svg" width="840" alt="Worklog features: automatic draft, review, timer, menu bar, projects and reports">
</picture>

</div>

**New in 0.2.0:** meetings from your calendar, optional activity sources, root folders with all their repos, and a day filter.

Estimated hours are a **draft** that you review. A pro forma is **not an invoice**.

## From commit to pro forma

<div align="center">

<img src="docs/images/menu.png" width="32%" alt="Menu bar summary">&nbsp;&nbsp;<img src="docs/images/informe.png" width="65%" alt="Pro forma builder with preview">

<sub>This week’s hours in the menu bar, and the pro forma with its preview.</sub>

<br><br>

<img src="docs/images/ajustes.png" width="640" alt="Project settings">

<sub>Each project groups its repos and has its own rate and client. All data in the screenshots is made up.</sub>

</div>

## Privacy

Today Worklog works without an account and your data stays on your Mac. An optional account is planned to also use it from the web, mobile or Windows; without it everything keeps working the same.

- The app has no networking code and no third-party dependencies, and it does not upload your code.
- Activity sources are off by default and enabled in Settings (Ajustes › Estimación). Only time and folder are used:

| Source | What Worklog opens |
|---|---|
| Git history | The reflog of your included repos |
| VS Code saves | The index of the editor's local history |
| Claude Code messages | Session files, which contain the conversation; the text is not stored |

- Calendars are read with macOS permission, only the ones you select, and are never modified. An event title is stored when you save its hours or answer which project it belongs to.
- If you moved a repo, add its previous folder in Ajustes › Proyectos.
- It reads repos with the installed Git and never runs `fetch`.
- Data is stored in `~/Library/Application Support/Worklog/`.

> Before using work repositories, check that your employer allows it.

## Architecture

The rules live in a Swift package, separate from the UI. The app follows an MV pattern with `@Observable`, and the report builder has its own view model.

```mermaid
graph TD
    App["App · SwiftUI"] --> Git["WorklogGit · reads repos"]
    App --> Sources["WorklogSources · other sources"]
    Sources --> Core
    App --> Core["WorklogCore · rules and data"]
    CLI["worklog-cli"] --> Git
    CLI --> Core
    Git --> Core
```

More details, in Spanish: [how it works](docs/funcionamiento.md), [how hours are estimated](docs/estimacion.md) and the [changelog](CHANGELOG.md).

## License

Copyright © 2026 **Ivan Mendez Westlund** and **Modulum Studio**. All rights reserved.

The source code is public so it can be read, but this is not open source: using, copying or distributing it requires written permission. See [LICENSE](LICENSE).
