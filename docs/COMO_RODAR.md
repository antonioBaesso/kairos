# How to run

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 and, for Android, the Android SDK
(`flutter doctor` shows what is missing).

## 1. Demo, with no server and no keys

```bash
cd apps/mobile
flutter pub get
flutter run
```

The places are fictional and the screen shows the "Demo" badge. The map images come from the internet.

## 2. With real places

Start the server:

```bash
cd server
dart pub get
dart run bin/server.dart
```

Or with Docker:

```bash
docker build -t kairos-servidor server
docker run --init --rm -p 8080:8080 kairos-servidor
```

`curl http://localhost:8080/health` should answer `{"status":"ok"}`.

Then open the app pointing to it:

```bash
cd apps/mobile
flutter run --dart-define=DEMO=false --dart-define=API_URL=http://10.0.2.2:8080
```

| Where the app runs | `API_URL` |
|---|---|
| Android emulator | `http://10.0.2.2:8080` |
| iPhone simulator | `http://localhost:8080` |
| Device on the same network | `http://<computer's IP>:8080` |
| Published | the server's `https` address |

### App options (`--dart-define`)

| Name | Default | What for |
|---|---|---|
| `DEMO` | `true` | `false` uses the server; any other value is rejected |
| `API_URL` | empty | server address, without `?` or `#`; required with `DEMO=false` |
| `TILE_URL` | OpenStreetMap | map images, with `{z}`, `{x}` and `{y}`; `{s}`, `{r}` and `{d}` are optional |
| `AUTH_PROVEDOR` | empty | `firebase` turns accounts on; empty, the app works without them |
| `FIREBASE_PROJECT_ID`, `FIREBASE_API_KEY`, `FIREBASE_APP_ID` | empty | those of your project; required with `AUTH_PROVEDOR=firebase` |

The default images come from OpenStreetMap's public server, which
[isn't meant for a published app](https://operations.osmfoundation.org/policies/tiles). Before publishing, hire a
map provider and set `TILE_URL`.

## 3. Keys (optional)

Keys stay **only on the server**, in environment variables. Never pass a key through `--dart-define`: it would end up
inside the app. The Firebase values are the exception: they aren't secret, they only say which project the app belongs to.

| Variable | Without it | Where to get it |
|---|---|---|
| `GROQ_API_KEY` | the AI is off, and the app answers in basic mode, by rules | [console.groq.com](https://console.groq.com/), free |
| `GROQ_MODEL` | uses `openai/gpt-oss-120b` | name of a Groq model with strict structured output |
| `TOMTOM_API_KEY` | driving time is estimated from the distance | [developer.tomtom.com](https://developer.tomtom.com/), free |
| `TICKETMASTER_API_KEY` | there are no events | [developer.ticketmaster.com](https://developer.ticketmaster.com/) |
| `FOTOS_DOS_SITES` | off: only freely licensed photos; `true` also uses those from official websites, which have no licence | needs no key |
| `CONTATO` | Wikimedia accepts 10 requests per minute, and photos and summaries may be missing; with it, 200 | a web address or email of yours, sent in the `user-agent` of requests to public sources |
| `DATABASE_URL` | there are no comments | a Postgres: `postgres://user:password@host/database`. The connection is encrypted; if the database doesn't support it, add `?sslmode=disable` |
| `SEGREDO_DA_MODERACAO` | comments can't be moderated | a secret of yours with 32 characters or more: `openssl rand -hex 32` |
| `FIREBASE_PROJECT_ID` and `SEGREDO_DE_CONTA` | people signed in to an account can't comment; without an account, they can | the Firebase project ID, the same as the app's, and a secret of yours with 32 characters or more: `openssl rand -hex 32`. Keep it: changing it separates accounts from their comments |
| `PORT` | 8080 | |
| `CABECALHO_IP` | limits use the connection's IP | only behind a proxy: the header in which it reports the person's IP |
| `DEMO` | uses real sources; `true` switches to fictional places | |

`.env.example` lists them all. The server doesn't read files: copy the example, fill it in and hand it to Docker with
`docker run --env-file <file> …`, or export the variables before `dart run`.

The chatbot uses Transitous for buses and subway, with no key. It only accepts open-source, non-commercial projects.

Photos come from Wikimedia Commons, also with no key, and the app downloads them straight from there.
OpenStreetMap works with no key, through two public servers: if the main one refuses, Private.coffee's is used. For many
people at the same time, you will need your own Overpass server.

### Server on Render, for free

`render.yaml` describes the service. In the [Render dashboard](https://dashboard.render.com/), choose **New > Blueprint**,
connect this repository and paste the keys when asked. The `https` address it creates is the app's `API_URL`.

The free plan sleeps after 15 minutes without use and takes about a minute to wake up; the app says so while it waits.

### Comments

Create a Postgres database, on Render or elsewhere, and set `DATABASE_URL`. The tables are created on first use. Render's
free Postgres is deleted after a period: check the terms and the backup before publishing.

Three reports hide a comment. To review:

```bash
curl -H "authorization: Bearer $SEGREDO_DA_MODERACAO" $SERVIDOR/v1/moderacao/comentarios
curl -H "authorization: Bearer $SEGREDO_DA_MODERACAO" -d '{"acao":"restaurar"}' $SERVIDOR/v1/moderacao/comentarios/<id>
```

### Accounts, for free

Accounts are optional and live in Firebase Authentication, on the **Spark** plan, which asks for no payment method.

1. In the [Firebase console](https://console.firebase.google.com/), create a project. Decline Google Analytics.
2. Check at the bottom of the menu that the plan is **Spark**. **Don't tap "Upgrade"** or link a billing
   account: on Blaze, usage starts being charged.
3. In **Authentication > Sign-in method**, turn on only **Email/Password**. Leave "Email link" and phone off.
4. In **Authentication > Settings > Password policy**, require at least 8 characters, like the app. Leave
   email enumeration protection on.
5. In **Project settings > Your apps**, add an Android app with the package `br.com.baesso.kairos` (and an
   iOS one, if you will use it). Don't download `google-services.json`: the app doesn't need it.
6. Copy the project ID, the Web API key and the app ID, which is different on Android and iOS:

```bash
flutter run --dart-define=DEMO=false --dart-define=API_URL=http://10.0.2.2:8080 \
  --dart-define=AUTH_PROVEDOR=firebase --dart-define=FIREBASE_PROJECT_ID=my-project \
  --dart-define=FIREBASE_API_KEY=... --dart-define=FIREBASE_APP_ID=1:123:android:abc
```

7. On the server, set `FIREBASE_PROJECT_ID`, the same as the app's, and `SEGREDO_DE_CONTA`, besides `DATABASE_URL`.

Without these values in the app, the Account screen says accounts aren't available, and the rest works.

**Spark plan quotas**, checked on 2027-01-01 on the
[limits](https://firebase.google.com/docs/auth/limits) and [pricing](https://firebase.google.com/pricing) pages. They apply
to the whole project and may change:

| What | Limit |
|---|---|
| Accounts created per IP address | 100 per hour |
| Confirmation emails | 1,000 per day |
| Password recovery emails | 150 per day |
| Payment method | none |

**Running out of a quota causes an error, not a charge**, because Spark has no payment method. The app asks the person to
try later, and it can still be used without an account. To avoid wasting emails, the app waits 60 seconds between one and
the next. The server uses no quota: it checks the token with Google's public keys, which it keeps in memory for the period
Google itself states.

### Emails with the name Kairos and out of spam

None of this is in the code: it is all in the [Firebase console](https://console.firebase.google.com/).

**The name.** In **Project settings > General**, change the **Public-facing name** from `project-…` or
`kairos-8e8c6` to `Kairos`: this is what appears in the subject and the text. In **Authentication > Templates**, open
"Email address verification", tap the pencil and enter `Kairos` as the **Sender name**. Do the same in "Password
reset". The app already asks for the email in the person's language.

**Spam.** The default sender, `noreply@…firebaseapp.com`, is a project address nobody knows. There are two
ways, and neither guarantees the inbox, because the recipient's provider decides:

1. **A Gmail account just for the app, for free.** Create the account, turn on 2-Step Verification and generate an
   [app password](https://support.google.com/accounts/answer/185833). In **Authentication > Templates > SMTP
   settings**, turn it on and enter the address, `smtp.gmail.com`, port `587`, security `STARTTLS`, the address again as
   the user and the app password. Emails then leave from that Gmail account, which has its own daily limit. Changing the
   Google account password revokes the app password, and emails stop until you generate another.
2. **Your own domain, paid.** This helps the most. In **Templates**, at the pencil, choose to
   [customize the domain](https://firebase.google.com/docs/auth/email-custom-domain) and create the DNS records
   Firebase shows.

The app password stays only in the console: never in the repository, the app or Render. Afterwards, create a test account
and see where the email arrives. If it lands in spam, mark it "Not spam".

**Before publishing, check:**

- [ ] **No Blaze:** the console shows the Spark plan, with no billing account linked.
- [ ] **No SMS:** phone sign-in is off.
- [ ] **Emails:** the name is `Kairos`, and a test email arrived. A paid domain isn't required.
- [ ] **No other providers:** only Email/Password is on.
- [ ] The project doesn't use Firestore, Storage, Functions or Analytics.
- [ ] `SEGREDO_DE_CONTA` is stored somewhere safe, outside the repository.

## 4. Android APK

```bash
cd apps/mobile
flutter build apk --release                      # demo
flutter build apk --release --dart-define=DEMO=false --dart-define=API_URL=https://your-server
```

The file comes out at `build/app/outputs/flutter-apk/app-release.apk`. It is signed with the development key: good
for installing and testing, not for the Play Store.

## 5. iOS

It only builds on a Mac with Xcode:

```bash
cd apps/mobile
flutter build ios --release --no-codesign        # checks that it builds
open ios/Runner.xcworkspace                      # choose your team in Signing & Capabilities and run on the iPhone
```

GitHub Actions also builds iOS, unsigned, on PRs to `main`.

## 6. Tests

```bash
./scripts/verify.sh quick    # format, analysis, architecture and tests
./scripts/verify.sh full     # the above, coverage, APK and server up
```

`verify.sh` needs no database: the comment rules run in memory. The same tests run on a real, empty Postgres
used only for this, with a separate command:

```bash
cd server
DATABASE_URL='postgres://user@localhost/test?sslmode=disable' dart test test_banco
```

The Android widget has Kotlin tests, also separate. Gradle needs a full JDK, like Android Studio's:

```bash
cd apps/mobile/android
JAVA_HOME=/opt/android-studio/jbr ./gradlew :app:testDebugUnitTest
```

With an Android emulator open, `full` also walks through the app on screen. In that case, the `app-debug.apk` left over is
the test one, which doesn't get past the launch screen: to use the app, build the APK as in section 4. To run only the
walkthrough:

```bash
cd apps/mobile && flutter test integration_test
```
