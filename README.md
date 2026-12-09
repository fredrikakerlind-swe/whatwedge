# WedgeWise

En pedagogisk wedge-matris för golf. / A simple, teaching wedge matrix for golf.

- **Bagen / Bag:** välj vilka wedgear du har och fyll i carry för halv (kl 9), ¾ (kl 10:30) och full sving.
- **Spela / Play:** skriv in avståndet till flaggan, välj med-/mot-/sidvind, höjdskillnad och temperatur (eller hämta väder via Open-Meteo) och få dina alternativ rangordnade.
- **Matris / Matrix:** hela wedge-matrisen justerad för dagens förhållanden.
- Svenska/engelska, meter/yards. All data sparas lokalt i telefonen. Fungerar offline när den lagts till på hemskärmen.

Statisk sida utan byggsteg: öppna `index.html`, eller publicera repot med GitHub Pages.

## Modell (tumregler)

```
carry      = grund × temp × vind
temp       = 1 + 0,0015 × (T − T_ref)
vind (mot) = 1 − 0,020 × v × loftfaktor × svingfaktor
vind (med) = 1 + 0,010 × v × loftfaktor × svingfaktor
loftfaktor = 1 + 0,025 × (loft − 50)
svingfaktor: halv 0,65 · ¾ 0,8 · full 1,0
spelar som = avstånd + höjdskillnad
```
