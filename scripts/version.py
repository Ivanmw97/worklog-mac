#!/usr/bin/env python3
"""Sube la versión en el proyecto de Xcode, el CHANGELOG y los README."""

import datetime
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PROJECT = ROOT / "App/Worklog.xcodeproj/project.pbxproj"
CHANGELOG = ROOT / "CHANGELOG.md"
READMES = {"README.md": "Versión", "README.en.md": "Version"}
UNRELEASED = "## [Sin publicar]"
TAG_URL = "https://github.com/Ivanmw97/worklog-mac/releases/tag/v"


def numbers(version):
    return tuple(int(part) for part in version.split("."))


def bumped_project(text, version):
    current = re.search(r"MARKETING_VERSION = ([\d.]+);", text).group(1)
    if numbers(version) <= numbers(current):
        sys.exit(f"La versión {version} no es posterior a la actual ({current}).")
    text = re.sub(r"MARKETING_VERSION = [\d.]+;", f"MARKETING_VERSION = {version};", text)
    return re.sub(
        r"CURRENT_PROJECT_VERSION = (\d+);",
        lambda match: f"CURRENT_PROJECT_VERSION = {int(match.group(1)) + 1};",
        text,
    )


def bumped_changelog(text, version, today):
    section = re.search(rf"^{re.escape(UNRELEASED)}\n(.*?)(?=^## \[|^\[)", text, re.M | re.S)
    if not section or not re.search(r"^- ", section.group(1), re.M):
        sys.exit(f"Anota los cambios en «{UNRELEASED}» de CHANGELOG.md antes de subir la versión.")
    text = text.replace(UNRELEASED, f"{UNRELEASED}\n\n## [{version}] - {today}", 1)
    link = f"[{version}]: {TAG_URL}{version}\n"
    return re.sub(r"^(?=\[\d)", lambda _: link, text, count=1, flags=re.M)


def bumped_readme(text, label, version):
    text, count = re.subn(rf">{label} [\d.]+</a>", f">{label} {version}</a>", text)
    if count != 1:
        sys.exit(f"No encuentro el enlace «{label} X.Y.Z» en un README.")
    return text


def main():
    if len(sys.argv) != 2 or not re.fullmatch(r"\d+\.\d+\.\d+", sys.argv[1]):
        sys.exit("Uso: make version V=0.2.0")
    version = sys.argv[1]
    today = datetime.date.today().isoformat()

    # Se prepara todo antes de escribir para no dejar la versión a medias si algo falla.
    changes = {
        PROJECT: bumped_project(PROJECT.read_text(encoding="utf-8"), version),
        CHANGELOG: bumped_changelog(CHANGELOG.read_text(encoding="utf-8"), version, today),
    }
    for name, label in READMES.items():
        path = ROOT / name
        changes[path] = bumped_readme(path.read_text(encoding="utf-8"), label, version)
    for path, text in changes.items():
        path.write_text(text, encoding="utf-8")

    print(f"Versión {version} preparada. Revisa los cambios con git diff.")


if __name__ == "__main__":
    main()
