# Ramas y versiones

| Rama | Contenido |
|---|---|
| `main` | Solo lo publicado. Cada versión tiene su etiqueta `vX.Y.Z`. |
| `develop` | El trabajo de la siguiente versión. |
| `feature/…` | Un cambio concreto. Sale de `develop` y vuelve a `develop`. |

Los commits siguen el formato `#ticket tipo(ámbito): mensaje`. En los ejemplos, cambia `#NN` por el número que toque.

## Durante el desarrollo

```sh
git switch develop && git pull
git switch -c feature/1-abrir-al-iniciar
```

Cada cambio que se note al usar la app se anota en `CHANGELOG.md`, bajo `[Sin publicar]`.

```sh
git switch develop
git merge --no-ff feature/1-abrir-al-iniciar -m "#NN chore(merge): integrar abrir al iniciar sesión"
git push
```

## Publicar una versión

El número sigue el formato `MAYOR.MENOR.PARCHE`: parche para arreglos, menor para funciones nuevas y mayor para cambios grandes o incompatibles.

1. Prepara la versión en `develop`. `make version` actualiza la versión y el número de compilación en Xcode, fecha la sección del `CHANGELOG.md` y cambia el enlace de los README.

   ```sh
   git switch develop && git pull &&
   make version V=0.2.0 && make format-check && make test &&
   git add App/Worklog.xcodeproj/project.pbxproj CHANGELOG.md README.md README.en.md &&
   git commit -m "#NN chore(release): preparar la versión 0.2.0" &&
   git push
   ```

2. Pásala a `main` y etiquétala.

   ```sh
   git switch main && git pull &&
   git merge --no-ff develop -m "#NN chore(release): publicar la versión 0.2.0" &&
   git tag -a v0.2.0 -m "Worklog 0.2.0" &&
   git push origin main v0.2.0
   ```

3. Devuelve a `develop` el commit de la unión.

   ```sh
   git switch develop && git merge --ff-only main && git push
   ```

4. En GitHub, crea la release a partir de la etiqueta y copia su sección del `CHANGELOG.md`.

## Arreglo urgente

Si hay que corregir lo publicado sin sacar todavía lo que está en `develop`:

1. Crea `hotfix/…` desde `main`, haz el arreglo y anótalo bajo `[Sin publicar]`.
2. En esa rama, ejecuta `make version` subiendo el parche y haz el commit.
3. Únela a `main` con `git merge --no-ff`, etiqueta y sube.
4. Une `main` a `develop` y resuelve los conflictos si aparecen, normalmente en `CHANGELOG.md`.
