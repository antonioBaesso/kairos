# Plan for the new Kairos features

Organised in **5 sprints and 12 vertical tasks (T13–T24)**. Each task delivers something usable, on its own branch and PR. Text chat already exists; the voice task adds dictation to it, without rebuilding the assistant.

## Confirmed assumptions

- **Public comments**, with no login screen for now, but with a decoupled identity ready to receive a login in the future.
- **Android and iOS widget in the same delivery**, even if iOS validation depends on macOS/Xcode.
- **Calendar**: scheduling inside the app + the option to send to the device's calendar.
- **Voice**: voice search on the map and dictation in the assistant's message field.
- **Comments on every place**, not just in the tourist attraction category.
- The widget shows the next scheduled itinerary and shortcuts to the map and favorites.

## Rules that apply to every task

1. **The 18+ ban is global.** With "Show adult places" off, an adult place doesn't appear on the map, in search, favorites, itineraries, surprises, comments, the widget or the calendar. The favorite stays saved, only hidden. If a saved itinerary contains an adult place that is now hidden, it is unavailable until replanned; nothing about the place leaks in the title or description.
2. **Nothing invented.** Places, times and suggestions come from the loaded data. With no suitable option, the screen says so. `DEMO=true` keeps the "Demo" badge; demo data is never mixed with real data.
3. **Privacy and background.** No background location. Widget and voice make no new calls to the server. Audio isn't stored or sent to the Kairos server. Comments don't go into the assistant's prompt.
4. **Architecture and accessibility.** Clean Architecture by feature, contracts in the `domain`, fake adapters in tests. Text at 200%, screen reader, contrast, light/dark theme, Portuguese and English.
5. **An expected failure is a visible state.** Loading, empty, error, try again and offline where it makes sense. No failure deletes saved data without confirmation.

---

## Sprint 1: Favorites and scheduled itinerary

### T13: Mark places as favorites and open favorites from search

**Depends on:** nothing.

**Rules:** favorites are local, with no login and no server. They keep a minimal copy of the place to list it and open its details offline: source, id, name, category, address, coordinates, photo and adult mark. The identifier is `(source, id)`, not just `id`. The list opens from a "Favorites" shortcut when tapping the search bar; it is sorted by distance when there is a location, otherwise by name.

**Acceptance:**

- The heart on the panel toggles the favorite, persists after restarting, doesn't duplicate and undoes the change with a message if saving fails.
- The shortcut shows the count; the list opens the panel, removes favorites and has an explanatory empty state.
- A favorite from another city is still reachable offline; "See on the map" goes to it.
- A hidden adult place doesn't appear or count; it comes back when the option is turned on again.
- Tests for reopening the storage, ViewModel and widget, with accessibility and text at 200%.

### T14: Schedule an itinerary for another day, with an in-app calendar

**Depends on:** T13 for the full flow.

**Rules:** a generated itinerary can be scheduled from today up to 90 days ahead, with a chosen date and start time. The itinerary is **recalculated for the chosen day of the week and time**; copying today's stops isn't enough. It shows the starting point used and doesn't treat "my current location" as guaranteed in the future. Saved plans stay on the device with a copy of the stops and the date they were calculated. Nothing can be scheduled in the past. Two itineraries can't overlap in time. The in-app calendar shows what is booked by day and as a list, with open, reschedule and delete.

**Acceptance:**

- A date out of range, an invalid time or a time clash is refused with a message.
- A place closed on the new day is replaced when replanning; with no possible itinerary, it shows the reason and saves nothing.
- A month with a booking opens the day's list; rescheduling checks again; deleting asks for confirmation; everything persists after restarting.
- A saved itinerary doesn't change by itself when the place's data changes: it shows the calculation date and allows replanning.
- Tests with a fake clock covering day changes, times past midnight, leap years and a hidden adult place.

### T15: Send an itinerary to the device's calendar

**Depends on:** T14.

**Rules:** an explicit action on a saved itinerary that is still in the future. It sends **one event per stop**, with start, end, place name and address; the description has the itinerary's name. The app opens the system's calendar interface and doesn't read the calendar, doesn't ask for read permission and doesn't sync changes. If the itinerary is edited later, the old events aren't updated. Exporting again may duplicate, so there is a warning. Since the app doesn't know whether the person confirmed, the message is "Sent to calendar", never "Added".

**Acceptance:**

- Cancelling on the system screen changes nothing; finishing creates the events with the right times and places.
- No calendar read permission is requested; there is no background sync.
- An itinerary with a hidden adult place isn't exported and doesn't reveal the name.
- Warnings about exporting again and about a changed itinerary appear before continuing.
- Sending tested with a fake adapter; native interface validated on Android and iOS before closing the task.

---

## Sprint 2: Itineraries that fit you

### T16: Ask whether the itinerary should use favorites

**Depends on:** T13 and T14.

**Rules:** before building a new itinerary, if there is at least one favorite compatible with the destination, radius, category, chosen time and 18+ filter, the app asks "Want to use your favorites in this itinerary?" with two clear actions. No option is selected by default. Closing the question cancels the generation. The answer applies only to that itinerary; it doesn't become a preference. An explicit request in the message ("use my favorites" or "no favorites") skips the question. Rescheduling an existing itinerary preserves the original answer; creating another asks again.

- **Use favorites:** compatible favorites get priority and, if there are stops, at least one is a favorite. If none fits, the app says why and offers to generate without favorites; it doesn't swap silently.
- **Don't use:** favorites are left out of that itinerary's stops.
- Surprise mode never asks and never uses favorites.

**Acceptance:**

- With no compatible favorite, no question appears.
- "Use" guarantees at least one favorite when a plan is possible; "don't use" produces no favorite stop.
- A hidden adult favorite doesn't count, isn't offered and isn't chosen.
- The assistant only picks favorites among the ids sent by the server; the local rule and the AI path have the same result.
- Tests cover cancelling, an explicit answer, compatibility by time and replanning.

### T17: "Surprise me"

**Depends on:** T14; doesn't depend on T16.

**Rules:** a visible button and a chat command. It builds an itinerary outside the usual using only real places: it excludes favorites, places saved in trips, the categories the person chose most (those that reached the habit threshold already used by the memory) and the session's earlier suggestions. Without enough history, it excludes favorites and saved places and doesn't pretend to personalise. It doesn't use favorites or ask about them.

Default: 2 stops, up to 3 hours and 3 km. If there is no option, it may widen once up to 5 km, showing the distance used. If there is still none, it shows "I didn't find anything different nearby" and offers to change the time/distance; it doesn't fall back to a usual category. "Another surprise" excludes the session's previous one. Only saving/scheduling counts as a choice in the memory; just viewing changes nothing. The reason for the surprise is factual: "you usually choose bars; this is a tourist attraction".

**Acceptance:**

- With no history, no favorite or trip place is chosen.
- With history, the itinerary avoids the usual categories and explains it without inventing personality traits.
- With 18+ banned, no adult place comes in; when allowed, one may come in, marked, without being mandatory.
- With no option after widening, no known place or favorite is used as a consolation.
- "Another surprise" changes the place when there is an alternative; saving reuses the scheduling from T14.
- Tests with fixed memory, a fake clock and a fixed seed; the path without AI keeps working.

---

## Sprint 3: Voice

### T18: Voice search on the map

**Depends on:** nothing.

**Rules:** a microphone in the search bar. Before the system dialog, it explains that the microphone is only used while the person speaks, that Kairos doesn't store the audio and that recognition uses the device's voice service, which may send audio to the system's provider. "Stop" accepts the recognised text and runs the normal search; "Cancel" restores the previous search. Once started, there is a single recording; it stops when leaving the screen, locking the device or sending the app to the background. The language follows the app.

**Acceptance:**

- The final text replaces the query and filters bubbles and list like a typed search.
- Cancelling doesn't change the search; a denied permission keeps the keyboard and doesn't repeat the request on every tap; a permanently denied permission offers a way to the settings.
- Microphone unavailable, no speech, no network or an error shows a message and preserves what was typed.
- No audio is recorded, logged or sent to the Kairos server.
- Tests with a fake voice adapter cover permissions, cancelling, lifecycle, language and failures.

### T19: Dictate a message to the assistant

**Depends on:** T18 for the voice service.

**Rules:** the same microphone inside the message field. The recognised text goes into the editable field and **isn't sent by itself**; the person reviews it and taps send. Cancelling restores the previous draft; an error keeps what was already written. Permissions, transparency, the limit of one capture at a time and stopping when leaving the screen are the same as in T18. Sending still goes through the chat's current path, including the id restrictions and the basic mode without AI.

**Acceptance:**

- Dictation fills in the field, can be corrected and only goes out when tapping send.
- Cancelling preserves the draft; a sending failure doesn't lose the text and allows another try.
- Without permission or a voice service, text chat works as usual.
- A dictated message follows the same rules as typed chat, including not mentioning places outside the list.
- ViewModel and widget tests with a fake adapter and a screen reader.

---

## Sprint 4: Public comments

### T20: Comment server, identity and moderation

**Depends on:** a persistent relational database set through `DATABASE_URL`. Without a database, the API answers unavailable and the app doesn't pretend to have comments.

**Rules:** a public comment tied to the place `(source, id)`, with no stars, likes, replies or photos. Plain text of 1 to 500 characters; HTML and URLs are refused. Nickname of 2 to 30 characters. A person keeps one active comment per place and can edit or delete their own. A submission repeated because of a network failure uses an idempotency key and doesn't duplicate.

**No login in this delivery:** the first publication creates an opaque device identity, with a secret kept in the phone's secure storage. The server stores only the hash, never the secret. The domain knows an author contract, not an "installation token"; in the future, login replaces that adapter and ties comments to the account without rewriting rules or screens. There is no email, password, account recovery or promise to keep authorship after reinstalling.

Moderation: anyone can report with a reason; one report per author and comment; three distinct authors hide the comment. An administrative endpoint protected by a secret allows hiding, restoring or deleting, with no visual panel at this stage. Limits per author and IP return 429. Don't keep coordinates, IPs or comment text in logs.

**Acceptance:**

- Reading, publishing, editing, deleting, reporting and listing with pagination work; only the author edits or deletes.
- Validation, idempotency, the report limit, hiding, administrative restoring and 429 are covered by tests.
- Restarting the server preserves comments and reports; an unavailable database becomes a handled error, not a lost comment.
- A test with the identity adapter swapped for a login identity proves that the domain doesn't change.
- In the demo, nothing is sent to the server or mixed with real comments.

### T21: Comments on the place panel

**Depends on:** T20.

**Rules:** a "Comments" section on every place, with a count. Reading requires no nickname; writing explains that the text will be public and asks for a nickname and acceptance of the rules once. Your comments have edit and delete; other people's, report. A sending error keeps the draft and the new attempt doesn't duplicate. The list loads in parts and keeps the last reading for offline use with the update time; publishing requires a connection. A hidden adult place doesn't open the section. In the demo, comments stay only on the device and carry the badge.

**Acceptance:**

- Empty, loading, error, offline, end of list and try again states exist and are tested.
- Creating, editing, deleting and reporting update the list without reloading the whole screen; cancelling an edit doesn't save.
- A failure to publish preserves the text; repeating doesn't create a duplicate comment.
- Count and list don't include hidden ones; a blocked adult place doesn't query or show comments.
- Long texts, 200%, screen reader, dark theme and language switch tested.

---

## Sprint 5: Widget and closing

### T22: Home screen widget on Android

**Depends on:** T13, T14 and T17.

**Rules:** home screen widget only. With a future or ongoing itinerary, it shows the itinerary's name, absolute date/time and first stop; tapping opens the itinerary. With no valid itinerary, it shows "Map" and "Favorites" shortcuts, with no invented suggestion. An itinerary with a hidden adult place is skipped. The widget reads a local copy of the data: it doesn't access the network, location, comments or the server. In the demo, it carries the badge. It updates when the app changes data, on returning to the app and through the system's periodic update; it uses an absolute date, without relying on "today" to stay correct if the update is late.

**Acceptance:**

- The states with an itinerary, without one, demo and invalid itinerary render correctly.
- Tapping the itinerary and the shortcuts opens the right screen; deleting or changing an itinerary updates the widget.
- Turning on the 18+ ban removes names and titles of itineraries with an adult place.
- No new network call, location or permission in the background.
- Tests for the snapshot contract, the state mapping and validation on the Android emulator with light/dark theme and accessibility.

### T23: Home screen widget on iOS

**Depends on:** T22 for the data contract and deep links.

**Rules:** same presentation and same privacy rules, in a WidgetKit extension with data shared through an App Group. The app writes the snapshot and requests a timeline update; the system decides when to update. With no shared data, it shows the empty state, never fake content. Home screen only, not the lock screen.

**Acceptance:**

- Build on macOS/Xcode, signed extension, App Group and deep links working on a simulator or device.
- States, 18+, demo, dark theme and updating after a change in the app validated on iOS.
- With no Mac/Xcode available, the task stays open; it isn't declared complete with only the code written.

### T24: Regression, documentation and closing

**Depends on:** all the previous ones.

**Rules:** go through the complete flows: mark a favorite → find it through search → use it in the itinerary → schedule → export → see it on the widget; surprise with 18+ banned; voice search and dictation; comment, edit, report. Update `docs/API.md`, `docs/DECISOES.md`, `docs/CONFERENCIA.md` and the README. Changes that contradict `docs/SPEC.md` need the person responsible to update the spec, since the agent can't edit it.

**Acceptance:** a matrix linking each business rule to the test that proves it; `./scripts/verify.sh full` green; end-to-end flow on Android and iOS validation where there is an environment; no skipped test, no item without an owner.

---

## When a task is finished

A task is **only done after it is merged into the main branch**, not when the tests pass locally. For each one:

1. A `feat/Txx-slug` branch created from the updated main branch, one task per session.
2. Tests proving the criteria written first; then implementation and refactoring.
3. Small commits in Conventional Commits, subject in Portuguese.
4. `./scripts/verify.sh quick` green; `full` for integration tasks and at closing. `qa-runtime` and `commit-validator` run, findings fixed.
5. Review approved, `git status` clean, no secret or forbidden file changed.
6. The runner pushes, opens the PR, waits for green CI and merges. The agent doesn't push or merge on its own.
7. Only then is the task marked as done and the dependent one started. Review fixes go back to the same branch and the same PR.

## Points of attention

- **Public comments change the nature of the product:** they require a persistent database, moderation and a content policy. Without `DATABASE_URL`, the feature is off and says so; it can't fall back to memory or to a hidden private comment.
- **iOS:** the widget and native calendar require a Mac with Xcode. This needs to be available in sprint 5 and for validating T15; otherwise, those tasks are blocked, not "almost done".
- **Suggested order:** T13–T15 first because they feed favorites into the itinerary, surprise and widget. Voice and comments are independent and can run in parallel if there is more than one person, as long as each task stays on its own branch and PR.
