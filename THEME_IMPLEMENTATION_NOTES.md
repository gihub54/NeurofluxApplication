# Custom themes – implementation och “overlay”-förtydligande

## Använder vi overlay?

**Nej.** Vi använder **ingen** overlay (ingen genomskinlig eller semi-transparent lager ovanpå innehållet).

- **Bakgrund** sätts med `.background(färg)` – det ritar ett lager **bakom** vyn (under innehållet).
- **Kort/rutor** får sin färg med `.background(theme.cardBackgroundColor)` eller `.listRowBackground(...)` – igen ett lager **bakom** innehållet.
- Inga `.overlay()` används för temafärger (overlay används bara t.ex. för ramar som `RoundedRectangle().stroke(...)`).

Så: temafärger är **bakgrundslager**, inte ett lager ovanpå som döljer eller “töcker” innehållet.

## Olika nyanser (kontrast)

- **Bakgrund** = `theme.backgroundColor` (mörkare).
- **Kort/rutor** = `theme.cardBackgroundColor` (ljusare).
- **Life Aspects-block** = **endast** kategori-färg (`categoryColor.opacity(0.1)`), **aldrig** temafärg.
- **Accent** = `theme.accentColor` (knappar, länkar, markörer).

Det ger tydlig separation: bakgrund mörkare, kort ljusare, så att de inte “blandas” visuellt.

## Var temafärger används

| Område | Bakgrund | Kort/rutor |
|--------|----------|------------|
| Life Aspects | `screenBackground` (ZStack) | Overall Summary: `theme.cardBackgroundColor` |
| Life Aspects-block (Social, Hobbies, …) | **Ej tema** – endast kategori-färg | – |
| Insights | `screenBackground` (ZStack) | Stress/Insight-kort, Actionable Tips, Life Block Adjustments: `theme.cardBackgroundColor` |
| Daily Journal | `screenBackground` (ZStack, `ignoresSafeArea`) | – |
| Add Entry (sheet) | `sheetBackground` (ZStack) | moodSection m.m.: `theme.cardBackgroundColor` |
| AI Coach | `screenBackground` (ZStack) | – |
| Calendar (month) | `gridBackground` på ScrollView | MonthView: `theme.cardBackgroundColor` |
| Calendar (week) | redan temabakgrund | header/weekHeader: `theme.cardBackgroundColor` |
| Sounds | `screenBackground` | SoundCard: temakontur + accent |
| Settings | `currentTheme.backgroundColor` på Form | `listRowBackground(settingsRowBackground)` = `theme.cardBackgroundColor` |
| More-menyn | `menuBackgroundColor` = `theme.cardBackgroundColor` | ram: `theme.accentColor` |

## Life Aspects-block (inga temafärger)

- `AspectCard` använder **bara** `categoryColor.opacity(0.1)` (blå, grön, lila, etc.).
- `.compositingGroup()` används så att kortet ritas i eget lager och inte påverkas av överordnad tint.
- Därmed ändras **inte** Life-blockens färg med tema – de behåller alltid sin kategori-färg.
