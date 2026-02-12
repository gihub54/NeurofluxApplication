# ✅ Backend Setup Klar!

## Vad som har gjorts:

### 1. Backend (Node.js + Express)
- ✅ Skapad i `/Users/mattias/Desktop/TestAppBackend`
- ✅ Kopplar till OpenAI API
- ✅ Streaming fungerar
- ✅ Körs på `http://localhost:3000`

### 2. iOS-appen uppdaterad
- ✅ `MentalHealthViewModel` använder nu backend
- ✅ `AICoachViewModel` använder nu backend
- ✅ Modell ändrad från `llama3.2:3b` → `gpt-4o-mini`
- ✅ Endpoint ändrad från lokal Ollama → din backend

---

## 🚀 Hur du testar:

### Steg 1: Se till att backend körs

Öppna Terminal och kör:
```bash
cd /Users/mattias/Desktop/TestAppBackend
npm start
```

Du ska se:
```
🚀 Server running on http://localhost:3000
📡 Health check: http://localhost:3000/health
```

### Steg 2: Bygg och kör iOS-appen

1. Öppna `TestApp.xcodeproj` i Xcode
2. Välj simulator (t.ex. iPhone 15 Pro)
3. Tryck `Cmd + R` för att bygga och köra

### Steg 3: Testa funktionerna

**Testa AI Coach:**
1. Gå till "AI Coach"-tabben
2. Skriv ett meddelande, t.ex. "How can I reduce stress?"
3. Du ska få svar från OpenAI (GPT-4o-mini)

**Testa Mental Health Analysis:**
1. Gå till "Life Aspects"
2. Om du inte har en analys, tryck på refresh-ikonen
3. Beskriv dina problem
4. AI:n analyserar med OpenAI och skapar 10 life blocks

---

## 📝 Viktiga endpoints:

- **Health check**: `GET http://localhost:3000/health`
- **Chat (streaming)**: `POST http://localhost:3000/api/chat`

### Exempel på request:
```json
POST http://localhost:3000/api/chat
Content-Type: application/json

{
  "model": "gpt-4o-mini",
  "messages": [
    {"role": "user", "content": "Hello!"}
  ]
}
```

---

## 🔧 Felsökning:

### Problem: "Connection refused" i appen
**Lösning**: Se till att backend körs (`npm start` i Terminal)

### Problem: "API key error" i backend
**Lösning**: Kontrollera att `.env`-filen har rätt OpenAI API-nyckel

### Problem: Appen hittar inte backend
**Lösning**: 
- Simulatorn använder `localhost:3000` ✅
- Riktig telefon behöver din dators IP-adress (t.ex. `http://192.168.1.100:3000`)

---

## 📱 För att använda på riktig iPhone:

### Metod 1: Hitta din dators IP
```bash
ifconfig | grep "inet " | grep -v 127.0.0.1
```

Uppdatera sedan URL:en i `MentalHealthViewModel.swift` och `AICoachViewModel.swift`:
```swift
let backendURL = URL(string: "http://DIN-IP-ADRESS:3000/api/chat")!
```

### Metod 2: Deploya backend (rekommenderat för produktion)

**Vercel (gratis):**
```bash
cd /Users/mattias/Desktop/TestAppBackend
npm i -g vercel
vercel
```

Du får en URL som `https://din-app.vercel.app`

Uppdatera sedan i appen:
```swift
let backendURL = URL(string: "https://din-app.vercel.app/api/chat")!
```

---

## 💰 Kostnader (OpenAI):

- **GPT-4o-mini**: ~$0.15 per 1M input tokens, ~$0.60 per 1M output tokens
- **Exempel**: En mental health analysis (~2000 tokens) kostar ~$0.001 (mindre än 1 öre)
- **Gratis tier**: $5 kredit första månaden

---

## 🎯 Nästa steg:

1. ✅ Testa i simulatorn
2. ⏳ Testa på riktig telefon (behöver IP-adress eller deployment)
3. ⏳ Deploya backend till Vercel/Railway för produktion
4. ⏳ Lägg till API-nyckel rotation/säkerhet för produktion

---

**Allt är klart för lokal testning!** 🎉

Kör backend (`npm start`), bygg appen i Xcode, och testa!

