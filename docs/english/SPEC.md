# Product specification

English copy of [../SPEC.md](../SPEC.md). If the two differ, the original in Portuguese is the one that counts.

Working name: **Kairos**. Language: Brazilian Portuguese. Platforms: Android and iOS.

## Main screen: bubble map
1. The map fills the whole screen, with the user at the centre.
2. Around them float circular bubbles that look like soap bubbles. Inside each one, the photo of the place.
3. Categories: nightclub, bar, restaurant, cinema and tourist attraction.
4. Distance defines the bubble: the closer, the bigger (from 56 to 112 dp). Each bubble sits in the real geographic
   direction of the place. Bubbles don't overlap; if space runs out, the farthest one moves away or joins a "+N" group.
5. Bubbles float gently. With "reduce motion" turned on in the device, they stay still.
6. Tapping a bubble opens the place panel: photo, name, category, distance, open/closed, opening hours,
   address, **what to do now** and a "Directions" button (opens the maps app).

## Real time
7. Bubbles update without the user reloading: a place opens or closes, an event starts or ends, the user moves.
8. "What to do now" comes from facts: opening hours, events and sessions with a time. When there is no
   information, the screen says "No events listed". **Never** show crowd levels or an invented event.
9. All information shows the time of the last update. Offline: keeps the last data and says so.

## Search bar (bottom)
10. Search by name, category or simple intention ("bar open now"). The result filters the bubbles and appears as a list.

## Explore another place (icon at the top)
11. Opens the city search. On choosing one, the map goes there and shows the bubbles of that place.
12. The user creates a trip (name, destination, dates) and saves places in it. Trips stay on the device.
13. A visible button goes back to "where I am".

## Assistant (another corner of the screen)
14. A floating button opens a chat that suggests what to do based on the location, the time and the loaded places.
15. The assistant only mentions places from the list sent by the server. Each suggestion has a shortcut that opens the bubble.
16. The AI key stays only on the server. Without a key, the assistant uses local rules and identifies itself as basic mode.

## Location permission
17. Requested with an explanation before the system dialog. If denied, the app still works: the person picks a city.
18. Only while the app is in use. No background location. Coordinates don't go to logs and aren't stored on the server.

## Modes
- `DEMO=true` (default): runs without any key, with sample data and the "Demo" badge.
- `DEMO=false`: uses the server. OpenStreetMap works without a key; the other sources turn on when their key exists.

## Out of this version
Login, payments, booking, user reviews, publishing to the stores, push notifications.

> Later additions that go beyond this list, such as the optional account, comments and local reminders, are recorded in
> [../DECISOES.md](../DECISOES.md).
