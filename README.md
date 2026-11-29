# worklog-mac

Nombre provisional. App de macOS que propone un borrador de horas a partir de commits locales.

## v1

Solo Mac y Git local: repos agrupados en proyectos, borrador editable y exportación a CSV.
Sin sandbox y fuera de la Mac App Store.

## Estructura

- `WorklogKit/Sources/WorklogCore`: modelos y lógica, solo con Foundation.
- `WorklogKit/Sources/WorklogGit`: lectura de repos con el Git instalado.
- `WorklogKit/Sources/worklog-cli`: herramienta de terminal para probar el paquete.

## Uso

```sh
swift test --package-path WorklogKit
swift run --package-path WorklogKit worklog-cli --email tu@email.com ruta/al/repo
```

Sin `--email` lista los autores de los repos y cuántos commits tiene cada uno.

## Qué se lee

- Ramas locales, ramas remotas ya descargadas y `HEAD`. No se hace `fetch`.
- Se excluyen los merges y el stash.
- Las copias de un commit (rebase, cherry-pick) cuentan una vez si conservan email, fecha de autor y asunto.
- Un squash no se detecta: si la rama original sigue existiendo, se leen el squash y los originales.
