# Design

If `FIGMA_URL` is set in `.harness/config.env` and the Figma tools respond, Figma overrides this page:
read the file, extract tokens and follow the screens. If they don't respond, use what is below and record it in `docs/DECISOES.md`.

## Idea
The map is quiet, in sea tones; the bubbles are the only living thing. No cards, shadows or shine outside them.

## Tokens (`app/tema/`; no loose values in the screens)
| Use | Value |
|---|---|
| Palette | foam `#D1DDE9`, open sea `#89B7DE`, deep ocean `#2D6B98`, naval graphite `#262C37` |
| Background light / dark | `#F4F7FA` / `#262C37` |
| Map light / dark | `#D1DDE9` / `#262C37` |
| Surface light / dark | `#FFFFFF` and `#E4ECF3` / `#323B49` |
| Text light / dark | `#262C37` and `#4A5768` / `#D1DDE9` and `#A3B6C9` |
| Action light / dark | `#2D6B98`, white text / `#89B7DE`, text `#262C37` |
| Badge light / dark | `#89B7DE`, text `#262C37` / `#2D6B98`, white text |
| Nightclub, bar, restaurant, cinema, attraction | `#E86AA6`, `#F2894B`, `#7CCB8B`, `#7FA8F5`, `#5CC8C2` |

Spacing: 4, 8, 12, 16, 24, 32. Corners: panel 24, fields 16. Touch target: at least 48 dp.
These colours take precedence over Figma's. A category is never shown by colour alone (use an icon with it).

## Bubble
Photo cropped in a circle; thin film with a light reflection at the top left and an iridescent 1.5 dp border;
category icon at the bottom. Without a photo: category colour + icon. Floats up to 4 dp, in cycles of 4 to 6 s,
with different phases. On tap: shrinks to 0.94, springs back gently and the panel rises.
Size: 56 to 112 dp, bigger the closer it is; open uses the full scale, no opening hours 80% and closed 40%.
Entrance: sprouts in 480 ms, from the closest to the farthest. On opening or closing, it changes size in 480 ms.
On zoom and drag, the bubble stays attached to the map; when the map stops, it glides to its new place in about 0.4 s,
without overshooting. A bubble that loses its spot shrinks and disappears in 200 ms.
With "reduce motion", none of this animates.
A place that matches the person's memory: a 6.5 dp zigzag border in the action colour, outside the ring, which
is 2 dp. The shape, not just the colour, makes it stand out, because of colour blindness. The screen reader adds "matches your taste".
Favorite: a 14 dp heart on a disc in the action colour, at the top right; it pops in 320 ms when marked. The screen
reader adds "favorite".

## Screen
- Top left: "Explore somewhere else" icon. Top centre: name of the place and time of the update.
- Bottom: search bar. Above it, on the right: the assistant button and, next to it,
  the bar with a suggestion from the person's profile, in two lines. On short screens or with large text, the bar goes away.
- Every state has a screen: loading, empty, error, offline, no permission.
- System text at 200% must not cut content. The screen reader says "Bar do Zé, bar, 300 metres away, open".
