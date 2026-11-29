# worklog-mac

Nombre provisional. App de macOS que propone un borrador de horas a partir de commits locales.

## v1

Solo Mac y Git local: repos agrupados en proyectos, borrador editable y exportación a CSV.
Sin sandbox y fuera de la Mac App Store.

## Estructura

- `WorklogKit/Sources/WorklogCore`: modelos y lógica, solo con Foundation.
- `WorklogKit/Sources/WorklogGit`: lectura de repos con el Git instalado.
- `WorklogKit/Sources/worklog-cli`: herramienta de terminal para probar el paquete.
- `App`: app en SwiftUI, en el Dock y en la barra de menús. Se abre con `App/Worklog.xcodeproj`.

En `WorklogCore`: `Models`, `Estimation`, `Reports` y `Persistence`.

En `App/Worklog`:

- `App`: arranque y estado central (`AppModel`).
- `Features`: una carpeta por funcionalidad (`Menu`, `Timer`, `Draft`, `Report` con su `PDF`, y `Settings`).
- `Shared`: formatos y piezas que no pertenecen a una sola funcionalidad.

## Uso

```sh
swift test --package-path WorklogKit
swift run --package-path WorklogKit worklog-cli --email tu@email.com ruta/al/repo
```

Sin `--email` lista los autores de los repos y cuántos commits tiene cada uno.
Con `--email` muestra las sesiones estimadas; con `--commits`, la lista de commits.

## Repos y proyectos

- Al elegir una carpeta se buscan los repos que tenga dentro, hasta 6 niveles. No se entra en un repo ya encontrado, en carpetas ocultas ni en dependencias (`node_modules`, `Pods`, `build`…).
- Cada fila de la lista es un proyecto: un repo suelto o varios agrupados. Todas se pueden renombrar y quitar desde la lista («…» o clic derecho). Los nombres solo cambian en la app.
- «Ocultar» conserva las horas y se deshace desde Ajustes. «Borrar con sus horas» olvida la fila y sus repos y descarta sus correcciones; las carpetas y Git no se tocan.
- Varios repos pueden sumar en un mismo proyecto. Las horas guardadas conservan la ruta del repo, así que agrupar y desagrupar no las pierde.
- Un repo excluido no se lee y sus horas guardadas se ocultan hasta volver a incluirlo.
- Al eliminar un proyecto, las horas apuntadas directamente a él pasan a uno de sus repos.
- Los ajustes se guardan en `~/Library/Application Support/Worklog/settings.json`.

## Horas sin commits

- «Añadir horas» sirve para investigación, reuniones y cualquier trabajo que no deja commits.
- Cada entrada admite un tipo de trabajo (de la lista o escrito a mano) y una descripción de varias líneas.
- Se pueden apuntar a un proyecto sin repos, creado desde el mismo formulario.
- «Dar por buena» confirma una estimación sin cambiarla y quita el aviso de commits muy seguidos.

## Informes y proformas

- Primero se elige el proyecto; después, arriba se ajustan el tipo de documento y el periodo (este mes, el anterior u otras fechas). Debajo hay tres pestañas: «Contenido» (solo para ese documento), «Cliente e importes» (con un botón para guardar en el proyecto y otro para los predeterminados) y «Apariencia». Hay vista previa y se guarda en PDF o CSV donde se quiera.
- Hay dos diseños de PDF, «Sencillo» y «Clásico». Cambian el aspecto, no las horas ni los importes, y se recuerda el último elegido. El CSV no cambia.
- En «Apariencia» se elige el color (solo en el diseño Clásico), se muestran u ocultan el logo, la fecha de emisión, la tarifa y el importe de cada línea, y se añade una nota final. Los cambios se guardan al momento en el estilo general o, si se activa, en el propio del proyecto. El CSV no cambia.
- «Informe de horas» no lleva importes. «Proforma» aplica la tarifa y, si se escribe, un porcentaje de impuesto.
- La proforma no es una factura y lo dice en cada página. No tiene numeración ni aplica reglas fiscales de ningún país: el idioma solo cambia textos y formatos.
- Por defecto entran solo las horas revisadas, añadidas a mano o cronometradas, y no se muestran los mensajes de commit.
- La tarifa es la del proyecto o, si no tiene, la general. Se guarda en los ajustes de la app y no en el repo, para no acabar en Git. Cambiarla no modifica los PDF ya guardados.
- Cada línea se redondea al minuto y al céntimo; los totales suman esas líneas.
- Las etiquetas están traducidas sin revisión de un hablante nativo.

## Menú de la barra

- Arriba, el cronómetro; debajo, las horas de hoy y de la semana, por día y por proyecto.
- Los avisos de estimaciones sin revisar y de entradas con avisos abren la más reciente.
- Desde abajo se añaden horas, se abre el generador de PDF o la revisión de horas. Los iconos del pie vuelven a leer los commits, abren Ajustes y cierran la app.

## Cronómetro

- Se elige proyecto (y, si se quiere, tipo y descripción) desde el menú o la ventana de horas. Al parar se guardan como una entrada editable.
- Sigue contando aunque se cierre la app, porque se guarda la hora de inicio en `~/Library/Application Support/Worklog/timer.json`. Tampoco se detiene si el Mac se duerme: conviene revisar las horas si se quedó encendido.
- Los commits del mismo proyecto hechos mientras corre quedan dentro de esas horas y la estimación no vuelve a contar ese rato. Si son de otro proyecto, se marca el solape.
- Si se borran las horas cronometradas, la estimación de sus commits vuelve a aparecer.
- Menos de un minuto no se guarda.
- La lista muestra primero lo más reciente. Al parar desde la ventana, las horas quedan seleccionadas y marcadas como «Recién guardado».

## Cómo se estiman las horas

- Dos commits separados por 120 minutos o menos forman parte de la misma sesión (`--gap`; en la app, en Ajustes).
- A cada sesión se le suman 30 minutos antes del primer commit (`--lead`; en la app, en Ajustes).
- Hay una sola línea de tiempo para todos los repos. El tiempo previo a un commit se asigna a su repo o proyecto.
- Cada entrada del borrador (el tramo de un repo o proyecto dentro de una sesión) cuenta en el día en que empieza.
- Las horas son estimadas: no incluyen trabajo sin commits y se quedan cortas si se hacen muchos commits seguidos al final.

## Qué se lee

- Ramas locales, ramas remotas ya descargadas y `HEAD`. No se hace `fetch`.
- Se excluyen los merges y el stash.
- Las copias de un commit (rebase, cherry-pick) cuentan una vez si conservan email, fecha de autor y asunto.
- Un squash no se detecta: si la rama original sigue existiendo, se leen el squash y los originales.

## Correcciones

- Se guardan en `~/Library/Application Support/Worklog/entries.json`. La estimación no se guarda: se recalcula.
- Una corrección queda ligada a sus commits por email, fecha de autor y asunto, así que sobrevive a un rebase que los conserve. Si cambia el asunto, el commit vuelve a aparecer como nuevo.
- Los commits nuevos de un bloque ya corregido se estiman desde el último commit corregido.
- Los solapes se marcan para revisar. Las horas guardadas nunca se recortan; solo las estimaciones ceden ante el cronómetro del mismo proyecto.

## Avisos «Revisar»

- **Inicio dudoso:** una sesión empieza con 3 commits en 2 minutos o menos, así que el inicio sale solo del margen previo. «Dar por buena» o corregirla quita el aviso.
- **Solape:** dos entradas comparten 1 minuto o más, del mismo proyecto o de distintos. El editor dice con cuál y cuánto. Se quita al corregir las horas o borrar una.
