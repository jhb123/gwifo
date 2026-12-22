# Vacuum: pump chambers and residual gas

This note documents the model behind `scripts/vacuum.lua` and the residual-gas terms in `scripts/noise.lua`.
It says where each number comes from, and marks the numbers that are game choices.
`just calibrate-vacuum` runs the model against the LIGO proposal's own design calculation.

## Layout

The vacuum envelope is one chain of cells, one per tile: end station, arm A, vertex chamber, arm B, end station.
Pump chambers sit in series with the tube, 2 tiles along the beam and 3 across, as LIGO's 2500 L/s ion pumps sit on 4 ft pump tees welded into the tube (LIGO-M890001, section IV.C).
A pump chamber turned across the arm blocks it, and the status panel says so.

For speed, runs of plain tube are merged into cells of several tiles, at most 300 cells for the whole detector.
Pump chambers, the tiles beside them, and the chambers always keep their own cells.
When the layout changes, gas is carried over tile by tile.
A tile whose entity is new holds air, because it was open to the atmosphere until it was built.
The exception is swapping one pump chamber for another: pump tees have gate valves, so the tube stays under vacuum.

## Time

One game second is one hour of vacuum time (game choice).
A real 4 km arm takes weeks to pump down and a year to condition.
At this pace, roughing a fresh arm takes about 8 s, and its water takes about 15 minutes to fall below the lock limit unless the arm is baked.

## Gases

| Gas | Polarisability | Mean speed at 300 K | Comes from |
| --- | --- | --- | --- |
| Hydrogen | 0.80 Å³ | 1770 m/s | Diffusion out of the bulk steel, `q1 (1 h/t)^1/2`, with `q1` = 1.5e-10 Torr L/s/cm² for standard 304L and 1e-12 for low-hydrogen steel |
| Water | 1.45 Å³ | 590 m/s | Desorption from the walls, `1.4e-7 (1 h/t)` Torr L/s/cm², unless baked |
| Air, as N₂ | 1.74 Å³ | 480 m/s | Vents and leaks, 3e-11 Torr L/s per 2 km module |

The outgassing rates, the leak rate and the bakeout are from M890001, section IV.D.2 and table IV-D-2.
A 24 h bake at 200 °C is "the equivalent of ~7e7 hours of room-temperature water-vapor outgassing", so a baked cell's water rate is that of a wall 7e7 h old.
The polarisabilities are from the CRC Handbook.
Each cell's outgassing uses that cell's own age under vacuum, so a section that was just rebuilt or vented outgasses more than its neighbours, as a real one does.

## Transport

Each gas obeys, in each cell,

```
V dp/dt = Σ C (p_neighbour − p) + Q − S (p − p_ult)
```

with the tube's conductance `C` between cells, the walls' outgassing `Q`, and the pump speed `S` in pump-chamber cells.
That is a diffusion equation, so each pump makes a well in the pressure, which rises as a parabola towards the midpoint between pumps.
Each update solves it implicitly, with backward Euler and one tridiagonal solve for each gas, which is stable for any time step.

| Quantity | Value | Source |
| --- | --- | --- |
| Tube bore | 1.22 m (48 in.) | M890001, table IV-D-2 |
| One tile of tube | 23,400 L, 7.7e5 cm² of wall | 20 m of tube; M890001 gives 7.7e7 cm² per 2 km |
| Molecular conductance per tile | `(π/12) v̄ d³ / ℓ`: H₂ 42,000, H₂O 14,000, N₂ 11,000 L/s | Knudsen; O'Hanlon, *A User's Guide to Vacuum Technology*, ch. 3 |
| Viscous conductance per tile | `π d⁴ p̄ / (128 η ℓ)`: 2e7 L/s per Torr | Poiseuille, η = 1.81e-5 Pa s |
| Pump-chamber cell | 1.2 times a tube tile | Game choice |
| Test-mass chamber | 30,000 L, 1.8e6 cm² including what is inside | Game choice, from a 2.5 m chamber |

The viscous conductance dominates above about 1e-3 Torr.
A vent therefore spreads along a whole arm in a few seconds, and the arm has to be roughed down again.

The real bore conducts so well that a single pump's well spans tens of tiles.
The spacing between pumps matters over hundreds of tiles, as at LIGO (one pump every 250 m, 12.5 tiles) and Virgo (every 600 m, 30 tiles).
The model keeps the real bore rather than narrowing it to make the wells shorter.

## Pump chambers

| Chamber | Research | Real hardware | Speed per chamber | Behaviour |
| --- | --- | --- | --- | --- |
| Turbo pumping station | Interferometry | LIGO's roughing sets: mechanical pump plus turbomolecular pump (M890001, table IV-D-2) | 500 L/s viscous; 1000 L/s molecular (H₂ 800) | The only pump that starts from air. Hydrogen backs up through it to a 2e-10 Torr floor. It vibrates, so the factory's noise model hears it. LIGO uses turbos only to pump down, for that reason (Zucker, LIGO-G1900137). |
| Ion pump chamber | Sputter ion pumps | LIGO's beam-tube pump, 2500 L/s (M890001, IV.C) | H₂ 3750, H₂O and air 2500 | Starts below 1e-5 Torr and trips above 1e-4. Silent. A diode pump takes hydrogen about 1.5 times as fast as air (Welch, *Capture Pumping Technology*). |
| 80 K cryopump | 80 K cryopumps | LIGO's liquid-nitrogen cryopumps (LIGO-C960963) | Water only, 20,000 L/s | Starts below 1e-3 Torr. Frost loads it, and it regenerates for 24 h at 400 kW. Without power it warms and gives its water back over 2 h. |
| Titanium sublimation pump | Titanium sublimation pumps | Advanced Virgo: 3000 L/s TSP for hydrogen plus a 70 L/s ion pump (Acernese et al. 2015, arXiv:1408.3978) | H₂ and H₂O 3000, air 1500, plus 70 by its ion pump | The film saturates (2 Torr L of water and air, 5 of hydrogen), and a fresh one is sublimed in a 6-minute burst of 1.5 MW. It keeps pumping without power; only its ion pump stops. |
| NEG pump | Non-evaporable getter pumps | NEG-assisted ion pumps, as LIGO runs today and the Einstein Telescope plans | H₂ 6000, H₂O 2000, air 1000, plus 100 by its ion pump | It must be activated by an hour's heating when built and when saturated. Hydrogen dissolves into the bulk (2000 Torr L), but water and air stay on the surface (20 Torr L). Running it on an unbaked arm saturates it every few minutes. |

Upgrading a pump chamber with the upgrade planner swaps it in place without venting.
The speeds of the cryopump, TSP and NEG chambers, and their capacities, are scaled to a bank of pumps in each chamber (game choice).

Two technologies change the tubes instead of the pumps.

- **Bakeout** (`gw-ultra-high-vacuum`, M890001 IV.D): every arm is baked once it has been under vacuum for 24 h, which cuts water outgassing by about 4 orders of magnitude.
- **Low-hydrogen stainless steel** (M890001 appendix D): hydrogen outgassing falls from 1.5e-10 to 1e-12 Torr L/s/cm², for every tube (game choice: the real steel only helps tubes made of it).

Cosmic Explorer's vacuum technology adds a TiZrV getter coating on every tube wall, as in CERN's LHC (Benvenuti et al. 1999).
The coated walls pump hydrogen, water and air with sticking probabilities of 0.005, 0.1 and 0.01.
A vent saturates the coating, and it is reactivated by a day's heating under vacuum.

## Checking the model against the LIGO proposal

`just calibrate-vacuum` builds a 2 km module like M890001's (100 tiles, a roughing set at each end, 7 ion pumps on pump tees), in low-hydrogen steel and unbaked.

| Quantity | Model | M890001 |
| --- | --- | --- |
| Rough pump-down below 1e-2 Torr | 8 h | Under 24 h |
| Hydrogen at 1000 h | 1.1e-10 Torr | 4e-10 Torr |
| Water at 8000 h, unbaked | 8.1e-8 Torr | 1e-7 Torr |
| Water at a year, unbaked | 7.4e-8 Torr | 9e-8 Torr |
| Water at 1000 h, baked | 9.3e-12 Torr | 1e-10 Torr |

The model's pressure profile between pumps is a parabola, and the well round a single pump is symmetric.

## The detector

Each arm's mean pressure of each gas along its tube, the column, sets the residual-gas noise.
The test-mass chambers' pressure sets the gas-damping noise.

- **Residual gas** (`gas`): M890001 appendix B, equation B.35, the strain from gas molecules crossing the beam, for each gas, with the beam radius from the wavelength and the arm length, and the number of passes `b`:

  ```
  h(f) = 2^(5/2) π^(5/4) α ρ^(1/2) / (b^(1/2) v̄^(1/2) λ^(1/4) L^(3/4)) · exp(−√(2π) f √(λL) / v̄)
  ```

  For Advanced LIGO with hydrogen at 1e-9 Torr this gives 1.6e-25 /√Hz, which is the level in the aLIGO noise budget.
- **Gas damping** (`gas_damping`): the Brownian force of the chamber gas on each test mass (Cavalleri et al. 2009), `S_F = (1 + π/8) p A √(512 m k T / π)`, with the test mass's face area from its mass.
  The small gap to a reaction mass raises it further (Dolesi et al. 2011), but the game leaves that factor at 1, because the milestones were calibrated without it.

The detector cannot lock in two cases.

- An arm's total column is above 1e-6 Torr, the initial LIGO's requirement for its average beam-tube pressure (M890001, table II-2).
- A test-mass chamber is above 1e-6 Torr, its limit for gas damping and acoustic coupling (M890001, section II.E).

The status panel names the arm, its worst gas, and the worst place along it.

## Game choices

- 1 game second is 1 hour of vacuum time.
- The cell sizes of pump chambers and test-mass chambers.
- The pump banks' speeds and capacities for the cryopump, TSP and NEG chambers, and the ratios between gases where no source gives them.
- Low-hydrogen steel applies to every tube.
- The demos are built with their vacuum established: `V.condition` solves for the steady pressures the pumps hold after a year under vacuum, so they lock at once.
- The turbo station's vibration spectrum (`scripts/sources.lua`): the roughing pump's 4-pole motor and vane comb, and the turbo rotor's line at 500 Hz, with amplitudes chosen for a small machine.
