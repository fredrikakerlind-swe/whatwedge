# WhatWedge

En pedagogisk wedge-matris för golf. / A simple, teaching wedge matrix for golf.

![WhatWedge](icon-192.png)

## Funktioner

- **Spela:** skriv in avståndet till flaggan och få dina alternativ (klubba + svinglängd) rangordnade.
  - Vind: mot/snett/sida/med, eller **🧭 Rikta mot flaggan** – telefonens kompass + vindriktningen från vädret ger exakt vinkel, och sidvind ger siktpunkt åt rätt håll.
  - Höjdskillnad, läge (fairway, lätt/tjock ruff, bunker, blött), temperatur och höjd över havet.
  - **Carry till flaggan** eller **inkl. rull** (med greenens hårdhet).
  - Tryck på slaget efter att du slagit och ange kort/lång – appen **lär sig** och justerar dina grundvärden.
- **Matris:** hela wedge-matrisen justerad för dagens förhållanden.
- **Träna:** rangeläge där du slår 5–10 bollar och medianen sparas som grundvärde, plus logg över slag med ångra.
- **Bagen:** välj wedgear, loft, carry för halv (kl 9), ¾ (kl 10:30) och full sving, samt rull.
- Svenska/engelska, meter/yards. Väder via Open-Meteo (ingen nyckel). All data sparas lokalt. Fungerar offline när den lagts till på hemskärmen.

Statisk sida utan byggsteg: öppna `index.html`, eller publicera repot med GitHub Pages.

**iPhone och Apple Watch:** en SwiftUI-version finns i [`ios/`](ios/README.md), med samma beräkningsmodell, klockapp och iCloud-synk.

## Modell (tumregler)

```
carry      = grund × temp × höjd × läge × vind
temp       = 1 + 0,0015 × (T − T_ref)
höjd       = 1 + 0,0065 × (h − h_ref) / 100 m
läge       : fairway 1 · lätt ruff 0,97 · tjock ruff 0,85 · bunker 0,93 · blött 0,97
vind (mot) = 1 − 0,0224 × v × loftfaktor × svingfaktor × stark vind (min 0,5)
vind (med) = 1 + 0,0112 × v × loftfaktor × svingfaktor
v          = vindstyrka (m/s) × cos(vinkel mot slagriktningen)
loftfaktor = 1 + 0,04 × (loft − 50)
svingfaktor: halv 0,65 · ¾ 0,8 · full 1,0
stark vind = 1 + 0,05 × (v − 5) över 5 m/s motvind, annars 1
rull       = grundrull × sving (1,4 · 1,2 · 1) × green (0,5 · 1 · 1,7) × läge × vind
spelar som = avstånd + höjdskillnad
inlärning  : grundvärde flyttas 30 % mot observerat värde, max ±10 % per slag
```

## Ikon

`icon.svg` – två ihopsatta mörkgröna W på gul botten, där andra W:ets högra streck fortsätter upp som flaggstång med en röd flagga, och en skugga under bokstäverna. PNG-varianterna (`icon-192.png`, `icon-512.png`, `apple-touch-icon.png`) är renderade från SVG:n.
