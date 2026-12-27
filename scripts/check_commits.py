#!/usr/bin/env python3
"""Valida commits: mensagem, segredos, arquivos grandes e arquivos do harness.
Uso: check_commits.py --msg ARQUIVO | --staged | BASE..HEAD"""
import re, subprocess, sys

TIPOS = "feat|fix|refactor|test|docs|chore|perf|style|build|ci"
FORMATO = re.compile(rf"^({TIPOS})(\([a-z0-9-]+\))?!?: \S.{{4,}}$")
SEGREDOS = {
    "chave Anthropic": r"sk-ant-[A-Za-z0-9_-]{16,}",
    "chave Google": r"AIza[0-9A-Za-z_-]{35}",
    "token GitHub": r"(gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,})",
    "chave AWS": r"AKIA[0-9A-Z]{16}",
    "chave privada": r"-----BEGIN [A-Z ]*PRIVATE KEY-----",
    "token Figma": r"figd_[A-Za-z0-9_-]{20,}",
}
HARNESS = re.compile(r"^(\.claude/|\.githooks/|\.github/|\.harness/|scripts/|CLAUDE\.md$|\.gitignore$|docs/(SPEC|ARQUITETURA)\.md$|(apps/mobile|server)/analysis_options\.yaml$)")
MAX_BYTES = 2_000_000


def achar_segredo(texto):
    return next((n for n, p in SEGREDOS.items() if re.search(p, texto)), None)


def git(*a):
    return subprocess.run(["git", *a], capture_output=True, text=True, errors="replace", check=True).stdout


def erro_mensagem(msg):
    linhas = [l for l in msg.splitlines() if not l.startswith("#")]
    assunto = linhas[0].strip() if linhas else ""
    if re.match(r"^(Merge|Revert) ", assunto):
        return None
    if not FORMATO.match(assunto):
        return f"'{assunto}' foge do formato tipo(escopo): descrição. Tipos: {TIPOS.replace('|', ', ')}"
    if len(assunto) > 72:
        return f"assunto com {len(assunto)} caracteres (máximo 72): '{assunto}'"
    return None


def erros_conteudo(args_diff, objeto):
    erros = []
    adicionadas = "\n".join(l[1:] for l in git("diff", *args_diff).splitlines() if l.startswith("+") and not l.startswith("+++"))
    s = achar_segredo(adicionadas)
    if s:
        erros.append(f"o diff contém um segredo ({s})")
    for f in filter(None, git("diff", *args_diff, "--name-only", "-z", "--diff-filter=ACMR").split("\0")):
        nome = f.rsplit("/", 1)[-1]
        if (nome.startswith(".env") and nome != ".env.example") or nome.endswith((".jks", ".keystore")):
            erros.append(f"{f} não pode ir para o git")
        if int(git("cat-file", "-s", f"{objeto}:{f}") or 0) > MAX_BYTES:
            erros.append(f"{f} passa de 2 MB")
    return erros


def validar_intervalo(intervalo):
    base, topo = intervalo.split("..")
    erros = []
    for sha in git("rev-list", "--no-merges", intervalo).split():
        e = erro_mensagem(git("log", "-1", "--format=%B", sha))
        if e:
            erros.append(f"{sha[:8]}: {e}")
        pais = git("log", "-1", "--format=%P", sha).split()
        if pais:
            erros += [f"{sha[:8]}: {x}" for x in erros_conteudo([f"{pais[0]}..{sha}"], sha)]
    mexidos = [f for f in git("diff", "--name-only", f"{base}...{topo}").splitlines() if HARNESS.match(f)]
    erros += [f"{f} é do harness e foi alterado" for f in mexidos]
    return erros


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) == 2 and a[0] == "--msg":
        e = erro_mensagem(open(a[1], encoding="utf-8").read())
        erros = [e] if e else []
    elif a == ["--staged"]:
        erros = erros_conteudo(["--cached"], "")
    elif len(a) == 1 and ".." in a[0]:
        erros = validar_intervalo(a[0])
    else:
        sys.exit(__doc__)
    for e in erros:
        print("commit reprovado:", e, file=sys.stderr)
    sys.exit(1 if erros else 0)
