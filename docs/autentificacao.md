# User authentication: plan and tasks

## Summary

**Optional** login for Kairos, using only free hosted services with no extra charge. The app remains usable when signed out: map, search, favorites, trips, itineraries and anonymous comments keep working. The account lets users take their comment identity from one device to another and, in the future, other data they choose.

### Chosen services

- **Firebase Authentication, Spark plan** (Google): sign-up and sign-in with email and password, email verification and password recovery. It requires no credit card and doesn't turn on billing; if the quota runs out, the request fails without generating a charge.
- **Current Dart server (shelf, free Render)**: only verifies the Firebase token, using Google's public keys from cache. It stores no password or email.
- **Current Postgres**: stores only the account's pseudonymous identifier, links to devices and the deletion state.

Out of scope to keep the cost at zero: Blaze plan, phone/SMS, own SMTP, own domain, Google/Apple sign-in. Apple sign-in requires a paid developer account; social login on iOS also brings a parity requirement in the store.

### Discarded alternatives

| Option | Why not |
|---|---|
| Own authentication on the Dart server + Postgres | Requires implementing passwords, sessions, recovery and email sending securely; sending would probably require a verified domain |
| Supabase Auth | The free project pauses when inactive and the default email sending is limited; production tends to require own SMTP/domain |
| Auth0 | More complex and subject to plan/quota changes; no advantage for this app |

> `docs/SPEC.md` still lists login as out of this version. Since tasks can't edit the spec, the wider scope must be recorded in `docs/DECISOES.md`, as already happened with comments.

## Architecture

```
Flutter app
  └─ conta (account) feature (domain/application/data/presentation)
       ├─ Autenticacao contract ──► Firebase adapter (production)
       │                       └──► fake adapter (DEMO and tests)
       └─ comments use the account OR the device identity

Dart server (shelf)
  ├─ composite Autores (authors):
  │    ├─ IdentidadeDeAparelho (current device credential)
  │    └─ ContaDoFirebase (Bearer JWT, cached public keys)
  ├─ contas (accounts): internal pseudonymous id, no email/name
  ├─ vinculos (links): device -> account
  └─ deletion: account state + deletion of the comments

Firebase Auth (Google, Spark)
  └─ sign-up, sign-in, email verification, password recovery
     (email and password never go through the Kairos server)
```

The login itself happens directly between app and Firebase and doesn't depend on Render being awake. The server only takes part when reading/writing authenticated data (comments, links, deletion).

## Rules that apply to every task

- Tests first; no new test uses the internet or waits for real time.
- `DEMO=true` and tests use the fake adapter; Firebase is only initialised with `DEMO=false`.
- No email, password, token or location in logs; tokens never in URLs.
- Text at 200%, screen reader, light/dark theme, Portuguese and English.
- Each task on its own branch, `./scripts/verify.sh quick` green, `git status` clean and the decision recorded in `docs/DECISOES.md`.
- Location, favorites, trips, itineraries and the assistant's memory aren't sent to the server because of the login.
- Existing services (anonymous comments, moderation, rate limit) keep passing the current tests.

## Overview of the tasks

| ID | Slug | Depends on | Delivers |
|---|---|---|---|
| T25 | `conta-fundacao` | T21 | Contracts, fake provider, free Firebase setup and adapter |
| T26 | `conta-entrar-criar` | T25 | Create an account and sign in with email and password |
| T27 | `conta-recuperar-verificar` | T26 | Recover password and verify email |
| T28 | `conta-sessao` | T26, T27 | Persistent session, account screen and sign-out |
| T29 | `conta-servidor` | T25, T21 | Server validates the token and comments with an account |
| T30 | `conta-vincular-comentarios` | T29, T26 | Bring the device's comments to the account |
| T31 | `conta-excluir` | T28, T29, T30 | Delete the account and its data |
| T32 | `conta-operacao-gratuita` | All | Hardening, quotas, documentation and a real check |

---

## T25: Account foundation and free authentication adapter

**Depends on:** T21 (device identity for comments).

**Rules:** create the `conta` feature following Clean Architecture; the domain doesn't know Firebase. `Autenticacao` contract with create account, sign in, sign out, recover password, resend verification, watch the session and delete account. Expected errors as `Result`. Configuration through `--dart-define` (`AUTH_PROVEDOR`, project, API key, app ID), with no secret in the repository. Firebase adapter isolated in `data/`; fake adapter for `DEMO` and tests.

**Acceptance:**

- Domain contracts and errors exist and are tested: email in use, invalid credential, unverified email, no connection, too many attempts, expired session and cancelled operation.
- Swapping the fake adapter for Firebase changes no screen or use case; `scripts/check_arch.py` passes and only `data/` imports Firebase packages.
- `DEMO=true` never initialises Firebase or requires `dart-define`; `DEMO=false` without configuration keeps the app usable when signed out and explains that accounts are unavailable.
- Documented step by step for creating a free Firebase project, **without turning on billing/Blaze**, and current quotas noted in `docs/DECISOES.md`.
- Contract tests run against the fake adapter, with no network, and cover the mapping of every error.

## T26: Create an account and sign in with email and password

**Depends on:** T25.

**Rules:** screens reachable from "Account"; sign-up with email, password and confirmation; sign-in with email and password; show/hide password; password manager integration; email normalisation (trim spaces and lowercase). A successful sign-up signs in and shows the unverified email notice. Don't block navigation in the app while signed out.

**Acceptance:**

- A valid sign-up creates the account, returns to the previous screen and shows the signed-in state; an email already registered and a weak password show clear messages in pt-BR and English.
- A valid sign-in updates the session; wrong credentials show a generic message, without saying whether the email exists; a network failure keeps the fields filled in and allows another try.
- A double tap submits only once; the button is busy and disabled while submitting; cancelling/going back leaves no pending operation acting on the screen.
- The password doesn't appear in the log, isn't pasted as visible text by default and the field allows toggling visibility; the screen reader identifies the fields and the show-password button.
- No local data (location, favorites, trips, itineraries, memory) is sent on sign-up or sign-in.
- ViewModel and widget tests with the fake adapter cover validation, success, error, loading, double tap, text at 200% and small screens with the keyboard open.

## T27: Recover password and verify email

**Depends on:** T26.

**Rules:** "I forgot my password" sends the email through Firebase's default mechanism, with no own SMTP/domain. Sign-up sends the verification; the unverified email banner stays until confirmation and can be resent, with a wait between emails. On returning to the app or pulling to refresh, it checks the user's state.

**Acceptance:**

- A recovery request shows the same confirmation message whether or not the account exists, with a minimum wait between requests; going back leads to sign-in.
- Resending the verification has a wait and shows how long is left; after verifying and refreshing, the banner disappears without having to sign out.
- An account with an unverified email sees the explanation when trying to publish a comment and has a shortcut to resend; no action is lost.
- An expired link or a sending failure shows guidance to request another, without blaming the user or exposing technical details.
- No email, action token or message content goes to the log.
- Tests with a fake adapter and a fake clock cover the cooldown, resending, refreshing when resuming the app and accessibility.

## T28: Persistent session, account screen and sign-out

**Depends on:** T26 and T27.

**Rules:** the provider persists the session; on reopening the app, the account is still signed in. The "Account" screen shows the email, verification status and actions: resend verification, bring comments (T30), sign out and delete account (T31). Signing out clears the session and caches tied to the account, without deleting local data on the device.

**Acceptance:**

- Killing and reopening the app keeps the account signed in; with no internet, the saved session stays visible and the app doesn't sign out by itself.
- Signing out clears the provider's session and any account response/cache; no later screen shows old account data; the anonymous comment identity isn't lost if it wasn't linked.
- A 401 from the server tries to renew the token once; if it is still invalid, it signs out with a message and no endless loop of requests.
- Token and email don't appear in logs, URLs or widgets; the password field can't be captured in screenshots.
- Tests with a fake session cover restoring, expiry, offline mode, sign-out, the account screen in pt-BR/en, dark theme, accessibility and text at 200%.

## T29: Server validates the session and protects comments

**Depends on:** T25 and T21.

**Rules:** the server accepts, in the same `Authorization` header, the current device credential and the Firebase token. The Firebase token is checked locally: signature with Google's cached public keys, issuer, audience, expiry and issue time. The server stores only an internal pseudonymous account id; email and name stay in Firebase/on the device. An account with an unverified email can read but not publish/edit/delete comments. Anonymous comments stay the same.

**Acceptance:**

- A valid token becomes a stable account, the same on every request and any device; an invalid, expired, malformed token or one from another project returns 401 with a generic error.
- An unknown key triggers one cache refresh; if Google is down and there is no cached key, it returns 503, not 401; once warmed up, it doesn't fetch keys on every request.
- `FIREBASE_PROJECT_ID` and `SEGREDO_DE_CONTA` are optional: without them, the server starts, anonymous comments work and account tokens are refused with a 503 explaining that accounts are off.
- Publishing, editing, deleting and reporting with an account work across devices; someone else's authorship is still 403; an unverified account gets a specific 401/403 the API consumer can read.
- Limits per account (besides the limit per IP) apply to writes, with 429 and `Retry-After`; creating another account on the same IP doesn't bypass the IP limit.
- Logs contain no email, token, provider uid, text or place; tests use fake verifier/keys and an injected clock, with no internet; Postgres tests live in `server/test_banco`; `docs/API.md` documents the new authorisation format and the errors.

## T30: Bring the device's comments to the account

**Depends on:** T29 and T26.

**Rules:** when the person signs in with a verified email and there is an anonymous identity with comments on the device, the app offers once "Bring the comments from this phone to your account?"; "Not now" keeps everything as is and the action stays available on the account screen. The link is explicit, transactional and idempotent, and invalidates the device credential for use on its own. After linking, only the account manages those comments, including on another device. If the account already has a comment on the same place, both stay visible and manageable, without deleting or hiding either.

**Acceptance:**

- A successful link makes the old comments appear as "mine" on another device and allows editing/deleting them with the account; the device credential on its own starts getting 401/403.
- Repeating the request returns the same result and doesn't duplicate or lose comments; a conflict on the same place keeps both, with text, nickname, state and dates intact.
- A network/database failure doesn't use up the device credential or lose comments; the app offers to try again.
- After linking, signing out makes the next anonymous comment start from a new identity; the linked comments remain only with the account.
- With no identity or no comments on the device, no question appears; accessible text, pt-BR/en, widget and server tests (memory and Postgres), logs without comment text.

## T31: Delete the account and its data

**Depends on:** T28, T29 and T30.

**Rules:** deletion requires a destructive confirmation and recent reauthentication with the provider (password). Order: the server deletes the account's data idempotently; then the app deletes the account in Firebase and clears the local session. Policy: comments from the account and its linked devices are deleted by the same "delete comment" mechanism (clears nickname/text, keeps the row to prevent resubmission); links are removed; reports made by the account no longer identify it, without undoing moderation already applied. Local data on the device (favorites, trips, itineraries, memory) doesn't belong to the account and stays, with a clear notice on screen.

**Acceptance:**

- Cancelling or failing the reauthentication changes nothing; the confirmation makes it explicit that the action can't be undone.
- After deletion: the old login is refused, the account can't be recreated with the same deleted token, linked comments and nicknames no longer appear, links were deleted and no emails/tokens were left in logs.
- An unexpired token of a deleted account is rejected by the server immediately; repeating the deletion is idempotent.
- A failure before deleting at the provider keeps the session and allows another try; a failure deleting at the provider after the server clean-up shows a clear state and allows repeating without corrupting data.
- The screen explains that local data stays on the device and offers a way to clear it separately, if there is one; widget/ViewModel and server tests (memory and Postgres).

## T32: Hardening, free quotas and a real check

**Depends on:** T25 to T31.

**Rules:** close documentation, limits and operation to guarantee zero cost. Review rate limits, key cache, quota/error messages, `.env.example` without secrets, `render.yaml` with the new variables as `sync: false`, `docs/API.md`, `docs/COMO_RODAR.md` and privacy in the README. Validate with a real Firebase Spark project, checking that there is no billing account/Blaze.

**Acceptance:**

- The documentation lists every variable, the step by step for free Firebase, quotas checked with a date, a notice that running out of a quota causes an error and not a charge, and a "no Blaze, no SMS, no paid SMTP/domain" checklist.
- App and server don't break with Firebase not configured, no internet or an exhausted quota: login shows a visible error in pt-BR/en and the rest of the app keeps working signed out.
- `./scripts/verify.sh quick` and `verify.sh full` pass; no new test depends on the network; the server starts without the account variables.
- Manual test on a real Android with a free project: create an account, verify the email, sign in, kill/reopen, publish a comment, link an anonymous comment, see it on another device/emulator, sign out, recover the password and delete the account. Without a Mac, validation on an iOS device is recorded as pending, as in the widget tasks.
- `docs/DECISOES.md` records: Firebase/Spark, optional login, email and password only, comment linking policy, deletion policy, quotas and the absence of paid services.

## Suggested order

1. **Sprint 1, account working on the device:** T25, T26, T27.
2. **Sprint 2, session and server:** T28, T29.
3. **Sprint 3, comments and deletion:** T30, T31.
4. **Sprint 4, free operation and real validation:** T32.
