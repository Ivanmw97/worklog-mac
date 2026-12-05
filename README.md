<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/hero-es-dark.svg">
  <img src="docs/images/readme/hero-es-light.svg" width="840" alt="Worklog. Tus horas, propuestas a partir de tus commits.">
</picture>

<p><b>Español</b> &nbsp;·&nbsp; <a href="README.en.md">English</a></p>

<p><a href="#funciones">Funciones</a> &nbsp;·&nbsp; <a href="#privacidad">Privacidad</a> &nbsp;·&nbsp; <a href="#arquitectura">Arquitectura</a> &nbsp;·&nbsp; <a href="#documentación">Documentación</a> &nbsp;·&nbsp; <a href="LICENSE">Licencia</a> &nbsp;·&nbsp; <a href="https://github.com/Ivanmw97/worklog-mac/releases/latest">Versión 0.2.0</a></p>

<br>

<img src="docs/images/borrador.png" width="840" alt="Borrador de horas con el editor abierto">

<img src="docs/images/reuniones.png" width="840" alt="Semana de reuniones con cada una en el color de su proyecto">

</div>

## Funciones

<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/readme/features-es-dark.svg">
  <img src="docs/images/readme/features-es-light.svg" width="840" alt="Funciones de Worklog: borrador automático, revisión, cronómetro, barra de menús, proyectos e informes">
</picture>

</div>

**Nuevo en 0.2.0:** reuniones desde tu calendario, fuentes de actividad opcionales, carpetas raíz con todos sus repos y filtro por día.

Las horas estimadas son un **borrador** que tú revisas. La proforma **no es una factura**.

## Del commit a la proforma

<div align="center">

<img src="docs/images/menu.png" width="32%" alt="Resumen en la barra de menús">&nbsp;&nbsp;<img src="docs/images/informe.png" width="65%" alt="Generador de proformas con vista previa">

<sub>Las horas de la semana desde la barra de menús y la proforma con vista previa.</sub>

<br><br>

<img src="docs/images/ajustes.png" width="640" alt="Ajustes de un proyecto">

<sub>Cada proyecto reúne sus repos y tiene su tarifa y su cliente. Los datos de las capturas son inventados.</sub>

</div>

## Privacidad

Hoy Worklog funciona sin cuenta y tus datos se quedan en tu Mac. Está previsto añadir una cuenta opcional para usarlo también desde la web, el móvil o Windows; sin ella seguirá funcionando igual.

- La app no tiene código de red ni dependencias externas, y no sube tu código.
- Las fuentes de actividad vienen desactivadas y se activan en Ajustes › Estimación. Solo se usan la hora y la carpeta:

| Fuente | Qué abre Worklog |
|---|---|
| Historial de Git | El reflog de tus repos incluidos |
| Guardados de VS Code | El índice del historial local del editor |
| Mensajes a Claude Code | Los archivos de sesión, que contienen la conversación; el texto no se guarda |

- Los calendarios se leen con los permisos de macOS, solo los que marques y sin cambiar nada. El título de un evento se guarda cuando guardas sus horas o respondes de qué proyecto es.
- Si moviste un repo, añade su carpeta anterior en Ajustes › Proyectos.
- Lee los repos con el Git instalado y no hace `fetch`.
- Tus datos se guardan en `~/Library/Application Support/Worklog/`, fuera del repo:

| Archivo | Contenido |
|---|---|
| `entries.json` | Horas guardadas y correcciones |
| `settings.json` | Repos, proyectos, emails y datos de facturación |
| `timer.json` | Cronómetro en marcha |

> Antes de usar repos del trabajo, comprueba que tu empresa lo permite.

## Arquitectura

Las reglas viven en un paquete de Swift, separadas de la interfaz. La app usa un patrón MV con `@Observable`, y el generador de informes tiene su propio ViewModel.

```mermaid
graph TD
    App["App · SwiftUI"] --> Git["WorklogGit · lectura de repos"]
    App --> Sources["WorklogSources · otras fuentes"]
    Sources --> Core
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

## Documentación

- **[Cómo funciona](docs/funcionamiento.md):** proyectos, horas a mano, cronómetro, menú e informes.
- **[Estimación de horas](docs/estimacion.md):** sesiones, márgenes, qué se lee, correcciones y avisos.
- **[Cambios](CHANGELOG.md):** qué incluye cada versión.
- **[Ramas y versiones](docs/versiones.md):** cómo se trabaja en `develop` y se publica en `main`.

## Estado

Worklog es un nombre provisional. Hoy la app es para macOS y lee los repos Git de tu equipo. No usa sandbox y no está en la Mac App Store.

Posibles siguientes pasos:

- [Abrir al iniciar sesión](https://github.com/Ivanmw97/worklog-mac/issues/1)
- [Aviso si el cronómetro sigue contando tras dormir el Mac](https://github.com/Ivanmw97/worklog-mac/issues/2)
- [Diseño de PDF «Resumen»](https://github.com/Ivanmw97/worklog-mac/issues/3)
- Cuenta opcional para sincronizar con la web, el móvil y Windows
- Conexión con GitHub y Figma
- [App para iPhone](https://github.com/Ivanmw97/worklog-mac/issues/5)
- [Android y Windows](https://github.com/Ivanmw97/worklog-mac/issues/6)

La app no está firmada con un certificado de Apple ni notarizada: para repartirla ya compilada sin avisos de macOS haría falta una cuenta de pago del Apple Developer Program.

## Licencia

Copyright © 2026 **Ivan Mendez Westlund** y **Modulum Studio**. Todos los derechos reservados.

El código es público para consultarlo, pero no es de código abierto: usarlo, copiarlo o distribuirlo requiere permiso por escrito. Las condiciones están en [LICENSE](LICENSE).
