#!/usr/bin/env python3
"""Hooks do Claude Code. Saída 2 = bloqueia e devolve o motivo (stderr) ao Claude."""
import json, os, re, subprocess, sys, time
from pathlib import Path

RAIZ = Path(os.environ.get("CLAUDE_PROJECT_DIR") or Path(__file__).resolve().parents[2]).resolve()
RUN = RAIZ / ".harness" / "run"
PROTEGIDOS = (".claude/", ".githooks/", ".github/", ".harness/", "scripts/", ".git/")
PROTEGIDOS_ARQ = {"CLAUDE.md", "docs/SPEC.md", "docs/ARQUITETURA.md", ".gitignore",
                  "apps/mobile/analysis_options.yaml", "server/analysis_options.yaml"}
MAX_BLOQUEIOS = 5

sys.path.insert(0, str(RAIZ / "scripts"))


def bloquear(motivo):
    try:
        RUN.mkdir(parents=True, exist_ok=True)
        with open(RUN / "bloqueios.log", "a") as f:
            f.write(f"{time.strftime('%F %T')} {sys.argv[1]}: {motivo.splitlines()[0]}\n")
    except OSError:
        pass
    print(motivo, file=sys.stderr)
    sys.exit(2)


def relativo(caminho):
    p = Path(caminho)
    p = (p if p.is_absolute() else RAIZ / p).resolve()
    try:
        return p.relative_to(RAIZ).as_posix()
    except ValueError:
        return None


def protegido(rel):
    return rel in PROTEGIDOS_ARQ or rel.startswith(PROTEGIDOS)


REGRAS_BASH = [
    (r"\bgit\b[^|;&]*\s(push|merge|rebase|cherry-pick|filter-branch|update-ref|worktree)\b", "Push, merge e reescrita de histórico são do executor."),
    (r"\bgit\b[^|;&]*\breset\b[^|;&]*--hard", "reset --hard apaga trabalho. Corrija com um novo commit."),
    (r"\bgit\b[^|;&]*\bclean\b[^|;&]*\s-\w*f", "git clean apaga trabalho não salvo."),
    (r"\bgit\b[^|;&]*\s(switch|checkout)\s+(-\S+\s+)*(develop|main|master)\b(?!\s+--)", "Fique na branch da tarefa."),
    (r"\bgit\b[^|;&]*\bbranch\b[^|;&]*\s(-D|-d|-f|-M|--force|--delete)\b", "Não apague nem mova branches."),
    (r"\bgit\b[^|;&]*(--no-verify|core\.hooksPath)", "As validações do git não podem ser puladas."),
    (r"\bgit\b[^|;&]*\bcommit\b[^|;&\"']*\s-[a-mo-z]*n[a-z]*\b", "commit -n pula as validações."),
    (r"(^|[|;&(]\s*)(sudo|su|gh|doas)\s", "Comando reservado ao dono da máquina ou ao executor."),
    (r"\b(curl|wget)\b[^;&]*\|\s*(ba|z|da)?sh\b", "Não execute script baixado da internet."),
    (r"\b(flutter|dart)\s+pub\s+publish\b", "Não publique pacotes."),
    (r"(^|[\s\"'=/<])\.env(?!\.example)\b", "Não leia nem escreva .env. Use .env.example."),
    (r"\brm\s+(-\S+\s+)*[\"']?(/|~|\$HOME|\.\.|\.git\b|\.\s*$|\*)", "Remoção fora do projeto ou ampla demais."),
    (r"(^|[|;&]\s*)(env|printenv)\s*($|[|;&>])", "Não liste variáveis de ambiente."),
]
ESCRITA = re.compile(
    r"(>>?|\btee\b[^|;&]*|\bsed\b[^|;&]*\s-i[^|;&]*|\b(rm|mv|cp|chmod|truncate|ln)\b[^|;&]*)\s*[\"']?(\./)?"
    r"(\.claude/|\.githooks/|\.github/|\.harness/|scripts/|CLAUDE\.md|docs/SPEC\.md|docs/ARQUITETURA\.md|\S*analysis_options\.yaml)")


def hook_bash(d):
    cmd = d.get("tool_input", {}).get("command", "")
    # O texto da mensagem de commit não é comando
    limpo = re.sub(r"(-m|--message)[ =]?(\"(?:[^\"\\`$]|\\.)*\"|'[^']*')", r"\1 MSG", cmd)
    for padrao, motivo in REGRAS_BASH:
        if re.search(padrao, limpo, re.M):
            bloquear("Bloqueado: " + motivo)
    if ESCRITA.search(limpo):
        bloquear("Bloqueado: esse arquivo é do harness. Registre o problema em docs/DECISOES.md.")


def hook_arquivo(d):
    ti = d.get("tool_input", {})
    caminho = ti.get("file_path") or ti.get("notebook_path") or ""
    rel = relativo(caminho)
    if rel is None:
        bloquear(f"Bloqueado: {caminho} fica fora do projeto.")
    if protegido(rel):
        bloquear(f"Bloqueado: {rel} é do harness. Registre o problema em docs/DECISOES.md.")
    nome = Path(rel).name
    if nome.startswith(".env") and nome != ".env.example":
        bloquear("Bloqueado: não grave .env. Use .env.example.")
    texto = ti.get("content") or ti.get("new_string") or ""
    from check_commits import achar_segredo
    s = achar_segredo(texto)
    if s:
        bloquear(f"Bloqueado: parece haver um segredo ({s}). Leia do ambiente, no servidor.")


def hook_depois(d):
    rel = relativo(d.get("tool_input", {}).get("file_path", ""))
    if not rel or not rel.endswith(".dart") or not (RAIZ / rel).exists():
        return
    try:
        r = subprocess.run(["dart", "format", str(RAIZ / rel)], capture_output=True, text=True, timeout=60)
        if r.returncode:
            bloquear(f"{rel} não compila:\n{(r.stderr or r.stdout)[-1500:]}")
    except (OSError, subprocess.TimeoutExpired):
        pass
    from check_arch import verificar
    erros = verificar(RAIZ, [RAIZ / rel])
    if erros:
        bloquear("Regra de arquitetura quebrada; corrija agora:\n" + "\n".join(erros))


def hook_parar(d):
    # Só cobra na sessão que implementa. Sessões suas, interativas, não são afetadas.
    if os.environ.get("HARNESS_PAPEL") != "implementador":
        return
    sid = re.sub(r"\W", "", d.get("session_id", "x"))
    cont = RUN / f"parar-{sid}"
    n = int(cont.read_text()) if cont.exists() else 0
    if n >= MAX_BLOQUEIOS:
        return  # o executor reprova depois e abre nova tentativa
    sujo = subprocess.run(["git", "status", "--porcelain"], cwd=RAIZ, capture_output=True, text=True).stdout
    r = subprocess.run(["./scripts/verify.sh", "quick"], cwd=RAIZ, capture_output=True, text=True)
    motivos = []
    if r.returncode:
        motivos.append("verify.sh quick falhou:\n" + (r.stdout + r.stderr)[-4000:])
    if sujo:
        motivos.append("Há mudanças sem commit:\n" + sujo[:1000])
    if motivos:
        RUN.mkdir(parents=True, exist_ok=True)
        cont.write_text(str(n + 1))
        bloquear("Ainda não terminou.\n" + "\n".join(motivos))


def hook_inicio(d):
    RUN.mkdir(parents=True, exist_ok=True)
    (RUN / "hook-ativo").write_text(str(time.time()))
    b = subprocess.run(["git", "branch", "--show-current"], cwd=RAIZ, capture_output=True, text=True).stdout.strip()
    print(f"Branch atual: {b or 'nenhuma'}. Regras em CLAUDE.md; os hooks do harness estão ativos.")


if __name__ == "__main__":
    try:
        dados = json.load(sys.stdin)
    except ValueError:
        dados = {}
    {"bash": hook_bash, "arquivo": hook_arquivo, "depois": hook_depois,
     "parar": hook_parar, "inicio": hook_inicio}[sys.argv[1]](dados)
