#!/usr/bin/env python3
"""Cuenta las marcas de actividad disponibles. Solo muestra recuentos y fechas, y no escribe nada."""
import json
import re
import subprocess
import sys
from collections import Counter
from datetime import datetime
from pathlib import Path
from urllib.parse import unquote, urlparse

HOME = Path.home()
SUPPORT = HOME / "Library/Application Support"


def report(name, stamps, note=""):
    if not stamps:
        print(f"{name:<34} sin marcas {note}")
        return
    days = {datetime.fromtimestamp(s).date() for s in stamps}
    first, last = min(days), max(days)
    print(f"{name:<34} {len(stamps):>7} marcas  {len(days):>4} días  {first} a {last} {note}")


def included_repos():
    try:
        data = json.loads((SUPPORT / "Worklog/settings.json").read_text())
        return [r["path"] for r in data["settings"]["repositories"] if r.get("isIncluded", True)]
    except (OSError, KeyError, ValueError):
        return []


def reflog():
    stamps = []
    for repo in included_repos():
        result = subprocess.run(
            ["/usr/bin/git", "-C", repo, "reflog", "--date=unix", "--format=%gd%x09%gs"],
            capture_output=True, text=True, errors="replace")
        for line in result.stdout.splitlines():
            selector, _, action = line.partition("\t")
            match = re.search(r"\{(\d+)\}", selector)
            if match and not action.startswith(("clone", "fetch", "pull", "commit:", "commit (initial)", "commit (merge)")):
                stamps.append(int(match.group(1)))
    return stamps


def editor_history(folder):
    stamps = []
    for index in (SUPPORT / folder / "User/History").glob("*/entries.json"):
        try:
            stamps += [e["timestamp"] / 1000 for e in json.loads(index.read_text())["entries"]]
        except (OSError, KeyError, ValueError, TypeError):
            continue
    return stamps


def assistant_sessions():
    prompts, activity = [], []
    for log in (HOME / ".claude/projects").glob("**/*.jsonl"):
        try:
            with log.open(errors="replace") as lines:
                for line in lines:
                    try:
                        item = json.loads(line)
                        stamp = datetime.fromisoformat(item["timestamp"].replace("Z", "+00:00")).timestamp()
                    except (KeyError, ValueError, TypeError, AttributeError):
                        continue
                    activity.append(stamp)
                    content = (item.get("message") or {}).get("content")
                    # Los resultados de herramientas también llegan como «user» y no son de la persona.
                    if item.get("type") == "user" and isinstance(content, str) and not item.get("isMeta"):
                        prompts.append(stamp)
        except OSError:
            continue
    return prompts, activity


def shell_history():
    try:
        text = (HOME / ".zsh_history").read_text(errors="replace")
    except OSError:
        return []
    return [int(m) for m in re.findall(r"^: (\d{9,}):\d+;", text, re.MULTILINE)]


def modified(pattern, root):
    return [p.stat().st_mtime for p in root.glob(pattern)] if root.exists() else []


def editor_folders():
    paths = []
    for index in (SUPPORT / "Code/User/History").glob("*/entries.json"):
        try:
            data = json.loads(index.read_text())
            paths += [str(Path(unquote(urlparse(data["resource"]).path)).parent)] * len(data["entries"])
        except (OSError, KeyError, ValueError, TypeError):
            continue
    return paths


def assistant_folders():
    paths = []
    for log in (HOME / ".claude/projects").glob("**/*.jsonl"):
        try:
            with log.open(errors="replace") as lines:
                for line in lines:
                    try:
                        item = json.loads(line)
                        content = item["message"]["content"]
                    except (KeyError, ValueError, TypeError):
                        continue
                    if item.get("type") == "user" and isinstance(content, str) and not item.get("isMeta"):
                        paths.append(item.get("cwd") or "sin carpeta")
        except OSError:
            continue
    return paths


def folders():
    repos = included_repos()
    print("Repos incluidos:")
    for repo in repos:
        print(f"    {repo}")
    for name, paths in (("VS Code", editor_folders()), ("Claude Code", assistant_folders())):
        inside = sum(any(p == r or p.startswith(r + "/") for r in repos) for p in paths)
        print(f"\n{name}: {inside} marcas dentro de esos repos, {len(paths) - inside} fuera")
        outside = Counter(p for p in paths if not any(p == r or p.startswith(r + "/") for r in repos))
        for path, count in outside.most_common(8):
            print(f"    {count:>6}  {path.replace(str(HOME), '~')}")


def main():
    if "--carpetas" in sys.argv:
        folders()
        return
    print(f"Repos incluidos en Worklog: {len(included_repos())}\n")
    report("reflog", reflog())
    report("Historial local de VS Code", editor_history("Code"))
    prompts, activity = assistant_sessions()
    report("Claude Code, mensajes tuyos", prompts)
    report("Claude Code, toda la actividad", activity)
    report("Terminal (zsh con hora)", shell_history())
    report("Compilaciones de Xcode", modified("*/Logs/Build/*.xcactivitylog", HOME / "Library/Developer/Xcode/DerivedData"))
    studio = list((HOME / "Library/Caches/Google").glob("AndroidStudio*/LocalHistory"))
    print(f"{'Historial local de Android Studio':<34} {'existe, formato binario' if studio else 'no encontrado'}")


if __name__ == "__main__":
    main()
