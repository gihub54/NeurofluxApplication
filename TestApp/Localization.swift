import Foundation

enum AppLanguage: String, CaseIterable {
    case en = "en"
    case sv = "sv"

    private static let languageKey = "app_language"
    private static let hasSelectedKey = "has_selected_language"

    static var current: AppLanguage {
        let raw = UserDefaults.standard.string(forKey: languageKey) ?? "sv"
        return AppLanguage(rawValue: raw) ?? .sv
    }

    static var hasSelectedLanguage: Bool {
        UserDefaults.standard.bool(forKey: hasSelectedKey)
    }

    static var suggestedFromDevice: AppLanguage {
        let code = Locale.current.language.languageCode?.identifier ?? "en"
        return code.hasPrefix("sv") ? .sv : .en
    }

    static func completeOnboarding(with lang: AppLanguage) {
        UserDefaults.standard.set(lang.rawValue, forKey: languageKey)
        UserDefaults.standard.set(true, forKey: hasSelectedKey)
    }

    static func migrateExistingUsersIfNeeded() {
        guard !hasSelectedLanguage else { return }

        let dataKeys = [
            "mental_health_analysis",
            "daily_journal_entries",
            "ai_coach_messages",
            "calendar_events",
            "ai_coach_memory"
        ]
        if dataKeys.contains(where: { UserDefaults.standard.data(forKey: $0) != nil }) {
            UserDefaults.standard.set(true, forKey: hasSelectedKey)
            return
        }

        if AIConsentManager.hasConsented {
            UserDefaults.standard.set(true, forKey: hasSelectedKey)
        }
    }

    static func set(_ lang: AppLanguage) {
        UserDefaults.standard.set(lang.rawValue, forKey: languageKey)
        UserDefaults.standard.set(true, forKey: hasSelectedKey)
    }

    var displayName: String {
        switch self {
        case .en: return "English"
        case .sv: return "Svenska"
        }
    }

    var flagEmoji: String {
        switch self {
        case .en: return "🇬🇧"
        case .sv: return "🇸🇪"
        }
    }
}

enum L10n {
    static var isSwedish: Bool { AppLanguage.current == .sv }
    
    static func overallSummary() -> String { isSwedish ? "Översikt" : "Overall Summary" }
    static func language() -> String { isSwedish ? "Språk" : "Language" }
    static func general() -> String { isSwedish ? "Allmänt" : "General" }
    static func account() -> String { isSwedish ? "Konto" : "Account" }
    static func appearance() -> String { isSwedish ? "Utseende" : "Appearance" }
    static func lifeAspects() -> String { isSwedish ? "Livsaspekter" : "Life Aspects" }
    static func insights() -> String { isSwedish ? "Insikter" : "Insights" }
    static func journal() -> String { isSwedish ? "Dagbok" : "Journal" }
    static func aiCoach() -> String { isSwedish ? "AI Coach" : "AI Coach" }
    static func more() -> String { isSwedish ? "Mer" : "More" }
    static func close() -> String { isSwedish ? "Stäng" : "Close" }
    static func done() -> String { isSwedish ? "Klar" : "Done" }
    static func cancel() -> String { isSwedish ? "Avbryt" : "Cancel" }
    static func settings() -> String { isSwedish ? "Inställningar" : "Settings" }
    static func calendar() -> String { isSwedish ? "Kalender" : "Calendar" }
    static func sounds() -> String { isSwedish ? "Ljud" : "Sounds" }
    static func seeMore() -> String { isSwedish ? "Visa mer" : "See more" }
    static func seeLess() -> String { isSwedish ? "Visa mindre" : "See less" }
    static func analyzed() -> String { isSwedish ? "Analyserad" : "Analyzed" }
    static func typeAMessage() -> String { isSwedish ? "Skriv ett meddelande..." : "Type a message..." }
    static func getStarted() -> String { isSwedish ? "Kom igång" : "Get Started" }
    static func startYourJourney() -> String { isSwedish ? "Påbörja din resa" : "Start Your Journey" }
    static func shareYourThoughts() -> String { isSwedish ? "Dela dina tankar" : "Share Your Thoughts" }
    static func yourThoughts() -> String { isSwedish ? "Dina tankar" : "Your thoughts" }
    static func analyzeWithAI() -> String { isSwedish ? "Analysera med AI" : "Analyze with AI" }
    static func analyzing() -> String { isSwedish ? "Analyserar..." : "Analyzing..." }
    static func newEntry() -> String { isSwedish ? "Nytt inlägg" : "New Entry" }
    static func recentEntries() -> String { isSwedish ? "Senaste inlägg" : "Recent Entries" }
    static func upcoming() -> String { isSwedish ? "Kommande" : "Upcoming" }
    static func today() -> String { isSwedish ? "Idag" : "Today" }
    static func tomorrow() -> String { isSwedish ? "Imorgon" : "Tomorrow" }
    static func yesterday() -> String { isSwedish ? "Igår" : "Yesterday" }
    static func scrollToTop() -> String { isSwedish ? "Scrolla upp" : "Scroll to top" }
    static func clearChatWhenAppCloses() -> String { isSwedish ? "Rensa chatt när appen stängs" : "Clear chat when app closes" }
    static func clearConversationHistory() -> String { isSwedish ? "Rensa konversationshistorik" : "Clear Conversation History" }
    static func clearAIMemory() -> String { isSwedish ? "Rensa AI-minne" : "Clear AI Memory" }
    static func clearHistoryConfirmationTitle() -> String { isSwedish ? "Rensa historik?" : "Clear history?" }
    static func clearHistoryConfirmationMessage() -> String { isSwedish ? "All konversationshistorik raderas. Personlighetsinställningar behålls." : "All conversation history will be deleted. Personality settings will be kept." }
    static func clearMemoryConfirmationTitle() -> String { isSwedish ? "Rensa AI-minne?" : "Clear AI memory?" }
    static func clearMemoryConfirmationMessage() -> String { isSwedish ? "Alla sparade fakta om dig (mål, stressorer, intressen m.m.) raderas." : "All saved facts about you (goals, stressors, interests, etc.) will be deleted." }
    static func personalitySettings() -> String { isSwedish ? "Personlighetsinställningar" : "Personality Settings" }
    static func personalitySettingsDescription() -> String { isSwedish ? "Anpassa hur AI-coachen kommunicerar. Inställningarna påverkar samtalsstilen." : "Customize how your AI Coach communicates with you. These settings help personalize the conversation style to match your preferences." }
    static func directness() -> String { isSwedish ? "Direkthet" : "Directness" }
    static func emotionalResponse() -> String { isSwedish ? "Känslomässig respons" : "Emotional Response" }
    static func detailLevel() -> String { isSwedish ? "Detaljnivå" : "Detail Level" }
    static func gentle() -> String { isSwedish ? "Mjuk" : "Gentle" }
    static func encouraging() -> String { isSwedish ? "Uppmuntrande" : "Encouraging" }
    static func direct() -> String { isSwedish ? "Direkt" : "Direct" }
    static func honest() -> String { isSwedish ? "Ärlig" : "Honest" }
    static func practical() -> String { isSwedish ? "Praktisk" : "Practical" }
    static func empathetic() -> String { isSwedish ? "Empatisk" : "Empathetic" }
    static func brief() -> String { isSwedish ? "Kort" : "Brief" }
    static func detailed() -> String { isSwedish ? "Detaljerad" : "Detailed" }
    static func communicationStyle() -> String { isSwedish ? "Kommunikationsstil" : "Communication Style" }
    static func responseLength() -> String { isSwedish ? "Svarslängd" : "Response Length" }
    static func empathyLevel() -> String { isSwedish ? "Empatinivå" : "Empathy Level" }
    static func clearHistoryFooter() -> String { isSwedish ? "Raderar all konversationshistorik. Personlighetsinställningar och profildata behålls." : "This will delete all conversation history but keep your personality settings and user profile data." }
    static func clearMemoryFooter() -> String { isSwedish ? "Raderar sparade fakta som AI:n har lärt sig om dig (intressen, mål, stressorer m.m.)." : "This will delete saved facts the AI has learned about you (interests, goals, stressors, etc.)." }
    static func aiPersonality() -> String { isSwedish ? "AI-personlighet" : "AI Personality" }
    static func directnessFooter() -> String { isSwedish ? "Dra åt vänster för mer direkt och ärlig ton, åt höger för mjukare och uppmuntrande ton." : "Drag left for more direct and honest tone, right for gentler and encouraging tone." }
    static func clearChatWhenAppClosesFooter() -> String { isSwedish ? "Rensar chattautomatiskt när du stänger appen." : "Clears chat automatically when you close the app." }
    static func emotionalResponseFooter() -> String { isSwedish ? "Hur mycket känslovalidering? Lägre = mer lösningsfokuserat, högre = mer emotionellt stöd." : "How much emotional validation should responses include? Lower values focus on solutions, higher values provide more emotional support." }
    static func detailLevelFooter() -> String { isSwedish ? "Hur detaljerade ska svaren vara? Lägre = koncisa, högre = mer utförliga." : "How detailed should responses be? Lower values give concise answers, higher values provide comprehensive explanations." }
    
    static func calendarMenu() -> String { isSwedish ? "Kalender" : "Calendar" }
    static func soundsMenu() -> String { isSwedish ? "Ljud" : "Sounds" }
    static func soundsMenuSubtitle() -> String { isSwedish ? "Lugnande ljud" : "Calming sounds" }
    static func settingsMenu() -> String { isSwedish ? "Inställningar" : "Settings" }
    static func settingsMenuSubtitle() -> String { isSwedish ? "Språk, tema m.m." : "Language, theme & more" }
    static func dailyJournal() -> String { isSwedish ? "Dagbok" : "Journal" }
    static func sevenDayAverage() -> String { isSwedish ? "7-dagars snitt" : "7-Day Average" }
    static func theme() -> String { isSwedish ? "Tema" : "Theme" }
    static func themeFooterPremium() -> String { isSwedish ? "Välj tema. Andra teman kräver Premium." : "Choose your preferred theme. Custom themes are exclusive to Premium members." }

    static func lifeAspectCategoryDisplayName(_ rawValue: String) -> String {
        if isSwedish {
            switch rawValue {
            case "Social Interaction": return "Socialt umgänge"
            case "Hobbies & Activities": return "Fritid och aktiviteter"
            case "Routine": return "Rutin"
            case "Health & Nutrition": return "Hälsa och nutrition"
            case "Education": return "Utbildning"
            case "Physical Activity": return "Fysisk aktivitet"
            case "Creative Outlet": return "Kreativitet"
            case "Basic Self-Care": return "Grundläggande egenvård"
            case "Future Planning": return "Framtidsplanering"
            case "Living Space": return "Boendemiljö"
            default: return rawValue
            }
        }
        return rawValue
    }

    static func whyItMattersText(for categoryRawValue: String) -> String {
        if isSwedish {
            switch categoryRawValue {
            case "Social Interaction": return "Sociala kontakter är grundläggande för psykisk hälsa. Forskning visar att starka relationer minskar stress, förbättrar humör och kan öka livslängden. Social isolering kopplas till högre grad av depression och ångest, medan meningsfulla möten frigör oxytocin och sänker kortisol."
            case "Hobbies & Activities": return "Fritidsaktiviteter ger viktig mental stimulans och stresslindring. Studier visar att hobbyer triggar dopamin, minskar ångest och ger en känsla av framsteg. Meningsfulla intressen är viktiga för balans och att undvika utbrändhet."
            case "Routine": return "En konsekvent rutin ger struktur och förutsägbarhet, vilket minskar ångest. Regelbundna vanor hjälper dygnet runt, sömn och känslan av kontroll. Rutiner gör vardagen mer automatisk så att du kan fokusera på det viktiga."
            case "Health & Nutrition": return "Kost påverkar mental hälsa via tarm–hjärna-axeln. En balanserad kost stöder signalsubstanser, stabiliserar humör och minskar inflammation kopplad till depression. Det du äter påverkar hur du mår och tänker."
            case "Education": return "Lärande stimulerar hjärnan och bygger motståndskraft. Ny kunskap och färdigheter stärker självkänslan, ger framsteg och kan skydda mot kognitiv nedgång. Lärande skapar nya kopplingar i hjärnan."
            case "Physical Activity": return "Fysisk aktivitet är ett av de mest effektiva sätten att förbättra mental hälsa. Regelbunden motion minskar depression och ångest, förbättrar sömn och sänker stresshormoner. Även promenader kan förbättra humöret tydligt."
            case "Creative Outlet": return "Kreativitet ger en hälsosam kanal för känslor och stress. Kreativa aktiviteter aktiverar belöningssystemet, främjar flow och kan vara meditativt. Kreativitet möjliggör självuttryck och hantering av svåra känslor."
            case "Basic Self-Care": return "Grundläggande egenvård är grunden för mental hälsa. Hygien, regelbunden mat och tillräcklig sömn påverkar humör och kognition direkt. Att försumma grundbehov kan leda till allvarligare problem."
            case "Future Planning": return "Mål och planer för framtiden ger riktning och hopp. Människor med tydliga mål har ofta mindre ångest och depression. Planering skapar känsla av kontroll och mening."
            case "Living Space": return "Din fysiska miljö påverkar mental hälsa. Städade och bekväma rum minskar stress och ökar fokus. Dagsljus och närhet till natur minskar ångest och förbättrar humör."
            default: return ""
            }
        }
        switch categoryRawValue {
        case "Social Interaction": return "Social connection is fundamental to mental wellbeing. Research consistently shows that strong social relationships reduce stress, boost mood, and can even increase longevity. Social isolation has been linked to increased rates of depression and anxiety, while regular meaningful interactions release oxytocin and reduce cortisol levels."
        case "Hobbies & Activities": return "Engaging in hobbies and activities provides essential mental stimulation and stress relief. Studies show that recreational activities trigger dopamine release, reduce anxiety, and provide a sense of accomplishment. Having meaningful interests is crucial for maintaining balance and preventing burnout."
        case "Routine": return "A consistent routine provides structure and predictability, which significantly reduces anxiety. Research shows that regular schedules help regulate circadian rhythms, improve sleep quality, and create a sense of control. Routines make daily tasks more automatic, freeing mental energy for more important decisions."
        case "Health & Nutrition": return "Nutrition directly impacts mental health through the gut-brain connection. Studies show that a balanced diet rich in nutrients supports neurotransmitter production, stabilizes mood, and reduces inflammation linked to depression. What you eat affects how you think and feel."
        case "Education": return "Continuous learning stimulates the brain and builds resilience. Research indicates that acquiring new knowledge and skills boosts self-esteem, provides a sense of progress, and can even protect against cognitive decline. Learning creates new neural pathways and enhances mental flexibility."
        case "Physical Activity": return "Physical activity is one of the most effective ways to improve mental health. Studies demonstrate that regular exercise reduces symptoms of depression and anxiety by releasing endorphins, improving sleep quality, and reducing stress hormones. Even moderate activity like walking can significantly enhance mood."
        case "Creative Outlet": return "Creative expression provides a healthy outlet for emotions and stress. Research shows that creative activities activate the brain's reward center, promote flow states, and can be meditative. Creativity allows for self-expression and processing of complex feelings in a non-verbal way."
        case "Basic Self-Care": return "Basic self-care is the foundation of mental health. Research demonstrates that maintaining hygiene, eating regularly, and getting adequate sleep directly affect mood and cognitive function. Neglecting basic needs can spiral into more serious mental health challenges."
        case "Future Planning": return "Having goals and plans for the future provides direction and hope. Studies show that people with clear goals experience less anxiety and depression. Planning helps create a sense of control and purpose, counteracting feelings of helplessness or aimlessness."
        case "Living Space": return "Your physical environment profoundly affects mental health. Research shows that organized, comfortable spaces reduce stress and improve focus, while natural light and access to nature decrease anxiety and boost mood. Creating a supportive environment is a powerful yet often overlooked factor in mental wellbeing."
        default: return ""
        }
    }
    static func themeFooterFree() -> String { isSwedish ? "Uppgradera till Premium för fler teman." : "Upgrade to Premium to unlock exclusive custom themes." }
    static func subscription() -> String { isSwedish ? "Prenumeration" : "Subscription" }
    static func premium() -> String { isSwedish ? "Premium" : "Premium" }
    static func free() -> String { isSwedish ? "Gratis" : "Free" }
    static func upgrade() -> String { isSwedish ? "Uppgradera" : "Upgrade" }
    static func notifications() -> String { isSwedish ? "Notiser" : "Notifications" }
    static func hapticFeedback() -> String { isSwedish ? "Haptisk feedback" : "Haptic Feedback" }
    static func version() -> String { isSwedish ? "Version" : "Version" }
    static func about() -> String { isSwedish ? "Om" : "About" }
    static func privacyPolicy() -> String { isSwedish ? "Integritetspolicy" : "Privacy Policy" }
    static func termsOfUse() -> String { isSwedish ? "Användarvillkor" : "Terms of Use (EULA)" }
    static func settingsTitle() -> String { isSwedish ? "Inställningar" : "Settings" }
    static func messagesRemainingToday(_ count: Int) -> String { isSwedish ? "\(count) meddelanden kvar idag" : "\(count) messages remaining today" }
    static func messageLimitReached() -> String { isSwedish ? "Meddelandegräns nådd" : "Message limit reached" }
    
    static func needsAttention() -> String { isSwedish ? "Behöver uppmärksamhet" : "Needs attention" }
    static func roomForGrowth() -> String { isSwedish ? "Utvecklingspotential" : "Room for growth" }
    static func doingWell() -> String { isSwedish ? "Bra" : "Doing well" }
    static func excellent() -> String { isSwedish ? "Utmärkt" : "Excellent" }
    static func whyThisMatters() -> String { isSwedish ? "Varför detta betyder något" : "Why this matters" }
    static func currentScore() -> String { isSwedish ? "Nuvarande poäng" : "Current Score" }
    static func actionSteps() -> String { isSwedish ? "Åtgärdsförslag" : "Action Steps" }
    static func shareThoughtsEmpty() -> String { isSwedish ? "Dela dina tankar och låt AI hjälpa dig förstå olika aspekter av din mentala hälsa" : "Share your thoughts and let AI help you understand different aspects of your mental health" }
    
    static func startYourDailyJournal() -> String { isSwedish ? "Påbörja din dagbok" : "Start Your Journal" }
    static func trackMoodThoughts() -> String { isSwedish ? "Logga humör och tankar varje dag för att bättre förstå din mentala hälsa" : "Track your mood and thoughts daily to better understand your mental health journey" }
    static func addFirstEntry() -> String { isSwedish ? "Lägg till första inlägg" : "Add First Entry" }
    static func trend() -> String { isSwedish ? "Trend" : "Trend" }
    static func totalEntries(_ count: Int) -> String { isSwedish ? "Totalt \(count) inlägg" : "Total entries: \(count)" }
    static func scoreGuide() -> String { isSwedish ? "Poängguide:" : "Score Guide:" }
    static func critical() -> String { isSwedish ? "Kritisk" : "Critical" }
    static func needsWork() -> String { isSwedish ? "Behöver förbättras" : "Needs work" }
    static func good() -> String { isSwedish ? "Bra" : "Good" }
    static func noActionStepsYet() -> String { isSwedish ? "Inga åtgärdsförslag än. Gå till Insikter för att lägga till." : "No action steps yet. Check the Insights tab to apply suggestions!" }
    static func scoreInterpretationLow() -> String { isSwedish ? "Detta område behöver omedelbar uppmärksamhet" : "This area needs immediate attention" }
    static func scoreInterpretationMedium() -> String { isSwedish ? "Det finns utvecklingsmöjligheter" : "There's significant room for improvement" }
    static func scoreInterpretationProgress() -> String { isSwedish ? "Du gör framsteg" : "You're making progress" }
    static func scoreInterpretationGood() -> String { isSwedish ? "Du mår bra inom detta område" : "You're doing well in this area" }
    static func scoreInterpretationExcellent() -> String { isSwedish ? "Utmärkt! Fortsätt så" : "Excellent! Keep up the great work" }
    static func moodTrendImproving() -> String { isSwedish ? "Förbättras" : "Improving" }
    static func moodTrendStable() -> String { isSwedish ? "Stabil" : "Stable" }
    static func moodTrendDeclining() -> String { isSwedish ? "Nedåtgående" : "Declining" }
    
    static func moreEventsBelow() -> String { isSwedish ? "Fler händelser nedan" : "More events below" }
    static func eventDetails() -> String { isSwedish ? "Händelsedetaljer" : "Event Details" }
    static func titleField() -> String { isSwedish ? "Titel" : "Title" }
    static func descriptionOptional() -> String { isSwedish ? "Beskrivning (valfritt)" : "Description (Optional)" }
    static func category() -> String { isSwedish ? "Kategori" : "Category" }
    static func dateAndTime() -> String { isSwedish ? "Datum och tid" : "Date & Time" }
    static func eventDate() -> String { isSwedish ? "Datum" : "Date" }
    static func start() -> String { isSwedish ? "Starttid" : "Start time" }
    static func end() -> String { isSwedish ? "Slut" : "End" }
    static func hasEndTime() -> String { isSwedish ? "Har sluttid" : "Has end time" }
    static func newEvent() -> String { isSwedish ? "Ny händelse" : "New Event" }
    static func editEvent() -> String { isSwedish ? "Redigera händelse" : "Edit Event" }
    static func add() -> String { isSwedish ? "Lägg till" : "Add" }
    static func save() -> String { isSwedish ? "Spara" : "Save" }
    static func deleteEvent() -> String { isSwedish ? "Ta bort händelse" : "Delete Event" }
    static func deleteEventConfirm() -> String { isSwedish ? "Ta bort händelse?" : "Delete Event?" }
    static func deleteEventMessage() -> String { isSwedish ? "Åtgärden kan inte ångras." : "This action cannot be undone." }
    static func delete() -> String { isSwedish ? "Ta bort" : "Delete" }
    
    static func eventCategoryDisplayName(_ rawValue: String) -> String {
        if isSwedish {
            switch rawValue {
            case "Unspecified": return "Ospecificerad"
            case "Therapy": return "Terapi"
            case "Appointment": return "Möte"
            case "Exercise": return "Motion"
            case "Social": return "Socialt"
            case "Self-Care": return "Egenvård"
            case "Other": return "Övrigt"
            default: return rawValue
            }
        }
        return rawValue
    }
    
    static func stressPatternInsights() -> String { isSwedish ? "Stressmönster-insikter" : "Stress Pattern Insights" }
    static func insightsPlaceholder() -> String { isSwedish ? "Beskriv din vardag och hur du mår under Livsaspekter, så genererar vi personliga insikter åt dig." : "Describe your daily life and how you feel in Life Aspects to generate personalized insights." }
    static func actionableTips() -> String { isSwedish ? "Praktiska tips" : "Actionable Tips" }
    static func actionableTipsPlaceholder() -> String { isSwedish ? "Beskriv din vardag och hur du mår under Livsaspekter, så genererar vi personliga tips åt dig." : "Describe your daily life and how you feel in Life Aspects to generate personalized tips for you." }
    static func suggestedLifeBlockAdjustments() -> String { isSwedish ? "Föreslagna justeringar av livsblock" : "Suggested Life Block Adjustments" }
    static func insightNumber(_ n: Int) -> String { isSwedish ? "Insikt #\(n)" : "Insight #\(n)" }
    static func currentLabel() -> String { isSwedish ? "Nuvarande" : "Current" }
    static func suggestedLabel() -> String { isSwedish ? "Föreslagen" : "Suggested" }
    static func whyThisChange() -> String { isSwedish ? "Varför denna förändring?" : "Why This Change?" }
    static func actionStepsLabel() -> String { isSwedish ? "Åtgärdssteg:" : "Action Steps:" }
    static func applySuggestion() -> String { isSwedish ? "Tillämpa förslag" : "Apply Suggestion" }
    static func applied() -> String { isSwedish ? "Tillämpad" : "Applied" }
    static func applySuggestionFooter() -> String { isSwedish ? "Detta uppdaterar ditt livsblockspoäng och lägger till åtgärdsstegen." : "This will update your Life Aspect score and add these action steps to your suggestions." }
    
    static func newEntryNav() -> String { isSwedish ? "Nytt inlägg" : "New Entry" }
    static func moodScore() -> String { isSwedish ? "Humörpoäng" : "Mood Score" }
    static func moodLabel() -> String { isSwedish ? "Humör" : "Mood" }
    static func saveEntry() -> String { isSwedish ? "Spara inlägg" : "Save Entry" }
    static func saveChanges() -> String { isSwedish ? "Spara ändringar" : "Save Changes" }
    static func notesPlaceholder() -> String { isSwedish ? "Anteckningar (valfritt)" : "Notes (optional)" }
    static func moodDescriptionTough() -> String { isSwedish ? "Riktigt tufft idag" : "Having a really tough time" }
    static func moodDescriptionStruggling() -> String { isSwedish ? "Kämpar idag" : "Struggling today" }
    static func moodDescriptionOkay() -> String { isSwedish ? "Okej" : "Feeling okay" }
    static func moodDescriptionGood() -> String { isSwedish ? "Mår bra" : "Feeling good" }
    static func moodDescriptionGreat() -> String { isSwedish ? "Mår jättebra!" : "Feeling great!" }
    static func howAreYouFeeling() -> String { isSwedish ? "Hur mår du?" : "How are you feeling?" }
    static func editEntry() -> String { isSwedish ? "Redigera inlägg" : "Edit Entry" }
    static func deleteEntryConfirm() -> String { isSwedish ? "Ta bort inlägg?" : "Delete Entry?" }
    static func deleteEntry() -> String { isSwedish ? "Ta bort inlägg" : "Delete Entry" }
    
    static func nowPlaying() -> String { isSwedish ? "Spelar nu" : "Now Playing" }
    static func calmingSounds() -> String { isSwedish ? "Lugnande ljud" : "Calming Sounds" }
    static func calmingSoundsDescription() -> String { isSwedish ? "Vita brus, naturljud och mer för att slappna av och fokusera" : "Listen to white noise, nature sounds, and more to help you relax and focus" }
    static func availableSounds() -> String { isSwedish ? "Tillgängliga ljud" : "Available Sounds" }
    static func volume() -> String { isSwedish ? "Volym" : "Volume" }

    static func soundName(_ id: String) -> String {
        if isSwedish {
            switch id {
            case "whitenoise": return "Vitt brus"
            case "rain": return "Regn"
            case "ocean": return "Havsvågor"
            case "forest": return "Skog"
            case "thunder": return "Åska"
            case "fire": return "Eldstad"
            case "wind": return "Vind"
            case "stream": return "Bäck"
            case "waterfall": return "Vattenfall"
            case "binaural40hz": return "Binaural 40 Hz (Gamma)"
            case "binaural10hz": return "Binaural 10 Hz (Alpha)"
            case "binaural6hz": return "Binaural 6 Hz (Theta)"
            case "binaural2hz": return "Binaural 2 Hz (Delta)"
            default: return id
            }
        }
        switch id {
        case "whitenoise": return "White Noise"
        case "rain": return "Rain"
        case "ocean": return "Ocean Waves"
        case "forest": return "Forest"
        case "thunder": return "Thunderstorm"
        case "fire": return "Fireplace"
        case "wind": return "Wind"
        case "stream": return "Stream"
        case "waterfall": return "Waterfall"
        case "binaural40hz": return "Binaural 40 Hz (Gamma)"
        case "binaural10hz": return "Binaural 10 Hz (Alpha)"
        case "binaural6hz": return "Binaural 6 Hz (Theta)"
        case "binaural2hz": return "Binaural 2 Hz (Delta)"
        default: return id
        }
    }

    static func soundDescription(_ id: String) -> String {
        if isSwedish {
            switch id {
            case "whitenoise": return "Kontinuerligt brus över alla frekvenser"
            case "rain": return "Lugnande regnljud"
            case "ocean": return "Lugnande havsvågor"
            case "forest": return "Fåglar och vind i skog"
            case "thunder": return "Åska och regn"
            case "fire": return "Sprakande eld"
            case "wind": return "Lugnande vind"
            case "stream": return "Rinnande vatten"
            case "waterfall": return "Vattenfallsånger"
            case "binaural40hz": return "Fokus och minne. Hörlurar rekommenderas."
            case "binaural10hz": return "Avkoppling och lugn. Hörlurar rekommenderas."
            case "binaural6hz": return "Meditation och kreativitet. Hörlurar rekommenderas."
            case "binaural2hz": return "Djupt sömn. Hörlurar rekommenderas."
            default: return ""
            }
        }
        switch id {
        case "whitenoise": return "Continuous noise across all frequencies"
        case "rain": return "Calming rain sounds"
        case "ocean": return "Calming ocean waves"
        case "forest": return "Birds and wind in forest"
        case "thunder": return "Thunder and rain"
        case "fire": return "Crackling fire sounds"
        case "wind": return "Calming wind"
        case "stream": return "Flowing water sounds"
        case "waterfall": return "Waterfall sounds"
        case "binaural40hz": return "Focus and memory. Headphones recommended."
        case "binaural10hz": return "Relaxation and calm. Headphones recommended."
        case "binaural6hz": return "Meditation and creativity. Headphones recommended."
        case "binaural2hz": return "Deep sleep. Headphones recommended."
        default: return ""
        }
    }

    static func letsUnderstand() -> String { isSwedish ? "Låt oss förstå vad som pågår" : "Let's understand what's going on" }
    static func analysisPromptDescription() -> String { isSwedish ? "Beskriv hur du mår, vilka utmaningar du möter eller vilka livsaspekter du vill förbättra. Ju mer detalj du ger, desto bättre kan jag hjälpa." : "Describe how you're feeling, what challenges you're facing, or what aspects of your life you'd like to improve. The more detail you provide, the better I can help." }
    static func charactersCount(_ n: Int) -> String { isSwedish ? "\(n) tecken" : "\(n) characters" }

    static func upgradeToPremium() -> String { isSwedish ? "Uppgradera till Premium" : "Upgrade to Premium" }
    static func paywallCancelAnytime() -> String { isSwedish ? "Avsluta när som helst" : "Cancel anytime" }
    static func whatsIncluded() -> String { isSwedish ? "Vad som ingår" : "What's Included" }
    static func lifeBlocks() -> String { isSwedish ? "Livsblock" : "Life Blocks" }
    static func lifeBlocksFree() -> String { isSwedish ? "7 block" : "7 blocks" }
    static func lifeBlocksPremium() -> String { isSwedish ? "10 block" : "10 blocks" }
    static func calmingSoundsFeature() -> String { isSwedish ? "Lugnande ljud" : "Calming Sounds" }
    static func calmingSoundsFree() -> String { isSwedish ? "3 ljud" : "3 sounds" }
    static func calmingSoundsPremium() -> String { isSwedish ? "13 ljud" : "13 sounds" }
    static func aiCoachMessages() -> String { isSwedish ? "AI Coach-meddelanden" : "AI Coach Messages" }
    static func aiCoachMessagesFree() -> String { isSwedish ? "5 per dag" : "5 per day" }
    static func aiCoachMessagesPremium() -> String { isSwedish ? "100 per dag" : "100 per day" }
    static func calendarAnalysis() -> String { isSwedish ? "Kalenderanalys" : "Calendar Analysis" }
    static func calendarAnalysisFree() -> String { isSwedish ? "Grundläggande" : "Basic" }
    static func calendarAnalysisPremium() -> String { isSwedish ? "AI-drivet" : "AI-Powered" }
    static func reanalyze() -> String { isSwedish ? "Analysera igen" : "Re-analyze" }
    static func reanalyzeFree() -> String { isSwedish ? "En gång per dag" : "Once per day" }
    static func reanalyzePremium() -> String { isSwedish ? "Obegränsat" : "Unlimited" }
    static func morePersonalized() -> String { isSwedish ? "Mer personligt" : "More personalized" }
    static func morePersonalizedFree() -> String { isSwedish ? "Begränsat" : "Limited" }
    static func morePersonalizedPremium() -> String { isSwedish ? "AI minns kalender, dagbok och mer" : "AI remembers calendar, journal & more" }
    static func startPremium() -> String { isSwedish ? "Starta Premium" : "Start Premium" }
    static func restorePurchases() -> String { isSwedish ? "Återställ köp" : "Restore Purchases" }
    static func perMonth() -> String { isSwedish ? "per månad" : "per month" }
    static func subscriptionTerms() -> String { isSwedish ? "Prenumerationen förnyas automatiskt om den inte avslutas minst 24 timmar före periodens slut." : "Subscription automatically renews unless cancelled at least 24 hours before the end of the current period." }
    static func paywallClose() -> String { isSwedish ? "Stäng" : "Close" }
    static func errorTitle() -> String { isSwedish ? "Fel" : "Error" }
    static func ok() -> String { isSwedish ? "OK" : "OK" }
    static func noPurchasesToRestore() -> String { isSwedish ? "Inga köp att återställa" : "No purchases found to restore" }
    static func paywallSoundsReason() -> String { isSwedish ? "Uppgradera för att låsa upp alla lugnande ljud och binaurala toner" : "Upgrade to unlock all calming sounds and binaural beats" }
    static func paywallAICoachReason() -> String { isSwedish ? "Uppgradera för att skicka fler meddelanden med AI Coach" : "Upgrade to send more messages with AI Coach" }

    static func aiDataConsentTitle() -> String { isSwedish ? "Dataanvändning för AI-funktioner" : "Data Use for AI Features" }
    static func aiDataConsentSubtitle() -> String {
        isSwedish
            ? "Vi behöver ditt samtycke innan något skickas till AI-tjänster."
            : "We need your permission before anything is sent to AI services."
    }
    static func aiDataConsentWhatTitle() -> String { isSwedish ? "Vad skickas?" : "What is sent?" }
    static func aiDataConsentWhatBody() -> String {
        isSwedish
            ? "Texter du skriver i analys, dagbok och AI-chatt."
            : "Text you enter in analysis, journal, and AI chat."
    }
    static func aiDataConsentWhoTitle() -> String { isSwedish ? "Vart skickas det?" : "Where does it go?" }
    static func aiDataConsentWhoBody() -> String {
        isSwedish
            ? "Till vår server och till OpenAI för att leverera analys och AI-coach."
            : "To our server and to OpenAI to provide analysis and AI coach."
    }
    static func aiDataConsentBody() -> String {
        isSwedish
            ? "Vi skickar data (texter du skriver i analys, dagbok och chatt) till vår server och till OpenAI för att ge dig analys och AI-coach. Vi behöver ditt samtycke innan något skickas."
            : "We send data (text you enter in analysis, journal, and chat) to our server and to OpenAI to provide analysis and AI coach. We need your permission before sending anything."
    }
    static func aiDataConsentReadMore() -> String { isSwedish ? "Läs mer i vår " : "Read more in our " }
    static func aiDataConsentAccept() -> String { isSwedish ? "Jag godkänner" : "I understand and accept" }

    static func aiCoachWelcomeMessage() -> String {
        if isSwedish {
            return "Hej! Jag är din AI-kompanjon och hjälper dig med stressmönster. Jag kan analysera dina livsblock, föreslå strategier för att minska stress och hjälpa dig skapa en mer hanterbar vardag. Vad vill du utforska idag?"
        }
        return "Hello, I'm your AI companion, here to help with your stress patterns. I can analyze your life blocks, suggest stress-reduction strategies, and help you create a more manageable routine. What would you like to explore today?"
    }

    static func quickReply(_ key: String) -> String {
        if isSwedish {
            switch key {
            case "reduce_stress": return "Hur minskar jag stress?"
            case "analyze_blocks": return "Analysera mina livsblock"
            case "build_routine": return "Hjälp mig bygga en rutin"
            case "coping": return "Föreslå copingstrategier"
            case "sleep_better": return "Vad kan jag göra för att sova bättre?"
            case "anxiety": return "Hjälp mig med ångest"
            case "motivated": return "Hur håller jag motivationen?"
            case "mindfulness": return "Föreslå en kort mindfulness-övning"
            case "boundaries": return "Vad är hälsosamma gränser?"
            case "plan_week": return "Hjälp mig planera veckan"
            case "overwhelmed": return "Jag känner mig överväldigad"
            case "focus": return "Hur kan jag förbättra fokus?"
            case "breathing": return "Ge mig ett snabbt andningstips"
            case "habits": return "Vilka vanor stöder mental hälsa?"
            default: return key
            }
        }
        switch key {
        case "reduce_stress": return "How do I reduce stress?"
        case "analyze_blocks": return "Analyze my life blocks"
        case "build_routine": return "Help me build a routine"
        case "coping": return "Suggest coping strategies"
        case "sleep_better": return "What can I do to sleep better?"
        case "anxiety": return "Help me with anxiety"
        case "motivated": return "How do I stay motivated?"
        case "mindfulness": return "Suggest a short mindfulness exercise"
        case "boundaries": return "What are healthy boundaries?"
        case "plan_week": return "Help me plan my week"
        case "overwhelmed": return "I'm feeling overwhelmed"
        case "focus": return "How can I improve my focus?"
        case "breathing": return "Give me a quick breathing tip"
        case "habits": return "What habits support mental health?"
        default: return key
        }
    }
    
    static func themeName(for themeId: String) -> String {
        if isSwedish {
            switch themeId {
            case "system": return "System"
            case "light": return "Ljus"
            case "dark": return "Mörk"
            case "ocean": return "Hav"
            case "sunset": return "Solnedgång"
            case "forest": return "Skog"
            default: return themeId
            }
        }
        switch themeId {
        case "system": return "System"
        case "light": return "Light"
        case "dark": return "Dark"
        case "ocean": return "Ocean"
        case "sunset": return "Sunset"
        case "forest": return "Forest"
        default: return themeId
        }
    }
}
