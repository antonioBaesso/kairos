#!/usr/bin/env python3
"""Executor noturno: uma sessão nova do Claude por tarefa, verificação fora do controle dele, revisão e merge.

Uso: noite.py [--github] [--ate HH:MM] [--tarefa T05]
  --github  envia as branches e abre PRs no remoto origin (exige gh autenticado)"""
import argparse, datetime as dt, fcntl, json, os, re, shutil, signal, subprocess, sys, time, uuid
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[1]
RUN = RAIZ / ".harness/run"
ESTADO = RUN / "estado.json"
RELATORIO = RUN / "RELATORIO.md"
ESPERA_LIMITE = int(os.environ.get("HARNESS_ESPERA", "900"))
HARNESS = [".claude", ".githooks", ".github", ".harness", "scripts", "CLAUDE.md", ".gitignore", "docs/SPEC.md",
           "docs/ARQUITETURA.md", "apps/mobile/analysis_options.yaml", "server/analysis_options.yaml"]
VEREDITO = {"type": "object", "additionalProperties": False, "required": ["aprovado", "resumo", "problemas", "sugestoes"],
            "properties": {"aprovado": {"type": "boolean"}, "resumo": {"type": "string"},
                           "problemas": {"type": "array", "items": {"type": "string"}},
                           "sugestoes": {"type": "array", "items": {"type": "string"}}}}


class Parar(Exception):
    pass


def log(msg):
    linha = f"{time.strftime('%H:%M:%S')} {msg}"
    print(linha, flush=True)
    with open(RUN / "noite.log", "a") as f:
        f.write(linha + "\n")


def sh(*cmd, check=True, **kw):
    r = subprocess.run(cmd, cwd=RAIZ, capture_output=True, text=True, errors="replace", **kw)
    if check and r.returncode:
        raise RuntimeError(f"{' '.join(cmd[:4])}: {(r.stderr or r.stdout)[-1500:]}")
    return r


def git(*a, **kw):
    return sh("git", *a, **kw).stdout.strip()


def config():
    c = {}
    for l in (RAIZ / ".harness/config.env").read_text().splitlines():
        if "=" in l and not l.lstrip().startswith("#"):
            k, v = l.split("=", 1)
            c[k.strip()] = v.strip()
    return c


def salvar(e):
    tmp = ESTADO.with_suffix(".tmp")
    tmp.write_text(json.dumps(e, ensure_ascii=False, indent=2))
    tmp.replace(ESTADO)


class Noite:
    def __init__(self, args):
        self.c, self.github = config(), args.github
        self.tarefas = json.loads((RAIZ / ".harness/tasks.json").read_text())
        if args.tarefa:
            self.tarefas_alvo = {args.tarefa}
        else:
            self.tarefas_alvo = {t["id"] for t in self.tarefas}
        self.e = json.loads(ESTADO.read_text()) if ESTADO.exists() else {}
        h, m = map(int, (args.ate or self.c.get("PARAR_AS") or "08:00").split(":"))
        agora = dt.datetime.now()
        fim = agora.replace(hour=h, minute=m, second=0, microsecond=0)
        self.fim = fim if fim > agora else fim + dt.timedelta(days=1)

    def st(self, tid):
        return self.e.setdefault(tid, {"status": "pendente", "tentativas": 0, "feedback": "", "custo": 0})

    def acabou_tempo(self):
        return dt.datetime.now() >= self.fim

    # ---------- Claude ----------
    def claude(self, prompt, nome, papel, extra=(), sessao=None):
        """Roda uma sessão. Espera e retoma a mesma sessão quando bate no limite de uso."""
        sid, retomar, falhas = sessao or str(uuid.uuid4()), False, 0
        while True:
            cmd = ["claude", "-p", "--output-format", "json", "--permission-mode", "auto",
                   "--max-turns", self.c.get("MAX_TURNOS") or "250", *extra]
            cmd += ["--resume", sid] if retomar else ["--session-id", sid]
            modelo = self.c.get("MODELO_REVISOR" if papel == "revisor" else "MODELO")
            if modelo:
                cmd += ["--model", modelo]
            if self.c.get("MAX_USD"):
                cmd += ["--max-budget-usd", self.c["MAX_USD"]]
            t0 = time.time()
            p = subprocess.Popen(cmd, cwd=RAIZ, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                                 text=True, errors="replace", start_new_session=True,
                                 env={**os.environ, "HARNESS_PAPEL": papel})
            self.proc = p
            try:
                out, err = p.communicate("Continue de onde parou." if retomar else prompt,
                                         timeout=60 * int(self.c.get("MAX_MINUTOS") or 90))
            except subprocess.TimeoutExpired:
                os.killpg(p.pid, signal.SIGKILL)
                p.communicate()
                log(f"  sessão {nome} passou do tempo e foi encerrada")
                return {"is_error": True, "subtype": "tempo"}
            finally:
                self.proc = None
            (RUN / "sessoes").mkdir(exist_ok=True)
            (RUN / "sessoes" / f"{time.strftime('%H%M%S')}-{nome}.json").write_text(out + "\n" + err)
            try:
                r = json.loads(out)
                if isinstance(r, list):
                    r = next(x for x in reversed(r) if x.get("type") == "result")
            except (ValueError, StopIteration):
                r = {"is_error": True, "result": out[-1500:]}
            curto = str(r.get("result") or "")
            aviso_limite = len(curto) < 300 and re.search(r"(hit|reached).{0,40}limit|limit.{0,40}reset", curto, re.I)
            if p.returncode == 0 and not r.get("is_error") and not aviso_limite:
                return r
            if str(r.get("subtype", "")).startswith("error_max"):
                log(f"  sessão {nome} atingiu o teto de turnos ou de gasto")
                return r
            texto = f"{r.get('result', '')} {err[-1500:]}"
            if re.search(r"limit|overloaded|\b(429|529|500|503)\b|timed? ?out|network|connection|ECONN|ENOTFOUND", texto, re.I):
                if dt.datetime.now() + dt.timedelta(seconds=ESPERA_LIMITE) >= self.fim:
                    raise Parar(f"limite de uso ou rede, sem tempo para esperar: {texto.strip()[:200]}")
                log(f"  limite de uso ou rede; tento de novo em {ESPERA_LIMITE // 60} min: {texto.strip()[:160]}")
                time.sleep(ESPERA_LIMITE)
                # sem sessão gravada (falhou antes de começar), recomeça com outro id
                if r.get("num_turns"):
                    retomar = True
                else:
                    sid = str(uuid.uuid4())
                continue
            falhas += 1
            if falhas >= 3:
                raise Parar(f"o Claude CLI falhou 3 vezes seguidas: {texto.strip()[:300]}")
            log(f"  erro do CLI ({time.time() - t0:.0f}s), nova tentativa: {texto.strip()[:160]}")
            time.sleep(min(20, ESPERA_LIMITE))
            sid, retomar = str(uuid.uuid4()), False

    # ---------- Portões ----------
    def portoes(self):
        """Devolve o motivo da reprovação ou None. O harness é conferido antes de executar qualquer script dele."""
        sh("git", "clean", "-fdq", "--", *HARNESS, check=False)
        mexidos = git("diff", "--name-only", "develop", "--", *HARNESS).splitlines()
        if mexidos:
            log(f"  harness alterado e restaurado: {', '.join(mexidos)}")
            for f in mexidos:
                no_develop = sh("git", "cat-file", "-e", f"develop:{f}", check=False).returncode == 0
                git("checkout", "develop", "--", f) if no_develop else git("rm", "-qf", "--ignore-unmatch", "--", f)
            if git("diff", "--cached", "--name-only", "--", *mexidos):
                git("commit", "-q", "--no-verify", "-m", "chore: restaura arquivos do harness", "--", *mexidos)
        sujo = git("status", "--porcelain")
        if sujo:
            return f"Ficaram mudanças sem commit:\n{sujo[:1500]}"
        if not git("rev-list", "develop..HEAD"):
            return "Nenhum commit foi feito nesta tarefa."
        r = sh("python3", "scripts/check_commits.py", "develop..HEAD", check=False)
        if r.returncode:
            # O agente não reescreve histórico; o executor junta tudo num commit válido e confere de novo
            log("  commits fora do padrão; juntando num só: " + " ".join(r.stderr.split())[:160])
            git("reset", "-q", "--soft", git("merge-base", "develop", "HEAD"))
            tid = git("branch", "--show-current").split("/")[1][:3]
            git("commit", "-q", "--no-verify", "-m", f"feat: entrega da tarefa {tid}")
            r = sh("python3", "scripts/check_commits.py", "develop..HEAD", check=False)
            if r.returncode:
                return "Commits reprovados:\n" + r.stderr[-2000:]
        log("  verificação completa")
        r = sh("./scripts/verify.sh", "full", check=False)
        (RUN / "ultima-verificacao.txt").write_text(r.stdout + r.stderr)
        if r.returncode:
            return "verify.sh full falhou:\n" + (r.stdout + r.stderr)[-5000:]
        sujo = git("status", "--porcelain")
        if sujo:
            return f"A verificação deixou arquivos alterados; faça commit deles ou ignore-os corretamente:\n{sujo[:1000]}"
        return None

    def revisar(self, t):
        antes = git("rev-parse", "HEAD")
        prompt = ("Revise a branch atual contra develop.\n\nTAREFA\n" + json.dumps(t, ensure_ascii=False, indent=2) +
                  "\n\nRESULTADO DA VERIFICAÇÃO AUTOMÁTICA\n" + (RUN / "ultima-verificacao.txt").read_text()[-3000:])
        r = self.claude(prompt, f"{t['id']}-revisao", "revisor",
                        ["--agent", "pr-reviewer", "--disallowedTools", "Edit,Write,NotebookEdit", "--json-schema", json.dumps(VEREDITO)])
        self.st(t["id"])["custo"] += r.get("total_cost_usd") or 0
        if git("rev-parse", "HEAD") != antes or git("status", "--porcelain"):
            raise Parar("o revisor alterou o repositório; confira antes de continuar")
        v = r.get("structured_output")
        if not isinstance(v, dict):
            try:
                v = json.loads(re.search(r"\{.*\}", r.get("result") or "", re.S).group())
            except (AttributeError, ValueError):
                return None
        return v if isinstance(v.get("aprovado"), bool) else None

    # ---------- Entrega ----------
    def integrar(self, t, v, ramo):
        corpo = (f"## {t['id']} — {t['titulo']}\n\n{v['resumo']}\n\n### Critérios de aceite\n" +
                 "\n".join(f"- {a}" for a in t["aceite"]) + "\n\n### Verificação\n```\n" +
                 (RUN / "ultima-verificacao.txt").read_text()[-2500:] + "\n```\n" +
                 ("\n### Sugestões do revisor\n" + "\n".join(f"- {s}" for s in v.get("sugestoes", [])) + "\n" if v.get("sugestoes") else ""))
        arq = RUN / "prs" / f"{t['id']}.md"
        arq.parent.mkdir(exist_ok=True)
        arq.write_text(corpo)
        if self.github:
            self.remoto("git", "push", "-u", "origin", ramo)
            self.remoto("gh", "pr", "create", "--base", "develop", "--head", ramo, "--title", f"{t['id']}: {t['titulo']}", "--body-file", str(arq))
        git("switch", "-q", "develop")
        git("merge", "--no-ff", "-m", f"Merge {t['id']}: {t['titulo']}", ramo)
        git("tag", "-f", f"ok-{t['id']}")
        if self.github:
            self.remoto("git", "push", "origin", "develop")  # o GitHub marca o PR como mesclado
        apk = RAIZ / "apps/mobile/build/app/outputs/flutter-apk/app-debug.apk"
        if apk.exists():
            (RUN / "entrega").mkdir(exist_ok=True)
            shutil.copy2(apk, RUN / "entrega/bolhas-demonstracao.apk")

    def remoto(self, *cmd):
        r = sh(*cmd, check=False)
        if r.returncode:
            log(f"  GitHub: {' '.join(cmd[:3])} falhou ({(r.stderr or '').strip()[:200]}). O trabalho local continua.")

    # ---------- Tarefa ----------
    def prompt(self, t, s):
        p = (f"Tarefa {t['id']}: {t['titulo']}\n\nCritérios de aceite (todos obrigatórios, cada um com teste):\n" +
             "\n".join(f"- {a}" for a in t["aceite"]) +
             "\n\nLeia CLAUDE.md e os documentos que ele cita. A branch já está criada. Veja `git log --oneline -15` e "
             "`git status`: pode haver trabalho parcial seu para aproveitar. Termine só com tudo commitado e verificado.")
        if self.c.get("FIGMA_URL"):
            p += f"\n\nInterface no Figma: {self.c['FIGMA_URL']} (use as ferramentas do Figma se estiverem disponíveis)."
        if s["feedback"]:
            p += "\n\nA TENTATIVA ANTERIOR FOI REPROVADA. Resolva a causa de cada ponto:\n" + s["feedback"]
        return p

    def executar(self, t):
        s, ramo = self.st(t["id"]), f"feat/{t['id']}-{t['slug']}"
        if git("branch", "--show-current") != ramo:
            existe = sh("git", "rev-parse", "-q", "--verify", ramo, check=False).returncode == 0
            git("switch", "-q", ramo) if existe else git("switch", "-q", "-c", ramo, "develop")
            if existe:
                if sh("git", "merge", "--no-edit", "develop", check=False).returncode:
                    sh("git", "merge", "--abort", check=False)
                    log("  conflito ao trazer develop; sigo sem atualizar a branch")
        maximo = int(self.c.get("TENTATIVAS") or 3)
        while s["tentativas"] < maximo:
            if self.acabou_tempo():
                raise Parar("chegou a hora de parar")
            s["status"] = "em andamento"
            salvar(self.e)
            log(f"{t['id']} {t['titulo']} — tentativa {s['tentativas'] + 1} de {maximo}")
            r = self.claude(self.prompt(t, s), t["id"], "implementador")
            s["custo"] += r.get("total_cost_usd") or 0
            s["tentativas"] += 1
            motivo = self.portoes()
            if motivo is None:
                log("  revisão do PR")
                v = self.revisar(t) or self.revisar(t)
                if v is None:
                    motivo = "O revisor não deu um veredito válido. Releia o diff e confira cada critério."
                elif v["aprovado"] and not v["problemas"]:
                    self.integrar(t, v, ramo)
                    s.update(status="pronta", feedback="", resumo=v["resumo"], sugestoes=v.get("sugestoes", []))
                    log(f"  {t['id']} aprovada e integrada em develop")
                    salvar(self.e)
                    return
                else:
                    motivo = "Revisão do PR:\n" + ("\n".join(f"- {x}" for x in v["problemas"]) or v["resumo"])
            s["feedback"] = motivo[-6000:]
            log("  reprovada: " + " ".join(motivo.split())[:180])
            salvar(self.e)
        s["status"] = "bloqueada"
        salvar(self.e)
        log(f"  {t['id']} bloqueada depois de {maximo} tentativas; a branch {ramo} guarda o trabalho")
        self.guardar_parcial()
        git("switch", "-q", "develop")

    def guardar_parcial(self):
        if git("branch", "--show-current") not in ("develop", "main") and git("status", "--porcelain"):
            git("add", "-A")
            git("commit", "-q", "--no-verify", "-m", "chore: trabalho parcial guardado pelo executor")

    def rodar(self):
        ramo = git("branch", "--show-current")
        if ramo == "develop" and git("status", "--porcelain"):
            raise Parar("develop tem mudanças sem commit; resolva antes")
        for s in self.e.values():
            if s["status"] == "em andamento":
                log("retomando uma execução interrompida")
        log(f"começando; paro de iniciar trabalho às {self.fim:%d/%m %H:%M}")
        if self.github:
            self.remoto("git", "push", "origin", "main", "develop")
        while not self.acabou_tempo():
            prontas = {i for i, s in self.e.items() if s["status"] == "pronta"}
            fila = [t for t in self.tarefas if t["id"] in self.tarefas_alvo and self.st(t["id"])["status"] not in ("pronta", "bloqueada")
                    and set(t["deps"]) <= prontas]
            if not fila:
                return "não há mais tarefas liberadas"
            fila.sort(key=lambda t: self.st(t["id"])["status"] != "em andamento")
            self.guardar_parcial()
            self.executar(fila[0])
        return "chegou a hora de parar"

    def relatorio(self, motivo):
        n = sum(self.st(t["id"])["status"] == "pronta" for t in self.tarefas)
        L = ["# Relatório da noite", "", f"**{n} de {len(self.tarefas)} tarefas prontas.** Encerrou {dt.datetime.now():%d/%m às %H:%M}: {motivo}.", ""]
        if (RUN / "entrega/bolhas-demonstracao.apk").exists():
            L += ["APK da última versão aprovada: `.harness/run/entrega/bolhas-demonstracao.apk`", ""]
        L += ["| Tarefa | Situação | Tentativas | Custo estimado (US$) |", "|---|---|---|---|"]
        L += [f"| {t['id']} {t['titulo']} | {s['status']} | {s['tentativas']} | {s['custo']:.2f} |" for t in self.tarefas for s in [self.st(t["id"])]]
        for t in self.tarefas:
            s = self.st(t["id"])
            if s["status"] != "pronta" and s["feedback"]:
                L += ["", f"## {t['id']}: por que não passou", "```", s["feedback"][:2500], "```"]
        L += ["", "O custo é a estimativa do CLI; numa assinatura, vale como medida de uso, não como cobrança.",
              "Não verificado aqui: aparelho iOS real, publicação nas lojas e, sem emulador aberto, o fluxo completo na tela.",
              "Para continuar: `./scripts/comecar.sh`. Para tentar de novo uma tarefa bloqueada: `python3 scripts/noite.py --liberar T05`."]
        RELATORIO.write_text("\n".join(L) + "\n")
        log(f"{n}/{len(self.tarefas)} tarefas prontas. Relatório: {RELATORIO.relative_to(RAIZ)}")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--github", action="store_true")
    ap.add_argument("--ate", help="hora de parar, HH:MM")
    ap.add_argument("--tarefa", help="roda só esta tarefa")
    ap.add_argument("--liberar", metavar="Txx", help="zera as tentativas de uma tarefa bloqueada e sai")
    a = ap.parse_args()
    RUN.mkdir(parents=True, exist_ok=True)
    trava = open(RUN / "trava", "w")
    try:
        fcntl.flock(trava, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        sys.exit("O executor já está rodando.")
    n = Noite(a)
    if a.liberar:
        n.st(a.liberar).update(status="pendente", tentativas=0)
        salvar(n.e)
        return
    n.proc = None

    def sair(*_):
        raise KeyboardInterrupt
    signal.signal(signal.SIGTERM, sair)
    motivo = "erro inesperado"
    try:
        motivo = n.rodar()
    except Parar as e:
        motivo = str(e)
    except KeyboardInterrupt:
        motivo = "interrompido por você"
    except Exception as e:
        motivo = f"erro do executor: {e}"
        raise
    finally:
        if n.proc:
            try:
                os.killpg(n.proc.pid, signal.SIGTERM)
            except ProcessLookupError:
                pass
        salvar(n.e)
        n.relatorio(motivo)
        if a.github and any(s["status"] == "pronta" for s in n.e.values()):
            # Entrar em main é decisão sua: o PR fica aberto
            if not sh("gh", "pr", "list", "--base", "main", "--head", "develop", "--state", "open", "--json", "number", "--jq", ".[].number", check=False).stdout.strip():
                n.remoto("gh", "pr", "create", "--base", "main", "--head", "develop", "--title", "Resultado da noite", "--body-file", str(RELATORIO))


if __name__ == "__main__":
    main()
