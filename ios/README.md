# WhatWedge för iPhone och Apple Watch

SwiftUI-version av WhatWedge med samma beräkningsmodell som webbappen (testerna i `Tests/` kontrollerar att Swift ger exakt samma förslag som webbens kod).

## Kom igång

1. Installera XcodeGen (en gång): `brew install xcodegen`
2. Paket-ID och team är redan ifyllda i `project.yml`. Bygger du med ett annat utvecklarkonto, ändra:
   - `APP_BUNDLE_ID` till ett eget id, t.ex. `se.dittnamn.whatwedge`
   - `DEVELOPMENT_TEAM` till ditt Team ID (Xcode → Settings → Accounts → ditt team)
3. Generera projektet: `cd ios && xcodegen`
4. Öppna `WhatWedge.xcodeproj`, välj schemat **WhatWedge** och din iPhone, tryck ▶.
   Klockappen installeras automatiskt på parkopplad Apple Watch (eller via Watch-appen på telefonen).
5. Kör testerna med ⌘U.

Kör `xcodegen` igen efter att filer lagts till eller tagits bort. `.xcodeproj` och `Info.plist` genereras och checkas inte in.

## Struktur

| Mapp | Innehåll |
| --- | --- |
| `Shared/` | Modell, beräkningar (`Engine`), texter på svenska/engelska, urtavlan – används av både iPhone och klocka |
| `iOS/` | iPhone-appen: Spela, Matris, Träna, Bagen, Info, inställningar (kugghjulet), väder, kompass, iCloud-synk |
| `Watch/` | Klockappen: avstånd med Digital Crown, tre bästa alternativen, vind, läge, logga slag |
| `Tests/` | Enhetstester med facit från webbversionen |

## Funktioner

- Allt från webbversionen: wedge-matris, vind (med kompass), temperatur, höjd över havet, läge, carry/inkl. rull, logga slag och lär, rangeläge.
- **Apple Watch:** vrid Digital Crown för avståndet, se de tre bästa alternativen, byt vind och läge, logga slaget efteråt (skickas till telefonen som justerar bagen).
- **iCloud:** bagen, inställningarna och loggen synkas mellan dina enheter (iCloud key-value store).
- **Flytta från webbappen:** i webbappen, Bagen → Exportera. I iPhone-appen, kugghjulet ⚙︎ → Klistra in bag.
- Väder från Open-Meteo (ingen nyckel), kompass via CoreLocation (geografisk nord).

## TestFlight och Xcode Cloud

- **Manuellt:** schemat **WhatWedge**, målet **Any iOS Device (arm64)**, **Product → Archive**, sedan **Distribute App**.
- **Automatiskt:** Xcode Cloud bygger och skickar till TestFlight vid varje push. Projektfilen checkas inte in, så
  `ci_scripts/ci_post_clone.sh` installerar XcodeGen och skapar projektet på Apples server. Xcode Cloud sätter
  byggnumret själv.
- Integritetspolicy (krävs för externa testare): https://fredrikakerlind-swe.github.io/whatwedge/privacy.html

## Om något strular

- **Signering/iCloud:** med automatisk signering lägger Xcode till iCloud-förmågan på ditt app-id. Om Xcode klagar: välj targetet WhatWedge → Signing & Capabilities → + Capability → iCloud → bocka i *Key-value storage*.
- **Klockappen syns inte:** kontrollera att klockans bundle id är `<APP_BUNDLE_ID>.watchkitapp` och att `WKCompanionAppBundleIdentifier` pekar på iPhone-appens id (sköts av `project.yml`).
- **Kompilatorfel:** koden är skriven utan tillgång till Xcode, så klistra in felet till Claude så rättas det.
