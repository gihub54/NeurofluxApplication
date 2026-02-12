# Kalenderbuggar - Felsökningsguide

## Bug 1: Händelser försvinner ibland när man trycker "Add"

### Möjliga orsaker:
1. **Race condition vid dismiss**: `dismiss()` anropas omedelbart efter `viewModel.addEvent()`. Om UserDefaults-sparningen eller state-uppdateringen inte hinner slutföras innan vyn stängs kan händelsen gå förlorad.

2. **Sheet presentation context**: När AddEventView presenteras som en sheet från CalendarView kan environment/state ibland inte propagera korrekt mellan vyerna.

3. **Minnesallokering**: Om en händelse med stor beskrivning eller specifika kategorier skapas kan JSON-encoding i `saveEvents()` misslyckas tyst.

### Felsökning:
1. **Aktivera debug-utskrifter**: Koden har redan print-statements:
   ```swift
   print("\n💾 === SAVING EVENT ===")
   print("   Title: '\(title)'")
   print("   Creating event with ID: \(event.id)")
   print("   Event added to viewModel")
   print("   Total events now: \(viewModel.events.count)")
   ```
   
   Öppna Console-appen (⌘+Space → "Console") och filtrera på "SAVING EVENT" för att se om händelsen faktiskt sparas.

2. **Kontrollera UserDefaults**: Efter att du lagt till en händelse som försvinner, kontrollera UserDefaults:
   ```swift
   // Lägg till i CalendarViewModel.saveEvents():
   print("📦 UserDefaults saved. Data size: \(encoded.count) bytes")
   if let reloaded = UserDefaults.standard.data(forKey: storageKey) {
       print("📥 Verification: Can read back \(reloaded.count) bytes")
   }
   ```

3. **Fördröj dismiss()**: Testa att lägga till en liten fördröjning:
   ```swift
   viewModel.addEvent(event)
   Task {
       try? await Task.sleep(nanoseconds: 100_000_000) // 0.1 sekund
       dismiss()
   }
   ```

### Rekommenderad fix:
Lägg till en `@Published var isSaving: Bool = false` i CalendarViewModel och vänta på att den blir false innan dismiss:

```swift
// I AddEventView:
@State private var isSaving = false

// I Save-knappen:
isSaving = true
Task {
    await viewModel.addEvent(event)
    isSaving = false
    dismiss()
}

// Gör AddEvent async i CalendarViewModel:
func addEvent(_ event: CalendarEvent) async {
    await MainActor.run {
        events.append(event)
        sortEvents()
        saveEvents()
    }
}
```

## Bug 2: Fel tid visas ibland när man trycker på ett tidsblock

### Möjliga orsaker:
1. **Endast timme, ingen minut**: `createDate(hour:)` sätter alltid `minute = 0`. Om användaren trycker längre ner i en 60-punkt hög timme-rad förväntar de sig kanske 10:30, inte 10:00.

2. **Date-objektet kan ha fel tidszon**: Om `date` (dagens datum) har en specifik tid som inte är midnatt kan DateComponents bli konstiga.

3. **Precision i touch**: Användaren kanske trycker på gränsen mellan två timmar och får fel timme.

### Felsökning:
1. **Logga det skapade datumet**:
   ```swift
   private func createDate(hour: Int) -> Date {
       var components = calendar.dateComponents([.year, .month, .day], from: date)
       components.hour = hour
       components.minute = 0
       let created = calendar.date(from: components) ?? date
       print("🕐 Created date for hour \(hour): \(created)")
       print("   From date: \(date)")
       return created
   }
   ```

2. **Kontrollera daysInWeek-datumet**: I WeekDetailView, `daysInWeek` skapar datum för varje dag:
   ```swift
   private var daysInWeek: [Date] {
       (0..<7).compactMap { offset in
           guard let day = calendar.date(byAdding: .day, value: offset, to: weekStart) else {
               return nil
           }
           var components = calendar.dateComponents([.year, .month, .day], from: day)
           components.hour = 0  // Detta finns redan
           components.minute = 0
           components.second = 0
           let normalized = calendar.date(from: components)
           print("📅 Day \(offset): \(normalized!)")
           return normalized
       }
   }
   ```

3. **Touch-position baserad tid**: För mer precision kan man använda `DragGesture` istället för `onTapGesture` för att få exakt Y-position:
   ```swift
   .gesture(
       DragGesture(minimumDistance: 0)
           .onEnded { value in
               let tapY = value.location.y
               let hour = Int(tapY / 60)
               let minute = Int((tapY.truncatingRemainder(dividingBy: 60)) / 60 * 60)
               let tappedDate = createDate(hour: hour, minute: minute)
               onAddEvent(tappedDate)
           }
   )
   ```

### Rekommenderad fix:
Uppdatera `createDate` för att acceptera minuter och använd touch-position:

```swift
private func createDate(hour: Int, minute: Int = 0) -> Date {
    let calendar = Calendar.current
    // Säkerställ att date är normaliserat till midnatt
    var dayComponents = calendar.dateComponents([.year, .month, .day], from: date)
    dayComponents.hour = hour
    dayComponents.minute = minute
    dayComponents.second = 0
    dayComponents.timeZone = calendar.timeZone
    
    let created = calendar.date(from: dayComponents) ?? date
    print("🕐 Created: \(created), from hour: \(hour), minute: \(minute)")
    return created
}
```

## Hur man reproducerar buggarna systematiskt:

### För Bug 1 (händelser försvinner):
1. Öppna Calendar
2. Tryck på olika tider snabbt efter varandra (3-4 händelser på rad)
3. Försök fylla i minimal information och spara snabbt
4. Kontrollera om några saknas efter varje tillägg

### För Bug 2 (fel tid):
1. Öppna week-vyn i Calendar
2. Tryck på olika positioner inom samma timme (topp, mitt, botten av 60px-blocket)
3. Notera vilken tid som förvalts i AddEventView
4. Testa olika dagar och veckor

## Debug-flaggor att lägga till:

```swift
// I CalendarViewModel
#if DEBUG
static var debugLogging = true
#else
static var debugLogging = false
#endif

func addEvent(_ event: CalendarEvent) {
    if Self.debugLogging {
        print("📝 [DEBUG] CalendarViewModel.addEvent called")
        print("   Thread: \(Thread.current)")
        print("   Event: \(event.id) - \(event.title)")
        print("   Events before: \(events.count)")
        print("   Events after append: \(events.count + 1)")
    }
    events.append(event)
    sortEvents()
    saveEvents()
}
```
