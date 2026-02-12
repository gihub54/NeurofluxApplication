# Instruktioner för att lägga till ljud till TestApp

## Var du hittar gratis naturljud (Creative Commons):

### Freesound.org (Rekommenderat)
1. Gå till https://freesound.org
2. Sök efter följande ljud:
   - "rain loop"
   - "ocean waves loop"
   - "forest ambience"
   - "thunder storm"
   - "fire crackling"
   - "wind loop"
   - "stream water"
   - "white noise"

3. Filtrera på:
   - License: "Creative Commons 0" (helt gratis, ingen attribution krävs)
   - Duration: 30-120 sekunder
   - Format: WAV eller MP3

### Andra källor:
- **Zapsplat.com** - Gratis med konto
- **BBC Sound Effects** - Helt gratis för personligt bruk
- **YouTube Audio Library** - Ladda ner med youtube-dl

## Hur du lägger till ljudfiler i Xcode:

1. Ladda ner 8 ljudfiler (en för varje ljud)
2. Döp om filerna till:
   - `whitenoise.mp3`
   - `rain.mp3`
   - `ocean.mp3`
   - `forest.mp3`
   - `thunder.mp3`
   - `fire.mp3`
   - `wind.mp3`
   - `stream.mp3`

3. I Xcode:
   - Högerklicka på projektet "TestApp" i sidomenyn
   - Välj "Add Files to TestApp..."
   - Välj alla 8 ljudfiler
   - **VIKTIGT**: Markera "Copy items if needed"
   - **VIKTIGT**: Markera "Add to targets: TestApp"
   - Klicka "Add"

4. Verifiera att filerna lagts till:
   - Filerna ska synas i projektstrukturen
   - Klicka på projektet → Target "TestApp" → "Build Phases" → "Copy Bundle Resources"
   - Alla 8 ljudfiler ska finnas listade där

5. Bygg och kör appen - ljuden kommer nu att spelas upp!

## Tips:
- **Loop-ljud** fungerar bäst (söker efter "loop" eller "seamless")
- **Mono** är tillräckligt (mindre filstorlek än stereo)
- **44.1kHz** är standardfrekvens
- **MP3** med 128-192kbps är bra balans mellan kvalitet och storlek

