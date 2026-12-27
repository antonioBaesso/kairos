#!/usr/bin/env python3
"""Cobertura mínima de domain + application a partir do lcov."""
import re, sys
minimo, total, ok, atual = 80.0, 0, 0, ""
for l in open(sys.argv[1]):
    if l.startswith("SF:"):
        atual = l[3:].strip()
    elif l.startswith("DA:") and re.search(r"/(domain|application)/", atual) and not atual.endswith((".g.dart", ".freezed.dart")):
        total += 1
        ok += int(l.strip().split(",")[1]) > 0
pct = 100 * ok / total if total else 100.0
print(f"cobertura de domain + application: {pct:.1f}% de {total} linhas (mínimo {minimo:.0f}%)")
sys.exit(pct < minimo)
