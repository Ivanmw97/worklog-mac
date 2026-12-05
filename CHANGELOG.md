# Cambios

Todos los cambios importantes de Worklog se anotan aquí.

## [Sin publicar]

## [0.2.0] - 2026-12-05

### Corregido

- En Ajustes › Proyectos ya no se repiten ni se mezclan las filas de los repos de un proyecto.
- El cronómetro de la barra de menús muestra los segundos y ya no parece parado al arrancar.

### Añadido

- Fuentes de actividad opcionales (historial de Git, guardados de VS Code y mensajes a Claude Code) para proponer horas mejor, también cuando no hay commits.
- Calendarios del Mac: los eventos de los que elijas se proponen como horas y se pregunta una vez de qué proyecto son.
- Sección «Reuniones», con ejemplos mientras no haya un calendario conectado.
- Filtro por día en las horas; el cronómetro de la ventana pasa a un botón que lo abre aparte.
- Guía «Cómo funciona».
- Añadir carpetas y repos desde la barra lateral, con un botón o arrastrándolos.
- Carpetas raíz: se desglosan sus repos, se pueden juntar en proyectos y se avisa cuando aparecen nuevos.
- Carpetas anteriores por repo, para no perder la actividad al moverlo.
- Explicaciones de qué encuentra cada fuente y cómo se calcula cada estimación.

## [0.1.0] - 2026-11-30

Primera versión, solo para macOS.

### Incluye

- Borrador de horas estimado a partir de los commits de repos Git locales.
- Revisión de cada estimación: corregir, ocultar o volver a lo estimado.
- Horas a mano, tipos de trabajo y cronómetro.
- Proyectos que agrupan varios repos, también ocultos o sin repos.
- Panel en la barra de menús con las horas de hoy y de la semana.
- Informe de horas y proforma en PDF, con dos diseños, color, logo y cinco idiomas.
- Exportación a CSV.
- Datos guardados solo en el Mac, sin código de red.

### Limitaciones conocidas

- La app no está firmada con un certificado de Apple ni notarizada.
- La ventana del informe no vuelve a leer la moneda y el impuesto por defecto hasta que se reabre.
- Las traducciones de los informes no las ha revisado un hablante nativo.

[0.2.0]: https://github.com/Ivanmw97/worklog-mac/releases/tag/v0.2.0
[0.1.0]: https://github.com/Ivanmw97/worklog-mac/releases/tag/v0.1.0
