# worklog-mac

Nombre provisional. App de macOS que propone un borrador de horas a partir de commits locales.

## v1

Solo Mac y Git local: repos agrupados en proyectos, borrador editable y exportación a CSV.
Sin sandbox y fuera de la Mac App Store.

## Estructura

- `WorklogKit/Sources/WorklogCore`: modelos y lógica, solo con Foundation.
- `WorklogKit/Sources/WorklogGit`: lectura de repos con el Git instalado.
- `WorklogKit/Sources/worklog-cli`: herramienta de terminal para probar el paquete.
- `App`: app de barra de menús en SwiftUI. Se abre con `App/Worklog.xcodeproj`.

## Uso

```sh
swift test --package-path WorklogKit
swift run --package-path WorklogKit worklog-cli --email tu@email.com ruta/al/repo
```

Sin `--email` lista los autores de los repos y cuántos commits tiene cada uno.
Con `--email` muestra las sesiones estimadas; con `--commits`, la lista de commits.

## Cómo se estiman las horas

- Dos commits separados por 120 minutos o menos forman parte de la misma sesión (`--gap`).
- A cada sesión se le suman 30 minutos antes del primer commit (`--lead`).
- Hay una sola línea de tiempo para todos los repos. El tiempo previo a un commit se asigna a su repo.
- Cada entrada del borrador (el tramo de un repo dentro de una sesión) cuenta en el día en que empieza.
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
- Los solapes se marcan para revisar; no se recortan.
- Se marca «Revisar» cuando hay 3 o más commits en 2 minutos.
