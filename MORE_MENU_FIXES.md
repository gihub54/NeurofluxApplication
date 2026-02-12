# More Menu Fixes - January 19, 2026

## Problem
Användaren rapporterade flera problem med More-menyn:
1. Menyn var för stor och tog upp hela skärmbredden
2. Calendar och Sounds stängdes direkt när man klickade på dem
3. När man gick in i Calendar/Sounds såg man bara en flik, inte alla 5 huvudflikar
4. Settings skulle inte visa flikar utan ha en stäng-knapp

## Lösning

### 1. Liten, Subtil Meny (Popup i Högra Hörnet)
- **Tidigare**: Full-width sheet som täckte halva skärmen
- **Nu**: Liten popup-meny (180px bred) i nedre högra hörnet
- Placerad precis ovanför "More"-fliken
- Grå overlay-bakgrund som kan klickas för att stänga menyn
- Shadow för att ge djup-effekt

### 2. Behåll Alla 5 Huvudflikar
- **Tidigare**: Calendar och Sounds öppnades som fullScreenCover och ersatte tab bar
- **Nu**: 
  - Calendar och Sounds renderas som overlays ovanpå TabView
  - TabView förblir synlig under hela tiden
  - Alla 5 flikar (Life Aspects, Insights, Journal, AI Coach, More) är synliga
  - Transition animation för smooth in/ut

### 3. Fix för Direkt Stängning
- **Tidigare**: dismiss() anropades direkt när man klickade
- **Nu**:
  - Menyn stängs först med animation
  - Delay på 0.25 sekunder innan Calendar/Sounds öppnas
  - Förhindrar att vyerna stängs direkt

### 4. Settings Separat
- Settings öppnas fortfarande som en `.sheet()` presentation
- Ingen TabView synlig
- "Done"-knapp i övre hörnet för att stänga
- Fungerar precis som tidigare

## Tekniska Detaljer

### Nya Filer
- `EnvironmentKeys.swift` - Environment values för att kontrollera Calendar/Sounds visibility

### Ändrade Filer
- `ContentView.swift` - Helt omstrukturerad med ZStack-approach
- `CalendarView.swift` - Lagt till stäng-knapp och environment key
- `SoundsView.swift` - Lagt till stäng-knapp och environment key

### Arkitektur
```swift
ZStack {
    TabView { ... }  // Alltid synlig
    
    if showingCalendar {
        CalendarView()  // Overlay med stäng-knapp
    }
    
    if showingSounds {
        SoundsView()  // Overlay med stäng-knapp
    }
    
    if showingMoreMenu {
        // Overlay + Popup i nedre högra hörnet
        MorePopupMenu()
    }
}
.sheet(isPresented: $showingSettings) {
    SettingsView()  // Separat sheet
}
```

### Användarflöde
1. Användare trycker på "More"-fliken
2. Liten popup-meny visas i nedre högra hörnet (ovanför flikarna)
3. Användare kan se alla 5 flikar under menyn
4. Klick på Calendar/Sounds:
   - Menyn stängs med animation
   - Efter kort delay öppnas Calendar/Sounds som overlay
   - Alla 5 flikar fortfarande synliga
   - Stäng-knapp (X) i övre högra hörnet
5. Klick på Settings:
   - Menyn stängs
   - Settings öppnas som sheet (utan flikar)
   - Done-knapp för att stänga

## Visuella Förbättringar
- Popup-meny: 180px bred, rundade hörn, shadow
- Smooth fade-in/fade-out animationer
- Grå overlay-bakgrund (20% opacity)
- Stäng-knappar: Grå X-circle-fill ikoner
- Konsekvent spacing och padding

## Testning
✅ More-menyn dyker upp i rätt position
✅ Alla 5 flikar synliga när Calendar/Sounds är öppna
✅ Ingen direkt stängning av Calendar/Sounds
✅ Settings öppnas utan flikar
✅ Smooth animationer
✅ Inga linter-fel

## Status: ✅ Klart
