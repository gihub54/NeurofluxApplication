# Bakgrundsfärg överallt – förklaring och lösning

## Finns det en begränsning?

**Nej.** Det finns ingen teknisk begränsning som hindrar temats bakgrundsfärg från att visas överallt. Problemet var **hur SwiftUI ritar bakgrunder**, inte att det saknades stöd.

## Varför syntes inte bakgrunden överallt?

I SwiftUI gäller följande:

1. **`ScrollView`** har en egen standardbakgrund (ofta systembakgrund – vit/mörkgrå). Den är **opak** och ritas ovanpå det som ligger bakom vyn.
2. **`NavigationView`** kan också rita egen bakgrund för navigationsstacken.
3. När vi lade **`.themedView(theme)`** på huvudcontainern (CustomTabView) lade vi till `theme.backgroundColor` **bakom** hela innehållet. Men varje flik (Life Aspects, Insights, Journal, AI Coach) innehåller en **ScrollView** som fyller skärmen och har sin egen opaka bakgrund. Därför doldes temats bakgrund av ScrollView:s standardbakgrund.

Alltså: temafärgen lades till på rätt ställe, men den täcktes av barnvyernas standardbakgrunder.

## Vad som är ändrat nu

Bakgrund sätts nu **explicit** på varje huvudskärm så att temats färg syns:

| Skärm | Ändring |
|-------|--------|
| **Life Aspects** | `ScrollView` + `.background(screenBackground)` |
| **Insights** | `ScrollView` + `.background(screenBackground)` |
| **Daily Journal** | `ScrollView` + `.background(screenBackground)` |
| **AI Coach** | `ZStack` med `screenBackground` som bottenlager + genomskinlig ScrollView |
| **Calendar** (fullskärm) | Innehålls-`Group` + `.background(screenBackground)` |
| **Sounds** (fullskärm) | `ScrollView` + `.background(screenBackground)` |
| **Settings** | Redan tidigare: Form med `.scrollContentBackground(.hidden)` + `.background(currentTheme.backgroundColor)` |

`screenBackground` är överallt definierat som:

- **Premium-teman (Ocean, Sunset, Forest):** `theme.backgroundColor` (temats mörkare bakgrund).
- **System/Light/Dark:** `Color(uiColor: .systemBackground)` (systemets vanliga bakgrund).

## Var bakgrund nu används

- **Huvudflikar:** Life Aspects, Insights, Journal, AI Coach – alla använder `theme.backgroundColor` när ett custom theme är valt.
- **Fullskärm:** Calendar och Sounds använder samma tema när de öppnas från More-menyn.
- **Settings:** Form-bakgrunden är redan temabunden.
- **Tab bar:** CustomTabBar använder redan `theme.backgroundColor` för premium-teman.

## Sammanfattning

- **Begränsning:** Nej – problemet var att SwiftUI:s standardvyer (ScrollView/NavigationView) ritar egna opaka bakgrunder ovanpå vår temabakgrund.
- **Lösning:** På varje huvudskärm sätts nu uttryckligen `.background(screenBackground)` (eller motsvarande) så att temats bakgrundsfärg används när ett custom theme är valt.

Om du vill att ännu fler vyer (t.ex. modala sheets som Analysis Input eller Paywall) ska använda temabakgrund kan vi lägga till det på samma sätt där.
