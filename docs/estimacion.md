# Estimación de horas

[← Volver al README](../README.md)

Las reglas con las que se propone el borrador.

[Cómo se estiman las horas](#cómo-se-estiman-las-horas) · [Qué se lee](#qué-se-lee) · [Correcciones](#correcciones) · [Avisos «Revisar»](#avisos-revisar)

## Cómo se estiman las horas

- Dos commits separados por 120 minutos o menos forman parte de la misma sesión (`--gap`; en la app, en Ajustes).
- A cada sesión se le suman 30 minutos antes del primer commit (`--lead`; en la app, en Ajustes).
- Hay una sola línea de tiempo para todos los repos. El tiempo previo a un commit se asigna a su repo o proyecto.
- Cada entrada del borrador (el tramo de un repo o proyecto dentro de una sesión) cuenta en el día en que empieza.
- Las horas son estimadas: no incluyen trabajo sin commits y se quedan cortas si se hacen muchos commits seguidos al final.

## Fuentes opcionales y calendario

- En Ajustes › Estimación se pueden activar el historial de Git, los guardados de VS Code y los mensajes a Claude Code. Con alguna activa, las marcas separadas por 15 minutos o menos forman un rato de trabajo ([detalle](estimador-v2.md#fusión-implementada)).
- Una reunión del calendario dura lo que el evento y tiene prioridad sobre lo estimado en ese rato.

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

## Medir el error

`EstimationAccuracy` compara cada corrección con lo que se habría estimado para sus mismos commits.

- Error medio y sesgo (estimado menos real) de las entradas cuya duración se cambió, y totales por semana.
- Las que conservan la duración (menos de un minuto de diferencia) se cuentan aparte.
- No entran las horas ocultas, descartadas, cronometradas o sin commits. Si falta algún commit de una corrección, se cuenta como no encontrada.

Para verlo con tus datos, sin modificarlos:

```sh
swift run --package-path WorklogKit worklog-cli --accuracy
```

`worklog-cli --compare` muestra, sin guardar nada, la estimación actual junto a la [fusión de fuentes](estimador-v2.md#fusión-implementada). Si un repo se movió, `--alias carpeta-antigua=repo` recupera su historial.

## Avisos «Revisar»

- **Inicio dudoso:** una sesión empieza con 3 commits en 2 minutos o menos, así que el inicio sale solo del margen previo. «Dar por buena» o corregirla quita el aviso.
- **Solape:** dos entradas comparten 1 minuto o más, del mismo proyecto o de distintos. El editor dice con cuál y cuánto. Se quita al corregir las horas o borrar una.
