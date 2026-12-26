# Aikyaa family design guide

A shared visual reference for a third site that belongs beside **Aikyaa Collective** (travel, aikyaacollective.com) and **Aikyaa Wellness** (wellbeing, aikyaawellness.com). Values come from each site's public CSS and rendered pages. Anything labelled *Recommendation* is guidance for the new site, not something found on the existing ones.

## 1. Visual Theme & Atmosphere

Both sites are **slow editorial landing pages**: one thought per screen, large light serif headlines, warm paper backgrounds, deep forest green, and big nature or people photography. They feel like a letter from a thoughtful friend rather than a booking or product site.

**What makes them siblings**

- **One headline idea, half of it italic.** Nearly every heading starts upright and ends in green italic: "What are you *looking for?*", "Wellbeing is better *when it is shared.*" This is the strongest shared signature.
- **Forest green is the only strong UI colour.** Gold is a whisper: labels, numbers, thin lines.
- **Warm paper, never pure white, as the page background.**
- **Pill buttons with a circular icon** nested at the right end.
- **Pages open and close in green**: a dark photographic hero, then a rounded sheet sliding over it; at the end, a rounded forest footer.
- **Hairlines before boxes.** Lists and columns are separated by thin rules; cards are used sparingly.
- **Slow, soft motion** with long fades and small rises.

**How they differ**

| | Collective | Wellness |
|---|---|---|
| Mood | Cinematic, grounded, misty | Lighter, playful, dreamlike |
| Background | Bone fading to and from warm cream, with faint paper grain | Flatter bone with occasional parchment or glow |
| Small labels | Slate with a fading line | Gold with a short line |
| Imagery | Documentary-style nature and groups | The same, plus surreal and 3D scenes (chair on a grass hill, clock-headed man, sunflower walk) |
| Interaction | Hover lists, floating photo cluster | Scroll-driven stories, small interactive cards, week slider |
| Sub-pages | Same palette throughout | Women's and pregnancy pages move to milk, petal, sage and lilac |

**Voice**

- Calm, second person, permission-giving: "Come as you are." "There is space for you here."
- Short sentences with ordinary words. Often says what it is *not*, then what it is: "Travel can be more than a checklist."
- Benefits are feelings, not features. No urgency, discounts, statistics or exclamation-led selling.
- Button text is a gentle invitation: "Discover", "Join the Circle", "Explore Aikyaa", "Talk to us on WhatsApp".

## 2. Color Palette & Roles

### Primary Brand

| Colour | Collective | Wellness | Role |
|---|---|---|---|
| Forest | `#1a3c34` | `#1a3c34` | **Identical on both.** Buttons, footer, dark sections, icon circles |
| Forest hover | `#224b41` | `#24443b` | Solid button hover |
| Gold | `#8b6b2e` | `#92681a` | Thin rules, numbers, labels |
| Gold for small text | `#7a5c25` | `#92681a` | Uppercase labels on paper |
| Light gold | not used | `#c9a75c` | Labels on forest, focus outline |

### Text

| Role | Collective | Wellness |
|---|---|---|
| Headings | `#2d3748` | `#28313c` |
| Body | `#4a5568` | `#4a5260` |
| Italic emphasis on paper | `#1a3c34` | `#1f4237` |
| Italic emphasis on dark | `#f6e9cc` | `#ecdfc2` |

### Surface & Border

| Role | Collective | Wellness |
|---|---|---|
| Main paper | `#f7f5f0` | `#f4f0e8` |
| Warm paper | `#f6e9cc` | `#efe6d0` |
| Hairline | `#2d374824` | `rgba(40,49,60,0.14)` |
| Stronger line | `#2d374842` | not used |

### Sub-brand accents (Wellness women's and pregnancy pages)

Milk `#fbf7f1`, shell `#f3e9df`, petal `#eed7cd`, light petal `#f7e8e1`, sage `#a9c8b4`, light sage `#dcebe0`, deep sage `#4f7a66`, lilac `#dcd6ea`, turmeric `#d2b06a`, softer forest `#2f4a42`.

These pages keep the type, buttons and layout, and change only the tint. **That is the family's own method for making a sub-brand.**

### Shadows / Overlays

- Collective hero: layered `#122a22` tints, darker at the top, bottom and side edges and nearly clear in the middle.
- Wellness hero: `rgba(14,34,29,.78)` at the bottom fading upward.

### Recommendation for the third site

Keep forest, paper, ink and gold. Introduce **one** new accent tint of your own for warm-paper areas and illustrations, so the site is recognisable without leaving the family.

## 3. Typography Rules

- **Cormorant Garamond**, weight 400: every heading, list title, pull quote and large number. Italic is the emphasis style.
- **DM Sans**, weights 400 and 500: body, navigation, buttons, labels.
- Both are on Google Fonts. Collective also loads Playfair Display, but the captured headings all render in Cormorant Garamond, so the new site does not need it.

| Role | Font | Size, Collective | Size, Wellness | Line height | Letter spacing |
|---|---|---|---|---|---|
| Home hero | Cormorant 400 | `clamp(2.5rem,.9rem + 3.4vw,5.8rem)` | `clamp(39px,26px + 3.6vw,64px)` | 1.04 | -.015em / -.01em |
| Section heading | Cormorant 400 | `clamp(2.1rem, 1.1rem + 3.1vw, 4.6rem)` | `clamp(33.6px,17.6px + 3.1vw,62px)` | 1.03 / 1.08 | -.014em / -.005em |
| Small heading | Cormorant 400 | 27.68px at desktop | `clamp(22px,17.6px + 0.7vw,27.7px)` | about 1.15 | normal |
| Lead paragraph | DM Sans 400 | `clamp(1.04rem, .95rem + .32vw, 1.26rem)` | `clamp(16.5px,14.4px + 0.45vw,21px)` | 1.8 / 1.7 | normal |
| Body | DM Sans 400 | `clamp(1rem, .94rem + .2vw, 1.12rem)` | `clamp(16px,15px + 0.2vw,18px)` | 1.7 | normal |
| Button | DM Sans 500 | 1rem | 16px | 1.2 to 1.7 | .02em / normal |
| Label | DM Sans 500, uppercase | .72rem | 11.5px | 1.5 / 1.6 | .26em |

Rules of use:

- Never bold the serif. Size and italic carry the hierarchy.
- Italicise the phrase that holds the feeling, usually the last two to five words. One phrase per heading.
- Keep headings to two or three lines, balanced with `text-wrap: balance`.
- Keep lead paragraphs to a comfortable measure; Collective caps its lead at 36rem.

## 4. Component Stylings

**Navigation**
- Fixed. Transparent with light text over the hero; after scrolling it becomes translucent paper with blur (14px Collective, 16px Wellness) and a hairline beneath.
- Logo left, five plain links centred, one pill action right.
- Collective underlines the link on hover and for the current page. Wellness gives links a soft pill hover, and turns the bar forest over dark sections.

**Primary button**
- Fully rounded (999px), forest background, paper text, DM Sans 500.
- Height 56px on Collective, 50px on Wellness. The nested icon circle is 44px or 38px, in the reverse colours.
- Hover: slight green shift; the icon rotates 45deg (Collective) or slides 3px (Wellness).

**Secondary buttons**
- On paper: transparent with a thin line and a forest icon circle.
- On photos: glassy, thin light border, paper text. Collective blurs it by 10px.
- Third level: a plain text link with a 1px underline.

**Section label**
- Tiny uppercase line above the heading, followed by a thin line that ends or fades. When centred, a line sits on both sides.
- Wellness sub-pages use a small white pill with a dot or number instead.

**Selectable list with changing photo** (on both home pages)
- Left: serif rows split by hairlines. Inactive rows are faded; the active row is full-strength with a forest arrow circle.
- Right: a tall 4/5 photo that crossfades to match, with a caption at the bottom.
- Collective's rows also reveal one line of description and draw a 2px gold line across the top.

**Numbered principles**
- Four or five columns, usually on forest. Hairline on top, small "01" number, serif title, two or three lines of body.

**Photo frames**
- Radius 24px (Collective) or 22px (Wellness), usually 4/5 portrait.
- Collective overlaps a second small photo with a 6px paper border.

**Feature tiles** (Wellness)
- Uneven grid of coloured tiles, 24px radius and 26px padding. Title and line top-left, thin arrow circle top-right, illustration filling the lower part.

**Contact cards** (Collective)
- Thin outline, pale icon circle, serif title, short body, link at the bottom.

**Moving word strip**
- Small, widely spaced uppercase words with dots, fading at both ends. One loop takes 60s on Collective and 40s on Wellness.

**Questions list**
- Serif questions with a plus circle. Collective uses hairlines; Wellness uses white rounded cards.

**Footer**
- Forest, top corners rounded, serif column titles, muted paper links, thin divider, then logo and tiny copyright.
- Collective includes email signup. Wellness repeats the tagline and WhatsApp button and adds a faint seed-shaped watermark.

## 5. Layout Principles

**Grid and spacing**

| | Collective | Wellness |
|---|---|---|
| Content width | 1440px maximum | 1240px plus side margins |
| Side margin | `clamp(20px, 5vw, 96px)` | `clamp(20px,5vw,72px)` |
| Section top and bottom | `clamp(80px, 10vw, 176px)` | `clamp(80px,9vw,136px)` |

Wellness tightens its home page sections to `clamp(48px,5.2vw,76px)`.

**Section order, side by side**

| Step | Purpose | Collective home | Wellness home |
|---|---|---|---|
| 1 | Set the mood | Full-screen valley photo, headline left, short text and two buttons right | Full-screen photo collage, same arrangement at the bottom |
| 2 | Slow down | Moving word strip on a rounded sheet | Rounded sheet, chair on a hill, rotating gentle phrases, then word strip |
| 3 | Find yourself | "What are you looking for?" list with changing photo | "Little things that shape life" list with changing photo |
| 4 | Challenge the norm | "Travel can be more than a checklist" | "Constantly trying to optimise everything", then "What if…" |
| 5 | What we believe | Later on the page: four principles on forest | Ecosystem grid, then five principles on forest |
| 6 | Immersive moment | None on the home page | Scroll-driven walk through the seasons of life |
| 7 | Belonging | Community text with floating photos | Community text with a large photo and chat |
| 8 | What is on offer | Upcoming experiences, placed before community | Six feature tiles, then the first space (pregnancy) |
| 9 | Go deeper | Separate Journal page | Journal feature, then the bigger vision |
| 10 | Invitation | "Have a place, practice, or experience we should know about?" | "There is space for you here" |
| 11 | Close | Forest footer | Forest footer |

The shared story is **feel → recognise yourself → question the usual way → our belief → people → what we offer → gentle invitation**. The offer comes well after the feeling.

**Composition**

- Alternate split layouts (text one side, tall photo the other) with centred single-thought sections.
- Use at least one full-width forest section mid-page as a pause.
- Let backgrounds melt: Collective fades cream to paper to cream across sections rather than using hard edges.
- Collective's inner pages open with a centred headline over a photo that dissolves into cream.
- Leave more empty space than feels necessary.

**Radius scale**: 12px small, 18px inset photo, 24px cards and photos, `clamp(28px, 3.4vw, 48px)` for large sheets, 999px for buttons (Collective). Wellness uses 22px frames, 24px tiles and 32px sheets.

## 6. Depth & Elevation

| Level | Treatment |
|---|---|
| Base | Paper. Collective adds grain at .05 opacity |
| Separation | Hairlines, not shadows |
| Photo | Wide, soft shadow falling well below: `0 50px 90px -60px #2d374899` |
| Small floating photo | `0px 22px 40px -24px` in translucent slate |
| Sheet over hero | Large rounded top corners, `0 -24px 60px -30px #14282273` |
| Navigation and glass | Translucent colour plus background blur |

**Motion**

- Collective easing `cubic-bezier(.22, .7, .18, 1)`, .55s for hovers and 1.2s for slow moves.
- Wellness easing `cubic-bezier(0.22,0.61,0.36,1)`; content rises 18px and fades over 1.2s, each item .12s after the last.
- Collective's hero lines rise from behind a mask over 1.5s while the photo settles from a slight zoom over 2.8s.
- Collective's code includes GSAP, ScrollTrigger and Lenis for scrolling effects.
- *Recommendation:* turn off large movement when visitors have reduced motion switched on. Collective has rules for this; none were found in the Wellness home CSS.

## 7. Do's and Don'ts

### Do

- Start and end every page in forest green.
- Give each heading one italic phrase.
- Use real, unposed, warm-light photos of Indian places and people.
- Lead with a feeling or question; explain the offer later.
- Use one main action per section, and repeat the same main action across the page.
- Create one signature moment for the new site, as the hill chair is for Wellness.

### Don't

- Don't fill large areas with gold or use it for main buttons.
- Don't use a bold serif, a heavy sans headline or a third typeface.
- Don't use pure white pages, black text, neon, or hard drop shadows.
- Don't turn every section into a card grid.
- Don't use fast, bouncy or attention-seeking animation.
- Don't reuse a sibling's signature scene, photos, copy or product structure. Share the language, not the content.
- Don't combine every technique from both sites on one page.

## 8. Responsive Behavior

**Breakpoints found in the CSS**

- Collective: mainly 1180px, 1024px, 960px, 860px, 760px, 600px and 480px.
- Wellness home: 1080px, 1024px, 900px, 760px, 680px, 560px and 420px.

**Seen on a 390px phone screen**

- Links collapse into a two-line menu icon; Collective puts it in a thin circle.
- Hero text moves to the lower part of the screen, with buttons side by side beneath.
- Columns stack, and numbered principles become a hairline list.
- Collective's selectable list becomes always-open rows with small thumbnails. Wellness keeps it interactive, with the photo above.
- Section spacing drops to 56px on small Collective screens; side margins settle at 20px.
- Large footer and sheet corners shrink to 22px to 28px on Collective.

## 9. Agent Prompt Guide

### Starter tokens

*Recommendation:* a merged base for the third site, with every value taken from one of the two sources.

```css
:root {
  --forest: #1a3c34;
  --forest-hover: #224b41;
  --paper: #f7f5f0;
  --paper-warm: #f6e9cc;
  --ink: #28313c;
  --ink-soft: #4a5260;
  --gold-ink: #7a5c25;
  --gold-light: #c9a75c;
  --em-dark: #f6e9cc;
  --line: #2d374824;
  --accent: var(--paper-warm); /* replace with the new site's own tint */

  --serif: "Cormorant Garamond", Garamond, serif;
  --sans: "DM Sans", system-ui, sans-serif;
  --fs-hero: clamp(2.5rem, .9rem + 3.4vw, 5.8rem);
  --fs-h2: clamp(2.1rem, 1.1rem + 3.1vw, 4.6rem);
  --fs-h3: clamp(22px, 17.6px + 0.7vw, 27.7px);
  --fs-lead: clamp(1.04rem, .95rem + .32vw, 1.26rem);
  --fs-body: clamp(1rem, .94rem + .2vw, 1.12rem);

  --gutter: clamp(20px, 5vw, 96px);
  --section-y: clamp(80px, 10vw, 176px);
  --r-photo: 24px;
  --r-sheet: clamp(28px, 3.4vw, 48px);
  --ease: cubic-bezier(.22, .7, .18, 1);
}
```

### Suggested home page for the third site

1. Full-screen photo hero: headline left, short line and two buttons right.
2. Rounded paper sheet with a moving word strip.
3. "Which of these is you?" selectable list with changing photo.
4. One centred thought that questions the usual way.
5. The new site's own signature moment.
6. Four beliefs on forest.
7. What is on offer, as three to six tiles or an uneven grid.
8. Community, with real people.
9. Journal or stories.
10. Centred invitation with one button, then the forest footer.

### Example prompts

- "Build a hero using the starter tokens: full-screen warm landscape photo under a dark green overlay, Cormorant Garamond headline with an italic cream second line, short DM Sans text and two pill buttons in the right column. Stack on phones."
- "Build a split section: hairline list of serif options on the left, tall photo on the right that crossfades with the active row. Make it work with keyboard and touch."
- "Build a forest section with a gold label, a serif heading ending in italics, and four numbered columns with thin top lines."

### Checking a new page

1. Does each heading have one italic phrase, and is the serif never bold?
2. Is forest the only strong button colour?
3. Is there a clear feeling before the first offer?
4. Is there a pause section with almost nothing in it?
5. Could it sit between the two existing sites without looking like a copy of either?

Preserve the new site's own domain, information architecture and workflows. Transfer only the visual language: colour, type, spacing, shape, surfaces, motion and tone.
