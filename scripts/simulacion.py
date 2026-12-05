#!/usr/bin/env python3
"""Compara estimadores sobre jornadas inventadas en las que se conoce el tiempo trabajado."""
import argparse
import math
import random
import statistics

BURST, TAIL, OBSERVED, PAD = 2, 10, 15, 5
LEAD, JOIN = 30, 90


def lead(lines):
    return min(180, 20 + 25 * math.log2(1 + lines / 50))


def union(spans):
    merged = []
    for start, end in sorted(spans):
        if merged and start <= merged[-1][1]:
            merged[-1][1] = max(merged[-1][1], end)
        else:
            merged.append([start, end])
    return merged


def total(spans):
    return sum(end - start for start, end in union(spans))


def bursts(commits):
    grouped = []
    for at, lines in sorted(commits):
        if grouped and at - grouped[-1][1] <= BURST:
            grouped[-1][1] = at
            grouped[-1][2] += lines
        else:
            grouped.append([at, at, lines])
    return grouped


def v1(commits, signals):
    spans, previous = [], None
    for at, _ in sorted(commits):
        if previous is not None and at - previous <= 120:
            spans.append((previous, at))
        else:
            spans.append((max(at - 30, previous if previous is not None else at - 30), at))
        previous = at
    return total(spans)


def v2(commits, signals):
    spans, previous = [], None
    for first, last, lines in bursts(commits):
        margin = lead(lines)
        if previous is not None and first - previous <= max(90, margin + TAIL):
            spans.append((previous, last))
        else:
            spans.append((first - margin, last))
        spans.append((last, last + TAIL))
        previous = last
    return total(spans)


def fusion(commits, signals):
    points = sorted([at for at, _ in commits] + signals)
    if not points:
        return 0
    segments = [[points[0], points[0]]]
    for point in points[1:]:
        if point - segments[-1][1] <= OBSERVED:
            segments[-1][1] = point
        else:
            segments.append([point, point])
    spans, previous = [], -math.inf
    for start, end in segments:
        if any(start <= s <= end for s in signals):
            begin = max(start - PAD, previous)
        elif start - (previous - PAD) <= JOIN:
            begin = previous
        else:
            begin = max(start - LEAD, previous)
        previous = end + PAD
        spans.append((begin, previous))
    return total(spans)


PROFILES = {
    # minutos entre commits, líneas por minuto, minutos entre guardados, sesiones con commit final
    "commits frecuentes": (30, 4, 4, 0.95),
    "pocos commits grandes": (150, 4, 5, 0.85),
    "con asistente de IA": (20, 20, 8, 0.9),
    "investigación": (240, 1, 12, 0.35),
}


def day(rng, profile, coverage):
    every, speed, save_every, closes = PROFILES[profile]
    commits, signals, worked, clock = [], [], 0.0, 9 * 60.0
    editor = rng.random() < coverage
    for _ in range(rng.randint(1, 3)):
        length = rng.uniform(30, 200)
        start, end = clock, clock + length
        worked += length
        if editor:
            at = start + rng.expovariate(1 / save_every)
            while at < end:
                # Pausas dentro del trabajo en las que no se guarda nada: leer, pensar, probar.
                at_next = at + rng.expovariate(1 / save_every) + (rng.uniform(15, 45) if rng.random() < 0.05 else 0)
                signals.append(at)
                at = at_next
        previous, at = start, start + rng.expovariate(1 / every)
        while at < end:
            commits.append((at, int((at - previous) * speed * rng.lognormvariate(0, 0.8))))
            previous, at = at, at + rng.expovariate(1 / every)
        if rng.random() < closes:
            at = end - rng.uniform(0, 15)
            if at > previous:
                commits.append((at, int((at - previous) * speed * rng.lognormvariate(0, 0.8))))
        clock = end + rng.uniform(20, 180)
    return commits, signals, worked


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--days", type=int, default=5000)
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--coverage", type=float, default=0.8, help="fracción de días con historial del editor")
    options = parser.parse_args()

    print(f"{options.days} jornadas por perfil, semilla {options.seed}, editor en el {options.coverage:.0%}\n")
    print(f"{'perfil':<24}{'estimador':<10}{'sesgo':>8}{'error medio':>13}{'días inflados >15%':>21}")
    for profile in PROFILES:
        rng = random.Random(f"{options.seed}-{profile}")
        days = [day(rng, profile, options.coverage) for _ in range(options.days)]
        for name, estimator in (("v1", v1), ("v2", v2), ("fusión", fusion)):
            pairs = [(estimator(c, s), w) for c, s, w in days]
            real = sum(w for _, w in pairs)
            bias = sum(e - w for e, w in pairs) / real
            error = statistics.fmean(abs(e - w) for e, w in pairs) / (real / len(pairs))
            inflated = sum(e > w * 1.15 for e, w in pairs) / len(pairs)
            print(f"{profile:<24}{name:<10}{bias:>+8.0%}{error:>13.0%}{inflated:>21.0%}")
        print()


if __name__ == "__main__":
    main()
