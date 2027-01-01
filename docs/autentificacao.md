# Autenticação de usuários — plano e tarefas

## Resumo

Login **opcional** para o Kairos, usando apenas serviços gratuitos hospedados e sem cobrança adicional. O app continua utilizável deslogado: mapa, busca, favoritos, viagens, roteiros e comentários anônimos seguem funcionando. A conta serve para o usuário levar a identidade dos comentários entre aparelhos e, futuramente, outros dados que ele escolher.

### Serviços escolhidos

- **Firebase Authentication, plano Spark** (Google): cadastro e login com e-mail e senha, verificação de e-mail e recuperação de senha. Não exige cartão de crédito e não ativa faturamento; se a cota acabar, o pedido falha, sem gerar cobrança.
- **Servidor Dart atual (shelf, Render gratuito)**: só verifica o token do Firebase, usando as chaves públicas do Google em cache. Não guarda senha nem e-mail.
- **Postgres atual**: guarda apenas o identificador pseudônimo da conta, vínculos com aparelhos e o estado de exclusão.

Fora do escopo para manter custo zero: plano Blaze, telefone/SMS, SMTP próprio, domínio próprio, login com Google/Apple. O login com Apple exige conta paga de desenvolvedor; login social no iOS também traz exigência de paridade na loja.

### Alternativas descartadas

| Opção | Por que não |
|---|---|
| Autenticação própria no servidor Dart + Postgres | Exige implementar senha, sessão, recuperação e envio de e-mail com segurança; o envio provavelmente exigiria domínio verificado |
| Supabase Auth | Projeto gratuito pausa por inatividade e o envio de e-mail padrão é limitado; produção tende a pedir SMTP/domínio próprio |
| Auth0 | Mais complexo e sujeito a mudanças de plano/cota; sem vantagem para este app |

> `docs/SPEC.md` ainda lista login como fora da versão. Como a spec não pode ser editada pelas tarefas, a ampliação de escopo deve ficar registrada em `docs/DECISOES.md`, como já aconteceu com comentários.

## Arquitetura

```
App Flutter
  └─ feature conta (domain/application/data/presentation)
       ├─ contrato Autenticacao ──► adaptador Firebase (produção)
       │                       └──► adaptador falso (DEMO e testes)
       └─ comentários usam conta OU identidade de aparelho

Servidor Dart (shelf)
  ├─ Autores composto:
  │    ├─ IdentidadeDeAparelho (credencial atual)
  │    └─ ContaDoFirebase (Bearer JWT, chaves públicas em cache)
  ├─ contas: id interno pseudônimo, sem e-mail/nome
  ├─ vinculos: aparelho -> conta
  └─ exclusão: estado da conta + apagamento dos comentários

Firebase Auth (Google, Spark)
  └─ cadastro, login, verificação de e-mail, recuperação de senha
     (e-mail e senha nunca passam pelo servidor do Kairos)
```

O login em si acontece direto entre app e Firebase e não depende do Render estar acordado. O servidor só participa ao ler/gravar dados autenticados (comentários, vínculo, exclusão).

## Regras que valem para todas as tarefas

- Testes primeiro; nenhum teste novo acessa internet nem espera tempo real.
- `DEMO=true` e testes usam o adaptador falso; Firebase só é inicializado com `DEMO=false`.
- Nada de e-mail, senha, token ou localização em log; tokens nunca em URL.
- Texto a 200%, leitor de tela, tema claro/escuro, português e inglês.
- Cada tarefa em branch própria, `./scripts/verify.sh quick` verde, `git status` limpo e decisão registrada em `docs/DECISOES.md`.
- Localização, favoritos, viagens, roteiros e memória do assistente não são enviados ao servidor por causa do login.
- Serviços existentes (comentários anônimos, moderação, rate limit) continuam passando nos testes atuais.

## Visão geral das tarefas

| ID | Slug | Depende | Entrega |
|---|---|---|---|
| T25 | `conta-fundacao` | T21 | Contratos, provedor falso, configuração gratuita do Firebase e adaptador |
| T26 | `conta-entrar-criar` | T25 | Criar conta e entrar com e-mail e senha |
| T27 | `conta-recuperar-verificar` | T26 | Recuperar senha e verificar e-mail |
| T28 | `conta-sessao` | T26, T27 | Sessão persistente, tela de conta e sair |
| T29 | `conta-servidor` | T25, T21 | Servidor valida token e comenta com conta |
| T30 | `conta-vincular-comentarios` | T29, T26 | Levar comentários do aparelho para a conta |
| T31 | `conta-excluir` | T28, T29, T30 | Excluir conta e apagar dados |
| T32 | `conta-operacao-gratuita` | Todas | Blindagem, cotas, documentação e conferência real |

---

## T25 — Fundação da conta e adaptador de autenticação gratuita

**Depende:** T21 (identidade de aparelho dos comentários).

**Regras:** criar a funcionalidade `conta` seguindo Clean Architecture; o domínio não conhece Firebase. Contrato `Autenticacao` com criar conta, entrar, sair, recuperar senha, reenviar verificação, observar sessão e excluir conta. Erros esperados como `Result`. Configuração por `--dart-define` (`AUTH_PROVEDOR`, projeto, API key, app ID), sem segredo no repositório. Adaptador Firebase isolado em `data/`; adaptador falso para `DEMO` e testes.

**Aceite:**

- Contratos e erros de domínio existem e são testados: e-mail em uso, credencial inválida, e-mail não verificado, sem conexão, muitas tentativas, sessão expirada e operação cancelada.
- Trocar o adaptador falso pelo Firebase não muda nenhuma tela nem caso de uso; `scripts/check_arch.py` passa e só `data/` importa pacotes do Firebase.
- `DEMO=true` nunca inicializa Firebase nem exige `dart-define`; `DEMO=false` sem configuração mantém o app utilizável deslogado e explica que a conta está indisponível.
- Passo a passo documentado para criar projeto gratuito no Firebase, **sem ativar faturamento/Blaze**, e cotas vigentes anotadas em `docs/DECISOES.md`.
- Testes do contrato rodam contra o adaptador falso, sem rede, e cobrem mapeamento de todos os erros.

## T26 — Criar conta e entrar com e-mail e senha

**Depende:** T25.

**Regras:** telas acessíveis a partir de “Conta”; cadastro com e-mail, senha e confirmação; login com e-mail e senha; mostrar/ocultar senha; integração com gerenciador de senhas; normalização de e-mail (aparar espaços e minúsculas). Cadastro bem-sucedido entra na conta e mostra o aviso de e-mail não verificado. Não bloquear navegação do app enquanto deslogado.

**Aceite:**

- Cadastro válido cria a conta, devolve para a tela anterior e mostra estado logado; e-mail já cadastrado e senha fraca exibem mensagens claras em pt-BR e inglês.
- Login válido atualiza a sessão; credenciais erradas mostram mensagem genérica, sem dizer se o e-mail existe; falha de rede mantém os campos preenchidos e permite tentar de novo.
- Toque duplo envia só uma vez; botão fica ocupado e desabilitado durante o envio; cancelar/voltar não deixa operação pendente agindo na tela.
- Senha não aparece no log, não é colada em texto visível por padrão e o campo permite alternar visualização; leitor de tela identifica os campos e o botão de mostrar senha.
- Nenhum dado local (localização, favoritos, viagens, roteiros, memória) é enviado no cadastro ou login.
- Testes de ViewModel e widget com adaptador falso cobrem validação, sucesso, erro, carregamento, duplo toque, texto a 200% e telas pequenas com teclado aberto.

## T27 — Recuperar senha e verificar e-mail

**Depende:** T26.

**Regras:** “Esqueci minha senha” envia o e-mail pelo mecanismo padrão do Firebase, sem SMTP/domínio próprio. O cadastro envia verificação; o banner de e-mail não verificado permanece até a confirmação e pode ser reenviado com espera entre envios. Ao voltar para o app ou puxar para atualizar, consulta o estado do usuário.

**Aceite:**

- Pedido de recuperação mostra a mesma mensagem de confirmação exista ou não a conta, com espera mínima entre pedidos; voltar leva ao login.
- Reenvio de verificação tem espera e mostra quanto falta; após verificar e atualizar, o banner desaparece sem precisar sair da conta.
- Conta com e-mail não verificado vê a explicação ao tentar publicar comentário e tem atalho para reenviar; nenhuma ação é perdida.
- Link expirado ou falha de envio mostra orientação para pedir outro, sem culpar o usuário nem expor detalhes técnicos.
- Nenhum e-mail, token de ação ou conteúdo de mensagem entra em log.
- Testes com adaptador falso e relógio falso cobrem cooldown, reenvio, atualização ao retomar o app e acessibilidade.

## T28 — Sessão persistente, tela de conta e sair

**Depende:** T26 e T27.

**Regras:** o provedor persiste a sessão; ao reabrir o app, a conta continua logada. A tela “Conta” mostra e-mail, situação de verificação e ações: reenviar verificação, levar comentários (T30), sair e excluir conta (T31). Sair limpa a sessão e caches ligados à conta, sem apagar dados locais do aparelho.

**Aceite:**

- Matar e reabrir o app mantém a conta logada; sem internet, a sessão salva continua visível e o app não desloga sozinho.
- Sair limpa a sessão do provedor e qualquer resposta/cache de conta; nenhuma tela seguinte mostra dados antigos da conta; identidade anônima de comentários não é perdida sem vínculo.
- Resposta 401 do servidor tenta renovar o token uma vez; se continuar inválido, sai da conta com mensagem e sem laço infinito de requisições.
- Token e e-mail não aparecem em log, URL ou widget; não há captura de tela do campo de senha.
- Testes com sessão falsa cobrem restauração, expiração, modo offline, saída, tela de conta em pt-BR/en, tema escuro, acessibilidade e texto a 200%.

## T29 — Servidor valida sessão e protege comentários

**Depende:** T25 e T21.

**Regras:** o servidor aceita, no mesmo cabeçalho `Authorization`, a credencial atual de aparelho e o token do Firebase. Token do Firebase é conferido localmente: assinatura com chaves públicas do Google em cache, emissor, público, expiração e emissão. O servidor guarda só um id interno pseudônimo da conta; e-mail e nome ficam no Firebase/aparelho. Conta com e-mail não verificado pode ler, mas não publicar/editar/apagar comentário. Comentários anônimos continuam iguais.

**Aceite:**

- Token válido vira uma conta estável, igual em todo pedido e em qualquer aparelho; token inválido, expirado, de outro projeto ou malformado devolve 401 com erro genérico.
- Chave desconhecida provoca uma atualização do cache; se o Google estiver fora e não houver chave em cache, devolve 503, não 401; depois de aquecido, não busca chaves a cada pedido.
- `FIREBASE_PROJECT_ID` e `SEGREDO_DE_CONTA` são opcionais: sem eles, o servidor sobe, comentários anônimos funcionam e tokens de conta são recusados com 503 explicando que contas estão desligadas.
- Publicar, editar, apagar e denunciar com conta funcionam entre aparelhos; autoria de outro continua 403; conta não verificada recebe 401/403 específico e legível pela API.
- Limites por conta (além do limite por IP) valem para escritas, com 429 e `Retry-After`; criar outra conta no mesmo IP não fura o limite de IP.
- Logs não trazem e-mail, token, uid do provedor, texto ou lugar; testes usam verificador/chaves falsos e relógio injetado, sem internet; testes de Postgres ficam em `server/test_banco`; `docs/API.md` documenta o novo formato de autorização e os erros.

## T30 — Levar comentários do aparelho para a conta

**Depende:** T29 e T26.

**Regras:** quando a pessoa loga com e-mail verificado e existe identidade anônima com comentários guardados no aparelho, o app oferece uma vez “Levar seus comentários deste aparelho para sua conta?”; “Agora não” mantém tudo como está e a ação fica disponível na tela de conta. O vínculo é explícito, transacional e idempotente, e invalida a credencial de aparelho para uso isolado. Depois do vínculo, só a conta gerencia esses comentários, inclusive em outro aparelho. Se a conta já tiver comentário no mesmo lugar, os dois continuam visíveis e gerenciáveis, sem apagar nem ocultar nenhum.

**Aceite:**

- Vínculo bem-sucedido faz os comentários antigos aparecerem como “meus” em outro aparelho e permite editá-los/apagá-los com a conta; a credencial de aparelho sozinha passa a receber 401/403.
- Repetir o pedido devolve o mesmo resultado e não duplica nem perde comentário; conflito no mesmo lugar mantém ambos, com texto, apelido, estado e datas intactos.
- Falha de rede/banco não consome a credencial de aparelho nem perde comentários; o app oferece tentar de novo.
- Depois do vínculo, sair da conta faz o próximo comentário anônimo nascer de uma identidade nova; os comentários vinculados continuam só com a conta.
- Sem identidade ou sem comentários no aparelho, nenhuma pergunta aparece; texto acessível, pt-BR/en, testes de widget e de servidor (memória e Postgres), logs sem texto de comentário.

## T31 — Excluir conta e apagar dados

**Depende:** T28, T29 e T30.

**Regras:** exclusão exige confirmação destrutiva e reautenticação recente do provedor (senha). Ordem: servidor apaga dados da conta de forma idempotente; depois o app apaga a conta no Firebase e limpa a sessão local. Política: comentários da conta e dos aparelhos vinculados são apagados pelo mesmo mecanismo de “apagar comentário” (limpa apelido/texto, mantém a linha para impedir reenvio); vínculos são removidos; denúncias feitas pela conta deixam de identificá-la, sem desfazer moderação já aplicada. Dados locais do aparelho (favoritos, viagens, roteiros, memória) não pertencem à conta e permanecem, com aviso claro na tela.

**Aceite:**

- Cancelar ou falhar a reautenticação não altera nada; confirmação deixa explícito que a ação não pode ser desfeita.
- Após excluir: login antigo é recusado, conta não pode ser recriada com o mesmo token excluído, comentários e apelidos vinculados não aparecem mais, vínculos foram apagados e e-mails/tokens não ficaram em log.
- Token ainda não expirado de conta excluída é rejeitado pelo servidor imediatamente; repetir a exclusão é idempotente.
- Falha antes de apagar no provedor mantém a sessão e permite tentar de novo; falha ao apagar no provedor depois da limpeza do servidor mostra estado claro e permite repetir sem corromper dados.
- A tela explica que dados locais ficam no aparelho e oferece caminho para limpá-los separadamente, se existir; testes de widget/ViewModel e servidor (memória e Postgres).

## T32 — Blindagem, cotas gratuitas e conferência real

**Depende:** T25 a T31.

**Regras:** fechar documentação, limites e operação para garantir custo zero. Revisar rate limits, cache de chaves, mensagens de cota/erro, `.env.example` sem segredos, `render.yaml` com novas variáveis como `sync: false`, `docs/API.md`, `docs/COMO_RODAR.md` e privacidade no README. Validar com um projeto Firebase Spark real, conferindo que não há conta de faturamento/Blaze.

**Aceite:**

- Documentação lista todas as variáveis, o passo a passo do Firebase gratuito, cotas conferidas com data, aviso de que esgotar cota gera erro e não cobrança, e checklist “sem Blaze, sem SMS, sem SMTP/domínio pago”.
- App e servidor não quebram com Firebase não configurado, sem internet ou com cota esgotada: login mostra erro visível em pt-BR/en e o restante do app continua funcionando deslogado.
- `./scripts/verify.sh quick` e `verify.sh full` passam; nenhum teste novo depende de rede; servidor sobe sem variáveis de conta.
- Teste manual em Android real com projeto gratuito: criar conta, verificar e-mail, entrar, matar/reabrir, publicar comentário, vincular comentário anônimo, ver em outro aparelho/emulador, sair, recuperar senha e excluir conta. Se não houver Mac, a validação em aparelho iOS fica registrada como pendente, como nas tarefas de widget.
- `docs/DECISOES.md` registra: Firebase/Spark, login opcional, somente e-mail e senha, política de vínculo de comentários, política de exclusão, cotas e ausência de serviços pagos.

## Ordem de execução sugerida

1. **Sprint 1 — conta funcionando no aparelho:** T25, T26, T27.
2. **Sprint 2 — sessão e servidor:** T28, T29.
3. **Sprint 3 — comentários e exclusão:** T30, T31.
4. **Sprint 4 — operação gratuita e validação real:** T32.
