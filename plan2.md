# Project GWIFO: Modding a Gravitational Wave Detector into Factorio

In 1918, Einstein formulated the general theory of relativity, a revolutionary
insight into how our universe is goeverned by a set of laws derived from purely
from the geometry of space-time. This highly successful theory explain the 
perihelion of mercury, a long standing open question in physics, and brought a
resolution to the question of action at a distance. The theory predicts that
Systems such as inspiralling binaries of black holes and neutron stars
produce gravitational waves. The detection of gravitational waves is essential for developing our understanding of the Universe.

But these waves have remained illusive for decades.

Gravitational waves interact weakly with matter, but kilometre-scale
interferometers can be used to directly measure the strain induced in
space-time by gravitational waves.

You must 

Depending on the first tech, we set up the "factorio" intro.

# Philosophy of the Mod

Through scienctific accuracy flows enjoyment.

We believe that this mod should track the historical development of gravitational
wave detectors as close as possible, starting from the original Weiss paper and
ending at the 3rd generation detectors. All technologies and manufacturing must
bear resemblence to a real component in a gravitational wave detector.

However, these instruments are massively complex, so certain aspects of the system
will be simplified to make it easy to actually build the interferometer for
someone who does not know much about the real detectors. For example, the real
advanced LIGO detectors have twelve HAM chambers whereas in this mod, the 
player will only need to make three since that conveys the basic principle that 
an interferometer is L-shaped.

All actions taken by the player must be learnable through only the mod. We would
expect that the player is at least genrally interested in science, but they shouln't
need a physics degree to play the mod and enjoy themselves.

# The main mechanics of the mod.

- Strain data improves science labs

# Eras

There should be three eras: prototype, first detections era and the third
generation. During each era, you work on a tech tree advancements. We will cover
from early 70's (Weiss, Hulse+Taylor).

Each era is visually distinct. 

factorio 1.0
- Prototypes should be easy to build, but teaches the concepts of the mod. They
  should look visually different. Completeing this means the tech tree is revealed.
- km scale should be an engineering challenge - you need a big factory, a lot of
  resource + energy. The the vacuum system should be hard to run.
factorio 2.0
- The third generation. We don't know what these will detect either but we can
  put in some best estimates. LISA? we don't know what that will detect. 

The beam splitter stations for each era produce strain data.
- use that for the science etc.

In era 2,
The sensitivity curves are used along with simulated signals. Get a poisson
distribution of event times, and when you discover certain signals, this unlocks
certain parts of the tech tree and rewards etc.

Each era should have 10 ish techs.

# The Strain Data

The strain data must be three tiers of strain data, mapping on to the 

The strain data must go to the factorio lab.

The strain data must be connected to base-game tech.

The detector's strain sensitivity should what determines the tier of strain data,
It should not be determined from the point in the tech tree which the detector can
be built from directly.

The real strain data is kept on magnetic tape for long term storage.

# The noise curves.

The thing that an interferometer measures is the phase of light. That is in the length-domain. The signal is encoded as spacetime strain, and that strain
is (Delta L)/ L, and so the senstivity to a gravitational wave is mostly 
dominated by the L which is the lenght of the arms.

# The end game detections

In 2nd era, you can detect these:

GW150914 - the first GW signal.

GW170817 - is BNS. Multi-messenger astronomy is important here, so you must
also launch a gamma ray detector into space or something. But this discovery
conclusively proves gravity travels at the speed of light. You learn Hubble
constant etc. It is the most observed astronomical event of all time by miles.

In 3rd era, you just detect loads of signal and it's just for fun now.


# The Tech Tree.

The first technology should be Einstein's GR.

The tech tree should follow broadly 3 strands:
- mirror and coating technologies.
- seismic, suspension, and vacuum technologies.
- Interferometer, laser and quantum techonlogies

Major milestones should be:
- laser wavelenght.
- Mirror materials and interferometer parts upgrades and improvements.
- interferometer topologies and signal read out techniques.

The tolopolgies should be
- delay lines
- fabry perot
- power recycling
- singal recycling
- filter cavity

Read out techniques
- heterodyne
- pound drever hall cavity locking
- DC readout (subtle sqrt 2 in quantum noise)
- Schnupp asymmetry
- Mizuno limit
- homodyne + squeezing


The tech tree should have oclusion. By the end of the prototype era, you should
have revealed era 2, by the end of era 2 you should see all of era 3. 

The first era should be entirely hidden by GR. Discovering this should trigger
the chapel hill conference and the ability to make Weber bars. once you get
strain data out of a weber bar, you should reveal weiss interferometers and
begin era 1 prototypes.


# The Detector Array

- Each detector should be named. It is a facility in it's own right.
- Each detector should detect the same signals. We must sample the real models
  of how these systems are distributed in the universe and check if the array
  measures them
- Each detector working together in a "passive" way - KISS. A multiple detector
  bonus which scales with some diminishing returns so the player makes at least
  2, past 10 is pointless. This is checked live. The detectors must be locked,
  their sensitivites etc. A bonus for how spread out they are. The bonus can
  be explained in the metrics page.

# The Metrics pages

- The instruments own metrics are interesting.
- Lock over time.
- The Binary neutron star range is the most interesting parameter in science.
  A major field of interest is the equation of state of the nuetron star. It is
  the confluence of atomic physics, quantum physics, electrodynamics,
  thermodynamics, astro physics, cosmology. The lab of the universe.

- We should avoid speculating about unknown things like dark matter.

# Era one



Everything is 1x1.

Vacuum system is easy to build + quick to pump down.
They should look like it's assembled mostly by hand, cables everywhere. stuff
wrapped in tinfoil. 

The era 1 vacuum tubes can't extend more than 4 or so tiles. It should start
not working very well once it's longer.

Their strain data can only unlock more science.

1st era detector data box should be the srs785

# Reading

Nice article on history of the field: https://www.americanscientist.org/article/the-secret-history-of-gravitational-waves

- https://arxiv.org/pdf/physics/9905030
- https://arxiv.org/pdf/1602.04040


# How it works

Aim for 50hs 
formula = 30 mins per tech

# Next steps:

- build the tech tree + occulsion mechanism. Joe