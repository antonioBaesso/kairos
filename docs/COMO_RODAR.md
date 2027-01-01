# Como rodar

Precisa do [Flutter](https://docs.flutter.dev/get-started/install) 3.50 e, para Android, do Android SDK
(`flutter doctor` mostra o que falta).

## 1. Demonstração, sem servidor nem chave

```bash
cd apps/mobile
flutter pub get
flutter run
```

Os lugares são fictícios e a tela mostra o selo "Demonstração". As imagens do mapa vêm da internet.

## 2. Com lugares de verdade

Suba o servidor:

```bash
cd server
dart pub get
dart run bin/server.dart
```

Ou com Docker:

```bash
docker build -t kairos-servidor server
docker run --init --rm -p 8080:8080 kairos-servidor
```

`curl http://localhost:8080/health` deve responder `{"status":"ok"}`.

Depois abra o app apontando para ele:

```bash
cd apps/mobile
flutter run --dart-define=DEMO=false --dart-define=API_URL=http://10.0.2.2:8080
```

| Onde o app roda | `API_URL` |
|---|---|
| Emulador Android | `http://10.0.2.2:8080` |
| Simulador do iPhone | `http://localhost:8080` |
| Aparelho na mesma rede | `http://<IP do computador>:8080` |
| Publicado | endereço `https` do servidor |

### Opções do app (`--dart-define`)

| Nome | Padrão | Para quê |
|---|---|---|
| `DEMO` | `true` | `false` usa o servidor; outro valor é recusado |
| `API_URL` | vazio | endereço do servidor, sem `?` nem `#`; obrigatório com `DEMO=false` |
| `TILE_URL` | OpenStreetMap | imagens do mapa, com `{z}`, `{x}` e `{y}`; `{s}`, `{r}` e `{d}` são opcionais |
| `AUTH_PROVEDOR` | vazio | `firebase` liga as contas; vazio, o app funciona sem elas |
| `FIREBASE_PROJECT_ID`, `FIREBASE_API_KEY`, `FIREBASE_APP_ID` | vazio | os do seu projeto; obrigatórios com `AUTH_PROVEDOR=firebase` |

As imagens padrão são do servidor público do OpenStreetMap, que
[não serve para um app publicado](https://operations.osmfoundation.org/policies/tiles). Antes de publicar, contrate um
fornecedor de mapas e informe `TILE_URL`.

## 3. Chaves (opcionais)

As chaves ficam **só no servidor**, em variáveis de ambiente. Nunca passe uma chave por `--dart-define`: ela iria dentro
do app. Os valores do Firebase são a exceção: não são segredo, só dizem de qual projeto é o app.

| Variável | Sem ela | Onde conseguir |
|---|---|---|
| `GROQ_API_KEY` | a IA fica desligada, e o app responde no modo básico, por regras | [console.groq.com](https://console.groq.com/), grátis |
| `GROQ_MODEL` | usa `openai/gpt-oss-120b` | nome de um modelo da Groq com saída estruturada estrita |
| `TOMTOM_API_KEY` | o tempo de carro é estimado pela distância | [developer.tomtom.com](https://developer.tomtom.com/), grátis |
| `TICKETMASTER_API_KEY` | não há eventos | [developer.ticketmaster.com](https://developer.ticketmaster.com/) |
| `FOTOS_DOS_SITES` | desligada: só fotos de licença livre; `true` usa também as dos sites oficiais, que não têm licença | não precisa de chave |
| `CONTATO` | a Wikimedia aceita 10 pedidos por minuto, e fotos e resumos podem faltar; com ele, 200 | um endereço web ou e-mail seu, que vai no `user-agent` dos pedidos às fontes públicas |
| `DATABASE_URL` | não há comentários | um Postgres: `postgres://usuario:senha@host/banco`. A conexão é cifrada; sem isso no banco, acrescente `?sslmode=disable` |
| `SEGREDO_DA_MODERACAO` | não dá para moderar comentários | um segredo seu de 32 caracteres ou mais: `openssl rand -hex 32` |
| `FIREBASE_PROJECT_ID` e `SEGREDO_DE_CONTA` | quem entrou numa conta não comenta; sem conta, sim | o id do projeto do Firebase, o mesmo do app, e um segredo seu de 32 caracteres ou mais: `openssl rand -hex 32`. Guarde-o: trocá-lo separa as contas dos comentários delas |
| `PORT` | 8080 | |
| `CABECALHO_IP` | os limites usam o IP da conexão | só atrás de um intermediário: o cabeçalho em que ele informa o IP da pessoa |
| `DEMO` | usa fontes reais; `true` troca por lugares fictícios | |

`.env.example` lista todas. O servidor não lê arquivos: copie o exemplo, preencha e entregue ao Docker com
`docker run --env-file <arquivo> …`, ou exporte as variáveis antes do `dart run`.

O chatbot usa o Transitous para ônibus e metrô, sem chave. Ele só aceita projetos de código aberto e não comerciais.

As fotos vêm do Wikimedia Commons, também sem chave, e o app as baixa direto de lá.
O OpenStreetMap funciona sem chave, por dois servidores públicos: se o principal recusar, vale o do Private.coffee. Para muita gente ao mesmo tempo, será
preciso um servidor Overpass próprio.

### Servidor no Render, de graça

O `render.yaml` descreve o serviço. No [painel do Render](https://dashboard.render.com/), escolha **New > Blueprint**,
ligue este repositório e cole as chaves quando ele pedir. O endereço `https` que ele criar é o `API_URL` do app.

O plano gratuito dorme depois de 15 minutos sem uso e leva cerca de um minuto para acordar; o app avisa enquanto espera.

### Comentários

Crie um Postgres, no Render ou em outro lugar, e informe `DATABASE_URL`. As tabelas são criadas no primeiro uso. O
Postgres gratuito do Render é apagado depois de um prazo: confira as condições e a cópia de segurança antes de publicar.

Três denúncias ocultam um comentário. Para revisar:

```bash
curl -H "authorization: Bearer $SEGREDO_DA_MODERACAO" $SERVIDOR/v1/moderacao/comentarios
curl -H "authorization: Bearer $SEGREDO_DA_MODERACAO" -d '{"acao":"restaurar"}' $SERVIDOR/v1/moderacao/comentarios/<id>
```

### Contas, de graça

As contas são opcionais e ficam no Firebase Authentication, no plano **Spark**, que não pede meio de pagamento.

1. No [console do Firebase](https://console.firebase.google.com/), crie um projeto. Recuse o Google Analytics.
2. Confira no rodapé do menu que o plano é **Spark**. **Não toque em "Fazer upgrade"** nem associe uma conta de
   faturamento: no Blaze, o uso passa a ser cobrado.
3. Em **Authentication > Sign-in method**, ative só **E-mail/senha**. Deixe desligados "Link do e-mail" e telefone.
4. Em **Authentication > Settings > Password policy**, exija ao menos 8 caracteres, como o app. Deixe ligada a
   proteção contra enumeração de e-mails.
5. Em **Configurações do projeto > Seus apps**, adicione um app Android com o pacote `br.com.baesso.kairos` (e um de
   iOS, se for usar). Não baixe o `google-services.json`: o app não precisa dele.
6. Copie o ID do projeto, a chave de API da Web e o ID do app, que é diferente no Android e no iOS:

```bash
flutter run --dart-define=DEMO=false --dart-define=API_URL=http://10.0.2.2:8080 \
  --dart-define=AUTH_PROVEDOR=firebase --dart-define=FIREBASE_PROJECT_ID=meu-projeto \
  --dart-define=FIREBASE_API_KEY=... --dart-define=FIREBASE_APP_ID=1:123:android:abc
```

7. No servidor, defina `FIREBASE_PROJECT_ID`, o mesmo do app, e `SEGREDO_DE_CONTA`, além da `DATABASE_URL`.

Sem esses valores no app, a tela Conta avisa que as contas não estão disponíveis, e o resto funciona.

**Cotas do plano Spark**, conferidas em 01/01/2027 nas páginas de
[limites](https://firebase.google.com/docs/auth/limits) e [preços](https://firebase.google.com/pricing). Valem para o
projeto inteiro e podem mudar:

| O quê | Limite |
|---|---|
| Contas criadas por endereço IP | 100 por hora |
| E-mails de confirmação | 1.000 por dia |
| E-mails de recuperação de senha | 150 por dia |
| Meio de pagamento | nenhum |

**Esgotar uma cota gera erro, não cobrança**, porque o Spark não tem meio de pagamento. O app pede para tentar mais
tarde, e dá para continuar usando-o sem conta. Para não gastar os e-mails à toa, o app espera 60 segundos entre um e
outro. O servidor não gasta cota: confere o token com as chaves públicas do Google, que guarda em memória pelo prazo que
o próprio Google informa.

### E-mails com o nome Kairos e fora do spam

Nada disto fica no código: é tudo no [console do Firebase](https://console.firebase.google.com/).

**O nome.** Em **Configurações do projeto > Geral**, troque o **Nome voltado ao público** de `project-…` ou
`kairos-8e8c6` para `Kairos`: é ele que aparece no assunto e no texto. Em **Authentication > Templates**, abra
"Verificação de endereço de e-mail", toque no lápis e ponha `Kairos` em **Nome do remetente**. Repita em "Redefinição
de senha". O app já pede o e-mail no idioma da pessoa.

**O spam.** O remetente padrão, `noreply@…firebaseapp.com`, é um endereço de projeto que ninguém conhece. Há dois
caminhos, e nenhum garante a caixa de entrada, porque quem decide é o provedor de quem recebe:

1. **Um Gmail só para o app, de graça.** Crie a conta, ligue a verificação em duas etapas e gere uma
   [senha de app](https://support.google.com/accounts/answer/185833). Em **Authentication > Templates > Configurações de
   SMTP**, ative e informe o endereço, `smtp.gmail.com`, porta `587`, segurança `STARTTLS`, o endereço de novo como
   usuário e a senha de app. O e-mail passa a sair desse Gmail, que tem limite diário próprio. Trocar a senha da conta
   Google anula a senha de app, e os e-mails param até você gerar outra.
2. **Um domínio próprio, pago.** É o que mais ajuda. Em **Templates**, no lápis, escolha
   [personalizar o domínio](https://firebase.google.com/docs/auth/email-custom-domain) e crie os registros DNS que o
   Firebase mostrar.

A senha de app fica só no console: nunca no repositório, no app ou no Render. Depois, crie uma conta de teste e veja
onde o e-mail chega. Se cair no spam, marque "Não é spam".

**Antes de publicar, confira:**

- [ ] **Sem Blaze:** o console mostra o plano Spark, sem conta de faturamento associada.
- [ ] **Sem SMS:** o login por telefone está desligado.
- [ ] **E-mails:** o nome é `Kairos`, e um e-mail de teste chegou. Domínio pago não é necessário.
- [ ] **Sem outros provedores:** só E-mail/senha está ligado.
- [ ] O projeto não usa Firestore, Storage, Functions nem Analytics.
- [ ] `SEGREDO_DE_CONTA` está guardado em lugar seguro, fora do repositório.

## 4. APK do Android

```bash
cd apps/mobile
flutter build apk --release                      # demonstração
flutter build apk --release --dart-define=DEMO=false --dart-define=API_URL=https://seu-servidor
```

O arquivo sai em `build/app/outputs/flutter-apk/app-release.apk`. Ele é assinado com a chave de desenvolvimento: serve
para instalar e testar, não para a Play Store.

## 5. iOS

Só compila em um Mac com Xcode:

```bash
cd apps/mobile
flutter build ios --release --no-codesign        # confere se compila
open ios/Runner.xcworkspace                      # escolha seu time em Signing & Capabilities e rode no iPhone
```

O GitHub Actions também compila o iOS, sem assinatura, nos PRs para `main`.

## 6. Testes

```bash
./scripts/verify.sh quick    # formato, análise, arquitetura e testes
./scripts/verify.sh full     # o acima, cobertura, APK e servidor no ar
```

O `verify.sh` não precisa de banco: as regras dos comentários rodam na memória. Os mesmos testes rodam num Postgres de
verdade, vazio e só para isso, com um comando à parte:

```bash
cd server
DATABASE_URL='postgres://usuario@localhost/teste?sslmode=disable' dart test test_banco
```

O widget do Android tem testes em Kotlin, também à parte. O Gradle precisa de um JDK completo, como o do Android Studio:

```bash
cd apps/mobile/android
JAVA_HOME=/opt/android-studio/jbr ./gradlew :app:testDebugUnitTest
```

Com um emulador Android aberto, o `full` também percorre o app na tela. Nesse caso, o `app-debug.apk` que sobra é o do
teste, que não passa da abertura: para usar o app, gere o APK como na seção 4. Para rodar só o percurso:

```bash
cd apps/mobile && flutter test integration_test
```
