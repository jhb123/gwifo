# Tech tree: from general relativity to the third generation

This document describes the mod's tech tree of 109 technologies and 18 milestones, each tied to a published paper or report, which follows the history of gravitational-wave detection from Einstein's field equations in 1915 to the detectors planned for the 2030s.
A parallel track of 16 of those technologies covers the Japanese detector KAGRA, which is built underground and runs cold.

The mod's research follows the history of the field.
An opening hidden behind general relativity leads to three eras, which are prototypes, first detections, and the third generation.
Research in each era runs along three strands of hardware, which are mirrors and coatings, seismic isolation with suspensions and vacuum, and the interferometer with its laser and quantum techniques.
Version 0.3.0 of the mod builds every entry, each as one file in `tech/`, which [Mapping to the game](#mapping-to-the-game) lists.
The tree before 0.3.0 followed the LSC Instrument Science White Paper (LIGO-T2300411), whose road map starts at Advanced LIGO, so it had nothing between 1915 and 1972 and placed several technologies after the dates they ran in real detectors.
This document lists more technologies than the game needs and gives each one a priority, so that the tree can be cut later.

## How to read this document

Every technology has an identifier made of its era and a number, such as `1.13`.
Technologies on the KAGRA track start with `K`, such as `K.9`.
The game uses the same identifiers, and `/gw-next 1.13` researches a technology by its identifier.
Each era opens with a table and a Mermaid graph of its prerequisites, followed by one entry for each technology.

Each entry gives the following.

- **Strand.** One of the three hardware strands, or the spine, which holds the theory, astrophysics, and programme technologies that gate the eras.
- **Prerequisites.** Identifiers of the technologies that must be researched first.
- **Priority.** "Keep" marks a technology that the history or the game cannot do without. "Optional" marks a real step that the game can merge into a neighbour. "Cut first" marks flavour.
- **History.** What happened, when, and who did it.
- **Game.** What the technology unlocks or changes in the design. Detector parameters are written as they appear in `M.defaults` in `shared/techtree.lua`, and parameters and mechanics that the game does not have yet are marked as proposed.
- **Sources.** Author and year, which point into the [References](#references).

The **Game** line describes the design, and the technology's file in `tech/` records how much of it the game has.
[Mapping to the game](#mapping-to-the-game) gives each entry's prototype name and file, and lists where the game departs from this document.

## Structure

### Eras

| Era | Name | Real period | Vanilla science packs | Strain data | Technologies | Milestones |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | Prologue | 1915 to 1975 | Automation, and logistic for `0.9` | None, then tier 1 | 9 | 0 |
| 1 | Prototypes | 1962 to 1995 | Automation, logistic | Tier 1 | 30 | 2 |
| 2 | Kilometre scale, first detections, and upgrades | 1989 to the 2030s | Automation, logistic, chemical, production, then utility | Tiers 1, 2, then 3 | 43 | 12 |
| 3 | Third generation | 2030s to the 2040s | Automation to utility, then space for `3.6` and `3.7` | Tier 3, and tier 2 for `3.1` | 11 | 2 |
| K | KAGRA track | 1995 to the 2030s | As era 2, then as era 3 | Tiers 1 and 2 | 16 | 2 |

The real periods overlap because prototypes kept running while the kilometre detectors were being built.
For example, the Garching 30 m prototype demonstrated dual recycling in 1998, after LIGO construction had begun in 1994.

### Strands

- **A. Mirrors and coatings.** Test-mass materials, polishing, coatings, and the thermal effects of absorbed light.
- **B. Seismic isolation, suspensions, and vacuum.** Pendulums, isolation platforms, ground-motion models, pumps, and beam tubes.
- **C. Interferometer, laser, and quantum.** Lasers, topologies, readout techniques, and squeezed light.
- **Spine.** Theory, astrophysics, data analysis, the detector network, and the reports that opened each era.

Three sequences of milestones mark the player's progress, and all three run along strand C.

- **Laser wavelength** (strand C). Argon-ion at 514.5 nm in era 1 (`1.10`), Nd:YAG at 1064 nm from the late 1980s (`1.17`, `2.23`), and 1064 nm again in the third generation, because the Cosmic Explorer baseline and the Einstein Telescope's high-frequency detector keep it. Longer wavelengths for cryogenic silicon (`2.39`) are proposals that no detector has run, so they form an optional branch rather than the end of the sequence.
- **Topologies** (strand C). Delay lines (`1.12`), Fabry-Perot arms (`1.13`), power recycling (`1.16`), signal recycling (`1.19`, `2.25`), and the filter cavity (`2.27`, `3.10`).
- **Readout** (strand C). Heterodyne with a Pockels cell (`1.11`), the Schnupp asymmetry (`1.18`), the Mizuno limit (`1.20`), DC readout (`2.24`), and balanced homodyne readout with squeezing (`2.26`, `2.32`).

### Occlusion and reveals

The tree reveals itself in three steps.
At the start the player sees only `0.1` General relativity among the mod's technologies.
The prologue and era 1 stay hidden so that the player discovers the field in the order its founders did.
The end of era 1 then reveals everything else, so that the player can plan the kilometre detectors and what lies beyond them.

| Event | Reveals | Factorio mechanism |
| --- | --- | --- |
| Research `0.1` General relativity | All of era 0 | Script sets `enabled` on the era 0 technologies, which start with `visible_when_disabled = false` |
| First tier 1 strain data from a Weber bar | `1.1` Interferometric detection, then all of era 1 | `1.1` has a `research_trigger` of type `craft-item` on the tier 1 strain data item |
| Research `1.9` The LIGO and Virgo proposals | The rest of the tree, which is eras 2 and 3 and the KAGRA track | Script, as for era 0 |

`scripts/tech_runtime.lua` runs all three steps. Each technology names the technology that reveals it in `hidden_until`, and its era sets the default.

A revealed technology is not yet researchable.
Prerequisites still gate the order, so era 3 technologies wait behind `3.1`, which needs the first detection, `M2.3`.

### Strain data

Detectors produce strain data in three tiers.
The tier depends on the sensitivity of the detector that produced the data rather than on the technology that unlocked the detector.
A detector produces only one tier at a time.
The three tiers are the items `gw-basic-strain-data`, `gw-intermediate-strain-data`, and `gw-cosmological-strain-data` (`shared/strain_data.lua`).

| Tier | Name | Produced when | Used for |
| --- | --- | --- | --- |
| 1 | Basic strain data | A Weber bar runs, or a detector with a binary neutron star (BNS) range below 10 Mpc holds lock | Era 1 research and era 2 entry technologies |
| 2 | Intermediate strain data | A detection comes from a detector with a BNS range of at least 10 Mpc | Era 2 research up to the A+ upgrade |
| 3 | Cosmological strain data | A detection comes from a detector with a BNS range of at least 300 Mpc | The A# and Voyager upgrades in era 2, and all of era 3 |

The thresholds are game choices.
Initial LIGO reached a range of 15 Mpc in S5 and the A+ design range is 325 Mpc, so the first threshold rewards a working kilometre detector and the second rewards a detector near the A+ design.
The game's Advanced LIGO build gives 173 Mpc in `just calibrate`, which falls between them.
`just check-tree` checks that the technologies paid in each tier take a detector past the threshold of the next. Basic data takes 200-tile arms to 24 Mpc, near the 15 Mpc of initial LIGO, and intermediate data takes them to 344 Mpc.

Each era's entry technologies cost the tier below, so that the player can start an era with the detector built in the era before.
Within era 2, an A+ detector earns the tier 3 strain data that the A# and Voyager upgrades and era 3 cost.
Tier 1 strain data unlocks only science.

### Rewards

Each technology gives a factory reward, such as `laboratory-speed` or `mining-drill-productivity-bonus`, in the `rewards` field of its file.
This document does not repeat the rewards in each entry.

## Era 0: Prologue

The prologue covers the 50 years in which physicists argued over whether gravitational waves exist, and ends with the first attempt to detect them.

| ID | Technology | Years | Strand | Prerequisites | Priority |
| --- | --- | --- | --- | --- | --- |
| 0.1 | General relativity | 1915 | Spine | None | Keep |
| 0.2 | The Schwarzschild solution | 1916 | Spine | 0.1 | Cut first |
| 0.3 | Gravitational waves and the quadrupole formula | 1916 to 1922 | Spine | 0.1 | Keep |
| 0.4 | Do gravitational waves exist? | 1936 to 1937 | Spine | 0.3 | Cut first |
| 0.5 | The Chapel Hill conference | 1957 | Spine | 0.3 | Keep |
| 0.6 | The Weber bar | 1960 to 1966 | B | 0.5 | Keep |
| 0.7 | Coincidence between distant bars | 1969 | Spine | 0.6 | Optional |
| 0.8 | Independent bars | 1973 to 1975 | Spine | 0.7 | Optional |
| 0.9 | Cryogenic bars | 1980s to 2000s | B | 0.8, 1.2 | Cut first |

```mermaid
flowchart LR
  T01["0.1 General relativity"] --> T02["0.2 Schwarzschild"]
  T01 --> T03["0.3 Quadrupole formula"]
  T03 --> T04["0.4 Do waves exist?"]
  T03 --> T05["0.5 Chapel Hill"]
  T05 --> T06["0.6 Weber bar"]
  T06 --> T07["0.7 Coincidence"]
  T07 --> T08["0.8 Independent bars"]
  T08 --> T09["0.9 Cryogenic bars"]
  T06 -.->|first strain data| T11["1.1 Interferometric detection"]
```

### 0.1 General relativity

- **Strand.** Spine. **Prerequisites.** None. **Priority.** Keep.
- **History.** Einstein presented the field equations of general relativity to the Prussian Academy on 25 November 1915. A week earlier he had used the nearly complete theory to explain the part of Mercury's perihelion advance, 43 arcseconds a century, that Newtonian gravity could not.
- **Game.** The first technology, and the only one of the mod's technologies visible at the start. Researching it reveals era 0. Its Factoriopedia entry introduces strain as stretched space.
- **Sources.** Einstein 1915a, 1915b.

### 0.2 The Schwarzschild solution

- **Strand.** Spine. **Prerequisites.** `0.1`. **Priority.** Cut first.
- **History.** Within weeks, Karl Schwarzschild found the exact solution for the field outside a point mass, which describes what later became known as a black hole.
- **Game.** Unlocks the Factoriopedia entry on black holes, the sources of the first detection.
- **Sources.** Schwarzschild 1916.

### 0.3 Gravitational waves and the quadrupole formula

- **Strand.** Spine. **Prerequisites.** `0.1`. **Priority.** Keep.
- **History.** Einstein's 1916 approximate solution predicted waves but contained an error. His 1918 paper derived the quadrupole formula for the power that a changing mass distribution radiates. Eddington corrected a factor of 2 in it in 1922, and showed that some of Einstein's wave types were artefacts of the coordinates, which "propagate with the speed of thought".
- **Game.** Unlocks the strain explainer, which says that a passing wave changes the length of an arm `L` by `Delta L`, and that the detector measures `h = Delta L / L`. This is why longer arms matter.
- **Sources.** Einstein 1916, 1918; Eddington 1922; Kennefick 2007.

### 0.4 Do gravitational waves exist?

- **Strand.** Spine. **Prerequisites.** `0.3`. **Priority.** Cut first.
- **History.** In 1936 Einstein and Rosen submitted a paper to Physical Review arguing that plane gravitational waves cannot exist. An anonymous referee, later identified as H. P. Robertson, found the error. Einstein withdrew the paper in anger, and the version published in 1937 in the Journal of the Franklin Institute described cylindrical waves instead.
- **Game.** Flavour. A cheap technology whose description records that even the theory's author doubted the waves.
- **Sources.** Einstein & Rosen 1937; Kennefick 2005.

### 0.5 The Chapel Hill conference

- **Strand.** Spine. **Prerequisites.** `0.3`. **Priority.** Keep.
- **History.** At the Conference on the Role of Gravitation in Physics in Chapel Hill, North Carolina, in January 1957, Pirani showed how to describe a wave's effect on test particles without reference to coordinates. Feynman's "sticky bead" argument followed from it. If a wave moves beads along a rod and the beads rub, the friction heats the rod, so the wave carries energy. Bondi made a similar argument in Nature that year, and within three years Joseph Weber had published a design for a detector.
- **Game.** Gives +3% laboratory speed and leads to `0.6`, whose research unlocks the Weber bar.
- **Sources.** Pirani 1957; Bondi 1957; Bondi, Pirani & Robinson 1959; DeWitt & Rickles 2011.

### 0.6 The Weber bar

- **Strand.** B. **Prerequisites.** `0.5`. **Priority.** Keep.
- **History.** Weber proposed resonant-mass detectors in 1960. His bars were aluminium cylinders of more than a tonne, resonant near 1660 Hz, with piezoelectric crystals bonded round their middles. A passing wave would ring the bar. In 1966 he reported that a bar could resolve strains of a few parts in 1e16, limited by the thermal motion of its atoms.
- **Game.** Unlocks `gw-weber-bar`, a building that needs power and vibration isolation and slowly produces tier 1 strain data. The first tier 1 strain data reveals era 1, which ends the prologue.
- **Sources.** Weber 1960, 1966.

### 0.7 Coincidence between distant bars

- **Strand.** Spine. **Prerequisites.** `0.6`. **Priority.** Optional.
- **History.** Local disturbances could ring a single bar, so Weber placed bars at the University of Maryland and at Argonne National Laboratory, 1000 km apart, and counted events that both recorded at once. In 1969 he claimed coincidences that he attributed to gravitational waves.
- **Game.** A second Weber bar far from the first doubles the strain data output. This introduces the multi-detector bonus of era 2 with the simplest hardware.
- **Sources.** Weber 1969; Collins 2004.

### 0.8 Independent bars

- **Strand.** Spine. **Prerequisites.** `0.7`. **Priority.** Optional.
- **History.** Groups at IBM, Bell Labs, Glasgow, Munich, Frascati, and Moscow built bars to check Weber's claim, and none of them found his events. Garwin and Levine's results in 1973 and 1974 were among the clearest. By 1975 few physicists accepted the claim, and several of the groups moved to laser interferometers.
- **Game.** Flavour that explains why the player moves on. It also sets the tier 1 output of Weber bars to a trickle once era 1 opens.
- **Sources.** Garwin & Levine 1973; Levine & Garwin 1974; Collins 2004.

### 0.9 Cryogenic bars

- **Strand.** B. **Prerequisites.** `0.8`, `1.2`. **Priority.** Cut first.
- **History.** Bars cooled with liquid helium ran from the 1980s to the 2000s, among them ALLEGRO in Louisiana, EXPLORER at CERN, NAUTILUS at Frascati, AURIGA at Legnaro, and NIOBE in Perth. The International Gravitational Event Collaboration combined their data and found no signal.
- **Game.** A side branch that improves the Weber bar's output. It is a dead end, as it was historically.
- **Sources.** Astone et al. 1993, 2003.

## Era 1: Prototypes

Era 1 covers the bench and laboratory interferometers, from the first proposals to the reports that funded kilometre detectors.
Its parts are hand-built and 1 by 1, and its vacuum is quick to pump down.
A longer prototype arm is more sensitive, but slower to pump down, and past about 100 m it never reaches the pressure it needs to lock.
The limit comes from the vacuum model rather than from a rule.
Prototype pumps sit only at the chambers, and a tube pumped from its ends, with water coming through the rubber seals along its whole length, has a peak pressure that grows with the square of its length.

`1.1` costs no science. Crafting the first tier 1 strain data, which a Weber bar makes, researches it.

| ID | Technology | Years | Strand | Prerequisites | Priority |
| --- | --- | --- | --- | --- | --- |
| 1.1 | Interferometric detection | 1962 to 1971 | Spine | First tier 1 strain data | Keep |
| 1.2 | The Weiss report | 1972 | Spine | 1.1 | Keep |
| 1.3 | The Hughes interferometer | 1978 | Spine | 1.2, 1.11 | Optional |
| 1.4 | The binary pulsar | 1974 to 1975 | Spine | 1.2 | Keep |
| 1.5 | Orbital decay of the binary pulsar | 1979 to 1982 | Spine | 1.4 | Keep |
| 1.6 | Thermal noise theory | 1951 to 1990 | A | 1.2 | Keep |
| 1.7 | Quantum noise of an interferometer | 1980 to 1981 | C | 1.11 | Keep |
| 1.8 | The Blue Book | 1983 | Spine | 1.5, 1.12 or 1.13 | Optional |
| 1.9 | The LIGO and Virgo proposals | 1989 | Spine | 1.5, 1.13, 1.16, 1.23, 1.25, 1.27 | Keep |
| 1.10 | Argon-ion laser | 1972 | C | 1.2 | Keep |
| 1.11 | Phase modulation and the fringe lock | 1972 | C | 1.10 | Keep |
| 1.12 | Herriott delay lines | 1972 to 1988 | C | 1.11 | Keep |
| 1.13 | Fabry-Perot arm cavities | 1979 to 1983 | C | 1.11, 1.28 | Keep |
| 1.14 | Pound-Drever-Hall locking | 1983 | C | 1.13 | Keep |
| 1.15 | The mode cleaner | 1981 | C | 1.11 | Keep |
| 1.16 | Power recycling | 1983 | C | 1.13 or 1.12, 1.14 | Keep |
| 1.17 | Nd:YAG ring laser | 1985 | C | 1.10, 1.14 | Keep |
| 1.18 | The Schnupp asymmetry | 1988 | C | 1.11, 1.16 | Optional |
| 1.19 | Signal recycling | 1988 to 1991 | C | 1.16 | Keep |
| 1.20 | The Mizuno limit | 1993 to 1995 | C | 1.19, 1.7 | Optional |
| 1.21 | Squeezed light | 1985 to 1986 | C | 1.30 | Optional |
| 1.22 | Pendulum suspension | 1972 | B | 1.2 | Keep |
| 1.23 | Passive isolation stacks | 1972 to 1996 | B | 1.22 | Keep |
| 1.24 | Ion pumps | 1972 to 1989 | B | 1.2 | Keep |
| 1.25 | Bakeout and ultrahigh vacuum | 1989 | B | 1.24 | Keep |
| 1.26 | Local damping | 1980s | B | 1.22 | Cut first |
| 1.27 | Fused silica test masses | 1972 to 1990 | A | 1.6 | Keep |
| 1.28 | Low-loss dielectric mirrors | 1970s to 1992 | A | 1.27 | Keep |
| 1.29 | Quantum nondemolition measurement | 1980 | C | 1.7, 0.6 | Optional |
| 1.30 | The two-photon formalism | 1985 | C | 1.7 | Optional |

The milestones of era 1 are `M1.1` and `M1.2`, described after the entries.

```mermaid
flowchart LR
  T11["1.1 Interferometric detection"] --> T12["1.2 Weiss report"]
  T12 --> T14["1.4 Binary pulsar"] --> T15["1.5 Orbital decay"]
  T12 --> T16["1.6 Thermal noise"] --> T127["1.27 Fused silica"] --> T128["1.28 Low-loss mirrors"]
  T12 --> T110["1.10 Argon laser"] --> T111["1.11 Phase modulation"]
  T111 --> T13["1.3 Hughes"]
  T111 --> T17["1.7 Quantum noise"] --> T130["1.30 Two-photon formalism"] --> T121["1.21 Squeezed light"]
  T17 --> T129["1.29 QND measurement"]
  T111 --> T112["1.12 Delay lines"]
  T111 --> T113["1.13 Fabry-Perot"]
  T128 --> T113
  T113 --> T114["1.14 PDH locking"]
  T111 --> T115["1.15 Mode cleaner"]
  T113 --> T116["1.16 Power recycling"]
  T112 --> T116
  T114 --> T116
  T114 --> T117["1.17 Nd:YAG"]
  T110 --> T117
  T116 --> T118["1.18 Schnupp"]
  T116 --> T119["1.19 Signal recycling"] --> T120["1.20 Mizuno limit"]
  T17 --> T120
  T12 --> T122["1.22 Pendulum"] --> T123["1.23 Isolation stacks"]
  T122 --> T126["1.26 Local damping"]
  T12 --> T124["1.24 Ion pumps"] --> T125["1.25 Bakeout"]
  T15 --> T18["1.8 Blue Book"]
  T15 --> T19["1.9 LIGO and Virgo proposals"]
  T113 --> T19
  T116 --> T19
  T123 --> T19
  T125 --> T19
  T127 --> T19
```

### 1.1 Interferometric detection

- **Strand.** Spine. **Prerequisites.** The first tier 1 strain data, through a `craft-item` research trigger. **Priority.** Keep.
- **History.** In 1962 Gertsenshtein and Pustovoit proposed measuring gravitational waves with a light interferometer, and argued that it could beat a bar by orders of magnitude. In 1971 Moss, Miller, and Forward, at Hughes Research Laboratories, built a laser interferometer whose noise was set by the photon count. Forward had been Weber's student.
- **Game.** Reveals era 1.
- **Sources.** Gertsenshtein & Pustovoit 1962; Moss, Miller & Forward 1971.

### 1.2 The Weiss report

- **Strand.** Spine. **Prerequisites.** `1.1`. **Priority.** Keep.
- **History.** Rainer Weiss set an MIT class exercise on how to test Weber's claim, and wrote up the answer in the MIT Research Laboratory of Electronics Quarterly Progress Report of April 1972. The report describes a Michelson interferometer in vacuum with suspended test masses and works out its nine noise sources. Weiss built a 1.5 m prototype at MIT in the 1970s.
- **Game.** Unlocks the hand-built prototype kit. Each noise source in the report becomes a term on the status panel's noise curve. Also unlocks the optics workshop. The grinding mill grinds stone into quartz sand and polishing compound, a furnace melts the sand into glass blanks, and the polishing machine polishes them into the substrates of the prototype's beam splitter, test masses and mode cleaner. Also unlocks the geophone, round which the seismic survey shows how quiet the ground is, since section 5.5 of the report makes ground motion one of the noise sources.
- **Sources.** Weiss 1972.

### 1.3 The Hughes interferometer

- **Strand.** Spine. **Prerequisites.** `1.2`, `1.11`. **Priority.** Optional.
- **History.** Forward's interferometer at Hughes, with a folded path giving an effective arm length of 8.5 m, searched for gravitational waves between 1 and 20 kHz and reported its results in 1978. It was the first interferometer to take data for that purpose.
- **Game.** A milestone-style technology that completes when the player's first prototype produces tier 1 strain data.
- **Sources.** Forward 1978.

### 1.4 The binary pulsar

- **Strand.** Spine. **Prerequisites.** `1.2`. **Priority.** Keep.
- **History.** In 1974 Hulse and Taylor found PSR B1913+16 at the Arecibo radio telescope, a pulsar in an eight-hour orbit round another neutron star. The system is a clock in a strong gravitational field.
- **Game.** Unlocks the compact binary inspiral as a source type in the Factoriopedia, and the chirp shape of its signal.
- **Sources.** Hulse & Taylor 1975.

### 1.5 Orbital decay of the binary pulsar

- **Strand.** Spine. **Prerequisites.** `1.4`. **Priority.** Keep.
- **History.** Timing over four years showed the orbit shrinking at the rate that the quadrupole formula predicts for energy lost to gravitational waves. Taylor, Fowler, and McCulloch announced the result in December 1978 and published it in 1979. This first indirect evidence of gravitational waves helped make the case for large detectors, and Hulse and Taylor received the 1993 Nobel Prize in Physics.
- **Game.** A prerequisite of the era 1 gate `1.9`.
- **Sources.** Taylor, Fowler & McCulloch 1979; Taylor & Weisberg 1982.

### 1.6 Thermal noise theory

- **Strand.** A. **Prerequisites.** `1.2`. **Priority.** Keep.
- **History.** The fluctuation-dissipation theorem of Callen and Welton links the thermal motion of any system to its mechanical losses. A test mass with a high quality factor `Q` therefore concentrates its thermal noise at its resonances and leaves less in the measurement band. Weiss applied this in section 5.3 of his report, and Saulson worked out its consequences for detectors in 1990.
- **Game.** Shows the suspension thermal and coating thermal terms on the status panel as separate curves, and explains `Q`.
- **Sources.** Callen & Welton 1951; Weiss 1972; Saulson 1990.

### 1.7 Quantum noise of an interferometer

- **Strand.** C. **Prerequisites.** `1.11`. **Priority.** Keep.
- **History.** Caves showed in 1980 that the photons that set the shot noise also push the mirrors at random, and that the two effects trade off with laser power to give a standard quantum limit. In 1981 he traced both to vacuum fluctuations entering the interferometer's unused port rather than to the laser, and proposed beating them by injecting squeezed light into that port. Yuen argued in 1983 that the standard quantum limit did not bind a free mass, and Caves showed in 1985 that it does for any practical measurement of position.
- **Game.** Splits the quantum term on the status panel into shot noise and radiation-pressure noise, which the noise model computes already.
- **Sources.** Caves 1980, 1981, 1985; Yuen 1983.

### 1.8 The Blue Book

- **Strand.** Spine. **Prerequisites.** `1.5`, and `1.12` or `1.13`. **Priority.** Optional.
- **History.** In 1983 Linsay, Saulson, and Weiss, with industrial contractors, costed a detector with kilometre arms for the National Science Foundation. The report, known as the Blue Book, set out the case for kilometre-scale arms and their vacuum system.
- **Game.** Reveals the costs of the era 2 beam tube in the Factoriopedia before the player can build it.
- **Sources.** Linsay, Saulson & Weiss 1983.

### 1.9 The LIGO and Virgo proposals

- **Strand.** Spine. **Prerequisites.** `1.5`, `1.13`, `1.16`, `1.23`, `1.25`, `1.27`. **Priority.** Keep.
- **History.** Caltech and MIT submitted the proposal for the Laser Interferometer Gravitational-Wave Observatory (LIGO) to the National Science Foundation in 1989, with two sites and 4 km arms. In the same year the French and Italian groups proposed Virgo, with 3 km arms near Pisa. LIGO construction began at Hanford in 1994.
- **Game.** The gate of era 1. Researching it reveals the rest of the tree, which is eras 2 and 3 and the KAGRA track.
- **Sources.** Vogt et al. 1989; Bradaschia et al. 1990; Abramovici et al. 1992.

### 1.10 Argon-ion laser

- **Strand.** C. **Prerequisites.** `1.2`. **Priority.** Keep.
- **History.** Weiss's sample design used 0.5 W at 5000 Angstrom, which is the green line of an argon-ion laser at 514.5 nm. Garching and MIT used argon-ion lasers through the 1980s. These lasers turn a fraction of a percent of their electrical input into light, and need kilowatts of power and a flow of cooling water.
- **Game.** Unlocks the first `gw-laser`, with `laser_watts = 0.5` and `wavelength = 5e-7`. It draws heavy power and water, which the Nd:YAG laser later removes.
- **Sources.** Weiss 1972; Billing et al. 1979.

### 1.11 Phase modulation and the fringe lock

- **Strand.** C. **Prerequisites.** `1.10`. **Priority.** Keep.
- **History.** Weiss proposed holding the interferometer on a fixed fringe with a servo, and reading the signal by modulating the phase of the light with a Pockels cell and demodulating the photodetector current at the modulation frequency. This heterodyne readout, at radio frequencies, was the standard method until the late 2000s.
- **Game.** Unlocks `gw-photodetector`, which goes in the vertex chamber, and `gw-pockels-cell`, which goes in the laser's bay, and the lock condition: a detector does not lock without both. Sets `readout = "rf"`, which multiplies the shot noise by sqrt(3/2) until `2.24`.
- **Sources.** Weiss 1972; Niebauer et al. 1991.

### 1.12 Herriott delay lines

- **Strand.** C. **Prerequisites.** `1.11`. **Priority.** Keep.
- **History.** A Herriott delay line folds the beam between two spherical mirrors, so that it makes many passes on separate spots before leaving. Weiss proposed it to lengthen the arms optically, and the Garching group built delay-line prototypes of 3 m in 1979 and 30 m in the 1980s. Light scattered between the spots added noise, which was one reason LIGO chose Fabry-Perot cavities.
- **Game.** Unlocks the delay-line mirror and raises `passes` in three levels. The passes count only with two of the mirrors in the prototype's main chamber, one for each arm, in the slots that `1.13`'s input test masses take instead. The kilometre detector does not take them. The optimum number of passes is `b = 2 / (1 - R)`, from section 5.1 of the Weiss report, so the useful level depends on the mirror reflectivity from `1.28`. A proposed scattered-light penalty grows with `passes`.
- **Sources.** Herriott, Kogelnik & Kompfner 1964; Weiss 1972; Billing et al. 1979; Shoemaker et al. 1988.

### 1.13 Fabry-Perot arm cavities

- **Strand.** C. **Prerequisites.** `1.11`, `1.28`. **Priority.** Keep.
- **History.** Ron Drever, at Glasgow and from 1979 at Caltech, replaced the delay line with a resonant cavity in each arm, an input mirror and an end mirror between which the light builds up. The Glasgow 10 m and Caltech 40 m prototypes used Fabry-Perot arms, and LIGO, Virgo, TAMA300, and KAGRA all chose them.
- **Game.** Unlocks the input test mass and sets `finesse`. It is an alternative to `1.12` within era 1, and the only route into era 2.
- **Sources.** Drever 1983.

### 1.14 Pound-Drever-Hall locking

- **Strand.** C. **Prerequisites.** `1.13`. **Priority.** Keep.
- **History.** A cavity resonates only when its length matches the laser's wavelength, so it needs a servo. Drever, Hall, and colleagues adapted Pound's microwave technique to lasers in 1983. The same method locks the laser frequency to a reference cavity, which reduces the frequency noise of section 5.2 of the Weiss report.
- **Game.** Unlocks `gw-frequency-reference`, a reference cavity that goes in the laser's bay, and `gw-laser-servo`, the circuit in the laser's bay that holds its amplitude and frequency steady, and lowers `freq`. The lower `freq`, and those of later research, count only with both.
- **Sources.** Pound 1946; Drever et al. 1983; Black 2001.

### 1.15 The mode cleaner

- **Strand.** C. **Prerequisites.** `1.11`. **Priority.** Keep.
- **History.** Rudiger and colleagues at Garching passed the beam through a short cavity before the interferometer, which transmits only the fundamental mode and strips beam jitter. Every kilometre detector has an input mode cleaner.
- **Game.** Unlocks `gw-mode-cleaner`, which goes in the vertex chamber and lowers the laser noise terms.
- **Sources.** Rudiger et al. 1981.

### 1.16 Power recycling

- **Strand.** C. **Prerequisites.** `1.13` or `1.12`, and `1.14`. **Priority.** Keep.
- **History.** An interferometer held on a dark fringe sends almost all its light back towards the laser. Drever and, independently, Schilling at Garching proposed a mirror between the laser and the beam splitter that returns the light and builds up the circulating power. Initial LIGO, Virgo, and every later detector use it.
- **Game.** Unlocks the power-recycling mirror and sets `recycling`.
- **Sources.** Drever 1983.

### 1.17 Nd:YAG ring laser

- **Strand.** C. **Prerequisites.** `1.10`, `1.14`. **Priority.** Keep.
- **History.** Kane and Byer's nonplanar ring oscillator of 1985, a single crystal of Nd:YAG with the ring path inside it, gave a single frequency at 1064 nm with low noise and high efficiency. LIGO dropped argon-ion lasers for Nd:YAG in the 1990s, and Nd:YAG has been the detectors' laser for 30 years.
- **Game.** The first wavelength milestone. Sets `wavelength = 1.064e-6`, which reduces scattered-light noise, and removes the argon laser's power and water demand. Unlocks `gw-laser`, the Nd:YAG laser drawn as a Mephisto, which lights the prototype in place of the argon-ion laser and later the kilometre detector.
- **Sources.** Kane & Byer 1985.

### 1.18 The Schnupp asymmetry

- **Strand.** C. **Prerequisites.** `1.11`, `1.16`. **Priority.** Optional.
- **History.** Lise Schnupp of Garching proposed making the two short paths from the beam splitter to the arms unequal by a few centimetres. The radio-frequency sidebands then leak to the dark port while the carrier stays dark, so the interferometer can be read out without a separate modulated reference beam. Initial LIGO used this scheme.
- **Game.** Removes the separate modulation optics that `1.11` needs and raises `readout_eff`.
- **Sources.** Schnupp 1988.

### 1.19 Signal recycling

- **Strand.** C. **Prerequisites.** `1.16`. **Priority.** Keep.
- **History.** Meers proposed a mirror at the dark port in 1988. It returns the signal sidebands into the arms, and its position tunes the frequency at which the detector is most sensitive. Strain and Meers demonstrated dual recycling, with both a power-recycling and a signal-recycling mirror, on a bench in 1991, and the Garching 30 m prototype ran a suspended version in 1998.
- **Game.** Unlocks the signal-recycling mirror and sets `signal_recycling`. The mirror can be detuned, which `1.20` turns into a dial.
- **Sources.** Meers 1988; Strain & Meers 1991; Heinzel et al. 1998.

### 1.20 The Mizuno limit

- **Strand.** C. **Prerequisites.** `1.19`, `1.7`. **Priority.** Optional.
- **History.** Mizuno and colleagues described resonant sideband extraction in 1993, a form of signal recycling that widens the bandwidth of high-finesse arms. In his 1995 thesis Mizuno showed that the configurations differ less than they seem, because the product of peak sensitivity and bandwidth is limited by the light energy stored in the interferometer.
- **Game.** Unlocks the `sr_detuning` dial in the detector's interface. Narrowing the band raises the peak, so a player can tune for the Crab pulsar, which would radiate near 59 Hz, twice its rotation frequency, or for a broad inspiral, but cannot gain both.
- **Sources.** Mizuno et al. 1993; Mizuno 1995.

### 1.21 Squeezed light

- **Strand.** C. **Prerequisites.** `1.30`. **Priority.** Optional.
- **History.** Slusher and colleagues at Bell Labs made the first squeezed light in 1985, and Wu, Kimble, Hall, and Wu made it with an optical parametric oscillator in 1986. Both experiments worked at megahertz frequencies, far above the detection band.
- **Game.** A science-only technology that opens `2.26`.
- **Sources.** Slusher et al. 1985; Wu et al. 1986.

### 1.22 Pendulum suspension

- **Strand.** B. **Prerequisites.** `1.2`. **Priority.** Keep.
- **History.** Weiss's design hung each test mass from a wire loop. Above its resonant frequency `f_0` a pendulum attenuates ground motion as `(f_0 / f)^2`, and the mass moves as if free along the beam.
- **Game.** Unlocks `gw-test-mass` in its simplest form, steel wire with `susp = 1`.
- **Sources.** Weiss 1972.

### 1.23 Passive isolation stacks

- **Strand.** B. **Prerequisites.** `1.22`. **Priority.** Keep.
- **History.** Weiss noted that isolation stages multiply. Prototype and initial LIGO detectors stood their optics on stacks of alternating steel masses and rubber springs. Initial LIGO's stacks had four layers.
- **Game.** Raises `max_stages`, and unlocks `gw-seismic-isolation-stack` levels.
- **Sources.** Weiss 1972; Giaime et al. 1996.

### 1.24 Ion pumps

- **Strand.** B. **Prerequisites.** `1.2`. **Priority.** Keep.
- **History.** Sputter-ion pumps have no moving parts and hold ultrahigh vacuum without vibration. The LIGO proposal specified 2500 L/s ion pumps on the beam tube.
- **Game.** Unlocks `gw-prototype-ion-pump`. The kilometre detector's `gw-pump-ion` comes with `1.9`.
- **Sources.** Vogt et al. 1989.

### 1.25 Bakeout and ultrahigh vacuum

- **Strand.** B. **Prerequisites.** `1.24`. **Priority.** Keep.
- **History.** Water on the steel walls limits the pressure of an unbaked system. The LIGO proposal specified heating the system to drive it off.
- **Game.** Sets `uhv`, for the kilometre detector's welded steel tube only: a prototype's rubber seals would not survive the bake. Section 5.6 of the Weiss report puts the residual-gas limit at 1e-8 mm Hg.
- **Sources.** Weiss 1972; Vogt et al. 1989.

### 1.26 Local damping

- **Strand.** B. **Prerequisites.** `1.22`. **Priority.** Cut first.
- **History.** Suspended optics swing at their resonances, so each one carries shadow sensors and coil-and-magnet actuators that damp the swing and steer the optic.
- **Game.** Shortens the time a prototype takes to relock after a disturbance. It also lowers `stage_q`, the quality factor of each isolation stage's pendulum resonance at 1 Hz, from 30 to 3, which lowers the seismic noise near 1 Hz.
- **Sources.** Abbott et al. 2009.

### 1.27 Fused silica test masses

- **Strand.** A. **Prerequisites.** `1.6`. **Priority.** Keep.
- **History.** Weiss compared aluminium, with `Q` of 1e5, with quartz, at 1e6. Fused silica has low mechanical loss and low optical absorption, and became the test-mass material of initial LIGO, Virgo, GEO600, and Advanced LIGO.
- **Game.** Unlocks the fused silica `gw-test-mass`, which lowers `susp` and the thermal noise of the mass. Fused silica blanks are made in a chemical plant from quartz sand and petroleum gas, so the technology needs oil processing. A polished substrate takes four stages: the blank is annealed in a furnace, lapped flat in the polishing machine, then polished for a minute, and one in five is scratched and scrapped.
- **Sources.** Weiss 1972; Saulson 1990.

### 1.28 Low-loss dielectric mirrors

- **Strand.** A. **Prerequisites.** `1.27`. **Priority.** Keep.
- **History.** Ion-beam-sputtered stacks of alternating high- and low-index layers made mirrors with losses of parts per million. Rempe, Thompson, Kimble, and Lalezari measured a total loss of 1.6 parts per million in 1992.
- **Game.** Sets the mirror reflectivity `R`, which limits the useful `passes` of `1.12` and the `finesse` of `1.13`. Unlocks the coating chamber and sputtering targets, made in a chemical plant with sulfuric acid, so the technology needs sulfur processing. The coating chamber coats polished fused silica into the input test masses and recycling mirrors.
- **Sources.** Rempe et al. 1992.

### 1.29 Quantum nondemolition measurement

- **Strand.** C. **Prerequisites.** `1.7`, `0.6`. **Priority.** Optional.
- **History.** Measuring a mass's position disturbs its momentum, and the disturbance returns as position noise, which sets the standard quantum limit. In 1980 Caves, Thorne, Drever, Sandberg, and Zimmermann, and separately Braginsky, Vorontsov, and Thorne, showed how to measure a chosen quantity of an oscillator without that back-action, aiming at future bar detectors. The idea returned in interferometers, where Kimble and colleagues described the filter cavity of `2.27` as a way to make a conventional interferometer a quantum nondemolition one.
- **Game.** Draws the standard quantum limit as a line on the noise plot, so the player can see when a detector reaches it and, with `2.27`, passes below it.
- **Sources.** Caves et al. 1980; Braginsky, Vorontsov & Thorne 1980; Kimble et al. 2001.

### 1.30 The two-photon formalism

- **Strand.** C. **Prerequisites.** `1.7`. **Priority.** Optional.
- **History.** Caves and Schumaker described light near a carrier frequency by two quadratures, its amplitude and its phase, each carrying its own noise. Squeezed light reduces the noise in one quadrature at the cost of the other. The formalism is the language in which squeezing, radiation-pressure noise, and the filter cavity are calculated.
- **Game.** Adds the squeezing angle to the squeezer's interface. Squeezing the wrong quadrature raises the noise it should lower, so a player who uses `2.26` without `2.27` must choose between shot noise and radiation-pressure noise.
- **Sources.** Caves & Schumaker 1985; Schumaker & Caves 1985.

### Era 1 milestones

- **M1.1 The 40 metre prototype.** The Caltech 40 m interferometer, the Garching 30 m interferometer, and the Glasgow 10 m interferometer showed that suspended interferometers could reach the noise their designs predicted. In 1996 the Caltech 40 m reported a displacement sensitivity close to its design. The milestone completes when a prototype holds lock for 10 minutes. Sources. Shoemaker et al. 1988; Abramovici et al. 1996.
- **M1.2 Prototype strain record.** The milestone completes when the player's interferometers, rather than bars, have produced 100 units of tier 1 strain data. It replaces the first-detection milestone that era 1 had before 0.3.0, because no prototype detected a gravitational wave.

## Era 2: Kilometre scale, first detections, and upgrades

Era 2 covers the kilometre facilities and everything that can be installed in them, from LIGO's construction to the A+, A#, and LIGO Voyager upgrades.
A player who has built an era 2 detector can add balanced homodyne readout, a filter cavity, heavier test masses, and finally cryogenic silicon optics without building a new site, as the real upgrades reuse LIGO's buildings and beam tubes.
This era is an engineering challenge, because a kilometre detector needs a big factory and a vacuum system that is hard to run.

| ID | Technology | Years | Strand | Prerequisites | Priority |
| --- | --- | --- | --- | --- | --- |
| 2.1 | Kilometre beam tube | 1994 to 1999 | B | 1.9 | Keep |
| 2.2 | The initial LIGO configuration | 1999 to 2007 | Spine | 2.1, 2.23, 1.18 | Keep |
| 2.3 | Matched filtering | 1994 to 2012 | Spine | 1.9 | Optional |
| 2.4 | Numerical relativity | 2005 to 2006 | Spine | 2.3 | Optional |
| 2.5 | Gamma-ray burst monitor | 2008 | Spine | 2.6 | Keep |
| 2.6 | The detector network | 1999 to 2023 | Spine | 2.2 | Keep |
| 2.7 | Photon calibrators | 2016 | Spine | 2.2 | Cut first |
| 2.8 | Low-hydrogen steel | 1994 to 1999 | B | 1.25, 1.9 | Keep |
| 2.9 | Cryopumps | 1990s | B | 1.24, 1.9 | Keep |
| 2.10 | Gate valves and vacuum sections | 1990s | B | 2.1 | Optional |
| 2.11 | The Virgo superattenuator | 1990s to 2005 | B | 1.23, 1.9 | Optional |
| 2.12 | Active seismic isolation | 2010 to 2015 | B | 1.23, 2.2 | Keep |
| 2.13 | Monolithic suspensions | 2000 to 2002 | B | 1.27, 2.2 | Keep |
| 2.14 | Quadruple suspensions | 2012 to 2015 | B | 2.13, 2.12 | Keep |
| 2.15 | Newtonian noise | 1984 to 1998 | B | 2.1 | Optional |
| 2.16 | Heavy fused silica test masses | 1999 to 2015 | A | 1.27, 2.2 | Keep |
| 2.17 | Coating thermal noise | 1998 to 2002 | A | 1.6, 2.2 | Keep |
| 2.18 | Titania-doped tantala coatings | 2007 | A | 2.17 | Keep |
| 2.19 | Thermal compensation | 2002 to 2009 | A | 2.16, 2.23 | Keep |
| 2.20 | Acoustic mode dampers | 2015 to 2019 | A | 2.19 | Keep |
| 2.21 | Point absorbers | 2019 to 2021 | A | 2.19 | Cut first |
| 2.22 | Scattered-light baffles | 2010s | A | 2.1 | Optional |
| 2.23 | High-power Nd:YAG laser | 1999 to 2015 | C | 1.17, 1.9 | Keep |
| 2.24 | DC readout and the output mode cleaner | 2008 to 2009 | C | 2.2, 1.15 | Keep |
| 2.25 | Resonant sideband extraction | 2002 to 2015 | C | 1.19, 2.24 | Keep |
| 2.26 | Squeezed-light injection | 2010 to 2019 | C | 1.21, 2.24 | Keep |
| 2.27 | Frequency-dependent squeezing | 2016 to 2023 | C | 2.26, 2.1 | Keep |
| 2.28 | The initial LIGO science runs | 2002 to 2010 | Spine | 2.2 | Optional |
| 2.29 | The Advanced LIGO configuration | 2008 to 2015 | Spine | 2.14, 2.16, 2.18, 2.19, 2.23, 2.24, 2.25 | Keep |
| 2.30 | Advanced Virgo | 2011 to 2017 | Spine | 2.6, 2.29 | Optional |
| 2.31 | Titania-doped germania coatings | 2021 | A | 2.18, 2.29 | Keep |
| 2.32 | Balanced homodyne readout | 2014 | C | 2.24, 2.29 | Keep |
| 2.33 | Newtonian noise subtraction | 2012 to 2019 | B | 2.15, M2.10 | Keep |
| 2.34 | 100 kg test masses | 2023 | A | 2.16, M2.10 | Keep |
| 2.35 | Heavier suspensions | 2023 | B | 2.14, 2.34 | Optional |
| 2.36 | Crystalline coatings | 2013 | A | 2.31 | Optional |
| 2.37 | 10 dB squeezing | 2016 to 2023 | C | 2.27, M2.10 | Keep |
| 2.38 | Megawatt arms | 2023 | C | 2.20, 2.19, M2.10 | Keep |
| 2.39 | Long-wavelength lasers | 2020 | C | 2.23, M2.11 | Optional |
| 2.40 | Cryogenic silicon test masses | 2020 | A | 2.34, 2.39 | Optional |
| 2.41 | Amorphous silicon coatings | 2016 to 2020 | A | 2.40, 2.31 | Optional |
| 2.42 | Cryogenic suspensions | 2010 to 2020 | B | 2.14, M2.11 | Optional |
| 2.43 | Cryogenic sapphire test masses | 2019 | A | 2.16, M2.11 | Optional |

The milestones of era 2, `M2.1` to `M2.12`, follow the entries.
KAGRA has its own track, described in [Parallel track: KAGRA](#parallel-track-kagra).

```mermaid
flowchart LR
  T19["1.9 Proposals"] --> T21["2.1 Kilometre beam tube"]
  T19 --> T223["2.23 High-power laser"]
  T21 --> T22["2.2 Initial LIGO"]
  T223 --> T22
  T22 --> T26["2.6 Network"] --> T25["2.5 Gamma-ray monitor"]
  T19 --> T23["2.3 Matched filtering"] --> T24["2.4 Numerical relativity"]
  T22 --> T27["2.7 Calibration"]
  T22 --> T228["2.28 Science runs"]
  T19 --> T28["2.8 Low-hydrogen steel"]
  T19 --> T29["2.9 Cryopumps"]
  T21 --> T210["2.10 Gate valves"]
  T19 --> T211["2.11 Superattenuator"]
  T22 --> T212["2.12 Active isolation"]
  T22 --> T213["2.13 Monolithic suspension"]
  T213 --> T214["2.14 Quad suspension"]
  T212 --> T214
  T21 --> T215["2.15 Newtonian noise"]
  T22 --> T216["2.16 Heavy test masses"]
  T22 --> T217["2.17 Coating thermal noise"] --> T218["2.18 Doped tantala"]
  T216 --> T219["2.19 Thermal compensation"]
  T223 --> T219
  T219 --> T220["2.20 Mode dampers"]
  T219 --> T221["2.21 Point absorbers"]
  T21 --> T222["2.22 Baffles"]
  T22 --> T224["2.24 DC readout"]
  T224 --> T225["2.25 RSE"]
  T224 --> T226["2.26 Squeezing"] --> T227["2.27 Filter cavity"]
  T214 --> T229["2.29 Advanced LIGO"]
  T216 --> T229
  T218 --> T229
  T219 --> T229
  T225 --> T229
  T229 --> T230["2.30 Advanced Virgo"]
  T229 --> T231["2.31 Doped germania"] --> T236["2.36 Crystalline"]
  T229 --> T232["2.32 Homodyne readout"]
  T229 --> M210["M2.10 A+ design"]
  M210 --> T233["2.33 NN subtraction"]
  M210 --> T234["2.34 100 kg masses"] --> T235["2.35 Heavier suspensions"]
  M210 --> T237["2.37 10 dB squeezing"]
  M210 --> T238["2.38 Megawatt arms"]
  M210 --> M211["M2.11 A# target"]
  M211 --> T239["2.39 Long-wavelength laser"]
  T234 --> T240["2.40 Cryogenic silicon"]
  T239 --> T240
  T240 --> T241["2.41 Amorphous silicon"]
  T231 --> T241
  M211 --> T242["2.42 Cryogenic suspensions"]
  M211 --> T243["2.43 Cryogenic sapphire"]
  K9["K.9 Cryogenic payload"] -.-> T242
  K16["K.16 KAGRA upgrades"] -.-> T243
```

### 2.1 Kilometre beam tube

- **Strand.** B. **Prerequisites.** `1.9`. **Priority.** Keep.
- **History.** Each LIGO arm is a stainless-steel tube 4 km long and 1.2 m across, held at ultrahigh vacuum. Virgo's arms are 3 km long.
- **Game.** Unlocks the full `gw-beam-tube`, with its supports and in-line pump chambers. Pumps along the arm stop the pressure climbing with length, which removes the penalty on long prototype arms. With 1 tile standing for 20 m, a 4 km arm is 200 tiles.
- **Sources.** Vogt et al. 1989; Abbott et al. 2009.

### 2.2 The initial LIGO configuration

- **Strand.** Spine. **Prerequisites.** `2.1`, `2.23`, `1.18`. **Priority.** Keep.
- **History.** Initial LIGO was a power-recycled Michelson interferometer with Fabry-Perot arms, a 10 W Nd:YAG laser, heterodyne readout with the Schnupp asymmetry, 10.7 kg fused silica test masses on single-wire pendulums, and passive isolation stacks. It reached its design sensitivity in 2005.
- **Game.** Unlocks the kilometre versions of `gw-vertex-chamber` and `gw-end-station`. The `2.2` technology checks that the detector has every part of this configuration before it can lock at kilometre scale.
- **Sources.** Abbott et al. 2009.

### 2.3 Matched filtering

- **Strand.** Spine. **Prerequisites.** `1.9`. **Priority.** Optional.
- **History.** A compact binary's waveform can be predicted, so searches correlate the data with a bank of template waveforms. Cutler and Flanagan worked out in 1994 how precisely an inspiral's parameters can be measured this way, and the FINDCHIRP algorithm became the standard search code for initial LIGO.
- **Game.** Raises the fraction of signals above the detection threshold, through a lower signal-to-noise ratio (SNR) threshold.
- **Sources.** Cutler & Flanagan 1994; Allen et al. 2012.

### 2.4 Numerical relativity

- **Strand.** Spine. **Prerequisites.** `2.3`. **Priority.** Optional.
- **History.** For 40 years no computer code could follow two black holes through merger. Pretorius succeeded in 2005, and the Brownsville (Campanelli and colleagues) and NASA Goddard (Baker and colleagues) groups followed within months with a different method. Their waveforms made it possible to measure the masses and spins of merging black holes.
- **Game.** Each binary black hole detection yields extra strain data, standing for parameter estimation. GW150914 was found first by a search that did not use templates, so `2.4` does not gate detection.
- **Sources.** Pretorius 2005; Campanelli et al. 2006; Baker et al. 2006.

### 2.5 Gamma-ray burst monitor

- **Strand.** Spine. **Prerequisites.** `2.6`. **Priority.** Keep.
- **History.** NASA launched the Fermi Gamma-ray Space Telescope in 2008, and its Gamma-ray Burst Monitor watches the whole unocculted sky. On 17 August 2017 it recorded GRB 170817A 1.7 s after the merger of GW170817.
- **Game.** Unlocks a gamma-ray burst monitor satellite, which the player launches from a rocket silo. `M2.5` GW170817 needs one in orbit.
- **Sources.** Meegan et al. 2009; Abbott et al. 2017d.

### 2.6 The detector network

- **Strand.** Spine. **Prerequisites.** `2.2`. **Priority.** Keep.
- **History.** The 300 m TAMA300 in Tokyo ran from 1999. GEO600, near Hannover, has 600 m folded arms, and pioneered signal recycling and monolithic suspensions. Virgo joined the LIGO runs in 2007. Detectors far apart give coincidence against local noise and, with three or more, locate the source on the sky. KAGRA joined in 2020, and the Indian government approved LIGO-India in 2023.
- **Game.** Explains the multi-detector bonus on the metrics page, with its diminishing returns and its reward for separation. Real facility names form the pool of detector names.
- **Sources.** Ando et al. 2001; Willke et al. 2002; Accadia et al. 2012; Akutsu et al. 2019a.

### 2.7 Photon calibrators

- **Strand.** Spine. **Prerequisites.** `2.2`. **Priority.** Cut first.
- **History.** A strain measurement is only as good as its calibration. Advanced LIGO pushes each end test mass with a power-modulated laser beam of known strength, which sets the scale of the detector's response.
- **Game.** Raises the strain data yield from each detection.
- **Sources.** Karki et al. 2016.

### 2.8 Low-hydrogen steel

- **Strand.** B. **Prerequisites.** `1.25`, `1.9`. **Priority.** Keep.
- **History.** Once the walls are baked, hydrogen diffusing out of the steel sets the pressure. LIGO's tube steel was treated to reduce its hydrogen content.
- **Game.** Sets `h2_outgassing = 1e-12`.
- **Sources.** Vogt et al. 1989.

### 2.9 Cryopumps

- **Strand.** B. **Prerequisites.** `1.24`, `1.9`. **Priority.** Keep.
- **History.** Liquid-nitrogen traps at each end of the LIGO beam tubes freeze out water migrating from the chambers.
- **Game.** Unlocks `gw-pump-cryo`, which consumes coolant.
- **Sources.** Vogt et al. 1989.

### 2.10 Gate valves and vacuum sections

- **Strand.** B. **Prerequisites.** `2.1`. **Priority.** Optional.
- **History.** Large gate valves divide the LIGO vacuum system, so that a chamber can be vented for work while the arms stay under vacuum.
- **Game.** Unlocks `gw-gate-valve`, which splits an arm into sections, so that a broken tube vents only its own section.
- **Sources.** Vogt et al. 1989.

### 2.11 The Virgo superattenuator

- **Strand.** B. **Prerequisites.** `1.23`, `1.9`. **Priority.** Optional.
- **History.** Virgo isolated its mirrors with a single passive chain, an inverted-pendulum pre-isolator under a chain of pendulums and filters with blade springs. It attenuates ground motion enough to open the band down to 10 Hz.
- **Game.** An alternative to `2.12` that needs no power but takes a tall building.
- **Sources.** Braccini et al. 2005.

### 2.12 Active seismic isolation

- **Strand.** B. **Prerequisites.** `1.23`, `2.2`. **Priority.** Keep.
- **History.** Advanced LIGO isolates its optical tables with hydraulic actuators outside the vacuum and two stages of seismometers and actuators inside it, which feed back to hold the tables still.
- **Game.** Sets `ground = 0.01`. Platforms need power, and the environment model (`scripts/environment.lua`) makes factory vibration matter here.
- **Sources.** Matichard et al. 2015.

### 2.13 Monolithic suspensions

- **Strand.** B. **Prerequisites.** `1.27`, `2.2`. **Priority.** Keep.
- **History.** A steel wire rubbing on a fused silica mass adds loss. GEO600 hung its masses on fused silica fibres welded to fused silica ears bonded to the masses, so that the final stage is all glass.
- **Game.** Sets `susp = 0.005`, a pendulum loss angle of 1.5e-9 (game choice, between steel wire and Advanced LIGO's tapered fibres).
- **Sources.** Plissi et al. 2000; Willke et al. 2002.

### 2.14 Quadruple suspensions

- **Strand.** B. **Prerequisites.** `2.13`, `2.12`. **Priority.** Keep.
- **History.** Advanced LIGO hangs each test mass at the bottom of four pendulum stages, with a monolithic fused silica final stage, beside a reaction chain that steers it without touching it.
- **Game.** Sets `max_stages = 4`, `mass = 40`, and `susp = 0.0014`, a pendulum loss angle of 4.2e-10 that matches the fibre thermal noise of pygwinc's `aLIGO` budget within 4 % from 10 Hz to 100 Hz.
- **Sources.** Aston et al. 2012; Cumming et al. 2012.

### 2.15 Newtonian noise

- **Strand.** B. **Prerequisites.** `2.1`. **Priority.** Optional.
- **History.** Saulson showed in 1984 that density changes in the ground and air pull on the test masses directly, through gravity, and no suspension can stop them. Hughes and Thorne modelled the part due to seismic surface waves in 1998.
- **Game.** Shows the Newtonian term, which the noise model computes already, and the effect of trains and machinery near the end stations.
- **Sources.** Saulson 1984; Hughes & Thorne 1998.

### 2.16 Heavy fused silica test masses

- **Strand.** A. **Prerequisites.** `1.27`, `2.2`. **Priority.** Keep.
- **History.** Initial LIGO's test masses were 25 cm across and 10.7 kg. Advanced LIGO's are 34 cm across and 40 kg, which reduces radiation-pressure noise and allows bigger beams that average over more of the coating.
- **Game.** Raises `mass` and makes `gw-test-mass` cost more.
- **Sources.** Abbott et al. 2009; Aasi et al. 2015.

### 2.17 Coating thermal noise

- **Strand.** A. **Prerequisites.** `1.6`, `2.2`. **Priority.** Keep.
- **History.** Levin showed in 1998 how to compute the thermal noise that a laser beam sees on a mirror surface, and Harry and colleagues measured in 2002 that the coatings, though microns thick, dominate it. Coating thermal noise has limited the most sensitive band of every detector since.
- **Game.** Shows the coating thermal term, and explains why the beam is made large.
- **Sources.** Levin 1998; Harry et al. 2002.

### 2.18 Titania-doped tantala coatings

- **Strand.** A. **Prerequisites.** `2.17`. **Priority.** Keep.
- **History.** Doping the tantala layers with titania reduced their mechanical loss, and Advanced LIGO's test masses use it.
- **Game.** Lowers `coating`.
- **Sources.** Harry et al. 2007.

### 2.19 Thermal compensation

- **Strand.** A. **Prerequisites.** `2.16`, `2.23`. **Priority.** Keep.
- **History.** Absorbed laser power heats the optics and distorts the beam. Thermal compensation projects heat from a CO2 laser and ring heaters onto the optics to cancel the distortion. Initial LIGO added it as power rose, and Advanced LIGO designed it in.
- **Game.** Sets `tcs`, which allows high power on the beam splitter.
- **Sources.** Lawrence et al. 2002.

### 2.20 Acoustic mode dampers

- **Strand.** A. **Prerequisites.** `2.19`. **Priority.** Keep.
- **History.** Braginsky and colleagues predicted in 2001 that light in the arms could drive the mirrors' acoustic modes unstable. Advanced LIGO reported the instability in 2015. Small tuned dampers bonded to the test masses suppressed it from the third observing run (O3).
- **Game.** Sets `pi_damping`, which allows high arm power.
- **Sources.** Braginsky, Strigin & Vyatchanin 2001; Evans et al. 2015; Biscans et al. 2019.

### 2.21 Point absorbers

- **Strand.** A. **Prerequisites.** `2.19`. **Priority.** Cut first.
- **History.** Micron-scale absorbing defects in the test-mass coatings heat up under the beam and scatter light out of the main mode, which limited how much power Advanced LIGO could use.
- **Game.** Optics installed outside a cleanroom carry point absorbers, which raise their absorbed power and lower the laser power they can take.
- **Sources.** Brooks et al. 2021.

### 2.22 Scattered-light baffles

- **Strand.** A. **Prerequisites.** `2.1`. **Priority.** Optional.
- **History.** Light scattered from the beam tube walls and recombined with the beam adds noise. Baffles along the tubes and round the test masses absorb it.
- **Game.** Lowers `scatter`.
- **Sources.** Vogt et al. 1989; Aasi et al. 2015.

### 2.23 High-power Nd:YAG laser

- **Strand.** C. **Prerequisites.** `1.17`, `1.9`. **Priority.** Keep.
- **History.** Initial LIGO used a 10 W Nd:YAG laser, Enhanced LIGO a 35 W amplifier, and Advanced LIGO a pre-stabilised laser of 180 W designed to deliver 125 W to the interferometer. The higher power reduces shot noise.
- **Game.** Raises `laser_watts` in three levels, 10, 35, and 125, and lowers `freq`.
- **Sources.** Abbott et al. 2009; Frede et al. 2007; Kwee et al. 2012.

### 2.24 DC readout and the output mode cleaner

- **Strand.** C. **Prerequisites.** `2.2`, `1.15`. **Priority.** Keep.
- **History.** Enhanced LIGO in 2009 replaced heterodyne readout with DC readout. The arms are held slightly off the dark fringe, so that a little carrier light reaches the output as a local oscillator. A cavity at the output, the output mode cleaner, removes the radio-frequency sidebands and the light in higher-order modes. GEO600 made the same change.
- **Game.** Unlocks `gw-output-mode-cleaner` and `gw-ingaas-photodetector`, which go in the vertex chamber. Sets `readout = "dc"`, which removes the sqrt(3/2) shot-noise penalty of `1.11`, and raises `readout_eff`. DC readout works without the output mode cleaner, but the light it would strip reaches the photodetector: higher-order modes, from mismatched arms and from light the mirrors scatter, and the RF sidebands. It adds shot noise that squeezing does not lower (`junk_light`). A `readout_eff` above 0.9 needs the InGaAs photodetector.
- **Sources.** Fricke et al. 2012; Hild et al. 2009; Buonanno, Chen & Mavalvala 2003.

### 2.25 Resonant sideband extraction

- **Strand.** C. **Prerequisites.** `1.19`, `2.24`. **Priority.** Keep.
- **History.** GEO600 ran signal recycling from 2002, and Advanced LIGO uses the resonant sideband extraction form of `1.20`, with a signal-recycling mirror that widens the bandwidth of its high-finesse arms.
- **Game.** Sets `rse`. The signal-recycling mirror transmits 32.5 % of the power, as Advanced LIGO's does. It widens the signal's band by (1 + rho) / (1 - rho), from the arms' pole of 42 Hz to 430 Hz for a 200-tile detector, at the same power in the arms (Buonanno and Chen 2001). Advanced LIGO needs it.
- **Sources.** Mizuno et al. 1993; Buonanno and Chen, Phys. Rev. D 64, 042006, 2001; Willke et al. 2002; Aasi et al. 2015.

### 2.26 Squeezed-light injection

- **Strand.** C. **Prerequisites.** `1.21`, `2.24`. **Priority.** Keep.
- **History.** McKenzie and colleagues made squeezed light in the audio band in 2004, and Vahlbruch and colleagues stabilised it in 2006. GEO600 injected it from 2010 and reduced shot noise by up to 3.5 dB. LIGO Hanford tested it in 2011, and from O3 in 2019 both LIGO detectors and Virgo ran with it.
- **Game.** Unlocks `gw-squeezer`, which goes in the laser's bay, and sets `squeeze_db`. The light the readout loses, 1 minus `readout_eff`, is replaced by vacuum, which undoes part of the squeezing. Squeezing that does not depend on frequency raises radiation-pressure noise below 50 Hz, which `2.27` fixes.
- **Sources.** McKenzie et al. 2004; Vahlbruch et al. 2006; LSC 2011; Aasi et al. 2013; Tse et al. 2019; Acernese et al. 2019.

### 2.27 Frequency-dependent squeezing

- **Strand.** C. **Prerequisites.** `2.26`, `2.1`. **Priority.** Keep.
- **History.** Kimble and colleagues proposed in 2001 that a long cavity could rotate the squeezing with frequency, reducing shot noise at high frequencies and radiation-pressure noise at low ones. Bench tests followed in 2016 and 2020, and for O4 in 2023 each LIGO site added a 300 m filter cavity. It reduced the noise near 1 kHz by up to 5.8 dB and raised the range by 15 to 18%.
- **Game.** Unlocks `gw-filter-cavity`, which goes in the vertex chamber, and sets `squeeze_fd`. It lets no more than 10 dB of squeezing through. It is the last topology of era 2.
- **Sources.** Kimble et al. 2001; Oelker et al. 2016; McCuller et al. 2020; Zhao et al. 2020; Ganapathy et al. 2023.

### 2.28 The initial LIGO science runs

- **Strand.** Spine. **Prerequisites.** `2.2`. **Priority.** Optional.
- **History.** Initial LIGO took data in six science runs from 2002 to 2010. In S5, from 2005 to 2007, the detectors reached their design sensitivity, and Enhanced LIGO ran S6 in 2009 and 2010. The runs set upper limits and detected nothing.
- **Game.** A technology that requires 1000 hours of lock. It tells the player that a working detector can still find nothing.
- **Sources.** Abbott et al. 2009.

### 2.29 The Advanced LIGO configuration

- **Strand.** Spine. **Prerequisites.** `2.14`, `2.16`, `2.18`, `2.19`, `2.23`, `2.24`, `2.25`. **Priority.** Keep.
- **History.** Advanced LIGO replaced almost everything inside the vacuum between 2010 and 2015 while keeping the beam tubes. Its arm cavities have a finesse of 450, and its power-recycling gain is near 40.
- **Game.** Sets `finesse = 446` and `recycling = 43`, the values that give Advanced LIGO's 173 Mpc in `just calibrate`.
- **Sources.** Aasi et al. 2015.

### 2.30 Advanced Virgo

- **Strand.** Spine. **Prerequisites.** `2.6`, `2.29`. **Priority.** Optional.
- **History.** Advanced Virgo joined LIGO on 1 August 2017, in time for GW170814 and GW170817.
- **Game.** Counts as a third distant detector for the network bonus in a single-player game.
- **Sources.** Acernese et al. 2015.

### 2.31 Titania-doped germania coatings

- **Strand.** A. **Prerequisites.** `2.18`, `2.29`. **Priority.** Keep.
- **History.** Vajente and colleagues found in 2021 that titania-doped germania layers have lower loss than tantala. They are a candidate for the A+ test masses.
- **Game.** Lowers `coating` to 0.71.
- **Sources.** Vajente et al. 2021; LSC 2024.

### 2.32 Balanced homodyne readout

- **Strand.** C. **Prerequisites.** `2.24`, `2.29`. **Priority.** Keep.
- **History.** DC readout uses carrier light that has passed through the arms as its local oscillator, so laser noise reaches the output. Fritschel, Evans, and Frolov proposed in 2014 taking a separate local oscillator and combining it with the signal on two photodetectors, which also lets the readout angle be chosen. A+ is installing it.
- **Game.** Sets `readout = "bhd"`, raises `readout_eff`, and lowers `freq`.
- **Sources.** Fritschel, Evans & Frolov 2014; LSC 2024.

### 2.33 Newtonian noise subtraction

- **Strand.** B. **Prerequisites.** `2.15`, `M2.10`. **Priority.** Keep.
- **History.** An array of seismometers round each test mass can estimate the ground's gravitational pull and subtract it from the data. Driggers, Harms, and Adhikari optimised such arrays in 2012.
- **Game.** Lowers `nn` in two levels, for test masses with four geophones round them. `1.2` unlocks the geophone.
- **Sources.** Driggers, Harms & Adhikari 2012; Harms 2019.

### 2.34 100 kg test masses

- **Strand.** A. **Prerequisites.** `2.16`, `M2.10`. **Priority.** Keep.
- **History.** The A# design uses fused silica test masses of 100 kg, which reduce radiation-pressure noise at the higher arm power.
- **Game.** Sets `mass = 100`.
- **Sources.** LSC 2024.

### 2.35 Heavier suspensions

- **Strand.** B. **Prerequisites.** `2.14`, `2.34`. **Priority.** Optional.
- **History.** The LSC white paper's A# design hangs 100 kg test masses on longer, stronger suspensions to keep their thermal noise down.
- **Game.** Lowers `susp` to 0.001, a pendulum loss angle of 3e-10 (game choice).
- **Sources.** LSC 2024.

### 2.36 Crystalline coatings

- **Strand.** A. **Prerequisites.** `2.31`. **Priority.** Optional.
- **History.** Cole and colleagues grew mirror coatings from single-crystal layers of gallium arsenide and aluminium gallium arsenide in 2013, and measured a tenfold reduction in Brownian noise. Making them at test-mass size remains an open problem.
- **Game.** Lowers `coating` to 0.4.
- **Sources.** Cole et al. 2013.

### 2.37 10 dB squeezing

- **Strand.** C. **Prerequisites.** `2.27`, `M2.10`. **Priority.** Keep.
- **History.** Vahlbruch and colleagues measured 15 dB of squeezing on a bench in 2016, but optical loss inside a detector cuts what reaches the output. The A# design asks for 10 dB measured at the output, which means lower losses in the squeezer, the filter cavity, and the readout.
- **Game.** Raises `squeeze_db` to 10 and `readout_eff` to 0.98, the lower loss that lets the squeezing reach the output.
- **Sources.** Vahlbruch et al. 2016; LSC 2024.

### 2.38 Megawatt arms

- **Strand.** C. **Prerequisites.** `2.20`, `2.19`, `M2.10`. **Priority.** Keep.
- **History.** The A# design circulates 1.5 MW in each arm, which needs control of parametric instability and of thermal distortion.
- **Game.** Raises `laser_watts`.
- **Sources.** LSC 2024.

### 2.39 Long-wavelength lasers

- **Strand.** C. **Prerequisites.** `2.23`, `M2.11`. **Priority.** Optional.
- **History.** Silicon is transparent beyond 1.1 micrometres. LIGO Voyager proposes lasers near 2 micrometres, and the Einstein Telescope's low-frequency detector proposes 1550 nm. Both are design proposals. No kilometre detector has run at either wavelength, and lasers, photodetectors, and coatings at 2 micrometres are still being developed.
- **Game.** Sets `wavelength = 2e-6` and lowers `scatter`. No technology outside the cryogenic silicon branch depends on it.
- **Sources.** Adhikari et al. 2020; Punturo et al. 2010.

### 2.40 Cryogenic silicon test masses

- **Strand.** A. **Prerequisites.** `2.34`, `2.39`. **Priority.** Optional.
- **History.** Crystalline silicon has low mechanical loss, and its thermal expansion vanishes at 123 K, which removes thermoelastic noise. LIGO Voyager proposes 200 kg silicon test masses at 123 K, and the Einstein Telescope's low-frequency detector proposes silicon at 10 to 20 K. Silicon absorbs at 1064 nm, so it needs `2.39`.
- **Game.** Sets `mass = 200`, `temperature = 123`, and `susp = 0.00015`, which matches the fibre thermal noise of pygwinc's `Voyager` budget within 1 % from 20 Hz to 50 Hz. Needs cryocoolers that consume power and coolant. Silicon blanks are made in a chemical plant from quartz sand and coal, then polished and coated.
- **Sources.** Adhikari et al. 2020; Punturo et al. 2010.

### 2.41 Amorphous silicon coatings

- **Strand.** A. **Prerequisites.** `2.40`, `2.31`. **Priority.** Optional.
- **History.** Amorphous silicon has low mechanical loss at cryogenic temperatures and a high refractive index, so fewer layers are needed. It absorbs too much at 1064 nm but suits longer wavelengths.
- **Game.** Lowers `coating` to 0.2.
- **Sources.** Steinlechner et al. 2016; Adhikari et al. 2020.

### 2.42 Cryogenic suspensions

- **Strand.** B. **Prerequisites.** `2.14`, `M2.11`. **Priority.** Optional. Researching `K.9` completes it.
- **History.** A cooled test mass must lose its absorbed laser heat through its suspension. KAGRA uses sapphire fibres, which conduct heat well at low temperature, and Voyager and the Einstein Telescope's low-frequency detector need the same.
- **Game.** Needed by `2.40` and `2.43` to run at their design temperatures.
- **Sources.** Akutsu et al. 2019a; Adhikari et al. 2020.

### 2.43 Cryogenic sapphire test masses

- **Strand.** A. **Prerequisites.** `2.16`, `M2.11`. **Priority.** Optional. Researching `K.16` completes it.
- **History.** KAGRA's test masses are 23 kg sapphire crystals, cooled towards 20 K. Sapphire conducts heat well and works at 1064 nm, and heavier sapphire masses are one of KAGRA's upgrade options.
- **Game.** An alternative to `2.40` that keeps the Nd:YAG laser but limits the mass.
- **Sources.** Akutsu et al. 2019a.

### Era 2 milestones

Each milestone completes itself when a locked detector meets its condition (`scripts/tech_runtime.lua`).
Arrivals are Poisson with a rate proportional to the cube of the BNS range.
The sources for the rates are the GWTC-3 population estimates in the table after the list.

- **M2.1 Initial LIGO design.** A detector reaches a BNS range of 15 Mpc, the range initial LIGO reached in S5. Sources. Abbott et al. 2009.
- **M2.2 Beat the Crab spin-down limit.** A detector with `pulsar` and 1000 hours of lock sets an upper limit on gravitational waves from the Crab pulsar below the limit that its spin-down implies. LIGO reached this in 2008 with S5 data. This milestone replaces `gw-pulsar-search` of the tree before 0.3.0, which followed Weiss's prediction of a detection. Sources. Abbott et al. 2008.
- **M2.3 GW150914.** The first detection, on 14 September 2015, of two black holes of 36 and 29 solar masses merging 410 Mpc away. The signal swept from 35 to 250 Hz in 0.2 s, peaked at a strain of 1.0e-21, and reached Livingston 7 milliseconds before Hanford, at an SNR of 24. Three solar masses were radiated as gravitational waves. The milestone fires on the first binary black hole detection, and it unlocks `3.1`, the entry to era 3 research. Sources. Abbott et al. 2016a.
- **M2.4 GW170814.** The first detection by three detectors, which shrank the sky area from 1160 to 60 square degrees and tested the polarisation of the waves. The milestone needs three locked detectors at once. Sources. Abbott et al. 2017a.
- **M2.5 GW170817.** The first binary neutron star, on 17 August 2017, at 40 Mpc in NGC 4993. GRB 170817A followed 1.7 s later, the kilonova was found 11 hours later, and observatories across the electromagnetic spectrum followed it for months. The delay showed that gravitational waves travel at the speed of light to within -3e-15 and +7e-16 of it. The event gave a Hubble constant of 70 +12 -8 km/s/Mpc without the cosmic distance ladder, as Schutz proposed in 1986, and constrained the neutron-star equation of state through tidal deformation. The milestone needs a BNS detection while a gamma-ray burst monitor from `2.5` is in orbit. Sources. Abbott et al. 2017b, 2017c, 2017d, 2017e, 2018; Schutz 1986.
- **M2.6 The second neutron-star merger.** GW190425, a binary neutron star heavier than any known in the galaxy. Sources. Abbott et al. 2020a.
- **M2.7 Neutron star and black hole.** GW200105 and GW200115, the first confident mergers of a neutron star with a black hole. Sources. Abbott et al. 2021a.
- **M2.8 Mass gaps.** GW190521, whose remnant of 142 solar masses is an intermediate-mass black hole. GW190814, whose lighter object of 2.6 solar masses is heavier than any known neutron star and lighter than any known black hole. GW230529, whose heavier object, of 2.5 to 4.5 solar masses, fell in the gap between the heaviest neutron stars and the lightest black holes. Any of the three completes the milestone. Sources. Abbott et al. 2020b, 2020c, 2024.
- **M2.9 GW250114.** The loudest signal yet, two black holes of 33 solar masses each, at a network SNR of 80, compared with 24 for GW150914 a decade earlier. Its ringdown confirmed Hawking's area theorem and the Kerr description of the remnant. The milestone needs a binary black hole detection at SNR 80 or more. Sources. LIGO, Virgo & KAGRA 2025.
- **M2.10 A+ design.** A BNS range of 325 Mpc, the white paper's A+ design. A+ adds the 300 m filter cavity, balanced homodyne readout, and lower-loss coatings to the existing LIGO facilities.
- **M2.11 A# target.** A BNS range of 600 Mpc. The white paper gives no figure, so this is a game target.
- **M2.12 Voyager design.** A BNS range of 1100 Mpc, the white paper's Voyager design, reached inside the existing facilities with cryogenic silicon and a 2 micrometre laser. Voyager is a proposal, so this milestone is optional and nothing in era 3 requires it.

| Source | Merger rate density (90% interval) | Notes |
| --- | --- | --- |
| Binary neutron star | 10 to 1700 per Gpc^3 per year | Wide, from few events |
| Neutron star and black hole | 7.8 to 140 per Gpc^3 per year | Depends on the mass cut |
| Binary black hole | 17.9 to 44 per Gpc^3 per year | At redshift 0.2 |

These intervals come from GWTC-3 (Abbott et al. 2023a).
The game can fix one value in each interval, or draw one at the start of each game.

## Era 3: Third generation

Era 3 covers the new facilities planned for the 2030s and 2040s, which are the Einstein Telescope, Cosmic Explorer, and LISA.
Each needs infrastructure that no era 2 site has, such as 10 km tunnels, 40 km arms, or spacecraft, and none is yet built.
The era uses best estimates and avoids speculation, so every technology here comes from a design study, and the milestones use design ranges rather than predicted discoveries.

**Era 3 is a work in progress.**
Its detector parameters have not been checked against a third-generation noise budget.
The game's Cosmic Explorer reaches 61 times Advanced LIGO's range, where pygwinc's `CE1` budget gives 23 times, because its 40 km arms keep Advanced LIGO's arm finesse, signal-recycling mirror, and test masses.
The Einstein Telescope's triangle and xylophone are in the game, but their noise curves are not yet compared with the design study's.

| ID | Technology | Years | Strand | Prerequisites | Priority |
| --- | --- | --- | --- | --- | --- |
| 3.1 | Third-generation design studies | 2010 to 2023 | Spine | M2.3 | Keep |
| 3.2 | Underground siting | 2010 to 2020s | B | 3.1 | Optional |
| 3.3 | The triangle and the null stream | 2009 to 2011 | Spine | 3.1 | Optional |
| 3.4 | The xylophone | 2010 | C | 3.1 | Optional |
| 3.5 | 40 km beam tube | 2021 | B | 3.1, 3.9 | Keep |
| 3.6 | LISA Pathfinder | 2015 to 2017 | Spine | 3.1 | Optional |
| 3.7 | LISA | 2017 to 2035 | Spine | 3.6 | Optional |
| 3.8 | Pulsar timing arrays | 1983 to 2023 | Spine | 3.1 | Cut first |
| 3.9 | Non-evaporable getter coatings | 2019 to 2023 | B | 2.9, 3.1 | Keep |
| 3.10 | Kilometre filter cavity | 2021 | C | 2.27, 3.5 | Keep |
| 3.11 | The speedmeter | 1990 to 2002 | C | 2.32, 1.29 | Cut first |

The milestones of era 3, `M3.1` and `M3.2`, follow the entries.

```mermaid
flowchart LR
  M23["M2.3 GW150914"] --> T31["3.1 Design studies"]
  T31 --> T32["3.2 Underground"]
  T31 --> T33["3.3 Triangle"]
  T31 --> T39["3.9 Getter coatings"] --> T35["3.5 40 km beam tube"]
  T31 --> T36["3.6 LISA Pathfinder"] --> T37["3.7 LISA"]
  T31 --> T38["3.8 Pulsar timing"]
  T31 --> T34["3.4 Xylophone"]
  T35 --> T310["3.10 Kilometre filter cavity"]
  T232["2.32 Homodyne readout"] --> T311["3.11 Speedmeter"]
  K7["K.7 Underground arms"] -.-> T32
```

### 3.1 Third-generation design studies

- **Strand.** Spine. **Prerequisites.** `M2.3`. **Priority.** Keep.
- **History.** The Einstein Telescope conceptual design of 2011 proposed a 10 km triangle underground in Europe. The Cosmic Explorer horizon study of 2021 proposed two L-shaped detectors in the United States, one with 40 km arms and one with 20 km arms. Neither fits in an existing facility.
- **Game.** Opens era 3 research. The Einstein Telescope design study came in 2011, before the first detection, but the Cosmic Explorer horizon study and the Einstein Telescope's place on the ESFRI road map followed GW150914, so `3.1` needs `M2.3`.
- **Sources.** Punturo et al. 2010; Maggiore et al. 2020; Evans et al. 2021; LSC 2024.

### 3.2 Underground siting

- **Strand.** B. **Prerequisites.** `3.1`. **Priority.** Optional. Researching `K.7` completes it.
- **History.** Underground, seismic surface waves are weaker, so seismic and Newtonian noise fall, and section 5.7 of the Weiss report shows that rock also shields cosmic-ray muons. KAGRA is underground, and the Einstein Telescope would be 100 to 300 m down.
- **Game.** A detector built with this technology lowers `ground` and `nn`, and costs more stone and concrete to dig.
- **Sources.** Weiss 1972; Akutsu et al. 2019a; Punturo et al. 2010.

### 3.3 The triangle and the null stream

- **Strand.** Spine. **Prerequisites.** `3.1`. **Priority.** Optional.
- **History.** Three interferometers in an equilateral triangle measure both polarisations from one site. The sum of their outputs cancels any gravitational wave, which leaves a null stream for checking the noise.
- **Game.** A triangular layout counts as two detectors for the network bonus.
- **Sources.** Freise et al. 2009; Punturo et al. 2010.

### 3.4 The xylophone

- **Strand.** C. **Prerequisites.** `3.1`. **Priority.** Optional.
- **History.** High laser power suits high frequencies but heats a cryogenic mirror. Hild and colleagues proposed splitting the band between two interferometers at each site, one at room temperature with high power and one cryogenic with low power.
- **Game.** Allows two detectors to share one site and combine their noise curves. The low-frequency detector needs cold test masses, either cryogenic silicon (`2.40`) or cryogenic sapphire (`2.43`).
- **Sources.** Hild et al. 2010, 2011.

### 3.5 40 km beam tube

- **Strand.** B. **Prerequisites.** `3.1`, `3.9`. **Priority.** Keep.
- **History.** Signal grows with arm length while most noise does not, so Cosmic Explorer would have arms ten times LIGO's. Its baseline keeps the 1064 nm laser and room-temperature fused silica test masses of the LIGO line, and gains its sensitivity from length. The beam tube is the dominant cost, and the horizon study asks for cheaper vacuum per kilometre.
- **Game.** Unlocks a cheaper long-run beam tube. A 40 km arm is 2000 tiles.
- **Sources.** Evans et al. 2021.

### 3.6 LISA Pathfinder

- **Strand.** Spine. **Prerequisites.** `3.1`. **Priority.** Optional.
- **History.** LISA Pathfinder, launched in December 2015, held two test masses in free fall inside a spacecraft that flew round them, and showed residual accelerations below a femto-g.
- **Game.** Requires a space platform, so it is available only with Space Age.
- **Sources.** Armano et al. 2016.

### 3.7 LISA

- **Strand.** Spine. **Prerequisites.** `3.6`. **Priority.** Optional.
- **History.** The Laser Interferometer Space Antenna would fly three spacecraft in a triangle with arms of 2.5 million km, sensitive at millihertz frequencies to massive black hole mergers that no ground detector can see. ESA adopted the mission in January 2024, with launch planned for the 2030s.
- **Game.** The Space Age capstone, built across space platforms.
- **Sources.** Amaro-Seoane et al. 2017.

### 3.8 Pulsar timing arrays

- **Strand.** Spine. **Prerequisites.** `3.1`. **Priority.** Cut first.
- **History.** Hellings and Downs showed in 1983 that a gravitational-wave background would correlate the timing of pulsars in a pattern that depends on their angle apart on the sky. In 2023 NANOGrav and other arrays reported evidence for that pattern at nanohertz frequencies.
- **Game.** A radar-based side branch.
- **Sources.** Hellings & Downs 1983; Agazie et al. 2023.

### 3.9 Non-evaporable getter coatings

- **Strand.** B. **Prerequisites.** `2.9`, `3.1`. **Priority.** Keep.
- **History.** A thin film of getter alloy on the tube wall pumps hydrogen and water along the whole length, as in particle accelerators. It is one of the routes to cheaper vacuum for a 40 km tube.
- **Game.** Unlocks `gw-pump-neg` and sets `neg_coating`.
- **Sources.** Evans et al. 2021.

### 3.10 Kilometre filter cavity

- **Strand.** C. **Prerequisites.** `2.27`, `3.5`. **Priority.** Keep.
- **History.** The lower the frequency at which the squeezing must rotate, the longer the filter cavity. Cosmic Explorer's design calls for a filter cavity kilometres long.
- **Game.** Unlocks `gw-km-filter-cavity`, which goes in the vertex chamber, and raises `squeeze_db` to 12. More than 10 dB needs it in place of the 300 m filter cavity.
- **Sources.** Evans et al. 2021.

### 3.11 The speedmeter

- **Strand.** C. **Prerequisites.** `2.32`, `1.29`. **Priority.** Cut first.
- **History.** Braginsky and Khalili proposed in 1990 measuring the test mass's speed rather than its position, which evades part of the radiation-pressure noise. Purdue and Chen designed a speedmeter interferometer in 2002. No kilometre detector has adopted it.
- **Game.** A research technology with no hardware, marked in its description as unproven.
- **Sources.** Braginsky & Khalili 1990; Purdue & Chen 2002.

### Era 3 milestones

- **M3.1 Cosmic Explorer target.** A BNS range of 5000 Mpc, a game target. The horizon study gives detection horizons in redshift rather than a BNS range.
- **M3.2 LISA locks.** The LISA constellation holds lock. With Space Age it would be built on space platforms; without, its spacecraft go up from a rocket silo.

In era 3 the player detects signals in large numbers.
The horizon study projects that a Cosmic Explorer network would detect compact binary mergers by the hundreds of thousands each year, and the game's Poisson arrivals reproduce this once the range is large.
Signals that have not been detected, such as a galactic supernova, a continuous wave from a known pulsar, or a primordial background, appear only as upper limits, as in `M2.2`.

## Parallel track: KAGRA

The KAGRA track gives the player a second kind of kilometre detector, built underground and cooled to cryogenic temperatures, beside the LIGO-style detector of eras 2 and 3.

LIGO, Virgo, and GEO600 share one design.
They are built at the surface, run at room temperature, use fused silica test masses, and fight ground motion with active platforms or long passive chains.
However, KAGRA, in the Kamioka mine in Japan, differs on all three counts.
It sits underground, where the ground is quieter, it cools its test masses towards 20 K to cut thermal noise, and those masses are sapphire, because fused silica loses its low mechanical loss when cold.
Its authors call it a 2.5-generation detector, because these are the technologies that the Einstein Telescope plans to use (Akutsu et al. 2019a).
A single entry in era 2 cannot hold that difference, because KAGRA needs different buildings, different supplies, and a different failure, which is heat.
The KAGRA track therefore runs beside eras 2 and 3, with its own technologies and buildings.

### How the track works

- **Reveal.** Researching `1.9` reveals the whole track, with the rest of the tree.
- **Detector type.** A detector is KAGRA-type when its test masses sit in cryostats (`K.10`) on Type-A towers (`K.8`) inside tunnel tiles (`K.7`). It counts towards the network bonus like any other detector, and its strain data tier follows its BNS range.
- **Heat budget.** A cryogenic test mass must shed the laser power it absorbs through its suspension. If the absorbed power exceeds what the sapphire fibres and heat links carry, the mass warms and its thermal noise rises. This limits the arm power that a KAGRA-type detector can use, which is the trade-off KAGRA faces in reality (Aso et al. 2013).
- **Shared technologies.** The track reuses era 1 and some era 2 technologies, such as `2.25` Resonant sideband extraction and `2.27` Frequency-dependent squeezing.
- **Convergence.** Researching `K.7` completes `3.2` Underground siting, `K.9` completes `2.42` Cryogenic suspensions, and `K.16` completes `2.43` Cryogenic sapphire test masses. Factorio prerequisites cannot express "or", so a script completes these technologies.

| ID | Technology | Years | Strand | Prerequisites | Priority |
| --- | --- | --- | --- | --- | --- |
| K.1 | TAMA300 | 1995 to 2004 | Spine | 1.13, 1.16, 1.9 | Optional |
| K.2 | Going underground at Kamioka | 1990s to 2000s | B | 1.9, 1.23 | Keep |
| K.3 | Cryogenic sapphire | 1999 | A | 1.6, 1.27 | Keep |
| K.4 | Low-vibration cryocoolers | 2004 to 2005 | B | K.3 | Keep |
| K.5 | CLIO | 2006 to 2012 | Spine | K.2, K.3, K.4 | Keep |
| K.6 | From LCGT to KAGRA | 1999 to 2012 | Spine | K.5 | Keep |
| K.7 | Underground arms | 2010 to 2014 | B | K.6, 2.1 | Keep |
| K.8 | The Type-A suspension | 2010s | B | K.6, 1.23 | Keep |
| K.9 | The cryogenic payload | 2010s to 2021 | B | K.8, K.3, K.4 | Keep |
| K.10 | Cryostats | 2010s | B | K.4 | Optional |
| K.11 | iKAGRA | 2016 | Spine | K.7 | Optional |
| K.12 | bKAGRA | 2018 | Spine | K.9, K.11 | Keep |
| K.13 | KAGRA's interferometer | 2013 to 2020 | C | K.12, 2.25 | Keep |
| K.14 | Sapphire quality | 2014 | A | K.3 | Optional |
| K.15 | Earthquake recovery | 2024 | Spine | K.12 | Cut first |
| K.16 | KAGRA upgrades | 2020 | Spine | K.13, 2.27 | Optional |

The milestones of the track, `MK.1` and `MK.2`, follow the entries.

```mermaid
flowchart LR
  T19["1.9 Proposals"] --> K1["K.1 TAMA300"]
  T19 --> K2["K.2 Kamioka"]
  T127["1.27 Fused silica"] --> K3["K.3 Cryogenic sapphire"]
  K3 --> K4["K.4 Cryocoolers"]
  K2 --> K5["K.5 CLIO"]
  K3 --> K5
  K4 --> K5
  K5 --> K6["K.6 LCGT to KAGRA"]
  K6 --> K7["K.7 Underground arms"]
  T21["2.1 Kilometre beam tube"] --> K7
  K6 --> K8["K.8 Type-A suspension"]
  K8 --> K9["K.9 Cryogenic payload"]
  K3 --> K9
  K4 --> K9
  K4 --> K10["K.10 Cryostats"]
  K7 --> K11["K.11 iKAGRA"]
  K9 --> K12["K.12 bKAGRA"]
  K11 --> K12
  K12 --> K13["K.13 KAGRA interferometer"]
  T225["2.25 RSE"] --> K13
  K3 --> K14["K.14 Sapphire quality"]
  K12 --> K15["K.15 Earthquake recovery"]
  K13 --> K16["K.16 KAGRA upgrades"]
  T227["2.27 Filter cavity"] --> K16
```

### K.1 TAMA300

- **Strand.** Spine. **Prerequisites.** `1.13`, `1.16`, `1.9`. **Priority.** Optional.
- **History.** TAMA300, a Fabry-Perot interferometer with 300 m arms at the National Astronomical Observatory in Mitaka, Tokyo, began operating in 1999. In 2001 its builders reported stable operation with enough sensitivity to detect events within the galaxy. The Japanese community learned from it to build and run a suspended interferometer, and it later hosted a 300 m filter cavity for squeezing research.
- **Game.** Unlocks a 15-tile detector that runs at room temperature. It writes tier 1 strain data.
- **Sources.** Ando et al. 2001; Zhao et al. 2020.

### K.2 Going underground at Kamioka

- **Strand.** B. **Prerequisites.** `1.9`, `1.23`. **Priority.** Keep.
- **History.** The Kamioka mine in Gifu Prefecture already held the Kamiokande and Super-Kamiokande neutrino detectors. Seismic surface waves fade with depth, and the mine is far from traffic, so the ground underground moves less than at TAMA300 in Tokyo. Section 5.7 of the Weiss report adds that rock shields the test masses from cosmic-ray muons.
- **Game.** Unlocks `gw-tunnel`, a tile that the player digs and that yields stone. Detector parts inside tunnel tiles see lower `ground` and lower factory vibration. Water seeps from the rock, so a tunnel needs drainage pumps.
- **Sources.** Weiss 1972; Akutsu et al. 2021.

### K.3 Cryogenic sapphire

- **Strand.** A. **Prerequisites.** `1.6`, `1.27`. **Priority.** Keep.
- **History.** Thermal noise falls with temperature and with mechanical loss, so a cold test mass with low loss is quieter. Fused silica's loss rises when it is cooled, but sapphire's falls. In 1999 Uchiyama and colleagues measured a quality factor of 2.5e8 in a sapphire test mass hung on sapphire fibres at 4.2 K. Sapphire also conducts heat well at low temperature and absorbs little light at 1064 nm.
- **Game.** Unlocks the sapphire `gw-test-mass`, whose thermal noise falls as `temperature` falls. Sapphire blanks are grown in a chemical plant from stone, coal and sulfuric acid, then polished, slowly, and coated.
- **Sources.** Uchiyama et al. 1999.

### K.4 Low-vibration cryocoolers

- **Strand.** B. **Prerequisites.** `K.3`. **Priority.** Keep.
- **History.** Liquid helium is hard to supply in a mine, so KAGRA cools with pulse-tube cryocoolers, which shake. The KAGRA group measured cryocooler vibration and built pulse-tube systems that shook three orders of magnitude less than a standard unit.
- **Game.** Unlocks `gw-cryocooler`, an item that goes in a cryogenic vertex chamber or end station, and those stations. A station's cryocoolers draw 100 kW each and take cooling water from a pipe against it. Without this technology a cryocooler adds a vibration line to the test mass that it cools.
- **Sources.** Tomaru et al. 2004.

### K.5 CLIO

- **Strand.** Spine. **Prerequisites.** `K.2`, `K.3`, `K.4`. **Priority.** Keep.
- **History.** The Cryogenic Laser Interferometer Observatory (CLIO), with 100 m arms in the Kamioka mine, tested underground cryogenic operation for KAGRA. In 2012 its team reported that cooling the mirrors reduced the thermal noise in the measured spectrum.
- **Game.** A 5-tile cryogenic prototype that writes tier 1 strain data and shows the suspension thermal term falling as the mirrors cool.
- **Sources.** Uchiyama et al. 2012.

### K.6 From LCGT to KAGRA

- **Strand.** Spine. **Prerequisites.** `K.5`. **Priority.** Keep.
- **History.** Kuroda and colleagues proposed the Large-scale Cryogenic Gravitational-wave Telescope (LCGT) in 1999, with 3 km arms underground and cryogenic sapphire mirrors. The Japanese government funded it in 2010, and it was renamed KAGRA in 2012, from the first letters of Kamioka and gravity.
- **Game.** The gate of the track. It unlocks `K.7` to `K.16` and the KAGRA-type vertex and end stations.
- **Sources.** Kuroda et al. 1999; Somiya 2012; Akutsu et al. 2021.

### K.7 Underground arms

- **Strand.** B. **Prerequisites.** `K.6`, `2.1`. **Priority.** Keep.
- **History.** KAGRA's two 3 km arms run through tunnels dug into Mount Ikenoyama. The tunnels slope so that water seeping from the rock drains out of them.
- **Game.** Lets beam tubes run through tunnel tiles. Every tile of arm must be dug first, which costs time and yields stone, and the arm needs drainage along its length. Tunnel shows as bare mountain rock, and a beam tube on it is buried: it shows only as a ridge of crushed stone along the arm, which the player walks over. A pump chamber on tunnel is buried too, and shows only as an access hatch in the ridge, ringed in the colour of its kind; a drainage pump shows only as a grate. The stations stand above ground on the rock.
- **Sources.** Akutsu et al. 2021.

### K.8 The Type-A suspension

- **Strand.** B. **Prerequisites.** `K.6`, `1.23`. **Priority.** Keep.
- **History.** Each KAGRA test mass hangs from a nine-stage isolation system 13.5 m tall. An inverted pendulum at the top, resonant near 70 mHz, isolates horizontal motion, and a chain of geometric anti-spring (GAS) filters isolates vertical motion. The design descends from the Virgo superattenuator and works without power, unlike Advanced LIGO's active platforms.
- **Game.** Unlocks `gw-type-a-tower`, an item that goes in the vertex chamber and each end station. It lowers `ground` without power and replaces `2.12` in a KAGRA-type detector. Also unlocks the hand recipe that repairs a tower an earthquake damaged.
- **Sources.** Braccini et al. 2005; Akutsu et al. 2019a, 2021.

### K.9 The cryogenic payload

- **Strand.** B. **Prerequisites.** `K.8`, `K.3`, `K.4`. **Priority.** Keep.
- **History.** The bottom four stages of the Type-A suspension are cold. The 22.5 kg sapphire mirror hangs on sapphire fibres, and heat links of ultra-high-purity aluminium carry heat to the cryocoolers while staying soft enough not to carry vibration. A black coating helps the payload cool by radiation, and its coil-magnet actuators use samarium-cobalt magnets, whose strength changes little on cooling.
- **Game.** Sets `temperature` towards 20 for a KAGRA-type detector and introduces the heat budget. The heat links' capacity limits the power the test mass can absorb.
- **Sources.** Ushiba et al. 2021.

### K.10 Cryostats

- **Strand.** B. **Prerequisites.** `K.4`. **Priority.** Optional.
- **History.** Each cryogenic test mass sits inside a cryostat with nested radiation shields, cooled by cryocoolers, so that the warm vacuum chamber does not heat it by radiation. Cooling a payload from room temperature, and warming it again for repairs, is slow.
- **Game.** Unlocks `gw-cryostat`, an item that goes in a cryogenic vertex chamber or end station, as a KAGRA-type detector needs. The station has a cool-down time, and opening it cold warms it first.
- **Sources.** Akutsu et al. 2021; Ushiba et al. 2021.

### K.11 iKAGRA

- **Strand.** Spine. **Prerequisites.** `K.7`. **Priority.** Optional.
- **History.** In 2016 KAGRA ran for the first time as a simple 3 km Michelson interferometer at room temperature, the initial KAGRA (iKAGRA) phase.
- **Game.** A KAGRA-type detector holds lock at room temperature, before its cryostats work.
- **Sources.** Akutsu et al. 2018.

### K.12 bKAGRA

- **Strand.** Spine. **Prerequisites.** `K.9`, `K.11`. **Priority.** Keep.
- **History.** In April and May 2018 KAGRA ran for 10 days as a 3 km Michelson interferometer with a cryogenic test mass. It was the first kilometre-scale interferometer operated at cryogenic temperature, and the phase was called baseline KAGRA (bKAGRA) phase 1.
- **Game.** A KAGRA-type detector holds lock with cold test masses.
- **Sources.** Akutsu et al. 2019b.

### K.13 KAGRA's interferometer

- **Strand.** C. **Prerequisites.** `K.12`, `2.25`. **Priority.** Keep.
- **History.** KAGRA uses resonant sideband extraction with power recycling and DC readout, like Advanced LIGO. Its arm cavities have a finesse of 1530, higher than LIGO's, so that it can store power in the arms while sending less power through the sapphire input test masses, which absorb some of it.
- **Game.** Sets `finesse = 1530` for a KAGRA-type detector, and the heat budget of `K.9` caps its laser power.
- **Sources.** Aso et al. 2013; Akutsu et al. 2019a.

### K.14 Sapphire quality

- **Strand.** A. **Prerequisites.** `K.3`. **Priority.** Optional.
- **History.** Large sapphire crystals absorb unevenly across their width, and sapphire is birefringent, so it changes the polarisation of light passing through it. Hirose and colleagues measured the absorption of KAGRA's sapphire in 2014, and both effects limited how much power KAGRA could use.
- **Game.** Each sapphire test mass gets an absorption value, and a better one leaves more of the heat budget for laser power. With Space Age, Factorio's quality tiers can stand for it.
- **Sources.** Hirose et al. 2014.

### K.15 Earthquake recovery

- **Strand.** Spine. **Prerequisites.** `K.12`. **Priority.** Cut first.
- **History.** The Noto Peninsula earthquake of 1 January 2024 damaged 9 of KAGRA's 20 mirror suspensions. Every mirror was cold, so each cryostat had to be warmed before its chamber could be opened, and repairs took until October 2024.
- **Game.** A rare scripted event, about once in three hours of play, knocks KAGRA-type detectors out of lock and turns the Type-A towers in their stations into damaged towers, which must be swapped for sound ones before they lock again. Researching `K.15` spares the end stations, so only the vertex's tower is damaged, and halves the time to relock.
- **Sources.** ICRR 2024, a KAGRA news item of 15 January 2024 that reports the vibration isolation systems "severely affected" and the spring observing run delayed. The number of suspensions damaged and the date of the repairs above still need a source (see [Open questions](#open-questions)).

### K.16 KAGRA upgrades

- **Strand.** Spine. **Prerequisites.** `K.13`, `2.27`. **Priority.** Optional.
- **History.** Michimura and colleagues set out KAGRA's upgrade options in 2020, among them higher laser power, heavier sapphire test masses, and frequency-dependent squeezing, each tuning the detector towards low or high frequencies.
- **Game.** Unlocks heavier sapphire test masses and completes `2.43`.
- **Sources.** Michimura et al. 2020.

### KAGRA track milestones

- **MK.1 O3GK.** After the third observing run (O3) stopped in March 2020, KAGRA and GEO600 observed together in April 2020, with a KAGRA BNS range of 0.6 to 0.7 Mpc. The milestone completes when a KAGRA-type detector observes alongside another detector for 100 hours. Sources. KAGRA Collaboration 2022.
- **MK.2 Intermediate strain data from a cryogenic detector.** A KAGRA-type detector reaches a BNS range of 10 Mpc and writes tier 2 strain data. This is a game target, not a historical result, because KAGRA's range in the first part of O4 in 2023 was 1.3 Mpc.

## Mapping to the game

Each entry has one file in `tech/`, which `tech/index.lua` lists in the order of this document.
`tech/README.md` describes the fields of a file, and `locale/en/tech-<era>.cfg` holds each technology's name and description.
A technology in levels has one prototype for each level and shares one file.
Names that existed before 0.3.0 keep their old spelling, such as `gw-interferometry` for `1.2`, so that saves keep their research.

| ID | Technology | Prototype names | File |
| --- | --- | --- | --- |
| 0.1 | General relativity | `gw-general-relativity` | `tech/era0/general_relativity.lua` |
| 0.2 | The Schwarzschild solution | `gw-schwarzschild-solution` | `tech/era0/schwarzschild_solution.lua` |
| 0.3 | Gravitational waves and the quadrupole formula | `gw-quadrupole-formula` | `tech/era0/quadrupole_formula.lua` |
| 0.4 | Do gravitational waves exist? | `gw-do-waves-exist` | `tech/era0/do_waves_exist.lua` |
| 0.5 | The Chapel Hill conference | `gw-chapel-hill` | `tech/era0/chapel_hill.lua` |
| 0.6 | The Weber bar | `gw-weber-bar` | `tech/era0/weber_bar.lua` |
| 0.7 | Coincidence between distant bars | `gw-bar-coincidence` | `tech/era0/bar_coincidence.lua` |
| 0.8 | Independent bars | `gw-independent-bars` | `tech/era0/independent_bars.lua` |
| 0.9 | Cryogenic bars | `gw-cryogenic-bars` | `tech/era0/cryogenic_bars.lua` |
| 1.1 | Interferometric detection | `gw-interferometric-detection` | `tech/era1/interferometric_detection.lua` |
| 1.2 | The Weiss report | `gw-interferometry` | `tech/era1/weiss_report.lua` |
| 1.3 | The Hughes interferometer | `gw-hughes-interferometer` | `tech/era1/hughes_interferometer.lua` |
| 1.4 | The binary pulsar | `gw-binary-pulsar` | `tech/era1/binary_pulsar.lua` |
| 1.5 | Orbital decay of the binary pulsar | `gw-orbital-decay` | `tech/era1/orbital_decay.lua` |
| 1.6 | Thermal noise theory | `gw-thermal-noise-theory` | `tech/era1/thermal_noise_theory.lua` |
| 1.7 | Quantum noise of an interferometer | `gw-quantum-noise` | `tech/era1/quantum_noise.lua` |
| 1.8 | The Blue Book | `gw-blue-book` | `tech/era1/blue_book.lua` |
| 1.9 | The LIGO and Virgo proposals | `gw-observatory-proposals` | `tech/era1/observatory_proposals.lua` |
| 1.10 | Argon-ion laser | `gw-argon-laser` | `tech/era1/argon_laser.lua` |
| 1.11 | Phase modulation and the fringe lock | `gw-fringe-lock` | `tech/era1/fringe_lock.lua` |
| 1.12 | Herriott delay lines | `gw-delay-lines-1` to `gw-delay-lines-3` | `tech/era1/delay_lines.lua` |
| 1.13 | Fabry-Perot arm cavities | `gw-fabry-perot-cavities` | `tech/era1/fabry_perot_cavities.lua` |
| 1.14 | Pound-Drever-Hall locking | `gw-pound-drever-hall` | `tech/era1/pound_drever_hall.lua` |
| 1.15 | The mode cleaner | `gw-mode-cleaner` | `tech/era1/mode_cleaner.lua` |
| 1.16 | Power recycling | `gw-power-recycling` | `tech/era1/power_recycling.lua` |
| 1.17 | Nd:YAG ring laser | `gw-nd-yag-laser` | `tech/era1/nd_yag_laser.lua` |
| 1.18 | The Schnupp asymmetry | `gw-schnupp-asymmetry` | `tech/era1/schnupp_asymmetry.lua` |
| 1.19 | Signal recycling | `gw-signal-recycling` | `tech/era1/signal_recycling.lua` |
| 1.20 | The Mizuno limit | `gw-mizuno-limit` | `tech/era1/mizuno_limit.lua` |
| 1.21 | Squeezed light | `gw-squeezed-light` | `tech/era1/squeezed_light.lua` |
| 1.22 | Pendulum suspension | `gw-pendulum-suspension` | `tech/era1/pendulum_suspension.lua` |
| 1.23 | Passive isolation stacks | `gw-seismic-isolation-1`, `gw-seismic-isolation-2` | `tech/era1/seismic_isolation.lua` |
| 1.24 | Ion pumps | `gw-ion-pumps` | `tech/era1/ion_pumps.lua` |
| 1.25 | Bakeout and ultrahigh vacuum | `gw-ultra-high-vacuum` | `tech/era1/ultra_high_vacuum.lua` |
| 1.26 | Local damping | `gw-local-damping` | `tech/era1/local_damping.lua` |
| 1.27 | Fused silica test masses | `gw-fused-silica` | `tech/era1/fused_silica.lua` |
| 1.28 | Low-loss dielectric mirrors | `gw-low-loss-mirrors` | `tech/era1/low_loss_mirrors.lua` |
| 1.29 | Quantum nondemolition measurement | `gw-quantum-nondemolition` | `tech/era1/quantum_nondemolition.lua` |
| 1.30 | The two-photon formalism | `gw-two-photon-formalism` | `tech/era1/two_photon_formalism.lua` |
| M1.1 | The 40 metre prototype | `gw-milestone-prototype-lock` | `tech/era1/milestone_prototype_lock.lua` |
| M1.2 | Prototype strain record | `gw-milestone-strain-record` | `tech/era1/milestone_strain_record.lua` |
| 2.1 | Kilometre beam tube | `gw-kilometre-beam-tube` | `tech/era2/kilometre_beam_tube.lua` |
| 2.2 | The initial LIGO configuration | `gw-initial-ligo` | `tech/era2/initial_ligo.lua` |
| 2.3 | Matched filtering | `gw-matched-filtering` | `tech/era2/matched_filtering.lua` |
| 2.4 | Numerical relativity | `gw-numerical-relativity` | `tech/era2/numerical_relativity.lua` |
| 2.5 | Gamma-ray burst monitor | `gw-gamma-ray-burst-monitor` | `tech/era2/gamma_ray_burst_monitor.lua` |
| 2.6 | The detector network | `gw-detector-network` | `tech/era2/detector_network.lua` |
| 2.7 | Photon calibrators | `gw-photon-calibrators` | `tech/era2/photon_calibrators.lua` |
| 2.8 | Low-hydrogen steel | `gw-low-hydrogen-steel` | `tech/era2/low_hydrogen_steel.lua` |
| 2.9 | Cryopumps | `gw-cryopumps` | `tech/era2/cryopumps.lua` |
| 2.9a | Titanium sublimation pumps | `gw-titanium-sublimation-pumps` | `tech/era2/titanium_sublimation_pumps.lua` |
| 2.10 | Gate valves and vacuum sections | `gw-gate-valves` | `tech/era2/gate_valves.lua` |
| 2.11 | The Virgo superattenuator | `gw-superattenuator` | `tech/era2/superattenuator.lua` |
| 2.12 | Active seismic isolation | `gw-active-seismic-isolation` | `tech/era2/active_seismic_isolation.lua` |
| 2.13 | Monolithic suspensions | `gw-monolithic-suspensions` | `tech/era2/monolithic_suspensions.lua` |
| 2.14 | Quadruple suspensions | `gw-quadruple-suspensions` | `tech/era2/quadruple_suspensions.lua` |
| 2.15 | Newtonian noise | `gw-newtonian-noise` | `tech/era2/newtonian_noise.lua` |
| 2.16 | Heavy fused silica test masses | `gw-heavy-fused-silica` | `tech/era2/heavy_fused_silica.lua` |
| 2.17 | Coating thermal noise | `gw-coating-thermal-noise` | `tech/era2/coating_thermal_noise.lua` |
| 2.18 | Titania-doped tantala coatings | `gw-doped-tantala-coatings` | `tech/era2/doped_tantala_coatings.lua` |
| 2.19 | Thermal compensation | `gw-thermal-compensation` | `tech/era2/thermal_compensation.lua` |
| 2.20 | Acoustic mode dampers | `gw-parametric-instability-dampers` | `tech/era2/parametric_instability_dampers.lua` |
| 2.21 | Point absorbers | `gw-point-absorbers` | `tech/era2/point_absorbers.lua` |
| 2.22 | Scattered-light baffles | `gw-scattered-light-baffles` | `tech/era2/scattered_light_baffles.lua` |
| 2.23 | High-power Nd:YAG laser | `gw-prestabilised-laser` | `tech/era2/prestabilised_laser.lua` |
| 2.24 | DC readout and the output mode cleaner | `gw-output-mode-cleaner` | `tech/era2/output_mode_cleaner.lua` |
| 2.25 | Resonant sideband extraction | `gw-resonant-sideband-extraction` | `tech/era2/resonant_sideband_extraction.lua` |
| 2.26 | Squeezed-light injection | `gw-squeezed-light-injection` | `tech/era2/squeezed_light_injection.lua` |
| 2.27 | Frequency-dependent squeezing | `gw-frequency-dependent-squeezing` | `tech/era2/frequency_dependent_squeezing.lua` |
| 2.28 | The initial LIGO science runs | `gw-initial-ligo-science-runs` | `tech/era2/initial_ligo_science_runs.lua` |
| 2.29 | The Advanced LIGO configuration | `gw-advanced-ligo` | `tech/era2/advanced_ligo.lua` |
| 2.30 | Advanced Virgo | `gw-advanced-virgo` | `tech/era2/advanced_virgo.lua` |
| 2.31 | Titania-doped germania coatings | `gw-low-loss-coatings` | `tech/era2/low_loss_coatings.lua` |
| 2.32 | Balanced homodyne readout | `gw-balanced-homodyne-readout` | `tech/era2/balanced_homodyne_readout.lua` |
| 2.33 | Newtonian noise subtraction | `gw-newtonian-noise-subtraction`, `gw-newtonian-noise-subtraction-2` | `tech/era2/newtonian_noise_subtraction.lua` |
| 2.34 | 100 kg test masses | `gw-heavy-test-masses` | `tech/era2/heavy_test_masses.lua` |
| 2.35 | Heavier suspensions | `gw-heavier-suspensions` | `tech/era2/heavier_suspensions.lua` |
| 2.36 | Crystalline coatings | `gw-crystalline-coatings` | `tech/era2/crystalline_coatings.lua` |
| 2.37 | 10 dB squeezing | `gw-10db-squeezing` | `tech/era2/squeezing_10db.lua` |
| 2.38 | Megawatt arms | `gw-megawatt-arms` | `tech/era2/megawatt_arms.lua` |
| 2.39 | Long-wavelength lasers | `gw-2-micron-laser` | `tech/era2/long_wavelength_laser.lua` |
| 2.40 | Cryogenic silicon test masses | `gw-cryogenic-silicon-test-masses` | `tech/era2/cryogenic_silicon_test_masses.lua` |
| 2.41 | Amorphous silicon coatings | `gw-amorphous-silicon-coatings` | `tech/era2/amorphous_silicon_coatings.lua` |
| 2.42 | Cryogenic suspensions | `gw-cryogenic-suspensions` | `tech/era2/cryogenic_suspensions.lua` |
| 2.43 | Cryogenic sapphire test masses | `gw-cryogenic-sapphire-test-masses` | `tech/era2/cryogenic_sapphire_test_masses.lua` |
| M2.1 | Initial LIGO design | `gw-milestone-initial-ligo` | `tech/era2/milestone_initial_ligo.lua` |
| M2.2 | Beat the Crab spin-down limit | `gw-milestone-crab-limit` | `tech/era2/milestone_crab_limit.lua` |
| M2.3 | GW150914 | `gw-milestone-first-detection` | `tech/era2/milestone_gw150914.lua` |
| M2.4 | GW170814 | `gw-milestone-gw170814` | `tech/era2/milestone_gw170814.lua` |
| M2.5 | GW170817 | `gw-milestone-gw170817` | `tech/era2/milestone_gw170817.lua` |
| M2.6 | The second neutron-star merger | `gw-milestone-gw190425` | `tech/era2/milestone_gw190425.lua` |
| M2.7 | Neutron star and black hole | `gw-milestone-nsbh` | `tech/era2/milestone_nsbh.lua` |
| M2.8 | Mass gaps | `gw-milestone-mass-gap` | `tech/era2/milestone_mass_gap.lua` |
| M2.9 | GW250114 | `gw-milestone-gw250114` | `tech/era2/milestone_gw250114.lua` |
| M2.10 | A+ design | `gw-milestone-aplus` | `tech/era2/milestone_aplus.lua` |
| M2.11 | A# target | `gw-milestone-asharp` | `tech/era2/milestone_asharp.lua` |
| M2.12 | Voyager design | `gw-milestone-voyager` | `tech/era2/milestone_voyager.lua` |
| 3.1 | Third-generation design studies | `gw-third-generation-studies` | `tech/era3/third_generation_studies.lua` |
| 3.2 | Underground siting | `gw-underground-siting` | `tech/era3/underground_siting.lua` |
| 3.3 | The triangle and the null stream | `gw-triangle-null-stream` | `tech/era3/triangle_null_stream.lua` |
| 3.4 | The xylophone | `gw-xylophone` | `tech/era3/xylophone.lua` |
| 3.5 | 40 km beam tube | `gw-cosmic-explorer-vacuum` | `tech/era3/beam_tube_40km.lua` |
| 3.6 | LISA Pathfinder | `gw-lisa-pathfinder` | `tech/era3/lisa_pathfinder.lua` |
| 3.7 | LISA | `gw-lisa` | `tech/era3/lisa.lua` |
| 3.8 | Pulsar timing arrays | `gw-pulsar-timing-arrays` | `tech/era3/pulsar_timing_arrays.lua` |
| 3.9 | Non-evaporable getter coatings | `gw-neg-pumps` | `tech/era3/neg_pumps.lua` |
| 3.10 | Kilometre filter cavity | `gw-km-filter-cavity` | `tech/era3/km_filter_cavity.lua` |
| 3.11 | The speedmeter | `gw-speedmeter` | `tech/era3/speedmeter.lua` |
| M3.1 | Cosmic Explorer target | `gw-milestone-cosmic-explorer` | `tech/era3/milestone_cosmic_explorer.lua` |
| M3.2 | LISA locks | `gw-milestone-lisa` | `tech/era3/milestone_lisa.lua` |
| K.1 | TAMA300 | `gw-tama300` | `tech/kagra/tama300.lua` |
| K.2 | Going underground at Kamioka | `gw-kamioka` | `tech/kagra/kamioka.lua` |
| K.3 | Cryogenic sapphire | `gw-cryogenic-sapphire` | `tech/kagra/cryogenic_sapphire.lua` |
| K.4 | Low-vibration cryocoolers | `gw-cryocoolers` | `tech/kagra/cryocoolers.lua` |
| K.5 | CLIO | `gw-clio` | `tech/kagra/clio.lua` |
| K.6 | From LCGT to KAGRA | `gw-lcgt` | `tech/kagra/lcgt.lua` |
| K.7 | Underground arms | `gw-underground-arms` | `tech/kagra/underground_arms.lua` |
| K.8 | The Type-A suspension | `gw-type-a-suspension` | `tech/kagra/type_a_suspension.lua` |
| K.9 | The cryogenic payload | `gw-cryogenic-payload` | `tech/kagra/cryogenic_payload.lua` |
| K.10 | Cryostats | `gw-cryostats` | `tech/kagra/cryostats.lua` |
| K.11 | iKAGRA | `gw-ikagra` | `tech/kagra/ikagra.lua` |
| K.12 | bKAGRA | `gw-bkagra` | `tech/kagra/bkagra.lua` |
| K.13 | KAGRA's interferometer | `gw-kagra-interferometer` | `tech/kagra/kagra_interferometer.lua` |
| K.14 | Sapphire quality | `gw-sapphire-quality` | `tech/kagra/sapphire_quality.lua` |
| K.15 | Earthquake recovery | `gw-earthquake-recovery` | `tech/kagra/earthquake_recovery.lua` |
| K.16 | KAGRA upgrades | `gw-kagra-upgrades` | `tech/kagra/kagra_upgrades.lua` |
| MK.1 | O3GK | `gw-milestone-o3gk` | `tech/kagra/milestone_o3gk.lua` |
| MK.2 | Intermediate strain data from a cryogenic detector | `gw-milestone-kagra-intermediate` | `tech/kagra/milestone_kagra_intermediate.lua` |

### Where the game departs from this document

- Factorio cannot make one prerequisite or another. `1.8` needs `1.12`, and `1.16` needs `1.14`, which needs `1.13`.
- `2.9a` Titanium sublimation pumps is a game addition beside `2.9`, kept from the tree before 0.3.0 as a pump in strand B.
- `1.3` The Hughes interferometer and `2.28` The initial LIGO science runs are scripted, like milestones. `1.3` completes with the first unit of basic strain data, and `2.28` after 1000 seconds of lock by the force's kilometre detectors, each second standing for an hour of a science run.
- `2.1` unlocks the turbo pumping station as well as the kilometre beam tube, and `2.2` unlocks the kilometre laser and data recorder as well as the chambers. `1.9` unlocks the ion pump.
- `2.23` is three levels in one file, and its first level keeps the name `gw-prestabilised-laser` that saves know. `2.19` needs the second level, and `2.29` and `2.39` the third.
- `K.1` TAMA300 unlocks the kilometre detector's own parts. Its arms may be 15 tiles until `2.1` is researched.
- `K.5` CLIO lets a prototype detector run at 20 K, rather than adding a detector of its own.
- `K.6` makes no new chambers. A KAGRA-type detector is a kilometre detector whose stations stand on tunnel, each with a cryostat and a Type-A tower against it, and its own research applies to it as to a class of its own.
- The cryostat of `K.10` stands against the test-mass chamber rather than replacing it, and holds its cold payload. Below 100 K a test mass needs one.
- `2.40` and `2.43` unlock the cryocooler, and `2.43` the cryostat, so that the LIGO line can run cold without the KAGRA track. `2.40` also unlocks a silicon test mass.
- `3.2` unlocks the tunnel and the drainage pump, which it shares with `K.2`.
- `2.21` puts point absorbers on test masses put into a chamber with no cleanroom against it, and holds the arms to 400 kW. Other optics carry none.
- `3.3` counts three kilometre detectors as a triangle when their main chambers are 10 to 600 tiles apart and no side is more than a quarter longer than another. The detectors keep their right-angled arms.
- `3.4` makes two locked kilometre detectors within 40 tiles of each other a xylophone when one of them is below 200 K.
- Without Space Age, `3.6` and `3.7` launch LISA Pathfinder and LISA's three spacecraft from a rocket silo, and `M3.2` completes once all four are up. Nothing is built on space platforms yet.
- `3.8` is radars: four or more working radars spread over 500 tiles find the background after half an hour, and lab productivity rises by 10%.
- `2.25` sets `rse`, the noise model's switch for signal recycling tuned for resonant sideband extraction, rather than `signal_recycling`.
- `3.11` The speedmeter also needs the base game's utility science pack technology, because it costs utility science.
- `M2.2` completes when a detector with `pulsar` from `2.2` finishes its search of the Crab pulsar, which takes a fixed integrated sensitivity rather than 1000 hours of lock.
- `M2.4` needs one signal heard by three detectors, and `M2.6` needs two binary neutron star detections.
- `M2.8` completes with the first detection that has a component in a mass gap. Detections draw their masses in the game, and a few per cent fall in a gap.
- `MK.1` counts a second of lock with a partner as an hour, as `2.28` does.
- `M3.2` has no condition in the game yet, so it never completes.

## Cutting the tree

The tree has 109 technologies, which at 30 minutes each is 55 hours of research alone.
The KAGRA track is parallel, so a player who builds only one kind of detector researches 16 fewer.
The priorities give the order in which to cut.

| Priority | Era 0 | Era 1 | Era 2 | Era 3 | KAGRA | Total |
| --- | --- | --- | --- | --- | --- | --- |
| Keep | 4 | 22 | 26 | 4 | 10 | 66 |
| Optional | 2 | 7 | 15 | 5 | 5 | 34 |
| Cut first | 3 | 1 | 2 | 2 | 1 | 9 |

Removing every "Cut first" technology leaves 100.
Removing every "Optional" technology as well leaves 66, the smallest tree that still follows the history and keeps all three strands.
The KAGRA track can also go as a unit, which leaves 56 in the smallest tree.
A technology marked "Keep" can list an optional technology among its prerequisites, so cutting an optional technology means deleting it from those lists as well.
Some optional technologies merge into neighbours rather than disappearing.

- `1.18` The Schnupp asymmetry into `2.2` The initial LIGO configuration.
- `1.20` The Mizuno limit into `1.19` Signal recycling.
- `1.21` Squeezed light into `2.26` Squeezed-light injection.
- `K.1` TAMA300 into `K.6` From LCGT to KAGRA.
- `K.10` Cryostats into `K.9` The cryogenic payload.
- `K.11` iKAGRA into `K.12` bKAGRA.
- `1.29` Quantum nondemolition measurement and `1.30` The two-photon formalism into `1.7` Quantum noise of an interferometer.
- `2.13` Monolithic suspensions into `2.14` Quadruple suspensions.
- `2.28` The initial LIGO science runs into `M2.1` Initial LIGO design.
- `2.35` Heavier suspensions into `2.34` 100 kg test masses.

## Open questions

- **Schnupp citation.** Schnupp's 1988 talk is cited throughout the literature by the meeting alone. The tree needs the exact proceedings before quoting it in game.
- **Cosmic Explorer detection count.** Check the horizon study's annual detection figures before writing them into game text.
- **Coating details.** Check Steinlechner et al. 2016 and Vajente et al. 2021 against the white paper's current coating plan for A+.
- **Initial LIGO range.** Confirm the S5 BNS range of 15 Mpc against Abbott et al. 2009 before it appears in game.
- **KAGRA sources.** ICRR's news item of 15 January 2024 confirms the damage to KAGRA's vibration isolation from the Noto earthquake in `K.15`, but not the number of suspensions damaged or when the repairs ended: find a source for both. Check Kuroda et al. 1999, Akutsu et al. 2018, Hirose et al. 2014, Michimura et al. 2020, and Tomaru et al. 2004, which are cited from memory or from secondary listings.
- **KAGRA range target.** `MK.2` asks a KAGRA-type detector for 10 Mpc, which KAGRA has not reached. Decide whether the track should reach tier 2 at all, and find KAGRA's design BNS range to set the ceiling.
- **Era 3 calibration.** Compare the game's Cosmic Explorer and Einstein Telescope curves with pygwinc's `CE1` and `CE2` budgets and the Einstein Telescope design study, and give era 3 detectors parameters of their own.
- **Strain data thresholds.** The 300 Mpc threshold of tier 3 passes `just check-tree`, because intermediate data alone takes 200-tile arms to 344 Mpc, but it needs playtesting.

## References

Detector collaboration papers are listed under their first author as published.

- Aasi, J. et al. (LIGO Scientific Collaboration) 2013, "Enhanced sensitivity of the LIGO gravitational wave detector by using squeezed states of light", Nature Photonics 7, 613.
- Aasi, J. et al. (LIGO Scientific Collaboration) 2015, "Advanced LIGO", Classical and Quantum Gravity 32, 074001, arXiv:1411.4547. In `docs/references/`.
- Abbott, B. P. et al. (LIGO Scientific Collaboration) 2008, "Beating the spin-down limit on gravitational wave emission from the Crab pulsar", Astrophysical Journal Letters 683, L45.
- Abbott, B. P. et al. (LIGO Scientific Collaboration) 2009, "LIGO: the Laser Interferometer Gravitational-Wave Observatory", Reports on Progress in Physics 72, 076901.
- Abbott, B. P. et al. 2016a, "Observation of gravitational waves from a binary black hole merger", Physical Review Letters 116, 061102, arXiv:1602.03837.
- Abbott, B. P. et al. 2017a, "GW170814: a three-detector observation of gravitational waves from a binary black hole coalescence", Physical Review Letters 119, 141101.
- Abbott, B. P. et al. 2017b, "GW170817: observation of gravitational waves from a binary neutron star inspiral", Physical Review Letters 119, 161101.
- Abbott, B. P. et al. 2017c, "Multi-messenger observations of a binary neutron star merger", Astrophysical Journal Letters 848, L12.
- Abbott, B. P. et al. 2017d, "Gravitational waves and gamma-rays from a binary neutron star merger: GW170817 and GRB 170817A", Astrophysical Journal Letters 848, L13.
- Abbott, B. P. et al. 2017e, "A gravitational-wave standard siren measurement of the Hubble constant", Nature 551, 85.
- Abbott, B. P. et al. 2018, "GW170817: measurements of neutron star radii and equation of state", Physical Review Letters 121, 161101.
- Abbott, B. P. et al. 2020a, "GW190425: observation of a compact binary coalescence with total mass ~3.4 solar masses", Astrophysical Journal Letters 892, L3.
- Abbott, R. et al. 2020b, "GW190521: a binary black hole merger with a total mass of 150 solar masses", Physical Review Letters 125, 101102.
- Abbott, R. et al. 2020c, "GW190814: gravitational waves from the coalescence of a 23 solar mass black hole with a 2.6 solar mass compact object", Astrophysical Journal Letters 896, L44.
- Abbott, R. et al. 2021a, "Observation of gravitational waves from two neutron star-black hole coalescences", Astrophysical Journal Letters 915, L5.
- Abbott, R. et al. 2023a, "Population of merging compact binaries inferred using gravitational waves through GWTC-3", Physical Review X 13, 011048.
- Abbott, R. et al. 2024, "Observation of gravitational waves from the coalescence of a 2.5-4.5 solar mass compact object and a neutron star", Astrophysical Journal Letters 970, L34.
- Abramovici, A. et al. 1992, "LIGO: the Laser Interferometer Gravitational-Wave Observatory", Science 256, 325.
- Abramovici, A. et al. 1996, "Improved sensitivity in a gravitational wave interferometer and implications for LIGO", Physics Letters A 218, 157.
- Accadia, T. et al. (Virgo Collaboration) 2012, "Virgo: a laser interferometer to detect gravitational waves", Journal of Instrumentation 7, P03012.
- Acernese, F. et al. (Virgo Collaboration) 2015, "Advanced Virgo: a second-generation interferometric gravitational wave detector", Classical and Quantum Gravity 32, 024001.
- Acernese, F. et al. (Virgo Collaboration) 2019, "Increasing the astrophysical reach of the Advanced Virgo detector via the application of squeezed vacuum states of light", Physical Review Letters 123, 231108.
- Adhikari, R. X. et al. 2020, "A cryogenic silicon interferometer for gravitational-wave detection", Classical and Quantum Gravity 37, 165003.
- Agazie, G. et al. (NANOGrav) 2023, "The NANOGrav 15 yr data set: evidence for a gravitational-wave background", Astrophysical Journal Letters 951, L8.
- Akutsu, T. et al. (KAGRA Collaboration) 2018, "Construction of KAGRA: an underground gravitational-wave observatory", Progress of Theoretical and Experimental Physics 2018, 013F01.
- Akutsu, T. et al. (KAGRA Collaboration) 2019a, "KAGRA: 2.5 generation interferometric gravitational wave detector", Nature Astronomy 3, 35.
- Akutsu, T. et al. (KAGRA Collaboration) 2019b, "First cryogenic test operation of underground km-scale gravitational-wave observatory KAGRA", Classical and Quantum Gravity 36, 165008, arXiv:1901.03569.
- Akutsu, T. et al. (KAGRA Collaboration) 2021, "Overview of KAGRA: detector design and construction history", Progress of Theoretical and Experimental Physics 2021, 05A101.
- Allen, B. et al. 2012, "FINDCHIRP: an algorithm for detection of gravitational waves from inspiraling compact binaries", Physical Review D 85, 122006.
- Amaro-Seoane, P. et al. 2017, "Laser Interferometer Space Antenna", arXiv:1702.00786.
- Ando, M. et al. 2001, "Stable operation of a 300-m laser interferometer with sufficient sensitivity to detect gravitational-wave events within our galaxy", Physical Review Letters 86, 3950.
- Armano, M. et al. 2016, "Sub-femto-g free fall for space-borne gravitational wave detectors: LISA Pathfinder results", Physical Review Letters 116, 231101.
- Aso, Y. et al. 2013, "Interferometer design of the KAGRA gravitational wave detector", Physical Review D 88, 043007.
- Astone, P. et al. 1993, "Long-term operation of the Rome 'Explorer' cryogenic gravitational wave detector", Physical Review D 47, 362.
- Astone, P. et al. 2003, "Methods and results of the IGEC search for burst gravitational waves in the years 1997-2000", Physical Review D 68, 022001.
- Aston, S. M. et al. 2012, "Update on quadruple suspension design for Advanced LIGO", Classical and Quantum Gravity 29, 235004. In `docs/references/`.
- Baker, J. G. et al. 2006, "Gravitational-wave extraction from an inspiraling configuration of merging black holes", Physical Review Letters 96, 111102.
- Billing, H. et al. 1979, "An argon laser interferometer for the detection of gravitational radiation", Journal of Physics E 12, 1043.
- Biscans, S. et al. 2019, "Suppressing parametric instabilities in LIGO using low-noise acoustic mode dampers", Physical Review D 100, 122003.
- Black, E. D. 2001, "An introduction to Pound-Drever-Hall laser frequency stabilization", American Journal of Physics 69, 79.
- Bondi, H. 1957, "Plane gravitational waves in general relativity", Nature 179, 1072.
- Bondi, H., Pirani, F. A. E. & Robinson, I. 1959, "Gravitational waves in general relativity III. Exact plane waves", Proceedings of the Royal Society A 251, 519.
- Braccini, S. et al. 2005, "Measurement of the seismic attenuation performance of the VIRGO Superattenuator", Astroparticle Physics 23, 557.
- Bradaschia, C. et al. 1990, "The VIRGO Project: a wide band antenna for gravitational wave detection", Nuclear Instruments and Methods A 289, 518.
- Braginsky, V. B., Vorontsov, Yu. I. & Thorne, K. S. 1980, "Quantum nondemolition measurements", Science 209, 547.
- Braginsky, V. B. & Khalili, F. Ya. 1990, "Gravitational wave antenna with QND speed meter", Physics Letters A 147, 251.
- Braginsky, V. B., Strigin, S. E. & Vyatchanin, S. P. 2001, "Parametric oscillatory instability in Fabry-Perot interferometer", Physics Letters A 287, 331.
- Brooks, A. F. et al. 2021, "Point absorbers in Advanced LIGO", Applied Optics 60, 4047.
- Buonanno, A., Chen, Y. & Mavalvala, N. 2003, "Quantum noise in laser-interferometer gravitational-wave detectors with a heterodyne readout scheme", Physical Review D 67, 122005.
- Callen, H. B. & Welton, T. A. 1951, "Irreversibility and generalized noise", Physical Review 83, 34.
- Campanelli, M. et al. 2006, "Accurate evolutions of orbiting black-hole binaries without excision", Physical Review Letters 96, 111101.
- Caves, C. M. 1980, "Quantum-mechanical radiation-pressure fluctuations in an interferometer", Physical Review Letters 45, 75.
- Caves, C. M. 1981, "Quantum-mechanical noise in an interferometer", Physical Review D 23, 1693.
- Caves, C. M. 1985, "Defense of the standard quantum limit for free-mass position", Physical Review Letters 54, 2465.
- Caves, C. M. & Schumaker, B. L. 1985, "New formalism for two-photon quantum optics. I. Quadrature phases and squeezed states", Physical Review A 31, 3068.
- Caves, C. M., Thorne, K. S., Drever, R. W. P., Sandberg, V. D. & Zimmermann, M. 1980, "On the measurement of a weak classical force coupled to a quantum-mechanical oscillator. I. Issues of principle", Reviews of Modern Physics 52, 341.
- Cole, G. D. et al. 2013, "Tenfold reduction of Brownian noise in high-reflectivity optical coatings", Nature Photonics 7, 644.
- Collins, H. 2004, Gravity's Shadow: The Search for Gravitational Waves, University of Chicago Press.
- Cumming, A. V. et al. 2012, "Design and development of the advanced LIGO monolithic fused silica suspension", Classical and Quantum Gravity 29, 035003.
- Cutler, C. & Flanagan, E. E. 1994, "Gravitational waves from merging compact binaries: how accurately can one extract the binary's parameters from the inspiral waveform?", Physical Review D 49, 2658.
- DeWitt, C. M. & Rickles, D. (editors) 2011, The Role of Gravitation in Physics: Report from the 1957 Chapel Hill Conference, Edition Open Access.
- Drever, R. W. P. 1983, "Interferometric detectors for gravitational radiation", in Gravitational Radiation, Les Houches 1982, edited by N. Deruelle and T. Piran, North-Holland, 321.
- Drever, R. W. P. et al. 1983, "Laser phase and frequency stabilization using an optical resonator", Applied Physics B 31, 97.
- Driggers, J. C., Harms, J. & Adhikari, R. X. 2012, "Subtraction of Newtonian noise using optimized sensor arrays", Physical Review D 86, 102001.
- Eddington, A. S. 1922, "The propagation of gravitational waves", Proceedings of the Royal Society A 102, 268.
- Einstein, A. 1915a, "Erklarung der Perihelbewegung des Merkur aus der allgemeinen Relativitatstheorie", Sitzungsberichte der Preussischen Akademie der Wissenschaften, 831.
- Einstein, A. 1915b, "Die Feldgleichungen der Gravitation", Sitzungsberichte der Preussischen Akademie der Wissenschaften, 844.
- Einstein, A. 1916, "Naherungsweise Integration der Feldgleichungen der Gravitation", Sitzungsberichte der Preussischen Akademie der Wissenschaften, 688.
- Einstein, A. 1918, "Uber Gravitationswellen", Sitzungsberichte der Preussischen Akademie der Wissenschaften, 154.
- Einstein, A. & Rosen, N. 1937, "On gravitational waves", Journal of the Franklin Institute 223, 43.
- Evans, M. et al. 2015, "Observation of parametric instability in Advanced LIGO", Physical Review Letters 114, 161102.
- Evans, M. et al. 2021, "A horizon study for Cosmic Explorer: science, observatories, and community", arXiv:2109.09882.
- Forward, R. L. 1978, "Wideband laser-interferometer gravitational-radiation experiment", Physical Review D 17, 379.
- Frede, M. et al. 2007, "Fundamental mode, single-frequency laser amplifier for gravitational wave detectors", Optics Express 15, 459.
- Freise, A. et al. 2009, "Triple Michelson interferometer for a third-generation gravitational wave detector", Classical and Quantum Gravity 26, 085012.
- Fricke, T. T. et al. 2012, "DC readout experiment in Enhanced LIGO", Classical and Quantum Gravity 29, 065005, arXiv:1110.2815.
- Fritschel, P., Evans, M. & Frolov, V. 2014, "Balanced homodyne readout for quantum limited gravitational wave detectors", Optics Express 22, 4224.
- Ganapathy, D. et al. 2023, "Broadband quantum enhancement of the LIGO detectors with frequency-dependent squeezing", Physical Review X 13, 041021.
- Garwin, R. L. & Levine, J. L. 1973, "Single gravity-wave detector results contrasted with previous coincidence detections", Physical Review Letters 31, 176.
- Gertsenshtein, M. E. & Pustovoit, V. I. 1962, "On the detection of low frequency gravitational waves", Zhurnal Eksperimental'noi i Teoreticheskoi Fiziki 43, 605, translated in Soviet Physics JETP 16, 433 (1963).
- Giaime, J. et al. 1996, "A passive vibration isolation stack for LIGO: design, modeling, and testing", Review of Scientific Instruments 67, 208.
- Harms, J. 2019, "Terrestrial gravity fluctuations", Living Reviews in Relativity 22, 6.
- Harry, G. M. et al. 2002, "Thermal noise in interferometric gravitational wave detectors due to dielectric optical coatings", Classical and Quantum Gravity 19, 897.
- Harry, G. M. et al. 2007, "Titania-doped tantala/silica coatings for gravitational-wave detection", Classical and Quantum Gravity 24, 405.
- Heinzel, G. et al. 1998, "Experimental demonstration of a suspended dual recycling interferometer for gravitational wave detection", Physical Review Letters 81, 5493.
- Hellings, R. W. & Downs, G. S. 1983, "Upper limits on the isotropic gravitational radiation background from pulsar timing analysis", Astrophysical Journal Letters 265, L39.
- Herriott, D., Kogelnik, H. & Kompfner, R. 1964, "Off-axis paths in spherical mirror interferometers", Applied Optics 3, 523.
- Hild, S. et al. 2009, "DC-readout of a signal-recycled gravitational wave detector", Classical and Quantum Gravity 26, 055012, arXiv:0811.3242.
- Hild, S. et al. 2010, "A xylophone configuration for a third-generation gravitational wave detector", Classical and Quantum Gravity 27, 015003.
- Hild, S. et al. 2011, "Sensitivity studies for third-generation gravitational wave observatories", Classical and Quantum Gravity 28, 094013.
- Hughes, S. A. & Thorne, K. S. 1998, "Seismic gravity-gradient noise in interferometric gravitational-wave detectors", Physical Review D 58, 122002.
- ICRR 2024, "Impact of the January 1, 2024 Noto Peninsula Earthquake on KAGRA", KAGRA news, Institute for Cosmic Ray Research, University of Tokyo, 15 January 2024, https://gwcenter.icrr.u-tokyo.ac.jp/en/archives/1942.
- Hirose, E. et al. 2014, "Sapphire mirror for the KAGRA gravitational wave detector", Physical Review D 89, 062003.
- Hulse, R. A. & Taylor, J. H. 1975, "Discovery of a pulsar in a binary system", Astrophysical Journal 195, L51.
- Kane, T. J. & Byer, R. L. 1985, "Monolithic, unidirectional single-mode Nd:YAG ring laser", Optics Letters 10, 65.
- KAGRA Collaboration 2022, "Performance of the KAGRA detector during the first joint observation with GEO 600 (O3GK)", arXiv:2203.07011.
- Karki, S. et al. 2016, "The Advanced LIGO photon calibrators", Review of Scientific Instruments 87, 114503.
- Kennefick, D. 2005, "Einstein versus the Physical Review", Physics Today 58 (9), 43.
- Kennefick, D. 2007, Traveling at the Speed of Thought: Einstein and the Quest for Gravitational Waves, Princeton University Press.
- Kimble, H. J. et al. 2001, "Conversion of conventional gravitational-wave interferometers into quantum nondemolition interferometers by modifying their input and/or output optics", Physical Review D 65, 022002.
- Kuroda, K. et al. 1999, "Large-scale cryogenic gravitational wave telescope", International Journal of Modern Physics D 8, 557.
- Kwee, P. et al. 2012, "Stabilized high-power laser system for the gravitational wave detector advanced LIGO", Optics Express 20, 10617.
- Lawrence, R. et al. 2002, "Adaptive thermal compensation of test masses in advanced LIGO", Classical and Quantum Gravity 19, 1803.
- Levin, Yu. 1998, "Internal thermal noise in the LIGO test masses: a direct approach", Physical Review D 57, 659.
- Levine, J. L. & Garwin, R. L. 1974, "New negative result for gravitational wave detection, and comparison with reported detection", Physical Review Letters 33, 794.
- LIGO Scientific Collaboration 2011, "A gravitational wave observatory operating beyond the quantum shot-noise limit", Nature Physics 7, 962.
- LIGO Scientific Collaboration 2024, "LSC Instrument Science White Paper", LIGO-T2300411. In `docs/references/`. Cited in entries as LSC 2024.
- LIGO, Virgo & KAGRA Collaborations 2025, "GW250114: testing Hawking's area law and the Kerr nature of black holes", Physical Review Letters 135, doi:10.1103/kw5g-d732.
- Linsay, P., Saulson, P. & Weiss, R. 1983, "A study of a long baseline gravitational wave antenna system", report to the National Science Foundation.
- Maggiore, M. et al. 2020, "Science case for the Einstein Telescope", Journal of Cosmology and Astroparticle Physics 2020 (03), 050.
- Matichard, F. et al. 2015, "Seismic isolation of Advanced LIGO: review of strategy, instrumentation and performance", Classical and Quantum Gravity 32, 185003.
- McCuller, L. et al. 2020, "Frequency-dependent squeezing for Advanced LIGO", Physical Review Letters 124, 171102.
- McKenzie, K. et al. 2004, "Squeezing in the audio gravitational-wave detection band", Physical Review Letters 93, 161105.
- Meegan, C. et al. 2009, "The Fermi Gamma-ray Burst Monitor", Astrophysical Journal 702, 791.
- Meers, B. J. 1988, "Recycling in laser-interferometric gravitational-wave detectors", Physical Review D 38, 2317.
- Michimura, Y. et al. 2020, "Prospects for improving the sensitivity of the cryogenic gravitational wave detector KAGRA", Physical Review D 102, 022008.
- Mizuno, J. et al. 1993, "Resonant sideband extraction: a new configuration for interferometric gravitational wave detectors", Physics Letters A 175, 273.
- Mizuno, J. 1995, "Comparison of optical configurations for laser-interferometric gravitational-wave detectors", PhD thesis, Universitat Hannover, Max-Planck-Institut fur Quantenoptik report MPQ 203.
- Moss, G. E., Miller, L. R. & Forward, R. L. 1971, "Photon-noise-limited laser transducer for gravitational antenna", Applied Optics 10, 2495.
- Niebauer, T. M. et al. 1991, "Nonstationary shot noise and its effect on the sensitivity of interferometers", Physical Review A 43, 5022.
- Oelker, E. et al. 2016, "Audio-band frequency-dependent squeezing for gravitational-wave detectors", Physical Review Letters 116, 041102.
- Pirani, F. A. E. 1957, "Invariant formulation of gravitational radiation theory", Physical Review 105, 1089.
- Plissi, M. V. et al. 2000, "GEO 600 triple pendulum suspension system: seismic isolation and control", Review of Scientific Instruments 71, 2539.
- Pound, R. V. 1946, "Electronic frequency stabilization of microwave oscillators", Review of Scientific Instruments 17, 490.
- Pretorius, F. 2005, "Evolution of binary black-hole spacetimes", Physical Review Letters 95, 121101.
- Punturo, M. et al. 2010, "The Einstein Telescope: a third-generation gravitational wave observatory", Classical and Quantum Gravity 27, 194002.
- Purdue, P. & Chen, Y. 2002, "Practical speed meter designs for quantum nondemolition gravitational-wave interferometers", Physical Review D 66, 122004.
- Reitze, D. et al. 2019, "Cosmic Explorer: the U.S. contribution to gravitational-wave astronomy beyond LIGO", Bulletin of the American Astronomical Society 51 (7), 35.
- Rempe, G., Thompson, R. J., Kimble, H. J. & Lalezari, R. 1992, "Measurement of ultralow losses in an optical interferometer", Optics Letters 17, 363.
- Rudiger, A. et al. 1981, "A mode selector to suppress fluctuations in laser beam geometry", Optica Acta 28, 641.
- Saulson, P. R. 1984, "Terrestrial gravitational noise on a gravitational wave antenna", Physical Review D 30, 732.
- Saulson, P. R. 1990, "Thermal noise in mechanical experiments", Physical Review D 42, 2437.
- Schnupp, L. 1988, talk at the European Collaboration Meeting on Interferometric Detection of Gravitational Waves, Sorrento. Proceedings not yet located.
- Schumaker, B. L. & Caves, C. M. 1985, "New formalism for two-photon quantum optics. II. Mathematical foundation and compact notation", Physical Review A 31, 3093.
- Schutz, B. F. 1986, "Determining the Hubble constant from gravitational wave observations", Nature 323, 310.
- Schwarzschild, K. 1916, "Uber das Gravitationsfeld eines Massenpunktes nach der Einsteinschen Theorie", Sitzungsberichte der Preussischen Akademie der Wissenschaften, 189. English translation at arXiv:physics/9905030.
- Shoemaker, D. et al. 1988, "Noise behavior of the Garching 30-meter prototype gravitational-wave detector", Physical Review D 38, 423.
- Slusher, R. E. et al. 1985, "Observation of squeezed states generated by four-wave mixing in an optical cavity", Physical Review Letters 55, 2409.
- Somiya, K. 2012, "Detector configuration of KAGRA, the Japanese cryogenic gravitational-wave detector", Classical and Quantum Gravity 29, 124007.
- Steinlechner, J. et al. 2016, "Silicon-based optical mirror coatings for ultrahigh precision metrology and sensing", Physical Review D 93, 062005.
- Strain, K. A. & Meers, B. J. 1991, "Experimental demonstration of dual recycling for interferometric gravitational-wave detectors", Physical Review Letters 66, 1391.
- Taylor, J. H., Fowler, L. A. & McCulloch, P. M. 1979, "Measurements of general relativistic effects in the binary pulsar PSR1913+16", Nature 277, 437.
- Taylor, J. H. & Weisberg, J. M. 1982, "A new test of general relativity: gravitational radiation and the binary pulsar PSR 1913+16", Astrophysical Journal 253, 908.
- Tomaru, T. et al. 2004, "Vibration analysis of cryocoolers", Cryogenics 44 (5).
- Tse, M. et al. 2019, "Quantum-enhanced Advanced LIGO detectors in the era of gravitational-wave astronomy", Physical Review Letters 123, 231107.
- Uchiyama, T. et al. 1999, "Mechanical quality factor of a cryogenic sapphire test mass for gravitational wave detectors", Physics Letters A 261, 5.
- Uchiyama, T. et al. 2012, "Reduction of thermal fluctuations in a cryogenic laser interferometric gravitational wave detector", Physical Review Letters 108, 141101.
- Ushiba, T. et al. 2021, "Cryogenic suspension design for a kilometer-scale gravitational-wave detector", Classical and Quantum Gravity 38, 085013, arXiv:2010.01889.
- Vahlbruch, H. et al. 2006, "Coherent control of vacuum squeezing in the gravitational-wave detection band", Physical Review Letters 97, 011101.
- Vahlbruch, H. et al. 2016, "Detection of 15 dB squeezed states of light and their application for the absolute calibration of photoelectric quantum efficiency", Physical Review Letters 117, 110801.
- Vajente, G. et al. 2021, "Low mechanical loss TiO2:GeO2 coatings for reduced thermal noise in gravitational wave interferometers", Physical Review Letters 127, 071101.
- Vogt, R. E. et al. 1989, "A Laser Interferometer Gravitational-Wave Observatory (LIGO)", proposal to the National Science Foundation, LIGO-M890001. In `docs/references/`.
- Weber, J. 1960, "Detection and generation of gravitational waves", Physical Review 117, 306.
- Weber, J. 1966, "Observation of the thermal fluctuations of a gravitational-wave detector", Physical Review Letters 17, 1228.
- Weber, J. 1969, "Evidence for discovery of gravitational radiation", Physical Review Letters 22, 1320.
- Weiss, R. 1972, "Electromagnetically coupled broadband gravitational antenna", MIT Research Laboratory of Electronics Quarterly Progress Report 105, 54, LIGO-P720002. In `docs/paper/`.
- Willke, B. et al. 2002, "The GEO 600 gravitational wave detector", Classical and Quantum Gravity 19, 1377.
- Wu, L.-A., Kimble, H. J., Hall, J. L. & Wu, H. 1986, "Generation of squeezed states by parametric down conversion", Physical Review Letters 57, 2520.
- Yuen, H. P. 1983, "Contractive states and the standard quantum limit for monitoring free-mass positions", Physical Review Letters 51, 719.
- Zhao, Y. et al. 2020, "Frequency-dependent squeezed vacuum source for broadband quantum noise reduction in advanced gravitational-wave detectors", Physical Review Letters 124, 171101.
