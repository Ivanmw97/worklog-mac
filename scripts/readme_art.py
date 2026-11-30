#!/usr/bin/env python3
"""Genera la cabecera y las tarjetas SVG de los README."""

import base64
from pathlib import Path
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "docs/images/readme"
ICON = ROOT / "App/Worklog/Assets.xcassets/AppIcon.appiconset/icon_256x256@1x.png"

SANS = "-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Segoe UI', Helvetica, Arial, sans-serif"
MONO = "ui-monospace, 'SF Mono', Menlo, Consolas, monospace"
ACCENT = "#0A84FF"
THEMES = {
    "dark": {"card": "#141416", "border": "#26262A", "text": "#F5F5F7", "muted": "#8E8E93"},
    "light": {"card": "#F9F9FB", "border": "#E2E2E7", "text": "#1D1D1F", "muted": "#6E6E73"},
}

ICONS = {
    "branch": '<circle cx="6" cy="5" r="2.5"/><circle cx="6" cy="19" r="2.5"/><circle cx="18" cy="7" r="2.5"/><path d="M6 7.500v9M18 9.500c0 5-6 4-11 7"/>',
    "sliders": '<path d="M3 6h9M17 6h4M3 12h3M11 12h10M3 18h11M19 18h2"/><circle cx="14.500" cy="6" r="2.5"/><circle cx="8.500" cy="12" r="2.5"/><circle cx="16.500" cy="18" r="2.5"/>',
    "timer": '<circle cx="12" cy="13.500" r="8"/><path d="M12 9.500v4l2.500 2M9.500 2.500h5M12 2.500v3"/>',
    "menu": '<rect x="3" y="4" width="18" height="16" rx="2.5"/><path d="M3 9h18M8 16.500v-2.500M12 16.500v-4.500M16 16.500v-3.500"/>',
    "folder": '<path d="M3 7a2 2 0 0 1 2-2h4l2 2.500h8a2 2 0 0 1 2 2V17a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',
    "document": '<path d="M7 3h7l5 5v11a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2zM14 3v5h5M8.500 13h7M8.500 16.500h7"/>',
}

TEXTS = {
    "es": {
        "title": ["Tus horas, propuestas a partir", "de tus commits."],
        "subtitle": "Revisa el borrador y genera informes o proformas en PDF y CSV.",
        "meta": "macOS 14+  ·  Swift 6  ·  SwiftUI  ·  Sin código de red",
        "cards": [
            ("branch", "Borrador automático", ["Lee tus repos Git locales y estima en qué", "has trabajado y cuánto tiempo."]),
            ("sliders", "Tú tienes la última palabra", ["Cada estimación se puede revisar,", "corregir o borrar."]),
            ("timer", "Cronómetro y horas a mano", ["Para investigación, reuniones y trabajo", "que no deja commits."]),
            ("menu", "En la barra de menús", ["Las horas de hoy y de la semana,", "siempre a la vista."]),
            ("folder", "Proyectos", ["Agrupa varios repos en un mismo", "proyecto, con su tarifa y su cliente."]),
            ("document", "Informes y proformas", ["PDF en dos diseños, con color, logo", "y cinco idiomas. También CSV."]),
        ],
    },
    "en": {
        "title": ["Your hours, suggested", "from your commits."],
        "subtitle": "Review the draft and create reports or pro formas as PDF and CSV.",
        "meta": "macOS 14+  ·  Swift 6  ·  SwiftUI  ·  No networking code",
        "cards": [
            ("branch", "Automatic draft", ["Reads your local Git repos and estimates", "what you worked on and for how long."]),
            ("sliders", "You have the final say", ["Every estimate can be reviewed,", "fixed or removed."]),
            ("timer", "Timer and manual hours", ["For research, meetings and work", "that leaves no commits."]),
            ("menu", "In the menu bar", ["Today’s and this week’s hours,", "always in sight."]),
            ("folder", "Projects", ["Group several repos into one project,", "with its own rate and client."]),
            ("document", "Reports and pro formas", ["PDF in two designs, with colour, logo", "and five languages. CSV too."]),
        ],
    },
}


def text(x, y, value, size, colour, weight=400, family=SANS, extra=""):
    return (f'<text x="{x}" y="{y}" font-family="{family}" font-size="{size}" '
            f'font-weight="{weight}" fill="{colour}" {extra}>{escape(value)}</text>')


def frame(x, y, width, height, radius, theme):
    return (f'<rect x="{x + 0.5}" y="{y + 0.5}" width="{width - 1}" height="{height - 1}" '
            f'rx="{radius}" fill="{theme["card"]}" stroke="{theme["border"]}"/>')


def document(width, height, label, parts):
    body = "\n".join(parts)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
            f'viewBox="0 0 {width} {height}" role="img" aria-label="{escape(label)}">\n{body}\n</svg>\n')


def hero(copy, theme):
    icon = base64.b64encode(ICON.read_bytes()).decode()
    parts = [
        frame(0, 0, 840, 280, 16, theme),
        f'<image x="44" y="32" width="48" height="48" href="data:image/png;base64,{icon}"/>',
        text(102, 63, "Worklog", 20, theme["text"], 600),
    ]
    for index, line in enumerate(copy["title"]):
        parts.append(text(48, 132 + index * 40, line, 32, theme["text"], 600, extra='letter-spacing="-0.6"'))
    parts += [
        text(48, 210, copy["subtitle"], 16, theme["muted"]),
        f'<rect x="48" y="238" width="24" height="2" rx="1" fill="{ACCENT}"/>',
        text(84, 243, copy["meta"], 12, theme["muted"], family=MONO),
    ]
    return document(840, 280, "Worklog. " + " ".join(copy["title"]), parts)


def features(copy, theme):
    parts = []
    for index, (icon, title, lines) in enumerate(copy["cards"]):
        x, y = (index % 2) * 428, (index // 2) * 164
        parts += [
            frame(x, y, 412, 148, 12, theme),
            f'<g transform="translate({x + 24} {y + 22})" fill="none" stroke="{ACCENT}" stroke-width="1.5" '
            f'stroke-linecap="round" stroke-linejoin="round">{ICONS[icon]}</g>',
            text(x + 24, y + 80, title, 16, theme["text"], 600),
        ]
        parts += [text(x + 24, y + 106 + row * 20, line, 14, theme["muted"]) for row, line in enumerate(lines)]
    label = ". ".join(f"{title}: {' '.join(lines)}" for _, title, lines in copy["cards"])
    return document(840, 476, label, parts)


def main():
    OUTPUT.mkdir(parents=True, exist_ok=True)
    for language, copy in TEXTS.items():
        for name, theme in THEMES.items():
            (OUTPUT / f"hero-{language}-{name}.svg").write_text(hero(copy, theme), encoding="utf-8")
            (OUTPUT / f"features-{language}-{name}.svg").write_text(features(copy, theme), encoding="utf-8")


if __name__ == "__main__":
    main()
