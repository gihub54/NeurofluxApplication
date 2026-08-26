import Foundation

// MARK: - Health Tip with Citable Source

struct HealthTip: Identifiable {
    let id: String
    let category: LifeAspect.Category
    let textSv: String
    let textEn: String
    let sourceId: String
    
    func text(isSwedish: Bool) -> String {
        isSwedish ? textSv : textEn
    }
}

struct HealthSource: Identifiable {
    let id: String
    let titleSv: String
    let titleEn: String
    let url: URL
    
    func title(isSwedish: Bool) -> String {
        isSwedish ? titleSv : titleEn
    }
}

// MARK: - Health Tip Bank

enum HealthTipBank {
    
    static let sources: [HealthSource] = [
        HealthSource(id: "who_mental", titleSv: "WHO – Mental hälsa", titleEn: "WHO – Mental health",
                     url: URL(string: "https://www.who.int/news-room/fact-sheets/detail/mental-health-strengthening-our-response")!),
        HealthSource(id: "who_physical", titleSv: "WHO – Fysisk aktivitet", titleEn: "WHO – Physical activity",
                     url: URL(string: "https://www.who.int/news-room/fact-sheets/detail/physical-activity")!),
        HealthSource(id: "1177", titleSv: "1177 – Hitta vård", titleEn: "1177 – Find care",
                     url: URL(string: "https://www.1177.se")!),
        HealthSource(id: "nih_mental", titleSv: "NIH – Mental hälsa", titleEn: "NIH – Mental health",
                     url: URL(string: "https://www.nimh.nih.gov/health/topics")!),
        HealthSource(id: "nih_sleep", titleSv: "NIH – Sömnhälsa", titleEn: "NIH – Sleep health",
                     url: URL(string: "https://www.nhlbi.nih.gov/health/sleep")!),
        HealthSource(id: "apa_stress", titleSv: "APA – Stresshantering", titleEn: "APA – Stress management",
                     url: URL(string: "https://www.apa.org/topics/stress")!),
        HealthSource(id: "cdc_mental", titleSv: "CDC – Mental hälsa och egenvård", titleEn: "CDC – Mental health & self-care",
                     url: URL(string: "https://www.cdc.gov/mental-health/")!),
        HealthSource(id: "mind", titleSv: "Mind – Psykisk hälsa", titleEn: "Mind – Mental health",
                     url: URL(string: "https://www.mind.org.uk/information-support/")!),
        HealthSource(id: "mayo_stress", titleSv: "Mayo Clinic – Stress", titleEn: "Mayo Clinic – Stress",
                     url: URL(string: "https://www.mayoclinic.org/healthy-lifestyle/stress-management")!),
        HealthSource(id: "sleep_foundation", titleSv: "Sleep Foundation – Sömnhygien", titleEn: "Sleep Foundation – Sleep hygiene",
                     url: URL(string: "https://www.sleepfoundation.org/sleep-hygiene")!),
        HealthSource(id: "nami", titleSv: "NAMI – Psykisk hälsa", titleEn: "NAMI – Mental health",
                     url: URL(string: "https://www.nami.org/About-Mental-Illness/Treatments")!),
        HealthSource(id: "samhsa", titleSv: "SAMHSA – Mental hälsa", titleEn: "SAMHSA – Mental health",
                     url: URL(string: "https://www.samhsa.gov/mental-health")!),
    ]
    
    static let tips: [HealthTip] = [
        // Social Interaction (12)
        HealthTip(id: "social_1", category: .socialInteraction, textSv: "Kontakta någon du litar på – samtal med vänner eller familj kan minska stress och ge perspektiv.", textEn: "Reach out to someone you trust – talking with friends or family can reduce stress and provide perspective.", sourceId: "who_mental"),
        HealthTip(id: "social_2", category: .socialInteraction, textSv: "Boka in en kort videochatt eller ett samtal – även korta sociala kontakter räknas.", textEn: "Schedule a short video call or phone chat – even brief social contacts matter.", sourceId: "cdc_mental"),
        HealthTip(id: "social_3", category: .socialInteraction, textSv: "Delta i gruppaktiviteter online eller lokalt – gemenskap stärker mental hälsa.", textEn: "Join group activities online or locally – community supports mental health.", sourceId: "mind"),
        HealthTip(id: "social_4", category: .socialInteraction, textSv: "Skriv ett meddelande till någon du saknar – att ta initiativ skapar mer kontakt över tid.", textEn: "Send a message to someone you miss – taking the first step creates more connection over time.", sourceId: "who_mental"),
        HealthTip(id: "social_5", category: .socialInteraction, textSv: "Bjud in en vän på fika eller en kort aktivitet – gemensam tid stärker relationer.", textEn: "Invite a friend for coffee or a short activity – shared time strengthens relationships.", sourceId: "cdc_mental"),
        HealthTip(id: "social_6", category: .socialInteraction, textSv: "Anslut dig till en förening eller klubb – regelbunden social struktur ger trygghet.", textEn: "Join a club or group – regular social structure provides a sense of belonging.", sourceId: "mind"),
        HealthTip(id: "social_7", category: .socialInteraction, textSv: "Sätt upp en veckovis återkommande kontakt – små rutiner bygger relationer.", textEn: "Set up a recurring weekly contact – small routines build connections.", sourceId: "nami"),
        HealthTip(id: "social_8", category: .socialInteraction, textSv: "Var närvarande i samtal – lyssna aktivt utan att förbereda svar.", textEn: "Be present in conversations – listen actively without preparing your reply.", sourceId: "apa_stress"),
        HealthTip(id: "social_9", category: .socialInteraction, textSv: "Dela dina tankar med någon – att uttrycka sig minskar ensamhetskänslor.", textEn: "Share your thoughts with someone – expressing yourself reduces feelings of isolation.", sourceId: "who_mental"),
        HealthTip(id: "social_10", category: .socialInteraction, textSv: "Våga ta plats i grupper – även passiv delaktighet räknas till att börja med.", textEn: "Dare to take space in groups – even passive participation counts at first.", sourceId: "mind"),
        HealthTip(id: "social_11", category: .socialInteraction, textSv: "Fira små framsteg i relationer – tacksamhet stärker banden.", textEn: "Value small steps in relationships – gratitude strengthens bonds.", sourceId: "samhsa"),
        HealthTip(id: "social_12", category: .socialInteraction, textSv: "Be om hjälp eller stöd när du behöver det – människor gillar att känna sig användbara.", textEn: "Ask for help or support when you need it – people like to feel useful.", sourceId: "nami"),
        
        // Routine (12)
        HealthTip(id: "routine_1", category: .routine, textSv: "Håll en konsekvent sov- och vakentid – regelbunden sömnrytm förbättrar energi och humör.", textEn: "Keep a consistent sleep and wake time – regular sleep rhythm improves energy and mood.", sourceId: "nih_sleep"),
        HealthTip(id: "routine_2", category: .routine, textSv: "Planera tre prioriterade uppgifter per dag – mindre och tydligare mål minskar överväldigande känslor.", textEn: "Plan three prioritized tasks per day – smaller, clearer goals reduce overwhelm.", sourceId: "apa_stress"),
        HealthTip(id: "routine_3", category: .routine, textSv: "Börja dagen med något litet och avslutat – en enkel rutin ger struktur.", textEn: "Start the day with something small and achievable – a simple routine provides structure.", sourceId: "cdc_mental"),
        HealthTip(id: "routine_4", category: .routine, textSv: "Avsätt 5–10 minuter för reflektion eller journaling – att skriva ner tankar kan skapa perspektiv.", textEn: "Set aside 5–10 minutes for reflection or journaling – writing down thoughts can create perspective.", sourceId: "apa_stress"),
        HealthTip(id: "routine_5", category: .routine, textSv: "Skapa en morgonrutin – även en enkel start ger känsla av kontroll.", textEn: "Create a morning routine – even a simple start gives a sense of control.", sourceId: "mayo_stress"),
        HealthTip(id: "routine_6", category: .routine, textSv: "Lägg mobilen åt sidan innan sömn – skärmar stör den naturliga sömncykeln.", textEn: "Put the phone aside before sleep – screens disrupt natural sleep cycles.", sourceId: "sleep_foundation"),
        HealthTip(id: "routine_7", category: .routine, textSv: "Ha en avslappningsrutin 30 min innan läggdags – signalerar för kroppen att det är dags att vila.", textEn: "Have a wind-down routine 30 min before bed – signals to the body that it's time to rest.", sourceId: "nih_sleep"),
        HealthTip(id: "routine_8", category: .routine, textSv: "Bryt arbetsdagen med tydliga pauser – återhämtning kräver avbrott.", textEn: "Break up the workday with clear breaks – recovery requires interruptions.", sourceId: "cdc_mental"),
        HealthTip(id: "routine_9", category: .routine, textSv: "Räkna upp tre saker du åstadkommit idag – små framsteg bygger självförtroende.", textEn: "List three things you accomplished today – small progress builds confidence.", sourceId: "mind"),
        HealthTip(id: "routine_10", category: .routine, textSv: "Använd en enkel planerare eller lista – skriftlig struktur minskar stress.", textEn: "Use a simple planner or list – written structure reduces stress.", sourceId: "apa_stress"),
        HealthTip(id: "routine_11", category: .routine, textSv: "Försök äta på ungefär samma tider – regelbundenhet stöder både kropp och sinnesro.", textEn: "Try to eat at roughly the same times – regularity supports body and peace of mind.", sourceId: "who_mental"),
        HealthTip(id: "routine_12", category: .routine, textSv: "Reserv tid för oförutsedda saker – buffer minskar stress vid förändringar.", textEn: "Reserve time for unexpected events – buffer reduces stress when plans change.", sourceId: "mayo_stress"),
        
        // Health & Nutrition (12)
        HealthTip(id: "health_1", category: .healthNutrition, textSv: "Ät regelbundna, balanserade måltider – blodsockerbalans påverkar humör och energi.", textEn: "Eat regular, balanced meals – blood sugar balance affects mood and energy.", sourceId: "who_mental"),
        HealthTip(id: "health_2", category: .healthNutrition, textSv: "Drick tillräckligt med vatten genom dagen – lätt dehydrering kan öka trötthet.", textEn: "Drink enough water throughout the day – mild dehydration can increase fatigue.", sourceId: "cdc_mental"),
        HealthTip(id: "health_3", category: .healthNutrition, textSv: "Minska koffein och socker vid oro – båda kan förstärka ångest.", textEn: "Reduce caffeine and sugar when anxious – both can amplify anxiety.", sourceId: "nih_mental"),
        HealthTip(id: "health_4", category: .healthNutrition, textSv: "Prioritera sömn – sömnbrist påverkar både fysisk och psykisk hälsa.", textEn: "Prioritize sleep – sleep deprivation affects both physical and mental health.", sourceId: "nih_sleep"),
        HealthTip(id: "health_5", category: .healthNutrition, textSv: "Ät mer frukt och grönsaker – kost påverkar humör och energi.", textEn: "Eat more fruits and vegetables – diet affects mood and energy levels.", sourceId: "who_mental"),
        HealthTip(id: "health_6", category: .healthNutrition, textSv: "Undvik tung måltid eller alkohol strax före sömn – båda stör sömnkvaliteten.", textEn: "Avoid heavy meals or alcohol right before bed – both disrupt sleep quality.", sourceId: "sleep_foundation"),
        HealthTip(id: "health_7", category: .healthNutrition, textSv: "Prova magnesiumrika livsmedel – kan stödja sömn och avslappning.", textEn: "Try magnesium-rich foods – may support sleep and relaxation.", sourceId: "nih_sleep"),
        HealthTip(id: "health_8", category: .healthNutrition, textSv: "Ät mindre men ofta om du känner dig orolig – stabil blodsocker hjälper.", textEn: "Eat smaller, more frequent meals if anxious – stable blood sugar helps.", sourceId: "mayo_stress"),
        HealthTip(id: "health_9", category: .healthNutrition, textSv: "Begränsa alkohol vid stress eller sömnsvårigheter – alkohol försämrar sömn.", textEn: "Limit alcohol when stressed or struggling with sleep – alcohol worsens sleep.", sourceId: "sleep_foundation"),
        HealthTip(id: "health_10", category: .healthNutrition, textSv: "Kontrollera att du får tillräckligt med D-vitamin – brist kan påverka humör.", textEn: "Check that you get enough vitamin D – deficiency can affect mood.", sourceId: "cdc_mental"),
        HealthTip(id: "health_11", category: .healthNutrition, textSv: "Skippa inte frukost – att bryta fastan stödjer koncentration och humör.", textEn: "Don't skip breakfast – breaking the fast supports concentration and mood.", sourceId: "who_mental"),
        HealthTip(id: "health_12", category: .healthNutrition, textSv: "Var medveten om när du äter av känslor – mindfulness kring mat kan hjälpa.", textEn: "Be aware of emotional eating – mindfulness around food can help.", sourceId: "mind"),
        
        // Physical Activity (14)
        HealthTip(id: "physical_1", category: .physicalActivity, textSv: "Gå en kort promenad – 10–15 minuters rörelse kan förbättra humör och energi.", textEn: "Take a short walk – 10–15 minutes of movement can improve mood and energy.", sourceId: "who_physical"),
        HealthTip(id: "physical_2", category: .physicalActivity, textSv: "Rekommenderad mängd: 150 minuter måttlig aktivitet per vecka – WHO rekommenderar regelbunden motion.", textEn: "Recommended amount: 150 minutes of moderate activity per week – WHO recommends regular exercise.", sourceId: "who_physical"),
        HealthTip(id: "physical_3", category: .physicalActivity, textSv: "Stretcha eller rör på dig i 5 minuter – även korta aktiviteter hjälper.", textEn: "Stretch or move for 5 minutes – even brief activities help.", sourceId: "cdc_mental"),
        HealthTip(id: "physical_4", category: .physicalActivity, textSv: "Gå utomhus om möjligt – natur och dagsljus stöder välmående.", textEn: "Go outside when possible – nature and daylight support wellbeing.", sourceId: "mind"),
        HealthTip(id: "physical_5", category: .physicalActivity, textSv: "Cykla eller ta promenad till jobbet eller affären – rörelse i vardagen räknas.", textEn: "Bike or walk to work or the store – movement in daily life counts.", sourceId: "who_physical"),
        HealthTip(id: "physical_6", category: .physicalActivity, textSv: "Prova yoga eller stretching – mjuka rörelser minskar spänning.", textEn: "Try yoga or stretching – gentle movement reduces tension.", sourceId: "mayo_stress"),
        HealthTip(id: "physical_7", category: .physicalActivity, textSv: "Dans eller rör dig till musik – rörelse som känns roligt håller längre.", textEn: "Dance or move to music – movement that feels fun is more sustainable.", sourceId: "mind"),
        HealthTip(id: "physical_8", category: .physicalActivity, textSv: "Ta trappor istället för hiss – små val gör skillnad över tid.", textEn: "Take stairs instead of the elevator – small choices add up over time.", sourceId: "cdc_mental"),
        HealthTip(id: "physical_9", category: .physicalActivity, textSv: "Gör träningspass med en vän – socialt stöd ökar motivation.", textEn: "Exercise with a friend – social support increases motivation.", sourceId: "nami"),
        HealthTip(id: "physical_10", category: .physicalActivity, textSv: "Börja med 5 minuter om du har låg energi – något är bättre än inget.", textEn: "Start with 5 minutes if you have low energy – something is better than nothing.", sourceId: "who_physical"),
        HealthTip(id: "physical_11", category: .physicalActivity, textSv: "Försök kombinera styrka och kondition – varierade träning ger bäst effekt.", textEn: "Try combining strength and cardio – varied exercise gives best results.", sourceId: "cdc_mental"),
        HealthTip(id: "physical_12", category: .physicalActivity, textSv: "Använd en stegräknare eller app – mätning kan öka motivation.", textEn: "Use a step counter or app – tracking can increase motivation.", sourceId: "samhsa"),
        HealthTip(id: "physical_13", category: .physicalActivity, textSv: "Gör övningar vid skrivbordet om du sitter mycket – mikropauser hjälper.", textEn: "Do desk exercises if you sit a lot – micro-breaks help.", sourceId: "mayo_stress"),
        HealthTip(id: "physical_14", category: .physicalActivity, textSv: "Välj aktiviteter du tycker om – motivation bygger på lust, inte bara vilja.", textEn: "Choose activities you enjoy – motivation builds on pleasure, not just willpower.", sourceId: "mind"),
        
        // Basic Self-Care (14)
        HealthTip(id: "selfcare_1", category: .basicSelfCare, textSv: "Öva djupandning – 4 sekunder in, 4 ut, 4 paus – enkel teknik för att bromsa stress.", textEn: "Practice deep breathing – 4 seconds in, 4 out, 4 hold – simple technique to slow stress.", sourceId: "apa_stress"),
        HealthTip(id: "selfcare_2", category: .basicSelfCare, textSv: "Ta en kort paus eller pausa skärmen – återhämtning kräver avbrott.", textEn: "Take a short break or step away from screens – recovery requires breaks.", sourceId: "cdc_mental"),
        HealthTip(id: "selfcare_3", category: .basicSelfCare, textSv: "Gör en sak du brukar uppskatta – även små njutningar räknas.", textEn: "Do one thing you usually enjoy – even small pleasures count.", sourceId: "mind"),
        HealthTip(id: "selfcare_4", category: .basicSelfCare, textSv: "Var vänlig mot dig själv – självmedkänsla stärker mental hälsa.", textEn: "Be kind to yourself – self-compassion supports mental health.", sourceId: "who_mental"),
        HealthTip(id: "selfcare_5", category: .basicSelfCare, textSv: "Prova progressiv muskelavslappning – spänna och släpp olika muskelgrupper.", textEn: "Try progressive muscle relaxation – tense and release different muscle groups.", sourceId: "apa_stress"),
        HealthTip(id: "selfcare_6", category: .basicSelfCare, textSv: "Sätt en timer för pauser – regelbundna avbrott förbättrar fokus.", textEn: "Set a timer for breaks – regular interruptions improve focus.", sourceId: "mayo_stress"),
        HealthTip(id: "selfcare_7", category: .basicSelfCare, textSv: "Skriv ner tre saker du är tacksam för – tacksamhet påverkar humör positivt.", textEn: "Write down three things you're grateful for – gratitude positively affects mood.", sourceId: "mind"),
        HealthTip(id: "selfcare_8", category: .basicSelfCare, textSv: "Ta en varm dusch eller bad – värme kan lugna kroppen.", textEn: "Take a warm shower or bath – heat can calm the body.", sourceId: "cdc_mental"),
        HealthTip(id: "selfcare_9", category: .basicSelfCare, textSv: "Lyssna på lugnande musik eller ljud – ljudmiljö påverkar sinnesstämning.", textEn: "Listen to calm music or sounds – sound environment affects mood.", sourceId: "nami"),
        HealthTip(id: "selfcare_10", category: .basicSelfCare, textSv: "Säg nej till en sak du inte vill göra – gränser är en form av egenvård.", textEn: "Say no to one thing you don't want to do – boundaries are a form of self-care.", sourceId: "apa_stress"),
        HealthTip(id: "selfcare_11", category: .basicSelfCare, textSv: "Använd en 5-4-3-2-1 grounding-teknik – fem saker du ser, fyra du hör, tre du känner.", textEn: "Use a 5-4-3-2-1 grounding technique – five things you see, four you hear, three you feel.", sourceId: "nih_mental"),
        HealthTip(id: "selfcare_12", category: .basicSelfCare, textSv: "Identifiera din stressreaktion – kunskap om kroppen ger verktyg.", textEn: "Identify your stress response – knowledge about your body provides tools.", sourceId: "mayo_stress"),
        HealthTip(id: "selfcare_13", category: .basicSelfCare, textSv: "Boka in tiden för dig själv i kalendern – om du inte planerar händer det inte.", textEn: "Schedule time for yourself in the calendar – if you don't plan it, it won't happen.", sourceId: "cdc_mental"),
        HealthTip(id: "selfcare_14", category: .basicSelfCare, textSv: "Jämför dig inte med andra – fokus på din egen utveckling.", textEn: "Don't compare yourself to others – focus on your own progress.", sourceId: "mind"),
        
        // Hobbies & Activities (10)
        HealthTip(id: "hobbies_1", category: .hobbiesActivities, textSv: "Avsätt tid för en hobby – aktiviteter du gillar ger tillfredsställelse.", textEn: "Set aside time for a hobby – activities you enjoy provide satisfaction.", sourceId: "mind"),
        HealthTip(id: "hobbies_2", category: .hobbiesActivities, textSv: "Prova något nytt, även om det är enkelt – små förändringar kan ge energi.", textEn: "Try something new, even if simple – small changes can provide energy.", sourceId: "cdc_mental"),
        HealthTip(id: "hobbies_3", category: .hobbiesActivities, textSv: "Prioritera aktiviteter som ger dig glädje – balans mellan måsten och njutning är viktigt.", textEn: "Prioritize activities that bring you joy – balance between obligations and enjoyment matters.", sourceId: "who_mental"),
        HealthTip(id: "hobbies_4", category: .hobbiesActivities, textSv: "Läs en bok eller podd – inlärning och berättelser ger perspektiv.", textEn: "Read a book or listen to a podcast – learning and stories provide perspective.", sourceId: "mind"),
        HealthTip(id: "hobbies_5", category: .hobbiesActivities, textSv: "Spela ett spel – lek och avkoppling minskar stress.", textEn: "Play a game – play and relaxation reduce stress.", sourceId: "cdc_mental"),
        HealthTip(id: "hobbies_6", category: .hobbiesActivities, textSv: "Ta en fototur – att leta efter skönhet fokuserar sinnet positivt.", textEn: "Take a photo walk – looking for beauty focuses the mind positively.", sourceId: "samhsa"),
        HealthTip(id: "hobbies_7", category: .hobbiesActivities, textSv: "Börja med 15 minuters hobby per dag – små mängder bygger vanor.", textEn: "Start with 15 minutes of hobby per day – small amounts build habits.", sourceId: "nami"),
        HealthTip(id: "hobbies_8", category: .hobbiesActivities, textSv: "Utforska en ny plats eller rutt – nyheter stimulerar hjärnan.", textEn: "Explore a new place or route – novelty stimulates the brain.", sourceId: "mind"),
        HealthTip(id: "hobbies_9", category: .hobbiesActivities, textSv: "Dela din hobby med andra – gemenskap kring intressen stärker band.", textEn: "Share your hobby with others – community around interests strengthens bonds.", sourceId: "who_mental"),
        HealthTip(id: "hobbies_10", category: .hobbiesActivities, textSv: "Välj aktiviteter som passar din energinivå – anpassa efter dagen.", textEn: "Choose activities that match your energy level – adapt to the day.", sourceId: "cdc_mental"),
        
        // Education (10)
        HealthTip(id: "edu_1", category: .education, textSv: "Lär dig om stress och ångest – kunskap kan minska rädsla och ge verktyg.", textEn: "Learn about stress and anxiety – knowledge can reduce fear and provide tools.", sourceId: "nih_mental"),
        HealthTip(id: "edu_2", category: .education, textSv: "Läs på 1177.se eller andra trovärdiga källor – förståelse ger bättre hantering.", textEn: "Read on 1177.se or other credible sources – understanding improves coping.", sourceId: "1177"),
        HealthTip(id: "edu_3", category: .education, textSv: "Ta små steg mot kunskapsmål – lärande behöver inte vara stort för att vara meningsfullt.", textEn: "Take small steps toward learning goals – learning doesn't need to be big to be meaningful.", sourceId: "mind"),
        HealthTip(id: "edu_4", category: .education, textSv: "Titta på en dokumentär eller föreläsning om välmående – inspiration utan press.", textEn: "Watch a documentary or lecture on wellbeing – inspiration without pressure.", sourceId: "nami"),
        HealthTip(id: "edu_5", category: .education, textSv: "Läs om kognitiv beteendeterapi – CBT-principer kan användas i vardagen.", textEn: "Read about cognitive behavioral therapy – CBT principles can be applied in daily life.", sourceId: "nih_mental"),
        HealthTip(id: "edu_6", category: .education, textSv: "Följ en kurs eller tutorial i något du vill lära dig – strukturerat lärande hjälper.", textEn: "Follow a course or tutorial in something you want to learn – structured learning helps.", sourceId: "mind"),
        HealthTip(id: "edu_7", category: .education, textSv: "Uppdatera dig om sömnhygien – kunskap om sömn förbättrar vanor.", textEn: "Update yourself on sleep hygiene – knowledge about sleep improves habits.", sourceId: "sleep_foundation"),
        HealthTip(id: "edu_8", category: .education, textSv: "Lär känna dina triggers – att veta vad som stressar ger kontroll.", textEn: "Learn your triggers – knowing what stresses you gives control.", sourceId: "apa_stress"),
        HealthTip(id: "edu_9", category: .education, textSv: "Utforska mindfulness och meditation – evidensbaserade metoder för sinnesro.", textEn: "Explore mindfulness and meditation – evidence-based methods for peace of mind.", sourceId: "mayo_stress"),
        HealthTip(id: "edu_10", category: .education, textSv: "Bli medveten om dina tankemönster – självkännedom är första steget till förändring.", textEn: "Become aware of your thought patterns – self-awareness is the first step to change.", sourceId: "mind"),
        
        // Creative Outlet (10)
        HealthTip(id: "creative_1", category: .creativeOutlet, textSv: "Skriv, rita eller skapa något – kreativt uttryck kan hjälpa till att bearbeta känslor.", textEn: "Write, draw, or create something – creative expression can help process emotions.", sourceId: "mind"),
        HealthTip(id: "creative_2", category: .creativeOutlet, textSv: "Prova något enkelt och krävande – skapande ger mening och avbrott från negativt tänkande.", textEn: "Try something simple and engaging – creating provides meaning and a break from rumination.", sourceId: "cdc_mental"),
        HealthTip(id: "creative_3", category: .creativeOutlet, textSv: "Skriv en dagbok eller tankar – skrivande organiserar och befriar tankar.", textEn: "Write a journal or thoughts – writing organizes and frees thoughts.", sourceId: "apa_stress"),
        HealthTip(id: "creative_4", category: .creativeOutlet, textSv: "Rita eller färglägg – konst behöver inte vara perfekt för att vara meningsfull.", textEn: "Draw or color – art doesn't need to be perfect to be meaningful.", sourceId: "mind"),
        HealthTip(id: "creative_5", category: .creativeOutlet, textSv: "Spela musik eller sjung – rytm och ljud kan lugna eller uppmuntra.", textEn: "Play music or sing – rhythm and sound can calm or uplift.", sourceId: "nami"),
        HealthTip(id: "creative_6", category: .creativeOutlet, textSv: "Prova fotografier eller bildredigering – visuellt uttryck ger nya perspektiv.", textEn: "Try photography or image editing – visual expression offers new perspectives.", sourceId: "samhsa"),
        HealthTip(id: "creative_7", category: .creativeOutlet, textSv: "Skapa något med händer – hantverk engagerar hjärnan på annat sätt.", textEn: "Create something with your hands – crafts engage the brain differently.", sourceId: "cdc_mental"),
        HealthTip(id: "creative_8", category: .creativeOutlet, textSv: "Skriv dikter eller korta texter – kreativt skrivande kan uttrycka känslor.", textEn: "Write poems or short texts – creative writing can express emotions.", sourceId: "mind"),
        HealthTip(id: "creative_9", category: .creativeOutlet, textSv: "Prova en ny kreativ teknik – lärande och skapande tillsammans ger tillfredsställelse.", textEn: "Try a new creative technique – learning and creating together provide satisfaction.", sourceId: "who_mental"),
        HealthTip(id: "creative_10", category: .creativeOutlet, textSv: "Var inte rädd för att misslyckas – kreativitet handlar om processen, inte resultatet.", textEn: "Don't be afraid to fail – creativity is about the process, not the outcome.", sourceId: "mind"),
        
        // Future Planning (10)
        HealthTip(id: "future_1", category: .futurePlanning, textSv: "Bryt ned större mål i mindre steg – små framsteg bygger motivation.", textEn: "Break larger goals into smaller steps – small progress builds motivation.", sourceId: "apa_stress"),
        HealthTip(id: "future_2", category: .futurePlanning, textSv: "Fokusera på nästa vecka – för kort planering minskar ångest.", textEn: "Focus on the next week – shorter planning reduces overwhelm.", sourceId: "cdc_mental"),
        HealthTip(id: "future_3", category: .futurePlanning, textSv: "Skriv upp en sak du vill åstadkomma – att sätta mål ger riktning.", textEn: "Write down one thing you want to achieve – setting goals provides direction.", sourceId: "mind"),
        HealthTip(id: "future_4", category: .futurePlanning, textSv: "Skapa en enkel veckoplan – struktur ger trygghet.", textEn: "Create a simple weekly plan – structure provides security.", sourceId: "mayo_stress"),
        HealthTip(id: "future_5", category: .futurePlanning, textSv: "Fira små framsteg mot mål – positiva bekräftelser stärker fortsatt arbete.", textEn: "Celebrate small progress toward goals – positive reinforcement strengthens continued effort.", sourceId: "samhsa"),
        HealthTip(id: "future_6", category: .futurePlanning, textSv: "Identifiera ett realistiskt mål för månaden – för stora mål skapar stress.", textEn: "Identify one realistic goal for the month – goals that are too big create stress.", sourceId: "apa_stress"),
        HealthTip(id: "future_7", category: .futurePlanning, textSv: "Gör en lista över vad som är viktigt för dig – värderingar vägleder beslut.", textEn: "Make a list of what matters to you – values guide decisions.", sourceId: "mind"),
        HealthTip(id: "future_8", category: .futurePlanning, textSv: "Behöver du inte veta allt – det är okej att ta en dag i taget.", textEn: "You don't need to know everything – it's okay to take one day at a time.", sourceId: "nami"),
        HealthTip(id: "future_9", category: .futurePlanning, textSv: "Uppdatera dina mål regelbundet – flexibilitet minskar frustration.", textEn: "Update your goals regularly – flexibility reduces frustration.", sourceId: "cdc_mental"),
        HealthTip(id: "future_10", category: .futurePlanning, textSv: "Dela ett mål med någon – accountability ökar genomförande.", textEn: "Share a goal with someone – accountability increases follow-through.", sourceId: "who_mental"),
        
        // Living Space (10)
        HealthTip(id: "living_1", category: .livingSpace, textSv: "Orda något litet i hemmet – en städad miljö kan påverka sinnet positivt.", textEn: "Tidy something small at home – an organized space can positively affect the mind.", sourceId: "cdc_mental"),
        HealthTip(id: "living_2", category: .livingSpace, textSv: "Skapa en lugn plats för vila – miljön påverkar återhämtning.", textEn: "Create a calm space for rest – environment affects recovery.", sourceId: "mind"),
        HealthTip(id: "living_3", category: .livingSpace, textSv: "Förbättra belysningen – ljus påverkar humör och energi.", textEn: "Improve lighting – light affects mood and energy.", sourceId: "sleep_foundation"),
        HealthTip(id: "living_4", category: .livingSpace, textSv: "Lägg till växter om möjligt – natur i hemmet kan lugna.", textEn: "Add plants if possible – nature indoors can calm.", sourceId: "cdc_mental"),
        HealthTip(id: "living_5", category: .livingSpace, textSv: "Organisera en hylla eller en vrå – små förändringar ger känsla av kontroll.", textEn: "Organize a shelf or corner – small changes give a sense of control.", sourceId: "mind"),
        HealthTip(id: "living_6", category: .livingSpace, textSv: "Skapa en sömnvänlig säng – kvalitet på sovplatsen påverkar sömnen.", textEn: "Create a sleep-friendly bed – sleep environment affects sleep quality.", sourceId: "sleep_foundation"),
        HealthTip(id: "living_7", category: .livingSpace, textSv: "Minska skärmar och ljus i sovrummet – mörkret underlättar sömn.", textEn: "Reduce screens and light in the bedroom – darkness facilitates sleep.", sourceId: "nih_sleep"),
        HealthTip(id: "living_8", category: .livingSpace, textSv: "Vädra regelbundet – frisk luft förbättrar fokus och välmående.", textEn: "Ventilate regularly – fresh air improves focus and wellbeing.", sourceId: "mayo_stress"),
        HealthTip(id: "living_9", category: .livingSpace, textSv: "Ha ett avgränsat arbetsområde om möjligt – fysisk separation hjälper avkoppling.", textEn: "Have a separate work area if possible – physical separation helps unwinding.", sourceId: "apa_stress"),
        HealthTip(id: "living_10", category: .livingSpace, textSv: "Ta bort onödig röra stegvis – enkelt att hantera om du tar det lugnt.", textEn: "Remove unnecessary clutter gradually – easier to manage if you take it slow.", sourceId: "mind"),
    ]
    
    static func tips(for category: LifeAspect.Category) -> [HealthTip] {
        tips.filter { $0.category == category }
    }
    
    static func randomTips(for category: LifeAspect.Category, count: Int, excludingTipIds: Set<String> = [], isSwedish: Bool) -> [HealthTip] {
        let available = tips(for: category).filter { !excludingTipIds.contains($0.id) }
        let shuffled = available.shuffled()
        return Array(shuffled.prefix(count))
    }
    
    static func allTipsForPrompt(isSwedish: Bool) -> String {
        let grouped = Dictionary(grouping: tips, by: { $0.category.rawValue })
        var lines: [String] = []
        for (category, categoryTips) in grouped.sorted(by: { $0.key < $1.key }) {
            lines.append("\n=== \(category) ===")
            for tip in categoryTips {
                lines.append("- \(tip.text(isSwedish: isSwedish)) [SOURCE:\(tip.sourceId)]")
            }
        }
        return lines.joined(separator: "\n")
    }
    
    static func source(byId id: String) -> HealthSource? {
        sources.first { $0.id == id }
    }
    
    static func resolveCitations(in text: String, isSwedish: Bool) -> [(range: Range<String.Index>, source: HealthSource)] {
        var results: [(Range<String.Index>, HealthSource)] = []
        let pattern = "\\[SOURCE:([a-z0-9_]+)\\]"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return results }
        
        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))
        
        for match in matches {
            guard match.numberOfRanges >= 2,
                  let sourceRange = Range(match.range(at: 0), in: text),
                  let idRange = Range(match.range(at: 1), in: text),
                  let source = source(byId: String(text[idRange])) else { continue }
            results.append((sourceRange, source))
        }
        
        return results
    }
}
