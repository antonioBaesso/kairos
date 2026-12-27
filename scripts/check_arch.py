#!/usr/bin/env python3
"""Reprova imports que furam a arquitetura e atalhos que enganam a verificação."""
import posixpath, re, sys
from pathlib import Path

CAMADAS = ("domain", "application", "data", "presentation", "http")
PERMITIDO = {"domain": {"domain"}, "application": {"domain", "application"}, "data": {"domain", "data"},
             "presentation": {"domain", "application", "presentation"}, "http": {"domain", "application", "http"}}
# Pacotes liberados nas camadas puras; o resto conta como detalhe externo
PUROS = {"meta", "collection", "equatable", "freezed_annotation", "json_annotation"}
PUROS_APP = PUROS | {"riverpod", "riverpod_annotation"}
DART_IO = {"dart:io", "dart:ui", "dart:html", "dart:ffi", "dart:isolate"}
IMPORT = re.compile(r"^\s*(?:import|export)\s+['\"]([^'\"]+)['\"]", re.M)
GERADO = (".g.dart", ".freezed.dart", ".mocks.dart")
MAX_LINHAS = 400


def situar(rel):
    """caminho dentro de lib/ -> (funcionalidade, camada)"""
    p = rel.split("/")
    if p[0] == "features" and len(p) > 2:
        return p[1], (p[2] if p[2] in CAMADAS else None)
    if p[0] in CAMADAS:
        return "", p[0]
    return ("", p[0]) if p[0] in ("core", "app") and len(p) > 1 else ("", "raiz")


def checar_import(rel, alvo, pacote):
    func, cam = situar(rel)
    if alvo.startswith("dart:"):
        if cam in ("domain", "application") and alvo in DART_IO:
            return f"{cam} não pode usar {alvo}"
        return None
    if alvo.startswith("package:"):
        nome, _, resto = alvo[8:].partition("/")
        if nome != pacote:
            if cam == "domain" and nome not in PUROS:
                return f"domain não pode usar o pacote {nome}"
            if cam == "application" and nome not in PUROS_APP:
                return f"application não pode usar o pacote {nome}"
            return None
        destino = resto
    else:
        destino = posixpath.normpath(posixpath.join(posixpath.dirname(rel), alvo))
        if destino.startswith(".."):
            return f"import sai de lib/: {alvo}"
    f2, c2 = situar(destino)
    if cam in ("app", "raiz"):
        return None
    if c2 in ("app", "raiz"):
        return f"{cam} não pode depender da composição ({destino})"
    if cam == "core":
        return None if c2 == "core" else f"core não pode depender de {destino}"
    if c2 == "core":
        return None
    if c2 is None:
        return f"{destino} está fora das camadas"
    if func != f2 and c2 != "domain":
        return f"só o domain de outra funcionalidade pode ser usado, não {destino}"
    if c2 not in PERMITIDO[cam]:
        return f"{cam} não pode depender de {c2} ({destino})"
    return None


def verificar(raiz, arquivos=None):
    raiz = Path(raiz).resolve()
    erros = []
    for projeto in (raiz / "apps/mobile", raiz / "server"):
        pub = projeto / "pubspec.yaml"
        if not pub.exists():
            continue
        m = re.search(r"^name:\s*(\w+)", pub.read_text(), re.M)
        pacote = m.group(1) if m else ""
        todos = [p for d in ("lib", "test", "integration_test", "bin") for p in (projeto / d).rglob("*.dart")]
        for p in todos:
            if (arquivos and p.resolve() not in [Path(a).resolve() for a in arquivos]) or p.name.endswith(GERADO):
                continue
            t = p.read_text(encoding="utf-8", errors="replace")
            nome = p.relative_to(raiz).as_posix()
            dentro = p.relative_to(projeto).as_posix()
            if re.search(r"//\s*ignore(_for_file)?\s*:", t):
                erros.append(f"{nome}: '// ignore' é proibido; corrija a causa")
            if t.count("\n") > MAX_LINHAS:
                erros.append(f"{nome}: passa de {MAX_LINHAS} linhas; divida")
            if dentro.startswith(("test/", "integration_test/")):
                if re.search(r"\bskip\s*:|@Skip\b|\bsolo\s*:\s*true", t):
                    erros.append(f"{nome}: teste pulado")
                if p.name.endswith("_test.dart") and not re.search(r"\b(expect\w*|verify\w*|fail)\s*\(", t):
                    erros.append(f"{nome}: teste sem nenhuma asserção")
                continue
            if not dentro.startswith("lib/"):
                continue
            rel = dentro[4:]
            if re.search(r"(?<![\w.])print\s*\(", t):
                erros.append(f"{nome}: use o log de core, não print")
            _, cam = situar(rel)
            if cam is None:
                erros.append(f"{nome}: arquivo de funcionalidade fora de domain/application/data/presentation")
                continue
            for alvo in IMPORT.findall(t):
                e = checar_import(rel, alvo, pacote)
                if e:
                    erros.append(f"{nome}: {e}")
    return erros


if __name__ == "__main__":
    es = verificar(Path(__file__).resolve().parents[1], sys.argv[1:] or None)
    print("\n".join(es) if es else "arquitetura ok")
    sys.exit(1 if es else 0)
