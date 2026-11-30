#!/usr/bin/env python3
"""Crea repos y datos inventados para probar la app y hacer capturas."""

import json
import os
import shutil
import subprocess
import sys
import uuid
from datetime import datetime, timedelta
from pathlib import Path

EMAIL = "demo@example.com"

# (días atrás, hora, minuto, repo, mensaje)
COMMITS = [
    (16, 17, 5, "aurora-web", "feat(login): pantalla de acceso"),
    (16, 18, 10, "aurora-web", "fix(login): validar el email"),
    (13, 10, 40, "aurora-api", "feat(auth): crear sesiones"),
    (13, 11, 55, "aurora-api", "test(auth): cubrir sesiones caducadas"),
    (9, 18, 20, "nimbus-ios", "feat(mapa): mostrar rutas"),
    (9, 19, 45, "nimbus-ios", "feat(mapa): centrar en la ruta elegida"),
    (7, 9, 50, "aurora-web", "feat(panel): resumen semanal"),
    (7, 11, 15, "aurora-api", "feat(panel): datos del resumen"),
    (7, 12, 30, "aurora-web", "style(panel): ajustar tarjetas"),
    (4, 16, 35, "nimbus-ios", "fix(mapa): evitar parpadeo al girar"),
    (3, 10, 20, "aurora-api", "refactor(auth): separar permisos"),
    (3, 11, 40, "aurora-api", "docs(auth): explicar los roles"),
    (2, 17, 15, "aurora-web", "feat(informes): exportar a CSV"),
    (2, 18, 50, "aurora-web", "fix(informes): fechas del último día"),
    (1, 9, 30, "nimbus-ios", "feat(ajustes): modo sin conexión"),
    (1, 10, 55, "nimbus-ios", "test(ajustes): cubrir el modo sin conexión"),
    (0, 8, 45, "aurora-web", "feat(perfil): cambiar la foto"),
    (0, 9, 35, "aurora-web", "fix(perfil): recortar la imagen"),
]

# (días atrás, hora, minutos de duración, proyecto o repo, actividad, nota)
MANUAL = [
    (8, 12, 60, "Aurora", "Reunión", "Revisión del alcance con el cliente"),
    (5, 17, 90, "nimbus-ios", "Investigación", "Comparar librerías de mapas"),
    (1, 16, 75, "Aurora", "Diseño", "Boceto del perfil de usuario"),
    (14, 12, 45, "Aurora", "Reunión", "Planificación de la quincena"),
    (6, 16, 120, "Aurora", "Pruebas", "Repaso del panel semanal"),
    (4, 9, 60, "Aurora", "Documentación", "Guía de acceso y permisos"),
    (1, 12, 90, "Aurora", "Desarrollo", "Ajustes tras la revisión"),
]


def moment(now, days_ago, hour, minute=0):
    day = now - timedelta(days=days_ago)
    return day.replace(hour=hour, minute=minute, second=0, microsecond=0)


def git(repo, *arguments, date=None):
    environment = dict(os.environ, GIT_CONFIG_GLOBAL=os.devnull, GIT_CONFIG_NOSYSTEM="1")
    if date:
        stamp = f"{int(date.timestamp())} +0000"
        environment.update(GIT_AUTHOR_DATE=stamp, GIT_COMMITTER_DATE=stamp)
    identity = ["-c", "user.name=Demo", "-c", f"user.email={EMAIL}"]
    subprocess.run(["git", "-C", str(repo), *identity, *arguments], check=True, env=environment)


def main():
    if len(sys.argv) != 2:
        sys.exit("Uso: demo.py <carpeta>")

    root = Path(sys.argv[1]).resolve()
    marker = root / ".worklog-demo"
    # Solo se borra una carpeta que haya creado este mismo script.
    if root.exists():
        if not marker.exists():
            sys.exit(f"{root} ya existe y no es una demo; no la toco.")
        shutil.rmtree(root)
    root.mkdir(parents=True)
    marker.touch()

    now = datetime.now()
    repos = {name: root / "repos" / name for name in sorted({c[3] for c in COMMITS})}
    for path in repos.values():
        path.mkdir(parents=True)
        git(path, "init", "--quiet")

    for index, (days_ago, hour, minute, name, subject) in enumerate(
        sorted(COMMITS, key=lambda c: (-c[0], c[1], c[2]))
    ):
        date = moment(now, days_ago, hour, minute)
        if date > now:
            continue
        (repos[name] / f"cambio-{index}.txt").write_text(f"{subject}\n")
        git(repos[name], "add", ".")
        git(repos[name], "commit", "--quiet", "--no-gpg-sign", "--no-verify", "-m", subject, date=date)

    project_id = str(uuid.uuid4()).upper()
    project_key = f"project:{project_id}"
    keys = {"Aurora": project_key, "nimbus-ios": str(repos["nimbus-ios"])}

    settings = {
        "projects": [{"id": project_id, "name": "Aurora"}],
        "repositories": [
            dict(
                {"path": str(path), "isIncluded": True},
                **({"projectID": project_id} if name.startswith("aurora") else {}),
            )
            for name, path in repos.items()
        ],
        "emails": [EMAIL],
        "maximumGapMinutes": 120,
        "leadMinutes": 30,
        "hasCompletedSetup": True,
        "billing": {
            "defaultRate": 35,
            "currency": "EUR",
            "language": "spanish",
            "taxName": "IGIC",
            "taxPercent": 7,
            "issuer": "Estudio de ejemplo\nCalle Inventada 1\nhola@example.com",
            "rows": {project_key: {"client": "Cliente de ejemplo S.L."}},
        },
    }

    entries = []
    for days_ago, hour, minutes, project, activity, note in MANUAL:
        start = moment(now, days_ago, hour)
        entries.append({
            "id": str(uuid.uuid4()).upper(),
            "project": keys[project],
            "start": start.timestamp(),
            "end": (start + timedelta(minutes=minutes)).timestamp(),
            "activity": activity,
            "note": note,
            "commitKeys": [],
            "isHidden": False,
            "isUntouched": False,
            "modifiedAt": now.timestamp(),
        })

    data = root / "data"
    data.mkdir()
    for name, document in [
        ("settings.json", {"version": 1, "settings": settings}),
        ("entries.json", {"version": 1, "entries": entries}),
    ]:
        (data / name).write_text(json.dumps(document, indent=2, ensure_ascii=False) + "\n")

    print(f"Demo creada en {root}")


if __name__ == "__main__":
    main()
