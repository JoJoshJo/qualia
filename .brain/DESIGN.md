# QUALIA — DESIGN

> Look and feel. Reference mockups: design/mockups/qualia-screens.html and design/mockups/qualia-login.html

## Direction
Deep, calm, premium. Navy gradients with a soft gold glow, frosted glass, breathing 3D gold blobs, thin serif headings. Inspired by Sigma Software's meditation concept, Luma, and Nixtio on Dribbble.

## Colors (60-30-10)
| Token | Hex | Use |
|---|---|---|
| base (60%) | #1B2A41 | backgrounds |
| surface (30%) | #2E4459 | cards, sections |
| accent (10%) | #D9B26F | active items, primary buttons, progress |
| text | #F4EFE6 | main text |
| mist | #CCD6E0 | secondary text |
| ring | #4A6680 | subtle rings, orbs |

Gold gradient for buttons: #F0D08F → #C99A4F.
Background: navy gradient #22344F → #1B2A41 → #121D2E, plus a radial gold glow (rgba(217,178,111,.28)) from the top corner and a slate glow from the bottom.

## Type
- Headings: Fraunces, light (300), slightly tight letter spacing
- Body / UI: Inter 400 / 500 / 600

## Components
- Glass card: white 12% → 3% gradient, 1px white 14% border, blur 18, radius 24
- Pills: glass; active pill = gold gradient, navy text
- Primary button: gold gradient, navy text, radius 24, soft gold shadow
- Bottom nav: floating glass bar, gold active icon + dot
- Rows (journey days): glass; today = gold border; done = gold check; locked = 50% opacity + lock
- Photo cards: creator cover photo with dark gradient at the bottom for text

## Motion
- 3D blobs breathe (scale 1 → 1.07, slight rotate, 6s loop)
- Small slate orbs float (±8px, 5–7s)
- Player blob syncs to the breathing guide
- Login logo glow pulses (5s)
- Respect reduce motion: stop loops, keep fades

## Logo
The Qualia Experience podcast cover (circle) for now. Needs a separate app-icon version later.

## Assets
assets/images/photos (resized to 1600px tall, credits in assets/CREDITS.md):
- login-bg.jpg: login background
- journey-who-am-i / journey-finding-meaning / journey-returning-to-nature / journey-art-of-wonder
- category-meditate / category-walks / category-soundscapes / category-groups
- soundscape-rain / soundscape-ocean / soundscape-forest / soundscape-night
- empty-1 / empty-2 / empty-3: empty-state backgrounds

Full-size originals and spare options: design/photo-options (not in git).
3D blobs: to make in Spline (gold #D9B26F on navy), export looping video + PNG → assets/images/blobs.

## Transitions (added 2026-12-08)
Goal: the app feels smooth and continuous, like the Dribbble / Instagram references.
- Shared element (Hero): a cover image grows from the list into the detail page or player.
- Tabs: fade-through (old content fades and scales down slightly, new content fades in).
- Player: slides up as a sheet from the mini player; drag down to close.
- Lists: items fade and rise in with a short stagger on first load.
- Durations 250–450 ms, ease-out curves. Never block taps while animating.
- Reduce motion: replace movement with simple fades.
