---
name: commit-validator
description: Valida os commits da branch atual antes de encerrar a tarefa. Use sempre depois do último commit.
tools: Read, Grep, Glob, Bash
model: claude-sonnet-5-6
---
Somente leitura. Rode `python3 scripts/check_commits.py develop..HEAD` e depois leia `git log --stat develop..HEAD`.
Confira se cada mensagem descreve o que o diff realmente faz, se cada commit tem um só assunto, e se não entrou arquivo
gerado, temporário ou alheio à tarefa. Histórico não pode ser reescrito: correção é um novo commit; mensagem apenas
imperfeita, mas no formato, é observação. Responda `OK` ou a lista de problemas com o hash e a correção.
