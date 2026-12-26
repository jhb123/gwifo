# Environmental noise: the factory as a noise source

This note documents the model behind `scripts/ground.lua`, `scripts/sources.lua`, and `scripts/environment.lua`.
It says where each number comes from, and marks the numbers that are game choices.
`just calibrate-env` prints the exclusion distances that the model gives.

## Scale

The environment uses Factorio's own scale of 1 tile = 1 m.
Factorio's entity sizes and its train speedometer use that scale.
The arms keep 1 tile = 20 m, but only for the strain.
At 20 m a tile, a train at full speed would move at 1400 m/s, and ground damping would cut 10 Hz motion by a factor of e every 10 tiles.

## Paths into the detector

Ground motion from a source reaches the strain along three paths, which `scripts/noise.lua` adds to the curve.

| Path | Curve term | Model | Reduced by |
| --- | --- | --- | --- |
| Direct ground motion through the suspension | Factory, through the ground (`env_seismic`) | Ground displacement times a 1 Hz pendulum's transfer function for each isolation stage, the site's isolation (Weiss 5.5) | Isolation stages, active seismic isolation |
| Gravity of the moving ground and of moving masses | Factory, through gravity (`env_newtonian`) | Ground displacement times `K_NN / f^2`, with `K_NN` equal to the site term's coupling. Harms (2019) gives about `1e-8/f^2` for Rayleigh waves, and Weiss 5.8 gives `1e-7/f^2` | Newtonian noise subtraction only |
| Scattered-light upconversion | Scattered light (`scatter`) | A shelf up to the fringe-wrapping frequency `f_cut = 2 v / lambda` (Ottaway, Fritschel and Waldman 2012), with v the worst station's rms ground velocity below 10 Hz | Baffles, and a longer wavelength: 500 nm in 1972, 1064 nm from the pre-stabilised laser, 2 µm for Voyager |

The progression follows from these paths.
A 1972 detector with 1 stage sees the factory in the seismic term.
Once isolation and active isolation remove the direct path, the same machines show up in the Newtonian and scattered-light terms.
That matches the real move from Advanced LIGO to A#, where Newtonian noise becomes a design concern (white paper INS-1.6).

The game displacement unit is `STRAIN_SCALE * 20 = 5.2e-17 m`.
At that scale, the site's ground motion, `6e8/f^2` units, is `3.1e-8/f^2` m/√Hz, which is about `3e-10` m/√Hz at 10 Hz.
Weiss 5.5 quotes about `5e-9/f^2` m/√Hz in a deep mine, and says the surface is an order of magnitude worse.

## Ground transfer function

`T(r, f) = (R0 / r)^(1/2) * exp(-pi f r / (Q v))`, with `R0 = 10 m`, `v = 275 m/s`, and `Q = 25`.

- The square root is the geometric spreading of surface (Rayleigh) waves.
  Rayleigh waves carry most cultural noise and dominate Newtonian noise at the LIGO sites (white paper INS-1.6; Harms, *Living Rev. Relativ.* 22, 6, 2019).
- The exponential is anelastic damping (Aki and Richards, *Quantitative Seismology*, sec. 5.5).
  v and Q are typical of near-surface sediments.
  The e-folding distance is about 220 m at 10 Hz and 36 m at 60 Hz.
  So high-frequency lines are local, and low-frequency rumble carries far.
- **Projection.** Rayleigh motion is radial, so a test mass sees the component of the motion along its arm.
  A power floor of 1 % stands for cross-coupling between directions in the suspension (Weiss 5.5).
- **Vertex.** Both input test masses share the vertex chamber, so the vertex contributes `(u.a1 - u.a2)^2`.
  A source on the diagonal between the arms cancels, which is common-mode rejection.
- **Stations.** The three stations are summed in quadrature, as uncorrelated: they are more than a wavelength apart.
- Distances are grouped in 12 log-spaced buckets a decade, from 1 m out to a cut-off of 3 km.

## Spectra

Each source's spectrum is a list of components, given as ground velocity at 10 m:

- Lorentzian lines, integrated exactly over each grid bin, so that power is conserved at any grid spacing.
- Smooth velocity spectra.
- Shot noise from random impacts, using Campbell's theorem, `S_v = 2 rate J^2`.

The detector grid now has 30 points a decade, so the lines show as spikes.
The ranges are unchanged.
The Crab pulsar search evaluates the noise at exactly 60.4 Hz, so a 60 Hz line counts only through its tail.

Velocity amplitudes are anchored to ISO 20816 machine-vibration grades, reduced by about 1e-3 from the machine to the ground at 10 m.
That reduction is a game choice.
Rail amplitudes are anchored to the FTA *Transit Noise and Vibration Impact Assessment Manual* (2018): about 80 VdB at 15 m for a locomotive-hauled train at 50 mph, with levels rising as 20 log(speed).

Sprite cycles come from the game's animations, measured at the data stage (`just sprites`):

| Machine | Sprite cycle (Hz) |
| --- | --- |
| Assembling machines 1–3 | 0.94 |
| Burner mining drill | 0.94 |
| Electric mining drill | 4.8 |
| Pumpjack | 0.75 |
| Steam engine | 1.88 |
| Steam turbine | 7.5, a stroboscopic view of the rotor that makes no sound |
| Oil refinery | 1.13 |
| Chemical plant | 2.5 |
| Biter spawner | 1.54 |
| Lab | 0.61, with about 6 flashes of the dome a cycle |

Most of these cycles lie below the 5 Hz band.
They still reach it in three ways:

- through high harmonics of jerky motion;
- through gear-mesh sidebands, where the output shaft modulates the mesh;
- through scattered-light upconversion.

### Machines

Electric machines run on 60 Hz mains, so their 4-pole motors turn at 29.5 Hz with 1.7 % slip, and their stators hum at 120 Hz.

| Machine | Components |
| --- | --- |
| Steam turbine | 60 Hz rotor with its 2× and 3× harmonics; blade-pass lines at 3.1 and 3.7 kHz; broadband steam flow |
| Steam engine | Crank comb at 1.9 Hz (112 rpm), with the secondary unbalance at 2×; stator hum at 120 Hz |
| Pumpjack | Stroke comb with fast-falling harmonics; 6-pole motor at 19.7 Hz; gearbox mesh with stroke sidebands. It runs on a variable-frequency drive, so everything scales with speed |
| Oil refinery | Pumps at 59 and 29.5 Hz; reciprocating compressor comb at 5 Hz; fired-heater roar; flame flicker at the sprite rate |
| Chemical plant | Agitator comb, and 4-blade pass at 10 Hz; motor; gear mesh with agitator sidebands; transfer pump; fluid noise |
| Assembling machine 1 | Motor line, 2× harmonic, and 120 Hz hum; a 17-tooth first mesh with sidebands at the mechanism rate; the mechanism comb; cycle jitter as shot noise |
| Assembling machines 2 and 3 | Machine 1 plus extra components 6 to 12 dB down. Machine 2 adds a second gear stage and a slightly detuned second motor, which beats with the first. Machine 3 also adds a PWM inverter carrier comb at 2–4 kHz and a servo line. The extras are seeded from the machine's name, so they are the same in every save and on every multiplayer peer |
| Electric mining drill | Motor and hum; 8-pick tooth-pass line at 38 Hz and its 2× harmonic; crushing-roller lobes; rock breaking as shot noise, scaled by the ore's mining time |
| Burner mining drill | Single-cylinder four-stroke engine at 1200 rpm, with half orders (0.5×, 1.5×, 2.5×) from cycle-to-cycle variation, lines 3 % wide, and a combustion floor; a percussive blow comb at the sprite rate, rich in harmonics |
| Lab | A storm of electric arcs, described below; no motor |
| Others | Electric machines get a motor line, hum, and sprite comb, scaled by √(power). Burners get combustion roar and flame flicker |

### Labs (fictional)

What a lab does to a science pack is fiction, so its spectrum is too.
The sprite shows arcs flashing under a dome, so a working lab is modelled as a thunderstorm under glass.
It has no motor, so it is the one electric machine with no 29.5 Hz line.

- **Flashes.** The dome lights up about 6 times a sprite cycle, so 3.6 flashes a second at random moments, as shot noise.
- **Strokes.** A lightning flash is typically 3 to 5 return strokes about 60 ms apart (Rakov and Uman, *Lightning: Physics and Effects*, 2003).
  A lab's flash has 4, and the gaps vary by 20 % (game choice).
  The strokes in a flash are correlated, which raises the noise below about 3 Hz and puts broad humps at 17 Hz and 33 Hz.
- **Thunder.** Each stroke's shock wave kicks the floor, with a corner at `0.63 c sqrt(P0 / E)` for an energy E per metre of arc (Few, *J. Geophys. Res.* 74, 6926, 1969).
  60 kW shared over 14 strokes a second, each 2 m long, gives 1.5 kHz: a crack, where natural lightning rumbles.
- **Schumann resonances.** Lightning rings the cavity between a planet and its ionosphere.
  On Earth the modes are at 7.8, 14.3, 20.8, 27.3, and 33.8 Hz, with Q of about 5.
  They matter to LIGO as magnetic noise shared by distant detectors (Thrane, Christensen and Schofield, *Phys. Rev. D* 87, 123009, 2013).
  Here they arrive as ground motion, which is fiction.
- **Supply.** The high-voltage transformer and rectifier hum at 120 Hz and its harmonics.
- **Speed** makes flashes more frequent, so faster research raises the storm's level and leaves its frequencies alone.
  Lab speed and productivity research count, so labs get louder as you research.
  **Productivity** makes each stroke stronger, and **power draw** scales the supply's hum.
- Amplitudes are a game choice: one lab is a little louder than an assembling machine 3, and quieter than a chemical plant.
  Labs from other mods use the same spectrum, scaled by √(power).

### Speed, productivity, and power draw

- **Speed** (crafting or mining speed over the base speed, with modules, beacons, and quality included) scales the frequency of the *mechanism*: combs, impacts, and gears after the gearbox.
  An induction motor's speed is set by the grid, so motor and stator lines do not move.
  Engines and variable-frequency drives do speed up, so the burner drill's engine and the pumpjack's drive scale too.
- **Productivity** scales the amplitude of the mechanism and the impacts: each cycle moves more material.
- **Power draw** (1 + consumption bonus) scales the motor lines as its square root, so efficiency modules make a machine quieter.

### Trains

Each carriage is a source at its own position.

- **Wheel–rail roughness and the P2 resonance** give broadband noise up to 100 Hz, with an extra hump at 70 Hz.
  Amplitude goes as speed times √(axle load).
- **Moving loads** give lines at v divided by the car length, the bogie spacing (both from the prototype), and the 2 m axle spacing.
- **Sleeper passing** gives a line at v / 0.6 m, with its 2× harmonic.
  It sweeps with speed, so an accelerating train draws a chirp (Thompson, *Railway Noise and Vibration*, 2009).
- **The locomotive's diesel** is a 16-cylinder four-stroke running from 200 to 900 rpm, firing 8 times a turn.
- **Direct gravity** of a carriage within 50 m follows `(2 G m / (v b)) exp(-2 pi f b / v)`, which is Weiss 5.8's "motions of existing inhomogeneities".
  It is out of band unless the track runs right past a test mass.
- **Mass.** Rolling-stock weight × 0.05 gives tonnes, so a locomotive is 100 t.
  Cargo is item weight × 10, so a full ore wagon is about 40 t (game choice).

### Explosions and launches

The curve is a power spectral density, so a transient counts as its energy spread over the update window.
It then rings down with a 2 s decay, like a glitch.

- **Yield.** A TNT-equivalent per explosion is set in `data-final-fixes.lua`:

  | Explosion | Yield | Anchor |
  | --- | --- | --- |
  | Grenade | 0.18 kg | M67 filling |
  | Rocket | 0.7 kg | RPG-7 warhead |
  | Artillery shell | 7 kg | 155 mm M107 |
  | Atomic bomb | 20 t | W54 |
  | Dying entities, cliff explosives, and the rest | Various | Game choices |

  Cosmetic explosions (hits, sparks, blood) are excluded.
- **Source.** Peak velocity at 10 m follows the scaled-distance blasting law `PPV = 1.14 (R / sqrt(W))^-1.6` m/s (Siskind et al. 1980, USBM RI 8507; Dowding 1985), capped at 1 m/s.
  The corner frequency scales as the cube root of yield, `200 W^(-1/3)` Hz (Mueller and Murphy 1971), so 1 kt has its corner at 2 Hz.
- **Rocket launches** follow the silo's launch phases.
  The jet noise couples into the ground as a 20 Hz hump of 5 mm/s at 10 m at full thrust (game choice).
- **Lock loss.** Above a peak velocity of 1 mm/s at a test mass, the detector loses lock and needs 10 s to relock.
  That threshold is a game choice: LIGO loses lock to earthquakes at about 1 µm/s, but at 0.05 Hz, where nothing isolates.
  Under this threshold, an artillery shell breaks lock within about 80 m, an atomic bomb within 1.3 km, and a launch within 150 m.

### Biter nests (speculative)

A spawner is alive, so its spectrum has the opposite traits to a machine's: it is broad, drifting, and inharmonic.

- **Heartbeat.** A "lub-dub" beat at the sprite's 1.5 Hz, with the second beat 0.3 of a period after the first.
  That puts a notch pattern of `|cos(0.3 pi n)|` on the harmonics.
  The harmonics are stretched, `f_n = n f (1 + 0.02 n)`, and 15 % wide.
- **Seismic call.** A broad line at 18 Hz, after elephants' seismic communication at 10–20 Hz (O'Connell-Rodwell et al., *JASA* 108, 3066, 2000).
  As evolution grows the biters, the call moves lower and gets louder.
- **Breathing.** A slow heave at 0.3 Hz, below the band, which reaches it through scattered light.
- **Agitation.** Pollution absorbed at the nest's chunk makes it up to 5 times louder.
- **Chorus.** Nests within 30 tiles beat in step, as coupled (Kuramoto) oscillators do.
  So a cluster of n nests sums as n² in power.
- **Births and deaths.** Biters hatching add small transients, and a nest's death adds a 5 kg one.
- **Worms** give only the call, 0.3 times as loud.

## Performance

Sources are registered from build and removal events.
Their distance buckets and projections are computed once per detector geometry.
200 sources a tick are sampled, and a weight changes only when a source's state changes.
Each update then costs groups × distance buckets × grid points per detector, whatever the size of the factory.
Trains, launches, and transients are handled directly.

## Open questions for review

- The ground constants (v = 275 m/s, Q = 25) and the machine-to-ground factor of 1e-3 set every exclusion distance.
  Site measurements, such as Daw et al., CQG 21, 2255 (2004), could tighten them.
- The scattered-light shelf's amplitude is normalised to the site's scatter term, at a 20 Hz cut-off.
  A real scatter model would carry the scattered fraction and the scattering surfaces.
- Train noise uses one carriage's FTA level for every carriage, whatever the train length.
  Coherence along the train is not modelled.
