# Decisions made during the work

| Date | Task | Decision | Reason |
|---|---|---|---|
| 2026-12-27 | preparation | The app is called Kairos everywhere; "rolê." (Figma) and "Bolhas" (kit) aren't used | Decision of the project owner |
| 2026-12-27 | T01 | Light theme with the Figma colours and dark theme with those of `docs/DESIGN.md`; the app follows the device's theme | Figma only has light screens and `docs/DESIGN.md` only defines dark values |
| 2026-12-27 | T01 | The colour type and the measurements live in `core/tema/`; each theme's values, in `app/tema/` | Screens can't import `app/`, according to `docs/ARQUITETURA.md` |
| 2026-12-27 | T01 | `API_URL` is required with `DEMO=false`; an invalid value opens a screen saying what to fix | Avoids an app that opens and fails on every query |
| 2026-12-27 | T02 | The server only has the demo source, with fictional places in São Paulo and Rio | The real sources belong to T11 |
| 2026-12-27 | T02 | A source that is down answers 503, not an empty list | The app needs to tell "there are no places" from "I couldn't query" |
| 2026-12-27 | T02 | The limit per IP uses the connection's address and ignores `X-Forwarded-For` | The header can be forged; behind a proxy it will be necessary to configure which ones are trusted |
| 2026-12-27 | T02 | `server/analysis_options.yaml` wasn't created, so the server has Dart's default analysis, without the lint rules | The file is protected by the harness, and the root one depends on `flutter_lints`, which the server doesn't have. The owner can create it with the content from `scripts/comecar.sh` |
| 2026-12-27 | T03 | Distance goes from 0 to 3 km on the scale from 112 to 56 dp; beyond that the bubble stays at 56 | The spec gives the sizes, but not the distances; 3 km is the default search radius |
| 2026-12-27 | T03 | Each bubble stays at the exact point or moves away along the line from the user; if the point is off screen, it stops at the edge; with no space, it goes to the group, even if a farther one fits in a free direction | Pulling it inwards would make a distant place look close, and the spec only allows moving away or grouping |
| 2026-12-27 | T03 | The reserved space includes the name and distance below the bubble | In Figma both labels are there and would cover the neighbouring bubble |
| 2026-12-27 | T04 | The list of cities ships with the app, with a local search | Works without a network or key, and what the person types doesn't leave the device |
| 2026-12-27 | T04 | OpenStreetMap images are recoloured in the app, in light and dark | Figma uses a lilac map, and the dark theme needs a dark map; this way one image source is enough |
| 2026-12-27 | T04 | The map doesn't rotate | The bubbles use the geographic direction, with north up |
| 2026-12-27 | T04 | On Android, the position comes from the system service, not Google Play | Google's opens a second dialog after the permission, and refusing it looks like GPS being off |
| 2026-12-27 | T04 | If the signal takes more than 12 s, the last known position up to 10 minutes old is used | Indoors GPS may not answer; an older position could be wrong |
| 2026-12-27 | T04 | The map images come from OpenStreetMap's public server only at this stage | Its usage policy doesn't cover a published app with many users; before publishing, change `TILE_URL` |
| 2026-12-27 | T05 | If the person leaves the screen when dragging the map, the bubbles are positioned from the middle of the screen; size and written distance are still to the person | Without the user in view there is nowhere for each bubble's line to start from, and everything would fall into the group |
| 2026-12-27 | T05 | Bubble with Figma's white ring and labels, plus the reflection and iridescent border of DESIGN.md | Figma rules, but the acceptance asks for the film and the icon |
| 2026-12-27 | T05 | The name under the bubble shrinks to 80% and is then shortened; the full name is on the panel and in the screen reader | Shrinking without limit would make long names unreadable |
| 2026-12-27 | T05 | In the demo, the places come from the app; far from São Paulo and Rio, the examples appear around the person with "Sample address" | The demo must work without a server and in any city |
| 2026-12-27 | T05 | The "Kairos" logo grows at most 30% with the device's text | It is already large; at 200% the header would take more than a third of the screen |
| 2026-12-27 | T05 | Figma's distance rings and north arrow are left out | The real map already shows scale and streets, doesn't rotate, and the rings would compete with the bubbles |
| 2026-12-27 | T05 | The sample photos came from the Figma file | Their origin and licence aren't recorded there; confirm before making the repository public |
| 2026-12-27 | T05 | In landscape with text at 200% all places may go to the "+N" group | There is no height for bubble and label; the group reads the names and, in T06, opens the list |
| 2026-12-27 | T05 | A malformed place still rejects the server's whole response | There is only data from our server for now; review in T11, with real sources |
| 2026-12-27 | T06 | "What to do now" also shows what starts in the next 24 hours, always with "Starts…" and the time | It is an event reported by the source; it helps those planning the night without pretending it is already happening |
| 2026-12-27 | T06 | "Directions" tries the device's maps app and, if there is none, Google Maps in the browser | Works without a key and without tying the person to one app |
| 2026-12-27 | T06 | Tapping "+N" opens the list of places that didn't fit | Without this they would be unreachable on small screens |
| 2026-12-27 | T06 | The place detail is a sheet that rises, not Figma's full screen; "5 min on foot" is left out | docs/DESIGN.md asks for the panel to rise; the walking time would be an estimate, and the spec only accepts facts |
| 2026-12-27 | T06 | In dark mode, the cards inside the panel use the background colour | The panel already uses the surface colour; with the same colour they would disappear |
| 2026-12-27 | T06 | The place's name on the panel grows at most 50% with the device's text | It already starts at 32; growing more, it would break words in half on narrow screens |
| 2026-12-27 | T07 | The server checks the source every 15 s per connection and is limited to 500 streams | Shows that the connection is alive and prevents someone from exhausting the server by opening many |
| 2026-12-27 | T07 | `aberto` goes in the JSON, but the app recalculates it from the opening hours | The change is visible to those reading the API, and the screen stays correct offline |
| 2026-12-27 | T07 | Polling, every 30 s, starts at the third drop in a row, or at the first if there is no data | A short glitch is solved just by reconnecting |
| 2026-12-27 | T07 | With the app off screen, connection and location are turned off | The spec forbids background location; it also saves battery |
| 2026-12-27 | T07 | Places are fetched again when the person walks 300 m; the map follows them, unless they dragged it | The bubbles change at each step without repeating the search or taking the map from where the person is looking |
| 2026-12-27 | T07 | The tests load the Inter font | The tests' default font is wider and made the measurements invalid for the real screen |
| 2026-12-27 | T07 | If location fails during use, the map stays at the last position, says so and retries every 15 s | On Android, turning GPS back on doesn't resume tracking; leaving the map because of it would lose what the person was looking at |
| 2026-12-27 | T08 | The search runs on the device, over the places already loaded | Answers right away, works offline and doesn't send what the person types |
| 2026-12-27 | T08 | "Open now" leaves out places without opening hours | Saying it is open without knowing would be inventing |
| 2026-12-27 | T08 | In landscape, the search is on the left and the map uses the rest | At the bottom, there would be no height left for the bubbles |
| 2026-12-27 | T08 | The highlight card disappears on a short screen or with large text | The map is the main thing; the same content is on the place's panel |
| 2026-12-27 | T08 | In landscape with the keyboard open, the results are next to the field | Between the header and the keyboard only one line fits; stacked, no result appeared whole |
| 2026-12-27 | T08 | The corners of the field and the panel follow `DESIGN.md` (16 and 24), not Figma's 26 and 28 | These are measurements used across the app; changing them only here would clash with the rest |
| 2026-12-27 | T08 | The "Now" card below the map comes from Figma, not from the task's criteria | It only uses events reported by the source and disappears when there are none |
| 2026-12-27 | T09 | Trips are kept in the app's preferences, behind a contract, and out of Android's cloud backup | They are few and small; the spec asks for local data, and the backup would take them off the device |
| 2026-12-27 | T09 | A saved place doesn't carry opening hours or events | They would go stale; when opened from the map, they come up to date |
| 2026-12-27 | T09 | The screen only changes after the trip has been saved | Showing as saved what wasn't saved would mislead the person |
| 2026-12-27 | T09 | "Explore" is a pill at the top of the map, where Figma puts it; with large text it becomes just the icon | The word helps understanding, but with large text it would squeeze out the place's name |
| 2026-12-27 | T09 | The city search uses the list that already ships with the app | Works offline and doesn't send third parties where the person is thinking of going |
| 2026-12-27 | T09 | Departure and return are chosen in separate calendars | This way the app explains why it refuses a return before the departure, instead of just blocking the tap |
| 2026-12-27 | T09 | Each saved place carries the demo mark | The trip may be opened later with another source, and a sample place can't pass as real |
| 2026-12-27 | T09 | A saved place far from the destination opens with the map around it, without showing a distance | Only the surroundings of the centre are loaded; otherwise, the place would come without opening hours |
| 2026-12-27 | T09 | On iOS, trips go into the device's backup; on Android, they don't | iOS preferences don't accept exclusion, and the backup belongs to the person's own account |
| 2026-12-27 | T09 | Corrupted trips on the device show an error and aren't deleted automatically | Deleting without asking would lose data; offering a fresh start is left for later |
| 2026-12-27 | T09 | Explore doesn't have Figma's "Suggested destination" and "Your current city" cards | The SPEC doesn't ask for destination suggestions, and the name of the current city would require a service that translates the coordinate |
| 2026-12-27 | T09 | In another city, the search stays on screen and the way back is above it or in the header | In Figma the way back takes the search's place, but search is also useful in the chosen city |
| 2026-12-27 | T09 | With text above 130%, the date is typed instead of chosen on the calendar | The calendar's numbers get cut |
| 2026-12-27 | T10 | The basic mode rules are only in the app; without a key, the server answers `"modo": "basico"` | The app already needs them in the demo, without a server; two copies would end up different |
| 2026-12-27 | T10 | Each question is independent, without sending the previous conversation | It is what the task's contract asks for; it costs less and sends less of the person's data |
| 2026-12-27 | T10 | The coordinate isn't sent to the Anthropic API, only the distance to each place | The model doesn't need it |
| 2026-12-27 | T10 | Up to 10 questions per minute from each IP | Each question with AI costs money |
| 2026-12-27 | T10 | The Anthropic API is called over HTTP | There is no official library for Dart |
| 2026-12-27 | T10 | The conversation is a screen, not a sheet over the map as in Figma | With the keyboard and large text, the sheet wouldn't let the answers be seen |
| 2026-12-27 | T10 | The assistant button disappears during a search or with the keyboard open | The map left over is small, and it would cover the bubbles found |
| 2026-12-27 | T10 | Differences from Figma in the conversation: title "Assistant", opening card in the colour of the messages and only before the first question, a square 56 button with an icon and Material's send icon | The name follows the SPEC, the space is left for the answers and Figma has no send icon |
| 2026-12-27 | T11 | Holidays, months and free text in `opening_hours` count as "opening hours not provided" | Translating by halves would show a place as open when it is closed |
| 2026-12-27 | T11 | The time zone comes from the place's position, with `lat_lng_to_timezone` and `timezone` | OpenStreetMap doesn't give the time zone, and without it there is no way to know whether it is open |
| 2026-12-27 | T11 | The sources receive a point rounded to a 1 km square, kept in memory for 1 h | People nearby use the same response, and the exact position doesn't leave the server |
| 2026-12-27 | T11 | With OpenStreetMap down, the list from the last 24 h is used; the time shown is still that of the check | Places change little, and open or closed is calculated on the spot |
| 2026-12-27 | T11 | An event with no end time leaves the list when it starts | Saying it is still going on would be inventing |
| 2026-12-27 | T11 | An event at a venue that isn't on OpenStreetMap becomes a place: music is a nightclub, film is a cinema, the rest is a tourist attraction | These are the SPEC's categories |
| 2026-12-27 | T11 | The tests' `ticketmaster.json` was written from the documentation; `overpass.json` is a real response, without phones and emails | There is no Ticketmaster key to record a response |
| 2026-12-27 | T11 | OpenStreetMap places appear without a photo | Each photo's licence would need its own credit |
| 2026-12-27 | T11 | The server uses real sources; `DEMO=true` in its environment turns on the fictional places | Fictional data only when asked for |
| 2026-12-27 | T11 | Fernando de Noronha has its time zone written in the code | The time zone package returns Conakry's, in Africa, for the island |
| 2026-12-27 | T11 | Events only go up to 24 hours ahead | That is as far as the panel shows events; beyond it, the place would appear without them |
| 2026-12-27 | T12 | The icon is a bubble with the assistant's sparkle, in Figma's purple | Figma has no icon, and the bubble is the app's central idea |
| 2026-12-27 | T12 | The walkthrough uses fake location, map images and trips, on the emulator and in the ordinary tests | It doesn't depend on the internet or touch the device's data |
| 2026-12-27 | T12 | The `--release` APK uses the development signature | Publishing to the stores is out of this version |
| 2026-12-27 | T12 | Ticketmaster places also appear without a photo | Without a key it wasn't possible to check the images or the rules for using them |
| 2026-12-27 | T12 | Problem in the harness: in `verify.sh full`, the emulator walkthrough replaces the demo's `app-debug.apk` with the test's | The walkthrough runs after the APK; swapping the order of the two steps in `scripts/verify.sh` solves it |
| 2026-12-27 | T01 | `DEMO` other than `true` or `false`, an impossible port, `API_URL` with `?` or `#` and an unknown marker in `TILE_URL` open the screen that says what to fix | They used to be accepted, and the app ignored the value or failed later |
| 2026-12-27 | T01 | Reading `--dart-define` is tested in another Dart process (`test/apoio/ler_ambiente.dart`) | The values are fixed at build time; this way the test runs in `verify.sh` without changing the harness |
| 2026-12-27 | T01 | The Material colours all come from the design; error messages use the text colour | The design doesn't define an error colour, and Material generated its own red |
| 2026-12-27 | photos | Places still come from OpenStreetMap, not Google Maps | Google only allows showing its places on a Google map, charges above the quota and forbids storing names, opening hours and photos; choice of the project owner |
| 2026-12-27 | photos | Wikimedia Commons photos for the places OpenStreetMap links to Wikidata or to a file; changes the T11 decision | They are free and come with author and licence, which the panel shows with the page link |
| 2026-12-27 | photos | A photo without a licence or, outside the public domain, without an author isn't used; a place without a photo keeps the colour and icon | Without this data credit can't be given, and another photo would pass as real |
| 2026-12-27 | photos | The address in OpenStreetMap's `image` is ignored | It points to third-party websites, with no licence stated |
| 2026-12-27 | bubbles | The bubble's size combines distance and status: open uses the full scale, without opening hours 80% of it and closed 40%, always between 56 and 112 dp; extends item 4 of the spec, which only mentions distance | Request of the project owner; 56 dp keeps the bubble readable and easy to tap, and a place without opening hours may be open |
| 2026-12-27 | bubbles | "Available" means open now, not having vacancies or crowd levels | Opening hours are the only fact the sources give; the spec forbids inventing crowd levels |
| 2026-12-27 | bubbles | Movement: the bubble sprouts, changes size gradually and makes a slow loop; a wave at the person's position; the panel appears in sequence. Everything stops with "reduce motion" | Cheerful without distracting: short, with no flashing colour and without delaying the tap |
| 2026-12-27 | photos | Without a link on the map, the photo of the place with the same name within 200 m on Wikidata is used | Checked in three cities: the pairs were the same place or its building |
| 2026-12-27 | photos | Images from official websites and searching by name on Commons aren't used | Of the 50 pages tested only 16 had an image, some were logos, Instagram links expire and nothing states a licence; searching by name exceeds Commons' usage limit |
| 2026-12-27 | panel | The website comes from OpenStreetMap, appears only as the domain and opens in the browser; without a website, the line doesn't appear | The full address can be long, and the domain says where the person is going |
| 2026-12-27 | photos | A place without a free photo uses the official website's sharing image, with credit and link; changes the earlier decision not to use it | Request of the project owner. The image has no licence: it is the use of a link preview, and `FOTOS_DOS_SITES=false` turns it off. Review before publishing the app |
| 2026-12-27 | photos | The website's image only counts if the page mentions the place's name and it is JPEG or WebP, 600x400 or larger, neither square nor a banner, without "logo" in the address | Across 105 websites from three cities, the rule removed every logo and left photos of the place |
| 2026-12-27 | photos | Mapillary, KartaView, Panoramax and searching by name on Commons and Openverse are left out | A street photo proves it was taken nearby, not that it shows the place; the others didn't respond, don't cover São Paulo or brought a photo of something else |
| 2026-12-27 | photos | The server only opens websites on public addresses, on ports 80 and 443, with time and size limits | The address comes from OpenStreetMap, which anyone can edit |
| 2026-12-27 | itinerary | The itinerary is built on the device, by rules, not by artificial intelligence | Request of the project owner for something free; no key or usage limit, and only with real places, times and distances |
| 2026-12-27 | itinerary | The options sheet generates a written request, which the conversation understands the same way as when typed | One path for both, and "try again" still applies |
| 2026-12-27 | itinerary | Only a place open during the whole visit comes in; without opening hours, only at the usual time for its kind, with a notice to check | Most places don't give opening hours, and the app can't claim they are open |
| 2026-12-27 | itinerary | Fixed visit time per kind, times the pace; walking in a straight line plus 30%, at 75 m per minute | There is no free source for this; the screen says the times are estimates |
| 2026-12-27 | bubbles | When space is short, a place with a photo competes for the spot as if it were four times closer; size, direction and order follow the real distance. Extends item 4 of the spec | Request of the project owner: most neighbours have no photo, and the map was left with only icons |
| 2026-12-27 | photos | Neighbours of the same kind, less than 150 m apart and with the same photo, become a single place | OpenStreetMap has MASP twice, as a museum and as a building, and the two bubbles appeared side by side |
| 2026-12-27 | settings | Its own screen, opened by the gear in the header; the date and place moved to a full line below | Request of the project owner; Figma doesn't have this screen |
| 2026-12-27 | settings | Adult places start hidden across the app, including in search, and turning them on asks for an 18+ confirmation | The default must suit any age; the confirmation is a declaration, without checking documents |
| 2026-12-27 | settings | Adult means strip club, swinger club, cinema with a minimum age of 18 or an explicit name; motels and brothels don't come in even with the option on | A minimum age alone would mark ordinary bars. Without a mark on OpenStreetMap, only the name is left, and it can be wrong |
| 2026-12-27 | settings | An adult place appears without a photo | The image from the website or Commons may be explicit |
| 2026-12-27 | settings | With "places without a photo" off, they disappear from the map, the highlight, the assistant and the itinerary, but search still finds them | The option is about what the app suggests; those who search already know what they want |
| 2026-12-27 | chatbot | An open model on Groq, not the free Gemini | Google uses the free plan's conversations and asks not to send personal data; the person's memory is personal data |
| 2026-12-27 | chatbot | The model understands and chooses; search, opening hours, travel and checking stay in the code | The model would invent places and times; this way each request uses only 2 calls of the quota |
| 2026-12-27 | chatbot | Memory only on the device; sensitive data (sexual orientation, religion, health, politics) is only saved with the person's yes | LGPD (Brazil's data protection law); the code checks by words whatever the model doesn't mark |
| 2026-12-27 | chatbot | Transitous and TomTom receive the position rounded to about 100 m; Groq doesn't receive it | The route doesn't need the front door |
| 2026-12-27 | chatbot | Reviews only through a link to Google Maps | There is no open source, and Google restricts storing its own |
| 2026-12-27 | chatbot | `scripts/check_commits.py` doesn't recognise Groq keys (`gsk` + `_`); a server test looks for them | The runner can't change `scripts/`; the request stands |
| 2026-12-27 | hosting | Server on Render's free plan, described in `render.yaml` | Choice of whoever leads the project; it uses the existing `Dockerfile` and the keys stay in the dashboard |
| 2026-12-27 | hosting | The person's IP only comes from a header when `CABECALHO_IP` says which | Behind Render everyone would have the same IP; without a proxy, anyone could forge the header |
| 2026-12-27 | hosting | Up to 20 itinerary requests per IP in 24 h; then, basic mode | Groq's free quota is a single one for everybody |
| 2026-12-27 | hosting | The app waits 75 s for the first response and says so after 8 s | The free server sleeps and takes about a minute to wake up |
| 2026-12-27 | palette | A palette of four blues instead of the Figma colours; the categories keep their own colours | Request of the project owner; in shades of blue, the categories couldn't be told apart on the map |
| 2026-12-27 | palette | The app and assistant icons are an arrow with bubbles around it, instead of the star | Request of the project owner |
| 2026-12-27 | English | English is the main language; Portuguese applies to devices in Portuguese | Request of the project owner, to reach recruiters abroad |
| 2026-12-27 | English | `tr(english, portuguese)` instead of Flutter's `gen-l10n` | Only two languages, and the `domain` texts, which can't import Flutter, also need them |
| 2026-12-27 | English | On the server, the language is kept in the request's `Zone` | People with different languages are served at the same time |
| 2026-12-27 | English | Code, API errors and internal documents remain in Portuguese | App users don't see them, and changing everything would break the contract between app and server |
| 2026-12-27 | README | The screenshots use `FOTOS_DOS_SITES=false` | Only freely licensed photos can go into the repository |
| 2026-12-27 | hosting | Without a response from `overpass-api.de`, places come from `overpass.private.coffee`, in up to six attempts | The main one refuses connections from Render; the other accepts any project, but sometimes answers that it is busy |
| 2026-12-27 | licence | Code under MIT; sample photos in CC0 or made for the project, instead of Figma's | The origin of the old ones wasn't known, and the repository will be public |
| 2026-12-27 | licence | Photos from official websites are off by default; changes the earlier decision | They don't have a free licence |
| 2026-12-28 | fix | When the person asks for LGBT places in the conversation, only places with OpenStreetMap's `lgbtq` mark come in; with none, the assistant says it didn't find any. If it comes only from their tastes, it is a preference | Filling in with ordinary places gave the same answer as any other request |
| 2026-12-28 | fix | "Sauna" became a kind of stop; one aimed at the LGBT public or with a minimum age of 18 counts as an adult place | Without the kind, the model was forced to choose another, such as a restaurant |
| 2026-12-28 | fix | In basic mode, a request for a sauna or an LGBT place gets a notice, without suggestions | The places on the app's map don't carry this information |
| 2026-12-29 | fix | Ice cream shop, bowling, beach, swinger and strip clubs became kinds of stop; `outro` marks what the app doesn't search for, and the answer says so | In the test with the real AI, it swapped these requests for a park or nightclub and claimed the place was what had been asked for |
| 2026-12-29 | fix | If the place doesn't match the words of the request, the notice is written by the code, not the model | The model praised the place as if it were what was requested |
| 2026-12-29 | fix | Without an LGBT request or taste, places aimed at that public go to the end of the list | "Clubs" and "gay clubs" gave the same first answer |
| 2026-12-29 | tourism | In outings, the order adds fame to distance, measured by how many languages OpenStreetMap has the name in | By distance alone, people visiting São Paulo got commercial buildings as famous sights; the source has no ratings or visits |
| 2026-12-29 | tourism | Zoo and aquarium, amusement park and market became kinds; museums and attractions are searched up to 12 km | They were common family and tourist requests with no kind of their own; from Copacabana, the Museum of Tomorrow was left out |
| 2026-12-29 | tourism | The code checks what the model got wrong in the test: "tomorrow" is never today, with rain there is no park or beach, and a text mentioning another place is replaced | With the real AI, all three happened |
| 2026-12-29 | tourism | Food in the middle of the itinerary is searched again near the previous stop, if the option is more than 2 km away | The options came from near the hotel: lunch was an hour away from the park |
| 2026-12-29 | reviews | The Google Maps link searches name, kind and city; the city is the one in the app's list within 15 km; beyond that, the address is used with the map centred on the place | Name with coordinates found nothing, and the name alone brought another place |
| 2026-12-30 | profile | The map's suggestion is chosen on the device, by rules, not by AI | It appears at every opening and change of city: it would use up Groq's quota, take long and send data without the person asking |
| 2026-12-30 | profile | The app remembers the kind of what the person opens (1 point), asks for (2), saves or goes to visit (3); with 3 points it becomes a habit. What they say counts more, and what they refuse is never suggested | A tap out of curiosity isn't a taste |
| 2026-12-30 | profile | With nothing from the profile nearby, the bar says so; it doesn't fill in with something else | Request of the project owner: only suggest what suits the person |
| 2026-12-30 | profile | An adult place doesn't count as a choice, and the bar doesn't repeat the sentence the person told it | This is intimate data, and the map is visible to others |
| 2026-12-30 | profile | Theatres and arts centres come onto the map as tourist attractions, with their own limit; `temas` says each place's finer kind | The SPEC sets five categories, and without this there was no theatre to suggest |
| 2026-12-30 | profile | Saunas, swinger and strip clubs only come into an itinerary if the person mentioned them | The model could use them to fill in an open request |
| 2026-12-30 | profile | Among the profile's places, the famous ones come first, by Wikipedia and the languages of the name; in itineraries, this now applies to theatres too | Request of the project owner: the bar showed Arena B3 before the Theatro Municipal |
| 2026-12-30 | profile | In basic mode, telling tastes isn't asking: suggestions come from the profile, one kind at a time | "I love theater and movies" only brought cinemas |
| 2026-12-30 | profile | The bar has an "Another suggestion" button, which disappears when there is no other place from the profile; the reason became shorter ("You like…") | Request of the project owner; the button takes width from the text |
| 2026-12-30 | chatbot | The model is only told that a place is aimed at the LGBT public, or welcomes it, if the person mentioned it in the request, the conversation or their tastes | In a request for "dinner and a bar", it said the bar matched the person's "inclusive vibe" |
| 2026-12-30 | profile | The highlight border uses the same measure as the suggestion bar, and only appears when the person has told or shown tastes | Request of the project owner; two different measures would be confusing |
| 2026-12-30 | details | Website, phone, Instagram, amenities and summary come from OpenStreetMap, Wikidata and Wikipedia | Request of the project owner; they ask for no key or payment, unlike Google Places and Foursquare |
| 2026-12-30 | details | Summary for only up to 40 places per language, and an optional `CONTATO` in the `user-agent` | Wikimedia now accepts 10 requests per minute from those who don't identify themselves, and 200 from those who do; the contact belongs to whoever runs the server, and only they decide to show it |
| 2026-12-30 | profile | The highlight border is a zigzag, with points of the same size on every bubble | Request of the project owner: colour-blind people can tell by the shape |
| 2026-12-30 | chatbot | Groq is the app's only AI; `ANTHROPIC_API_KEY`, `CHAT_MODEL` and the code that called Anthropic (T10) are removed | Request of the project owner: `/v1/roteiro` already answers everything, and `/v1/assistente` is only used without a key or quota, in basic mode |
| 2026-12-30 | README | The CI badge leaves the READMEs until GitHub provides machines again; the workflows don't change | The job stays at "Waiting for a runner", and the badge showed a failure without any test having failed |
| 2026-12-30 | T13 | The place's source comes from the start of the id (`osm-`, `tm-`); a demo place is always from the `demo` source | The server doesn't send the source in its own field, and this way the API contract doesn't change |
| 2026-12-30 | T13 | In the demo the list only shows demo favorites; outside it, only real ones. The others stay saved | Demo data is never mixed with real data |
| 2026-12-30 | T13 | The favorite also keeps the photo credit; opening hours, events and contacts are left out | The photo's licence requires the credit; the rest would go stale |
| 2026-12-30 | T13 | The distance is measured from the centre of the map, which is the person or the chosen city | It is the same distance as in the rest of the app |
| 2026-12-30 | T13 | A favorite saved without the adult mark isn't read, and the list shows an error | It could appear to someone who hid these places |
| 2026-12-30 | T13 | Where the search shortcuts don't fit, the favorites one becomes a heart in place of the magnifying glass | With text at 200% and the keyboard open, the list would be unreachable |
| 2026-12-30 | T13 | Marking a favorite doesn't count as a choice in the assistant's memory | The plan doesn't ask for it, and the memory would change the suggestions without notice |
| 2026-12-30 | T13 | When taking the map to an adult favorite, the header says "Saved place", not the name | The name would stay on screen after the person hides adult places |
| 2026-12-30 | T13 | The favorites shortcut also appears on the city choice | Without location there is no search bar, and the list would be unreachable |
| 2026-12-30 | T13 | An app with `DEMO=false` connected to a server in demo mode only shows those favorites after loading the places | Only the response says the server is in demo mode; when in doubt, the real ones apply |
| 2027-01-01 | T14 | Built from where the person is, the itinerary starts at the first stop; built in a chosen city, it leaves from its centre | The plan forbids counting on today's location, and the app promises not to store it |
| 2027-01-01 | T14 | The calculation keeps the stops that will be open during the visit, waits up to 1 hour and only then swaps: first for the same kind, then for another kind in the request | It is the same itinerary on another day, not a new one |
| 2027-01-01 | T14 | A stop without a substitute leaves, and the screen says how many left; only with no stops at all is nothing saved | A smaller itinerary is still useful, as long as this is clear |
| 2027-01-01 | T14 | The itinerary also keeps the stops of the original request, and every recalculation starts from them | A stop that didn't suit one day comes back when the new day allows it |
| 2027-01-01 | T14 | The period shown starts at the chosen time, even if the first stop opens later | It is the time the person set aside; each stop's time appears right below |
| 2027-01-01 | T14 | When rescheduling, there is no calculation offline | With the old opening hours, the app could book a closed place |
| 2027-01-01 | T14 | Travel between stops is estimated from the distance, also in AI itineraries | Today's bus lines and timetables don't apply to another day |
| 2027-01-01 | T14 | The chosen time uses the offset the place has today; recalculating uses the new one, if it changes | The server only gives the current offset; near daylight saving time there may be a 1-hour difference |
| 2027-01-01 | T14 | An itinerary with a hidden adult place appears as "Unavailable itinerary", with day and time, and can be recalculated or deleted | It takes up the time slot, and disappearing would make the clash notice look like a defect |
| 2027-01-01 | T14 | Demo and real itineraries don't appear together or clash | Demo data is never mixed with real data |
| 2027-01-01 | T14 | "My itineraries" is in Explore, next to "My trips" | That is where what the person planned already is |
| 2027-01-01 | T15 | The sending sheet lists the stops, and each tap opens one in the calendar | Android only opens the editor with one event at a time |
| 2027-01-01 | T15 | On iOS 16 or earlier, the app says it can't be sent | There the system screen only opens with read access to the calendar, which the plan forbids asking for |
| 2027-01-01 | T15 | The itinerary keeps which stops were opened in the calendar, with the time | It is what allows warning about repetition and about old events after rescheduling |
| 2027-01-01 | T15 | A demo event has "Demonstração:" (Demo) in its name | Outside the app there is no badge, and the place would look real |
| 2027-01-01 | T15 | The `add_2_calendar` package, with no permission at all | It opens the system screen on both platforms; a custom channel on iOS couldn't be built here |
| 2027-01-01 | T15 | If the app can't record the sending, it asks the person to check the calendar, not to try again | The event was already opened, and repeating would create another |
| 2027-01-01 | T16 | The server answers that there is a favorite that fits, and the app repeats the request with the answer | Only the server knows the stops, time and radius of a free-text request; it costs one more call to the model |
| 2027-01-01 | T16 | The app sends the Kairos server the ids of up to 200 visible favorites; the AI doesn't know they are favorites | Only this way can one be guaranteed or excluded; the hidden ones don't leave the device |
| 2027-01-01 | T16 | Adjusting an itinerary in the conversation keeps its answer, without asking | The plan only asks for the question on a new itinerary |
| 2027-01-01 | T16 | When adjusting, favorites come first, but aren't mandatory | The person may be asking to swap the favorite itself |
| 2027-01-01 | T16 | When rescheduling, if no favorite opens on the day, the app says so and offers to go on without them, only in that calculation | The plan forbids swapping silently, and the original answer doesn't change |
| 2027-01-01 | T16 | A place in a "no favorites" itinerary that became a favorite later stays in it when rescheduling | The person liked it there: removing it would be the opposite of what they want |
| 2027-01-01 | T17 | The surprise is always built by the app's rules, with or without AI | What is left out can't depend on the model, and the result is the same with no internet for the AI |
| 2027-01-01 | T17 | Without two places within 3 km, it looks for two within 5 km; only then does it accept one | The default is two stops, and the plan allows widening once |
| 2027-01-01 | T17 | 10 km only when the person taps "up to 10 km" | The plan limits automatic widening to 5 km and asks to offer changing the distance |
| 2027-01-01 | T17 | From the surprise, opening the place or tapping "Directions" doesn't count in the memory; scheduling is worth 3 points | The plan says only saving or scheduling counts |
| 2027-01-01 | T17 | If favorites or trips don't open, the surprise isn't built | A known place could appear as something new |
| 2027-01-01 | T17 | Hidden adult favorites are also left out of the surprise, without being mentioned | They are only used to exclude, and nothing about them appears |
| 2027-01-01 | T17 | What the person said they don't like is also left out | A surprise doesn't mean ignoring what they already refused |
| 2027-01-01 | T17 | The app sends `raio` and `alemDe` only in the surprise; `alemDe` is new on the server | The limit of 40 per category ran out before 3 km in a dense centre, and widening brought nothing new |
| 2027-01-01 | T17 | Scheduling or rescheduling a surprise only swaps a stop for another novelty; with none, the stop leaves | A trip or habitual place would come in as a consolation |
| 2027-01-01 | T17 | With adult places off, every answer in the conversation that has one disappears and gives way to a notice | It was built when the option was on; this applies to itineraries and suggestions too |
| 2027-01-01 | T17 | Those who usually go to tourist attractions get no place from that category, except theatres | The screen calls all of them tourist attractions, and the reason would contradict itself |
| 2027-01-01 | T17 | With no network to go farther, it shows the only nearby place, without a notice | The place is suitable, and "Another surprise" tries the network again |
| 2027-01-01 | T18 | The `speech_to_text` package, with the debug log off and without Bluetooth | It uses the device's own voice service, with no key or server; Bluetooth would ask for one more permission |
| 2027-01-01 | T18 | Voice is a feature of its own (`features/voz`), connected to the search field in `app/` | T19 uses the same one, and a feature can only import another's `domain` |
| 2027-01-01 | T18 | The partial text appears only on the sheet; the field changes when the speech ends | Cancelling doesn't need to undo anything |
| 2027-01-01 | T18 | Once the permission is refused, the app doesn't ask again until it is reopened, and always shows the way to the settings | Android doesn't reliably say whether the refusal is permanent, and the way works for both cases |
| 2027-01-01 | T18 | The recording stops by itself after 4 s of silence or 30 s in total | iOS doesn't say that the person stopped speaking |
| 2027-01-01 | T18 | The text being recognised isn't read by the screen reader | The microphone would hear the reader's voice |
| 2027-01-01 | T18 | The connections to the device moved from `app.dart` to `aparelho.dart` | The file was about to exceed 400 lines |
| 2027-01-01 | T18 | Spoke, stopped and nothing was recognised: the app waits 4 s for the text; with partial text, 2.5 s | The package doesn't say which capture a result belongs to; waiting reduces the chance of it falling into the next one |
| 2027-01-01 | T18 | In landscape at 640x360 with the keyboard open, the magnifying glass, the microphone and the clear button leave little space, and the text scrolls in the field | They are all necessary or helpful, and it is a rare screen |
| 2027-01-01 | T18 | "Quero uma surpresa para hoje" (I want a surprise for today) and "para mim" (for me) now count as requests (fix to T17) | "Para" (for) only points to someone else when it isn't followed by a time or "mim" |
| 2027-01-01 | T19 | Dictation goes after what was already written, instead of replacing it | Allows dictating in parts, and nothing typed is lost |
| 2027-01-01 | T19 | Anything beyond 500 characters is cut at the last word that fits | The server refuses more than that, and a notice under the field says that part was left out |
| 2027-01-01 | T19 | The microphone only opens again after the previous sheet finishes closing | The cancelled capture still exists during the animation, and the new sheet would inherit it |
| 2027-01-01 | T19 | "Surprise for tomorrow" starts at 14:00 and "tonight" at 19:00 (fix to T17) | These are the same times the app already offers when it finds nothing |
| 2027-01-01 | T20 | Postgres, through the `postgres` package | It is relational, has free offers and the package is pure Dart: the server remains a single executable |
| 2027-01-01 | T20 | The Postgres tests are in `server/test_banco`, outside `verify.sh` | The check runs without a database, and a skipped test would hide its absence; the same rules run in memory in `test/` |
| 2027-01-01 | T20 | The rules are in `Comentar`, and the database only stores | The same rules apply in the tests and on Postgres, and changing the database doesn't change them |
| 2027-01-01 | T20 | Three reports hide, and restoring closes the earlier ones | Otherwise the first report after the review would hide the comment again |
| 2027-01-01 | T20 | `GET /v1/moderacao/comentarios` lists the hidden ones | Without it, whoever moderates couldn't find the comments to review |
| 2027-01-01 | T20 | Deleting clears the nickname and text and keeps the row | A submission repeated because of a network failure would bring back what the person deleted |
| 2027-01-01 | T20 | Those whose comment was hidden can delete it and publish another | Deleting is the person's right, and the new one can also be reported |
| 2027-01-01 | T20 | 20 new identities per day per IP | Three identities hide a comment; a tighter limit would get in the way of people sharing the same network |
| 2027-01-01 | T20 | The server doesn't check whether the place exists, only the id's format | It would require a query to OpenStreetMap per comment |
| 2027-01-01 | T20 | `docs/SPEC.md` still leaves user reviews out of this version | Only the person responsible can change it; plan v2 asks for the comments |
| 2027-01-01 | T20 | The address filter lets "exemplo . com" and "Exemplo.Com" through | Closing everything would refuse common sentences without a space after the full stop; the app doesn't open addresses from comments, and there is reporting |
| 2027-01-01 | T20 | The limits are kept in memory and restart with the server | There is only one copy of the server, and storing them would require recording the IP |
| 2027-01-01 | T20 | "Surprise for later" uses the next time offered, 14:00 or 19:00 (fix to T17) | These are the same times the app already offers when it finds nothing |
| 2027-01-01 | T21 | The comment identity is only created when the person publishes or reports, and is kept in the system's vault (`flutter_secure_storage`) | Reading shouldn't create anything on the server, and the secret is what proves whose comment it is |
| 2027-01-01 | T21 | If the vault doesn't open, the submission fails instead of creating another identity | Changing the identity would take the person's comments away from them |
| 2027-01-01 | T21 | The draft of a new comment lasts while the app is open; that of an edit, while the sheet is open | Cancelling an edit can't save anything, and nobody asked for drafts between sessions |
| 2027-01-01 | T21 | Offline, it shows up to 20 comments from the last 30 places opened | It is enough for reference, and the device doesn't accumulate endlessly |
| 2027-01-01 | T21 | The person's own comment appears first, outside the list's order | They find it without going through the pages |
| 2027-01-01 | T21 | On reopening the place, the app doesn't remember what the person already reported | The server accepts the repetition without counting twice |
| 2027-01-01 | T21 | Two sample comments on Bar do Pátio, with the badge | Shows the list in the demo; the other places show the empty state |
| 2027-01-01 | T21 | Editing and deleting never create another identity: without the author's, the app says the comment remains public | A new identity isn't the person's, and the app would say it deleted what is still up |
| 2027-01-01 | T21 | On Android, the vault isn't erased when it fails (`resetOnError: false`); if it breaks for good, only reinstalling allows commenting again | The package's default would change the identity without notice |
| 2027-01-01 | T22 | The widget talks to the app through its own channel, without the `home_widget` package | The package brings WorkManager, which adds permissions, and T22 accepts no new one |
| 2027-01-01 | T22 | The app stores up to 20 allowed itineraries, already written out; the widget chooses the first one that hasn't ended | It switches itineraries by itself, without waking the app, and a hidden place never even reaches its data |
| 2027-01-01 | T22 | If the itineraries don't open, the widget shows the shortcuts | Keeping the old one could show a deleted or hidden itinerary |
| 2027-01-01 | T22 | When the device's language changes with the app closed, the itinerary on the widget only changes when it opens; until then, both languages may appear | The text comes ready from the app, and the alternative would repeat the rules in Kotlin |
| 2027-01-01 | T22 | With very large text and a long title, the widget cuts the first stop | The date and the badge matter more, the screen reader gets everything and the widget can be enlarged |
| 2027-01-01 | T22 | Tapping the widget closes whatever another app opened over Kairos in the same task | Without this there could be two copies of Kairos, and the old one would rewrite itineraries already deleted |
| 2027-01-01 | T23 | The iOS widget sources stay out of `Runner.xcodeproj` until someone connects them on a Mac | Without Xcode it can't be checked; a hand-written target could break the iOS app build |
| 2027-01-01 | T23 | The iOS widget's timeline has an entry at the end of each itinerary | The next one takes over on time, without waking the app or using up system updates |
| 2027-01-01 | T23 | The task remains open | The plan requires build, signature, App Group and taps seen on iOS, and there is no Mac |
| 2027-01-01 | T23 | On iOS, the itinerary is marked as private and the extension asks for data protection | Today View shows home screen widgets with the device locked, and T23 doesn't want the itinerary there |
| 2027-01-01 | T24 | The QA fixes for T23 are on the T24 branch | The project doesn't allow moving branches, and T24 was already open |
| 2027-01-01 | T24 | The full walkthrough uses fake services on the emulator too | Real calendar, voice and server need an account, speech and a database; each was seen separately, as the requirements check says |
| 2027-01-01 | T24 | With 18+ banned, trips also hide the adult place, without removing it from the trip | The filter applies across the app; the saved copy used to lose the adult mark, and now keeps it |
| 2027-01-01 | T24 | An adult place saved in a trip before this fix remains visible until it is saved again | The mark wasn't recorded at the time, and guessing from the name or category would be inventing |
| 2027-01-01 | T24 | Recalculating a "no favorites" itinerary keeps a stop that became a favorite later | The answer applies to choosing the stops; swapping one the person already accepted would be a surprise |
| 2027-01-01 | README | The comments image comes from the demo, with the badge on screen; the others use real places | A sample comment on a real place would look like someone's opinion |
| 2027-01-01 | T25 | Optional login comes into scope, although `docs/SPEC.md` lists it as out | The plan in `docs/autentificacao.md` asks for it; the spec can only be changed by hand |
| 2027-01-01 | T25 | Accounts on Firebase Authentication, Spark plan, with email and password only | It is free, asks for no payment method and takes care of password, session and emails |
| 2027-01-01 | T25 | Spark quotas read on 2027-01-01: 3,000 active users per day, 100 new accounts per hour per IP, 1,000 confirmation emails and 150 password recovery emails per day | From firebase.google.com/docs/auth/limits, which has no date and warns it may change; the one for users per day is cited for Identity Platform |
| 2027-01-01 | T25 | The Firebase configuration comes through `--dart-define`, without `google-services.json` | Nothing from anyone's project stays in the repository; the app builds without it |
| 2027-01-01 | T25 | `AUTH_PROVEDOR=firebase` with missing values shows a configuration error; empty, the app goes on without accounts | Whoever asked for accounts needs to know they made a mistake; whoever didn't loses nothing |
| 2027-01-01 | T25 | In the demo, accounts stay in memory and disappear when the app closes | Storing a password, even a fake one, isn't worth the risk |
| 2027-01-01 | T26 | A new password needs 8 characters, without requiring symbols | Length protects more than a symbol rule; Firebase would accept 6 |
| 2027-01-01 | T26 | Leaving the screen in the middle of a submission doesn't undo the sign-up or sign-in, it just doesn't touch the next screen | The request has already left the device, and the Account screen shows how it ended |
| 2027-01-01 | T26 | The label of the account fields is above them, not inside | With text at 200%, it was cut inside the field |
| 2027-01-01 | T27 | 60 s between emails of the same kind, counted only in the app's memory | Protects the free quota (150 password and 1,000 confirmation emails per day); Firebase has its own limit for those who reopen the app |
| 2027-01-01 | T27 | Without confirming the email, a signed-in person reads, but doesn't publish, edit, delete or report | Same rule for every write; the app checks with the provider before refusing |
| 2027-01-01 | T27 | Password recovery always answers with the same sentence | Doesn't reveal who has an account |
| 2027-01-01 | T27 | The typed email goes to the recovery screen outside the route's address | Addresses may end up in logs |
| 2027-01-01 | T27 | In the demo, tapping "I've opened the link" confirms the email | No email is sent, and the notice on screen says so |
| 2027-01-01 | T28 | Whoever is signed in always writes through the account; without a token, the submission fails instead of going out through the device | Publishing under another identity without notice would leave the comment outside the account |
| 2027-01-01 | T28 | A 401 renews the token once; on the second, the app signs out and says so, without deleting the draft | Avoids a loop of requests and losing text |
| 2027-01-01 | T28 | Switching accounts deletes the comment readings and the nickname from the device, but not the anonymous identity | The repeated nickname would link one person to the other; the identity is the only proof of the anonymous comments |
| 2027-01-01 | T28 | Password screens use `FLAG_SECURE` on Android; on iOS there is no equivalent, and the hidden field is enough | The acceptance asks for the password to be out of screenshots |
| 2027-01-01 | T28 | With the session refused or accounts off on the server, reading goes on without identification | Reading doesn't depend on an account |
| 2027-01-01 | T29 | The Firebase token is checked with `pointycastle` and our own JWT reader, with RS256 fixed | Avoids the admin SDK, which asks for a service key; accepting the token's algorithm would allow forging one |
| 2027-01-01 | T29 | The account becomes an HMAC of the Firebase id with `SEGREDO_DE_CONTA` | Whoever reads the database can't find out whose it is; changing the secret separates accounts from comments |
| 2027-01-01 | T29 | An invalid account token answers 401 when reading too; an invalid device credential still counts as none | The app needs to know it must renew the token |
| 2027-01-01 | T29 | With Google down, keys already stored remain valid past their period | A Google outage doesn't bring down those already using it; with no stored key, 503 |
| 2027-01-01 | T29 | An unknown key triggers a new fetch at most once per minute | Invented ids don't make the server fetch endlessly |
| 2027-01-01 | T30 | The link is a device-to-account table; comments keep who wrote them | Nothing is rewritten: two on the same place don't clash with the one-per-person rule, and repeating is harmless |
| 2027-01-01 | T30 | Bringing the comments to the account can't be undone | Returning them would require another credential; the screen warns first |
| 2027-01-01 | T30 | The question appears on the Account screen, not as a notice over the map; "Not now" leaves only the button | It is where the person is when signing in or confirming the email, and doesn't interrupt use |
| 2027-01-01 | T30 | The account and its devices are worth one report, even those made before linking | Otherwise the same person would count two or three times towards hiding |
| 2027-01-01 | T31 | Deleting removes data on the server first and the login last | The other way round, a failure midway would leave comments nobody could delete any more |
| 2027-01-01 | T31 | The server only deletes with the password typed less than 5 minutes ago, through the token's `auth_time` | A stolen token isn't enough to delete everything |
| 2027-01-01 | T31 | The deleted account is remembered for 30 days, by its pseudonym | The token is valid for up to an hour afterwards; keeping it forever would be data without a use |
| 2027-01-01 | T31 | The deleted account's reports remain, with randomly drawn authorship | Doesn't undo moderation or identify the person |
| 2027-01-01 | T31 | With the server down or comments off, the account isn't deleted | The app has no way to know whether there are comments of theirs stored; better to try again than to leave them behind |
| 2027-01-01 | T32 | Accounts only on Firebase Authentication, Spark plan, with email and password | Asks for no payment method; SMS, SMTP, a domain and other providers cost money or bring extra configuration |
| 2027-01-01 | T32 | Login is optional: only comments change with it | The app already worked without an account, and favorites, trips and memory remain only on the device |
| 2027-01-01 | T32 | An exhausted quota is shown as an error, without a queue or automatic resending | On Spark there is no charge; insisting would use up other people's quota |
| 2027-01-01 | T32 | The keyboard's "next" skips the show-password button | On the emulator it stopped there, and the next key showed the password |
| 2027-01-01 | T32 | The final Android version doesn't write information messages to the log | The Firebase library put the email of whoever signed in there; the debug version still does |
| 2027-01-01 | T32 | With an account, the app also sends the device's credential, in `x-aparelho` | Those who tapped "Not now" still owned what they wrote before, but the server treated them as someone else |
| 2027-01-01 | T32 | A half-finished deletion answers `conta_excluida`, and the app doesn't sign out | Signing out and in again became a loop; now the message says to repeat the deletion |
| 2027-01-01 | T32 | The draft of someone whose session expired disappears if another account signs in | One person's text appeared to the other |
| 2027-01-01 | T32 | Accepted as is: an anonymous submission simultaneous with the deletion may leave a comment without an owner | It requires linking, deleting and submitting at the same instant; locking every anonymous submission would cost more, and moderation can delete it |
| 2027-01-01 | assistant | Whoever answers the transport question gets the itinerary they had asked for: the server picks up the previous message | On its own, "Public transport" looked like a new subject to the model, which said "understood" and stopped |
| 2027-01-01 | assistant | An empty response from the model becomes "I didn't understand" | The app showed a message bubble without text |
| 2027-01-01 | map | During the gesture the bubbles stay attached to the map, and the layout is only redone every 72 dp, every 0.3 of zoom or when it stops | Redone at every frame, they jumped up to 184 dp and flickered; for moments, two may touch |
| 2027-01-01 | account | Without an account, the app invites the person to sign in once per opening, only after the map, with "Not now" and "Don't show again" | Request of whoever leads the project; the account remains optional, and those who have just signed out aren't invited |
| 2027-01-01 | account | An invitation that arrives while the person is typing doesn't appear in that opening | With a slow session, it closed the keyboard in the middle of the search |
| 2027-01-01 | README | The recording shortens the wait for the AI, and the caption says so | The response took about 20 s; without a cut, it would be almost only waiting |
| 2027-01-01 | README | The screen recording became an animated WebP instead of a GIF | With the new movement, the GIF was 6.5 MB, and the limit per file is 2 MB |
| 2027-01-01 | reminders | Scheduled itineraries notify through a local notification, a day and two hours before | Request of whoever leads the project; the SPEC excludes push notifications, and this one uses neither a server nor push |
| 2027-01-01 | reminders | The reminder has no exact time, and Android may delay it by up to about 1 h; that is why it is two hours before, not one | An exact time asks for another permission, which Android reserves for alarms and calendars |
| 2027-01-01 | reminders | Permission is requested when scheduling an itinerary or turning the option on, never when opening the app | It is when the person understands what it is for |
| 2027-01-01 | reminders | An itinerary with a hidden adult place doesn't notify | The notification appears to whoever looks at the screen, like the widget |
| 2027-01-01 | reminders | `compileSdk` went to 37 and Java 8 dates are converted for old devices | `flutter_local_notifications` requires both |
| 2027-01-01 | account | The app tells Firebase the person's language before each email | Without this, it goes out in the project's language |
| 2027-01-01 | account | The emails' sender name, SMTP and domain are set in the Firebase console, with the steps in COMO_RODAR | The app doesn't control the sender; SMTP through a dedicated Gmail is free, and no option guarantees the inbox |
| 2027-01-01 | README | Password screens were captured in a temporary version without the screenshot block, which didn't go into the repository | In the installed app, they come out black |
| 2027-01-01 | reminders | On opening the app, a reminder less than 1 h overdue that hasn't appeared yet is shown right away | Rescheduling everything deleted what Android was delaying |
| 2027-01-01 | English | The documents are now in English; file names, code identifiers, comments and test names remain in Portuguese. Changes the earlier decision | Request of the project owner, for readers abroad; renaming the code would change nothing for users |
| 2027-01-01 | English | `docs/SPEC.md`, `docs/ARQUITETURA.md` and `CLAUDE.md` keep the Portuguese original, with a copy in `docs/english/` | The harness protects them, and they are what the AI follows |
| 2027-01-01 | surprise | "Surprise me" became a fixed button above the message field, and an icon beside it when there is little height | Request of the project owner: after the first message it was only an icon in the header |
| 2027-01-01 | surprise | A refused kind ("no restaurants") stays out for the rest of the conversation, until the person asks for it; it also applies to the place's name | Otherwise the next tap on the button would bring back what the person had just refused |
| 2027-01-01 | surprise | Common typos, such as "supreenda", also count as the request | They went to the AI, which doesn't know the rules of the surprise |
| 2027-01-01 | visited | The history only has what the person marks with "I've been here", with the date of the mark | Deducing visits would require recording the location, which the spec forbids |
| 2027-01-01 | visited | One entry per place; marking doesn't count as a taste in the assistant's memory | Having been somewhere doesn't mean having liked it |
| 2027-01-01 | surprise | Refusals are read by rules, from a list of common ways to say them in both languages; an unusual sentence may not be understood | The surprise doesn't use the AI, so it works without a key, a quota or the demo's server |
| 2027-01-01 | visited | When every visited place is hidden or belongs to the demo, the list appears empty and doesn't offer to clear the history | Same as the favorites: saying that something is hidden would reveal it |
| 2027-01-01 | assistant | Clearing the chat also removes from the memory what that chat taught (tastes, personal data kept with "Lembrar", habit points of what was asked), going back to the memory without that chat; the transport and the points from opening or saving places stay | Request of the project owner: clear all of that session's preferences; the transport has its own option |
| 2027-01-01 | assistant | Transport by city is on by default and only applies to a chosen city; where the person is, the general one still applies | Request of the project owner: ask when the city changes |
| 2027-01-01 | assistant | The city is the nearest in the app's list, up to 30 km from the chosen point; farther than that, one answer serves all "other places" | Seeing a favorite on the map uses the place's name as if it were a city, and that name can be private |
| 2027-01-01 | assistant | The transport is kept by the city's name as shown; in another language, a city with a translated name is asked about again | Rare, and it only costs one tap |
| 2027-01-01 | assistant | In a city with no answer yet, the surprise uses the general transport, and public transport if there is none | It needs no answer to work, and the question stays at the top of a new chat; the AI itinerary does ask |
