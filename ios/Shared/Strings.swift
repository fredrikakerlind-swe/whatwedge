import Foundation

/// Appen har eget språkval (svenska/engelska), oberoende av telefonens språk.
/// Texter med %@ fylls i med String(format:).
enum Strings {
    static func t(_ key: String, _ lang: Lang) -> String {
        (lang == .sv ? sv[key] : en[key]) ?? key
    }

    static func f(_ key: String, _ lang: Lang, _ args: CVarArg...) -> String {
        String(format: t(key, lang), arguments: args)
    }

    static let sv: [String: String] = [
        "toPin": "Avstånd till flaggan", "modeCarry": "Carry till flaggan", "modeTotal": "Inkl. rull",
        "windTitle": "Vind & förhållanden", "windSpeed": "Vindstyrka", "elev": "Höjdskillnad (uppför +)",
        "compass": "Rikta mot flaggan", "lie": "Läge", "green": "Green", "more": "Temperatur & höjd över havet",
        "temp": "Temperatur", "alt": "Höjd över havet", "fetchWx": "Hämta väder", "playsAs": "Spelar som",
        "options": "Dina alternativ", "wind": "Vind",
        "head": "Mot", "qhead": "Snett mot", "cross": "Sida", "qtail": "Snett med", "tail": "Med",
        "fairway": "Fairway", "light": "Lätt ruff", "heavy": "Tjock ruff", "bunker": "Bunker", "wet": "Blött",
        "soft": "Mjuk", "normal": "Normal", "firm": "Hård",
        "matrixTitle": "Wedge-matris",
        "matrixLegend": "Stor siffra = carry justerad för dagens förhållanden. Liten siffra = ditt grundvärde. Kursiv = uppskattat. Gul ram = bästa valet till flaggan just nu.",
        "matrixNote": "Förhållanden just nu: %@",
        "rangeTitle": "Rangeläge",
        "rangeHelp": "Välj klubba och sving, slå 5–10 bollar och skriv in carry för varje. Medianen blir ditt grundvärde – en enstaka miss påverkar inte.",
        "add": "Lägg till", "clear": "Rensa", "rangeSave": "Spara %@ som grundvärde (nu %@)", "rangeNeed": "Slå minst 3 bollar",
        "shots": "Bollar", "median": "Median", "spread": "Spridning",
        "rangeNote": "Räknas om från dagens förhållanden (%@) till din referens, så att värdet blir rätt även en annan dag.",
        "logTitle": "Loggade slag", "clearLog": "Rensa logg",
        "noLog": "Inga slag loggade ännu. Tryck på ett alternativ under Spela efter slaget.",
        "tapToLog": "Tryck på slaget du valde efter att du slagit för att logga hur det gick.",
        "logHow": "Hur gick det?", "logHelpCarry": "Var landade bollen jämfört med flaggan?",
        "logHelpTotal": "Var stannade bollen jämfört med flaggan?",
        "shortS": "kort", "longS": "lång", "onPin": "Pricken", "cancel": "Avbryt", "undo": "Ångra",
        "logged": "Loggat: %@", "loggedChange": "Loggat: %@ %@ → %@",
        "settings": "Inställningar", "units": "Enhet", "distUnit": "Avstånd", "windUnit": "Vind", "meters": "Meter", "yards": "Yards", "language": "Språk",
        "refTemp": "Mina längder gäller vid (°C)", "refAlt": "…och höjd över havet (m)",
        "learn": "Lär av mina slag", "learnHelp": "Loggade slag justerar dina grundvärden försiktigt (30 % av avvikelsen).",
        "myWedges": "Mina wedgear", "addWedge": "Lägg till wedge",
        "bagHelp": "Slå på klubborna i bagen och fyll i carry (hur långt bollen flyger i luften) för varje svinglängd. Rull = hur långt bollen rullar efter en full sving på en normal green.",
        "estimate": "Fyll i saknade",
        "estimateHelp": "Uppskattar halv och ¾ från full längd (ca 62 % och 82 %).",
        "roll": "Rull", "loft": "Loft", "name": "Namn",
        "export": "Kopiera bagen", "import": "Klistra in bag", "importHelp": "Fungerar även med exporten från webbversionen.",
        "reset": "Återställ allt", "resetConfirm": "Återställa alla inställningar till exempelvärden?",
        "importFail": "Hittade ingen giltig bag i urklipp.", "copied": "Kopierat", "saved": "Sparat", "newWedge": "Ny",
        "tabPlay": "Spela", "tabMatrix": "Matris", "tabRange": "Träna", "tabBag": "Bagen", "tabHelp": "Info",
        "half": "Halv", "tq": "¾", "full": "Full", "halfL": "Halv sving", "tqL": "¾-sving", "fullL": "Full sving",
        "clock.half": "kl 9", "clock.tq": "kl 10:30", "clock.full": "kl 12",
        "best": "BÄST", "perfect": "Pricken", "long": "lång", "short": "kort",
        "rollTxt": "landar %@ + rull %@",
        "noWedges": "Inga längder inlagda ännu. Gå till Bagen och fyll i dina wedgear.",
        "whyTemp": "Temp: %@", "whyAlt": "Höjd ö.h.: %@", "whyElev": "Upp/ner: %@", "whyLie": "%@: %@",
        "whyNote": "Vinden räknas per klubba – hög loft påverkas mer.",
        "whyWind": "Vind (%@): %@", "playsAsCarry": "Spelar som (carry)",
        "tipHead": "Motvind: välj hellre en klubba med lägre loft och kortare sving. Lägre bollbana och mindre spinn = mindre vindkänsligt.",
        "tipTail": "Medvind: bollen stoppar sämre. Sikta gärna mot framkant av green och räkna med mer rull.",
        "tipCold": "Kallt: bollen och luften är \"trögare\" – räkna med kortare slag.",
        "tipLight": "Lätt ruff: gräs mellan boll och blad ger mindre spinn. Bollen flyger ungefär lika långt men rullar mer.",
        "tipHeavy": "Tjock ruff: gräset bromsar klubban. Ta mer klubba, sving bestämt och räkna med att bollen rullar.",
        "tipBunker": "Fairwaybunker: träffa bollen först, greppa ner lite och räkna med något kortare slag.",
        "tipWet": "Blött: mindre rull, men risk för \"flyers\" om det är vatten mellan boll och blad.",
        "tipBetween": "Mellan två slag? Greppa ner 2–3 cm på %@ – tar bort ungefär %@.",
        "tipDriftR": "Vind från höger: bollen driver ca %@ åt vänster – sikta %@ till höger.",
        "tipDriftL": "Vind från vänster: bollen driver ca %@ åt höger – sikta %@ till vänster.",
        "tipDrift": "Sidvind: räkna med ca %@ drift – sikta upp i vinden.",
        "wxLoading": "Hämtar…", "wxFail": "Kunde inte hämta väder (plats eller nät saknas).",
        "wxLine": "%@ · %@ %@ från %@ · %@ · kl %@",
        "needWx": "Hämta väder först – då vet appen varifrån det blåser.",
        "noCompass": "Ingen kompass tillgänglig.",
        "compassHelp": "Håll telefonen plant med toppen pekande mot flaggan. Den blå pilen visar vartåt vinden blåser.",
        "compassWait": "Väntar på kompassen…", "use": "Använd",
        "watchCompassHelp": "Vänd dig mot flaggan och lyft klockan som när du läser av tiden.",
        "wxShort": "%@ %@ från %@ · kl %@", "wxOld": "Vädret är över 2 timmar gammalt – hämta igen.",
        "fromRight": "från höger", "fromLeft": "från vänster", "viaCompass": "kompass",
        "done": "Klar", "watchSent": "Skickat till telefonen",
        "help": """
        ## Inför rundan (2 minuter)
        1. Gå till **Bagen** och slå på de wedgear du har med.
        2. Fyll i carry för **halv**, **¾** och **full** sving, samt ungefär hur mycket bollen rullar.
        3. Saknar du mätningar? Fyll i full längd och tryck **Fyll i saknade**, eller använd **Träna → Rangeläge**.
        4. Tryck **Hämta väder** under Spela. Då fylls temperatur, vindstyrka och höjd över havet i – och klockan får vädret, så telefonen kan ligga i bagen.
        5. Språk, enheter (meter/yards, m/s, km/h eller mph) och export finns under kugghjulet ⚙︎ uppe till höger.

        ## På banan
        1. Mät avståndet till flaggan och skriv in det – eller vrid på Digital Crown på klockan.
        2. Tryck **Rikta mot flaggan** och peka telefonen mot flaggan – appen räknar ut mot-, med- eller sidvind. Eller välj riktning med knapparna.
        3. Välj läge (fairway, ruff …) och, om du räknar med rull, hur hård greenen är.
        4. Alternativen sorteras efter hur nära de hamnar. Gul ram = bästa valet.
        5. Efter slaget: tryck på slaget du valde och ange om det blev kort eller långt. Appen lär sig.

        ## Klocksystemet
        Svinglängden beskrivs som en urtavla där vänsterarmen (för högerspelare) är visaren i baksvingen: **Halv = kl 9**, **¾ = kl 10:30**, **Full = kl 12**. Samma tempo, olika längd – det gör wedgespelet repeterbart.

        ## Varför straffas hög loft hårdare i motvind?
        Mer loft ger högre bollbana och mer backspinn. Motvind ökar spinnens lyftkraft så bollen "ballongar" och tappar längd. Appen räknar med att vinden påverkar en 60° ca 25 % mer än en 50°, och en halv sving bara ca 65 % av en full. Medvind hjälper bara ungefär hälften så mycket som motvind stjälper.

        ## Carry eller inklusive rull?
        **Carry till flaggan** betyder att bollen ska landa vid flaggan. **Inkl. rull** räknar med att bollen landar kortare och rullar fram. Rullen ökar med kortare sving, medvind, ruff och hårda greener.

        ## Lär av mina slag & rangeläge
        När du loggar ett slag räknar appen baklänges fram vad slaget hade gått under dina referensförhållanden och flyttar grundvärdet 30 % av vägen dit (max 10 % per slag). I rangeläget slår du flera bollar och medianen sparas.

        ## Formeln
        `carry = grund × temp × höjd × läge × vind`
        `temp = 1 + 0,0015 × (T − Tref)`
        `höjd = 1 + 0,0065 × (h − href) / 100`
        `vind (mot) = 1 − 0,0224 × v × loftfaktor × svingfaktor × stark vind (min 0,5)`
        `vind (med) = 1 + 0,0112 × v × loftfaktor × svingfaktor`
        `loftfaktor = 1 + 0,04 × (loft − 50)`
        `svingfaktor: halv 0,65 · ¾ 0,8 · full 1,0`
        `stark vind = 1 + 0,05 × (v − 5) över 5 m/s motvind, annars 1`
        `spelar som = avstånd + höjdskillnad`

        Tumregler för att göra rätt val snabbt, inte exakt fysik. Bagen och loggen synkas via iCloud mellan dina enheter.
        """,
    ]

    static let en: [String: String] = [
        "toPin": "Distance to pin", "modeCarry": "Carry to pin", "modeTotal": "Incl. roll",
        "windTitle": "Wind & conditions", "windSpeed": "Wind speed", "elev": "Elevation (uphill +)",
        "compass": "Point at the flag", "lie": "Lie", "green": "Green", "more": "Temperature & altitude",
        "temp": "Temperature", "alt": "Altitude", "fetchWx": "Get weather", "playsAs": "Plays as",
        "options": "Your options", "wind": "Wind",
        "head": "Into", "qhead": "Quarter into", "cross": "Cross", "qtail": "Quarter help", "tail": "Down",
        "fairway": "Fairway", "light": "Light rough", "heavy": "Heavy rough", "bunker": "Bunker", "wet": "Wet",
        "soft": "Soft", "normal": "Normal", "firm": "Firm",
        "matrixTitle": "Wedge matrix",
        "matrixLegend": "Big number = carry adjusted for today's conditions. Small number = your base value. Italic = estimated. Yellow frame = best choice to the pin right now.",
        "matrixNote": "Current conditions: %@",
        "rangeTitle": "Range mode",
        "rangeHelp": "Pick club and swing, hit 5–10 balls and enter the carry of each. The median becomes your base value – a single miss won't skew it.",
        "add": "Add", "clear": "Clear", "rangeSave": "Save %@ as base value (now %@)", "rangeNeed": "Hit at least 3 balls",
        "shots": "Balls", "median": "Median", "spread": "Spread",
        "rangeNote": "Converted from today's conditions (%@) to your reference, so the value holds on another day.",
        "logTitle": "Logged shots", "clearLog": "Clear log",
        "noLog": "No shots logged yet. Tap an option on Play after the shot.",
        "tapToLog": "After hitting, tap the shot you chose to log how it went.",
        "logHow": "How did it go?", "logHelpCarry": "Where did the ball land relative to the pin?",
        "logHelpTotal": "Where did the ball finish relative to the pin?",
        "shortS": "short", "longS": "long", "onPin": "Spot on", "cancel": "Cancel", "undo": "Undo",
        "logged": "Logged: %@", "loggedChange": "Logged: %@ %@ → %@",
        "settings": "Settings", "units": "Units", "distUnit": "Distance", "windUnit": "Wind", "meters": "Meters", "yards": "Yards", "language": "Language",
        "refTemp": "My distances are at (°C)", "refAlt": "…and altitude (m)",
        "learn": "Learn from my shots", "learnHelp": "Logged shots gently adjust your base values (30% of the miss).",
        "myWedges": "My wedges", "addWedge": "Add wedge",
        "bagHelp": "Turn on the clubs in your bag and enter carry (how far the ball flies) for each swing length. Roll = how far the ball rolls after a full swing on a normal green.",
        "estimate": "Fill in missing",
        "estimateHelp": "Estimates half and ¾ from your full distance (about 62% and 82%).",
        "roll": "Roll", "loft": "Loft", "name": "Name",
        "export": "Copy bag", "import": "Paste bag", "importHelp": "Also works with the export from the web version.",
        "reset": "Reset everything", "resetConfirm": "Reset all settings to example values?",
        "importFail": "No valid bag found on the clipboard.", "copied": "Copied", "saved": "Saved", "newWedge": "New",
        "tabPlay": "Play", "tabMatrix": "Matrix", "tabRange": "Practice", "tabBag": "Bag", "tabHelp": "Info",
        "half": "Half", "tq": "¾", "full": "Full", "halfL": "Half swing", "tqL": "¾ swing", "fullL": "Full swing",
        "clock.half": "9:00", "clock.tq": "10:30", "clock.full": "12:00",
        "best": "BEST", "perfect": "Spot on", "long": "long", "short": "short",
        "rollTxt": "lands %@ + roll %@",
        "noWedges": "No distances yet. Go to Bag and fill in your wedges.",
        "whyTemp": "Temp: %@", "whyAlt": "Altitude: %@", "whyElev": "Up/down: %@", "whyLie": "%@: %@",
        "whyNote": "Wind is applied per club – higher loft is affected more.",
        "whyWind": "Wind (%@): %@", "playsAsCarry": "Plays as (carry)",
        "tipHead": "Into the wind: prefer less loft and a shorter swing. Lower flight and less spin = less wind sensitive.",
        "tipTail": "Downwind: the ball stops less. Favour the front of the green and expect more roll.",
        "tipCold": "Cold: ball and air are \"slower\" – expect shorter shots.",
        "tipLight": "Light rough: grass between ball and face means less spin. Carry is similar but it rolls more.",
        "tipHeavy": "Heavy rough: the grass slows the club. Take more club, swing firmly and expect roll.",
        "tipBunker": "Fairway bunker: ball first, grip down slightly and expect a little less distance.",
        "tipWet": "Wet: less roll, but watch out for flyers with water between ball and face.",
        "tipBetween": "Between two shots? Grip down 1 inch on the %@ – takes off about %@.",
        "tipDriftR": "Wind from the right: the ball drifts about %@ left – aim %@ right.",
        "tipDriftL": "Wind from the left: the ball drifts about %@ right – aim %@ left.",
        "tipDrift": "Crosswind: expect about %@ of drift – aim into the wind.",
        "wxLoading": "Loading…", "wxFail": "Could not get weather (no location or network).",
        "wxLine": "%@ · %@ %@ from %@ · %@ · at %@",
        "needWx": "Get the weather first – then the app knows where the wind is coming from.",
        "noCompass": "No compass available.",
        "compassHelp": "Hold the phone flat with the top pointing at the flag. The blue arrow shows where the wind is blowing.",
        "compassWait": "Waiting for compass…", "use": "Use",
        "watchCompassHelp": "Face the flag and raise the watch as if checking the time.",
        "wxShort": "%@ %@ from %@ · %@", "wxOld": "Weather is more than 2 hours old – fetch again.",
        "fromRight": "from the right", "fromLeft": "from the left", "viaCompass": "compass",
        "done": "Done", "watchSent": "Sent to phone",
        "help": """
        ## Before the round (2 minutes)
        1. Open **Bag** and switch on the wedges you carry.
        2. Enter carry for a **half**, **¾** and **full** swing, and roughly how much the ball rolls.
        3. Missing numbers? Enter the full distance and tap **Fill in missing**, or use **Practice → Range mode**.
        4. Tap **Get weather** on Play to fill in temperature, wind speed and altitude – the watch gets the weather too, so the phone can stay in the bag.
        5. Language, units (meters/yards, m/s, km/h or mph) and export are under the gear ⚙︎ at the top right.

        ## On the course
        1. Measure the distance to the pin and type it in – or turn the Digital Crown on your watch.
        2. Tap **Point at the flag** and aim the phone at the flag – the app works out head-, tail- or crosswind. Or pick the direction with the buttons.
        3. Pick the lie (fairway, rough …) and, if you count roll, how firm the green is.
        4. Options are sorted by how close they finish. Yellow frame = best choice.
        5. After the shot: tap the shot you chose and say whether it was short or long. The app learns.

        ## The clock system
        Swing length is described as a clock face where your lead arm is the hand in the backswing: **Half = 9 o'clock**, **¾ = 10:30**, **Full = 12**. Same tempo, different length – that is what makes wedge play repeatable.

        ## Why is high loft punished harder into the wind?
        More loft means a higher flight and more backspin. A headwind increases the lift from spin, so the ball balloons and loses distance. The app assumes wind affects a 60° about 25% more than a 50°, and a half swing only about 65% as much as a full one. A tailwind helps only about half as much as a headwind hurts.

        ## Carry or including roll?
        **Carry to pin** means landing the ball at the flag. **Incl. roll** lets the ball land short and release. Roll increases with shorter swings, tailwind, rough and firm greens.

        ## Learning & range mode
        When you log a shot, the app works backwards to what it would have flown in your reference conditions and moves the base value 30% of the way there (max 10% per shot). In range mode you hit several balls and the median is saved.

        ## The formula
        `carry = base × temp × altitude × lie × wind`
        `temp = 1 + 0.0015 × (T − Tref)`
        `altitude = 1 + 0.0065 × (h − href) / 100 m`
        `wind (into) = 1 − 0.0224 × v × loft factor × swing factor × strong wind (min 0.5)`
        `wind (down) = 1 + 0.0112 × v × loft factor × swing factor`
        `loft factor = 1 + 0.04 × (loft − 50)`
        `swing factor: half 0.65 · ¾ 0.8 · full 1.0`
        `strong wind = 1 + 0.05 × (v − 5) above 5 m/s headwind, else 1`
        `plays as = distance + elevation`

        Rules of thumb to make good decisions quickly, not exact physics. Your bag and log sync via iCloud between your devices.
        """,
    ]
}
