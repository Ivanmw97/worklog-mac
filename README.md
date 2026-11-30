<div align="center">

<img src="App/Worklog/Assets.xcassets/AppIcon.appiconset/icon_256x256@1x.png" width="128" alt="Icono de Worklog">

# Worklog

**Tus horas, propuestas a partir de tus commits. Tú las revisas.**

App nativa para macOS · *nombre provisional*

**Español** · [English](README.en.md)

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)
[![Licencia propietaria](https://img.shields.io/badge/licencia-propietaria-8A2BE2)](LICENSE)

[Capturas](#-capturas) · [Qué hace](#-qué-hace) · [Puesta en marcha](#-puesta-en-marcha) · [Arquitectura](#-arquitectura) · [Documentación](#-documentación)

</div>

---

## 📸 Capturas

<div align="center">

<img src="docs/images/borrador.png" width="900" alt="Borrador de horas con el editor abierto">

<br><br>

<img src="docs/images/menu.png" width="300" alt="Resumen en la barra de menús">

<br><br>

<img src="docs/images/informe.png" width="800" alt="Generador de proformas con vista previa">

<br><br>

<img src="docs/images/ajustes.png" width="600" alt="Ajustes de un proyecto">

<br>

<sub>Datos inventados: son los de <code>make demo</code>.</sub>

</div>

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

### Desde la terminal

| Orden | Qué hace |
|---|---|
| `make run` | Compila y abre la app |
| `make demo` | La abre con repos y datos inventados, sin tocar los tuyos |
| `make test` | Pruebas del paquete y de la app |
| `make install` | Compila en modo Release y la copia en Aplicaciones |
| `make format` | Formatea el código con `swift format` |
| `make screenshots` | Genera las capturas de `docs/images/` con los datos de la demo |

`make` sin nada más muestra todas las órdenes.

<details>
<summary><b>Herramienta de terminal</b></summary>

```sh
swift run --package-path WorklogKit worklog-cli --email tu@email.com ruta/al/repo
```

Sin `--email` lista los autores de los repos y cuántos commits tiene cada uno.
Con `--email` muestra las sesiones estimadas; con `--commits`, la lista de commits.

</details>

La variable `WORKLOG_DATA_DIR` cambia la carpeta donde la app guarda sus datos. La usan la demo y las pruebas.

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
App/WorklogTests/ Pruebas de AppModel y del generador de informes

WorklogKit/Sources/
├── WorklogCore/  Models · Estimation · Reports · Persistence (solo Foundation)
├── WorklogGit/   Lectura de Git
└── worklog-cli/  Herramienta de terminal
```

## 📚 Documentación

- **[Cómo funciona](docs/funcionamiento.md):** proyectos, horas a mano, cronómetro, menú e informes.
- **[Estimación de horas](docs/estimacion.md):** sesiones, márgenes, qué se lee, correcciones y avisos.
- **[Cambios](CHANGELOG.md):** qué incluye cada versión.

## 🗺️ Estado

La primera versión es **solo para macOS**, con Git local. No usa sandbox y no está en la Mac App Store.

Posibles siguientes pasos:

- [ ] [Abrir al iniciar sesión](https://github.com/Ivanmw97/worklog-mac/issues/1)
- [ ] [Aviso si el cronómetro sigue contando tras dormir el Mac](https://github.com/Ivanmw97/worklog-mac/issues/2)
- [ ] [Diseño de PDF «Resumen»](https://github.com/Ivanmw97/worklog-mac/issues/3)
- [ ] [Calendario como segunda fuente de horas](https://github.com/Ivanmw97/worklog-mac/issues/4)
- [ ] [App para iPhone sincronizada con iCloud](https://github.com/Ivanmw97/worklog-mac/issues/5)
- [ ] [Android y Windows](https://github.com/Ivanmw97/worklog-mac/issues/6)

La app no está firmada con un certificado de Apple ni notarizada: para repartirla ya compilada sin avisos de macOS haría falta una cuenta de pago del Apple Developer Program.

## ⚖️ Licencia

Copyright © 2026 **Ivan Mendez Westlund** y **Modulum Studio**. Todos los derechos reservados.

El código es público para consultarlo, pero no es de código abierto: usarlo, copiarlo o distribuirlo requiere permiso por escrito. Las condiciones están en [LICENSE](LICENSE).
