# Changelog

## Unreleased

_If you are upgrading: please see [UPGRADING.md]._

### Bug fixes

* Convert between UTC and Terrestrial Time with the leap seconds, TT - UTC =
  32.184 s + TAI - UTC. `Instant.from_time` and `Instant.from_utc_julian_date`
  added ΔT = TT - UT1 instead, taking the UTC input for UT1, and
  `Instant#to_time`, `#to_datetime` and `#to_date` subtracted it back. TT was
  off by UT1 - UTC, up to 0.9 s, and instants built from Terrestrial Time gave
  sidereal time and polar motion a UT1 time in place of UTC. Against IMCCE,
  topocentric ranges of the planets were off by up to 24 km and are now within
  1.5 km, and the topocentric Moon goes from 758 to 480 mas at most. Before
  1961, when UTC did not run yet, ΔT is still used ([#333])
* `Instant#utc_offset` returns TT - UTC, as documented, instead of ΔT ([#333])
* Apply the Sun's gravitational light deflection to apparent positions of
  solar system bodies and of deep-sky objects given an ephemeris. `Deflection`
  existed but was never called, so apparent places were off by up to 1.6″ near
  solar conjunction compared with IMCCE. Mars on 2026-01-01, 2.3° from the Sun,
  goes from 122 mas to 0.3 mas off. The Sun and the Moon are not deflected
  ([#334])
* Fade the deflection to zero for a target hidden behind the solar disk,
  where the formula grows without bound, and return the position unchanged
  instead of raising `TypeError` for a target in line with the Sun ([#334])
* Find greatest elongations where the elongation stops growing instead of
  at its sampled maximum, which is too flat to locate. Their instants moved by
  up to 17 s with the search range and no longer depend on it, and the search
  is about 30% faster ([#349])
* Find the Moon's apoapsides and periapsides where its radial velocity is
  zero instead of at the sampled extremum of its distance. Their instants
  moved by up to 0.7 s with the search range, no longer depend on it and match
  IMCCE to the tenth of a second, and the search is about 23% faster ([#350])
* Find the culminations of a body whose hour angle runs faster than the
  sidereal rate, such as a retrograde planet, up to the end of the search
  window. One in its last minutes was missed ([#350])
* Find the risings and settings of `LocalSky` on the altitude crossing
  search instead of `RiseTransitSetCalculator`. Near the polar circles, the
  Moon that dips below the horizon for a few minutes, or rises from a lower
  culmination just below it, lost these events, and a culmination below the
  horizon could be taken for one. Over 2025 at 68°N, 19 Moon risings were
  missed and 9 spurious ones returned, and `on`, `between` and `from` could
  disagree. Risings and settings now match IMCCE's altitudes and are the same
  whichever way they are read. A pass that dips ends with that setting and the
  next one starts with that rising. The deprecated `RiseTransitSetCalculator`
  keeps its behaviour ([#351])
* Limbs in altitude crossings use the semidiameter seen by the observer
  instead of from the centre of the Earth, which moves the Moon's limb by up
  to 0.14″ ([#351])
* Build topocentric positions from the astrometric position instead of
  subtracting the observer from the apparent one. Aberration now includes the
  observer's velocity from the Earth's rotation, up to 0.32″, and the
  observer's position is taken before aberration, with the change in light
  time it brings. Against IMCCE, the topocentric Moon goes from 0.43″ and
  600 m off to 0.04″ and 17 m, the right ascensions and declinations of the
  planets agree to a few milliarcseconds, and the Moon no longer rises and
  sets 0.1 to 0.3 s early. Deep-sky objects without an ephemeris and
  `HorizontalTransformation` get the diurnal aberration too ([#353])
* The velocity of a deep-sky object with proper motion, parallax and radial
  velocity was the Earth's velocity minus the star's, the reverse of Solar
  System bodies, and the velocity of one with only coordinates ignored the
  Earth's motion. Their astrometric, apparent and topocentric velocities, and
  `StellarPropagation#velocity_vector` with an Earth frame, now are the
  object's velocity minus the Earth's. Positions do not change ([#354])
* `AngularVelocity#milliarcseconds_per_year` went through `Angle`, whose
  normalisation loses precision on tiny negative values and wraps values
  beyond a full turn, so a proper motion of -188.94 mas/yr came back as
  -190.78 mas/yr. Stars with a negative proper motion were propagated with
  that error, by up to 0.03″ over a few decades for Aldebaran and Arcturus
  ([#355])
* The space velocity of a star now applies the relativistic terms of ERFA's
  `starpv` (Stumpff, 1985), and agrees with it to 1 mm/s. Its radial part
  changes by v²/2c, 6 m/s for Aldebaran. Like `starpv`, a parallax below
  1e-7″ is taken as 1e-7″, so a zero or negative parallax no longer gives an
  infinite distance or a star on the opposite side of the sky, and a velocity
  faster than half the speed of light is set to zero ([#355])
* `Angle.from_radians` normalised negative angles with `Float#remainder`,
  which rounds to the precision of 2π and could move any negative angle by up
  to 8.9e-16 rad. `Angle.from_radians(-7.68e-16)` returned -8.88e-16 rad and
  `Angle.from_degree_arcseconds(-0.005)` gave -5.0000000147 mas. Angles inside
  a full turn now stay exact and larger ones are reduced exactly, which also
  makes `Angle.from_radians` about twice as fast ([#356])
* Propagate stars with the light-time term of ERFA's `starpm`, which moves
  the star from where it was seen at the catalogue epoch to where it is seen
  at the target instant instead of moving its geometric position. In 2040,
  positions move by 1.6 mas for Arcturus and 0.15″ for Barnard's star, and
  they now agree with `starpm` to better than a microarcsecond. Propagation
  is about 1 µs slower ([#357])
* Place the observer in the celestial frame with the transpose of the polar
  motion matrix. `Observer#earth_fixed_rotation_matrix_for` multiplied the
  Earth rotation by ERFA's `pom00` matrix, which goes from the terrestrial
  intermediate frame to the ITRS, instead of its transpose, so polar motion
  was applied backwards and the observer was off by twice the polar motion,
  about 20 m in 2025. Its GCRS position now agrees with ERFA to 0.1 m. In 2025
  the topocentric Moon moves by about 12 mas, the Sun and the planets by less
  than 0.2 mas, and a satellite 500 km overhead seen through
  `Teme#observed_by` by about 9″ ([#358])
* `Angle#str(:dms)` and `Angle#str(:hms)` truncated the seconds to the
  precision instead of rounding them, so 35.18939999…″ printed as 35.1893″.
  They are now rounded, and a rounding to 60 carries into the minutes and
  the degrees or hours ([#359])
* `Ephem.load` closes the kernel when it rejects its type ([#360])
* The `Ephem::OutOfRangeError` that event searches raise gives
  `out_of_range_times` as an Array, like the errors ephem raises from 0.6
  ([#360])
* Include Saturn's rings in its magnitude, with the formula of Mallama and
  Hilton for phase angles below 6.5° and the tilt of the rings seen from the
  Earth and from the Sun. Saturn was given for its globe alone, up to 0.8 too
  faint with the rings open, as in 2032, and up to 0.14 too bright with them
  nearly edge-on, as in 2025. It now matches Opale within its rounding to
  0.01. Beyond 6.5°, out of reach from the Earth, the globe's constant is
  -8.94 instead of -8.888 ([#373])
* Fix the third-order phase coefficient of Mercury's magnitude, 3.3644e-5
  instead of 3.3634e-5, which made Mercury too bright by 0.01 at a phase
  angle of 100° and 0.03 at 145°. It now matches IMCCE ([#373])
* `Instant.from_time` and `Coordinates::Equatorial#compute_hour_angle`, and
  so `#to_horizontal`, leave the Time they are given in its own UTC offset
  instead of converting it to UTC in place, and accept a frozen Time instead
  of raising `FrozenError` ([#374])
* With the cache enabled, geometric positions and the positions of
  `RiseTransitSetCalculator` are cached per ephemeris. They were shared by
  every ephemeris at the same instant, so a second kernel loaded in the same
  process returned the first one's positions, up to 22 km apart for Mars
  between DE440s and INPOP19a, and a kernel that did not cover the instant
  returned another kernel's position instead of raising
  `Ephem::OutOfRangeError` ([#377])
* With the cache enabled, a geometric position read from the cache carries
  the instant it was asked for, not the instant of the call that filled the
  cache. Two frames asked for at the same instant could otherwise be refused
  by `#separation_from` as being at different instants ([#377])
* The cache of `RiseTransitSetCalculator` follows the `:rise_transit_set`
  precision, which had no effect, and its default is now 9 instead of 5, the
  precision it was actually used with. It keys deep-sky objects on the object
  instead of its `to_s`, a memory address that could be reused by another
  object after garbage collection, and computes positions at the rounded
  instant whether the cache is enabled or not ([#377])
* `AltitudeCrossingCalculator` and `RiseTransitSetCalculator` raise
  `IncompatibleArgumentsError` for Earth, on which the observer stands. The
  crossing search never returned, and the rise, transit and set times were
  those of the geocentre, about 90° below the horizon ([#382])
* `between` and `on` of event series raise `Ephem::OutOfRangeError` naming
  the dates when the ephemeris covers no part of the range, and search only
  the part it covers otherwise. Moon phases, eclipses, seasons and risings
  returned an empty list for a range outside the ephemeris, while
  oppositions and twilights raised, and twilights raised for a range only
  partly covered. `sky.seasons.in(year)` still gives `nil` for the seasons
  outside the ephemeris ([#386])
* Read the ephemeris at TDB, the time argument it expects, instead of TT, with
  the Julian date split in two Floats, and subtract the light time from that
  TDB instead of rounding the retarded instant to a single Float. TDB differs
  from TT by up to 1.7 ms and a Float Julian date resolves about 40 µs.
  Against Opale, geometric and astrometric positions go from 0.43 mas and
  81 m to 0.01 mas and 2 cm, the astrometric Moon from 1.3 mas to 0.01 mas,
  and topocentric ranges of the planets from 85 m to 16 m. The orientation
  kernel of the Moon is read at TDB too. TDB - TT comes from the
  interpolated Fairhead and Bretagnon series of horologium 0.2, within a
  nanosecond of the full series. Most positions and event searches are 0 to
  8% slower. Reading only geometric positions takes about 4 µs more per
  instant, up to 41% slower, greatest elongations 18%, and seasons without
  the cache 35%. The light time converges to 1e-10 s instead of 1e-12 s,
  5 µm for Mercury, which saves an iteration ([#388])
* End `Ephem#coverage` 2 ms before the kernels, so that the TDB of its last
  TT date is still covered ([#388])
* Add the complementary terms of the equation of the equinoxes to Greenwich
  apparent sidereal time, as in the IERS Conventions (2010). They reach
  2.65 mas, and the apparent sidereal time is now within 0.01 mas of ERFA's
  `gst06a` with the IAU 2006/2000A nutation. Against Opale, horizontal
  positions of the Sun and the planets go from 2.7 mas to 0.86 mas, and to
  0.26 mas with the IAU 2006/2000A nutation, which the new
  `horizontal_iau2006a` accuracy layer checks. The horizontal Moon goes from
  12.5 mas to 10.4 mas. `Teme` uses the same equation of the equinoxes, so
  that `#observed_by` places the satellite and the observer with the same
  Earth rotation ([#390])
* Correct the light time of a topocentric position with the exact difference
  between the distances from the geocentre and from the observer. The first
  order alone left out up to 0.19 ms for the Moon, which moved it by up to
  6 m, 3.5 mas, along the Earth's orbital velocity. Against Opale, the
  topocentric Moon goes from 10.7 mas to 9.6 mas. Without polar motion, which
  Opale does not apply, it is as close as the Sun: 2.4 mas, and 0.63 mas with
  the IAU 2006/2000A nutation ([#391])

### Features

* `Astronoby::Sky` holds the ephemeris so that it is given once:
  `Sky.load(*paths, orientation: nil)` or `Sky.new(*kernels, orientation: nil)`
  reads one or several SPK kernels as a single ephemeris. `sky.sun` to
  `sky.neptune` and `sky.planets` return `Sky::Target` objects, and
  `sky.saturn.at(instant)` gives the body at an instant. `sky[deep_sky_object]`
  observes a deep-sky object with Earth and the Sun from the sky's ephemeris.
  Solar System bodies taken from a sky at the same instant share Earth's and
  the Sun's positions, precession and nutation. `sky.close` closes the kernels.
  The existing `ephem:` arguments keep working ([#346])
* `DeepSkyObject#equatorial_coordinates` returns the J2000 coordinates the
  object was built with ([#346])
* `sky.over(observer)` returns an `Astronoby::LocalSky` with `passes`,
  `risings`, `transits`, `settings`, `crossings` and `twilights`. Each returns
  an `Astronoby::Events::Series`, read with `on(date)`, `between(start,
  finish)` or `from(start)`, the last one searching a day at a time until the
  end of the ephemeris or a year. Events carry unrounded instants. An
  `Astronoby::Pass` holds the rising, transit and setting of one passage,
  found from the transit so that it is complete across midnight.
  `Astronoby::TwilightCrossing` is a crossing of the Sun with a `kind`,
  `dawn?` and `dusk?`. Crossings take an `Astronoby::Altitude`, apparent or
  true, and `sky.moon.upper_limb` and `sky.moon.lower_limb` follow a limb
  ([#347])
* Sky targets give event series seen from the centre of the Earth:
  `sky.mars.oppositions`, `sky.mercury.conjunctions`,
  `sky.venus.greatest_elongations`, `sky.moon.eclipses` and
  `sky.moon.phases`. Moon phases are searched in the ephemeris, where the
  Moon's and the Sun's apparent ecliptic longitudes differ by 0°, 90°, 180° or
  270°, and carry an unrounded instant. `MoonPhase#instant` is added
  ([#349])
* `sky.seasons` gives the equinoxes and solstices, searched in the ephemeris,
  as `Astronoby::SeasonStart` objects with a `kind`, `equinox?` and
  `solstice?`. `sky.seasons.in(year)` returns the four of a year, and
  `on`, `between` and `from` read them like any event series ([#349])
* `sky.moon.apogees` and `sky.moon.perigees` give when the Moon is farthest
  from and closest to Earth, as `Astronoby::ExtremumEvent` objects with the
  geometric distance ([#350])
* `sky.earth.perihelia` and `sky.earth.aphelia`, and the same for every
  planet, give when the planet is closest to and farthest from the Sun, as
  `Astronoby::ExtremumEvent` objects with the geometric distance from the
  Sun's centre. They replace `ExtremumCalculator` with the Sun as
  primary body, whose deprecation warning now names them.
  `sky.earth.perigees` and `sky.moon.perihelia` raise a message naming the
  right series ([#378])
* `ExtremumEvent#distance` gives the extreme distance of an apsis ([#378])
* `local_sky.culminations(target, refraction: false)` gives the upper and
  lower culminations of a target with its altitude, as
  `Astronoby::AltitudeExtreme` objects, and accepts a limb ([#350])
* `Instant.from(time)` returns an instant as it is and converts a `Time`
  ([#350])
* `RiseTransitSetCalculator#events_between` and
  `AltitudeCrossingCalculator#crossings_between` accept instants as well as
  times ([#347]), and so do `ConjunctionOppositionCalculator`,
  `GreatestElongationCalculator` and `LunarEclipseCalculator` ([#349])
* `local_sky.rise_transit_set(target)` gives the risings, transits and
  settings of a target in one search, as `Astronoby::RiseTransitSetCrossing`
  objects with an `instant` and a `kind`, each dated by its own instant. A
  day's three events take about two thirds of the time of `risings`,
  `transits` and `settings` searched apart ([#379])

### Improvements

* Add the IAU 2006/2000A nutation, with
  `Astronoby.configuration.nutation_model = :iau2006a`. The precession and
  nutation matrix is then within 0.001 mas of ERFA's `pnm06a`, and
  topocentric positions of the Sun and the planets are within 0.65 mas of
  Opale between 1973 and 2026, instead of 2.4 mas, which the
  `apparent_iau2006a` and `topocentric_iau2006a` accuracy layers check.
  Changing the model empties the cache. `Nutation.reset` forgets the angles
  computed, for tests comparing exact values. IAU 2000B stays the default
  ([#389])
* Compute nutation once per instant, instead of once for each angle and each
  caller. Apparent positions are about 27% faster, horizontal positions 40%,
  and searches for seasons, Moon phases, oppositions and rise, transit and set
  times 23 to 38%, without the cache ([#389])
* Share Earth's and the Sun's positions, precession and nutation between bodies
  at the same instant. Elongation, phase angle and magnitude are about 30%
  faster, conjunction and opposition searches 25% and lunar eclipse searches
  28%. `Apparent.build_from_astrometric` accepts `precession_matrix:` and
  `nutation_matrix:`, and `MeanOfDate.build_from_geometric` accepts
  `precession_matrix:` ([#345])
* Altitude crossings are about 35% faster and twilights 15%, as culminations
  are searched in time order with the hour angle rate they measure. Passes
  are about 20% faster and transits 12% ([#351])
* Add a `CITATION.cff`, so that GitHub offers to cite the repository and
  Zenodo can archive releases ([#361])
* Keep the list of supported kernel types in Astronoby instead of reading
  `Ephem::SPK::TYPES` ([#360])
* Raise the minimum `ephem` version from 0.5.2 to 0.6.0. All its errors
  inherit from `Ephem::Error`, and `Ephem::OutOfRangeError#out_of_range_times`
  is always an Array of Julian Dates, as Astronoby already raises it ([#362])
* Compare each step of the reduction with Opale, the ephemeris service of the
  Paris Observatory, from the ephemeris to horizontal coordinates, with
  `rake accuracy:compare`. It runs in CI and fails when a step goes over its
  tolerance. `docs/accuracy.md` gives the results and explains every known
  difference ([#365])
* Compare events with Opale's phenomena too: seasons, Moon phases, greatest
  elongations, oppositions, lunar perigees and apogees and lunar eclipse
  contacts from 1973 to 2099, and rise, transit, set and twilight times on 120
  dates from 1973 to 2026 ([#367])
* Remove the accuracy benchmark in `benchmarks/`, which compared rise, transit
  and set times of 2024 with IMCCE and SunCalc within 5 minutes. The Opale
  comparison checks them to the second, at four observers. The Moon's
  illuminated fraction, which it also compared, is left to the specs for now.
  The `rubyzip` development dependency goes with it ([#369])
* The performance benchmark times the event searches of `Sky` and `LocalSky`
  instead of the deprecated calculators, with a fixed observer for each planet,
  and prints the fastest run next to the mean ([#369])
* Compare the phase angle and the illuminated fraction of the Moon and the
  planets with Opale ([#370])
* Compute aberration on plain numbers instead of value objects. Apparent
  positions are about 15% faster and phase angles about 19% ([#371])

### Deprecations

Each of these prints a warning naming its replacement, if any, once per
process, and will be removed in 0.14.0 ([#350]), with the `:deprecated`
category when `Warning[:deprecated]` is on ([#384]):

* `ephem:` in `SolarSystemBody.at` and `.new`, `DeepSkyObject#at` and
  `orientation:` in `Moon.at` and `.new`, replaced by `Astronoby::Sky`
* `SolarSystemBody.rise_transit_set_events`, `.conjunction_events`,
  `.opposition_events` and `.greatest_elongation_events`,
  `Moon.apoapsis_events`, `.periapsis_events` and `.eclipse_events`,
  `Sun.twilight_events`, and the equinox and solstice methods of `Sun` and
  `EquinoxSolstice` and `EquinoxSolstice#time`, replaced by the event series
  of `Astronoby::Sky` and `Astronoby::LocalSky`
* The searches of `ConjunctionOppositionCalculator`,
  `GreatestElongationCalculator`, `LunarEclipseCalculator` and
  `ExtremumCalculator`, replaced by the event series of `Sky` targets
* `RiseTransitSetCalculator#event_on`, `#events_on` and `#events_between`,
  `TwilightCalculator`, and `AltitudeCrossingCalculator#crossings_between`,
  `#multiple_crossings_between`, `#crossing_on` and `#extremes_between`,
  replaced by `Astronoby::LocalSky`. `RiseTransitSetEvent`,
  `RiseTransitSetEvents`, `TwilightEvent` and `TwilightEvents` leave with them
* `Topocentric.build_from_apparent`, which leaves out the aberration from the
  observer's velocity, replaced by `Topocentric.build_from_astrometric` or
  `observed_by` ([#353])
* `ExtremumEvent#value`, replaced by `ExtremumEvent#distance`, the name of the
  quantity it holds, as other events name theirs ([#378])

### Backward-incompatible changes

* `Nutation::NUTATION_TERMS`, `Nutation::IAU2000B_DPSI_CORRECTION` and
  `Nutation::IAU2000B_DEPS_CORRECTION` move to `Nutation::IAU2000B::TERMS`,
  `PLANETARY_DPSI` and `PLANETARY_DEPS`. The terms are Floats instead of
  Integers, still in 0.1 microarcseconds ([#389])
* Raise the minimum `iers` version from 0.3.1 to 0.4.0, which reads Earth
  orientation for past dates from the IERS EOP 20 C04 series instead of
  finals2000A. From 1973, UT1 moves by tens of microseconds since 1994, by up
  to about half a millisecond between 1990 and 1994 and by up to about 5 ms in
  the 1970s and 1980s. Sidereal time and horizontal coordinates move by up to
  70 mas, and horizontal positions of the Sun and the planets now agree with
  IMCCE to 3 mas. `IERS.configure { |config| config.eop_source = :finals }`
  keeps the previous values ([#363])
* Apparent and topocentric positions of planets and deep-sky objects move by
  up to 1.75″ near the Sun and a few milliarcseconds elsewhere ([#334])
* The ephemeris must include the Sun (target `10`) to compute apparent and
  topocentric positions of planets and deep-sky objects ([#334])
* `Deflection.new` takes the observer's and the Sun's barycentric positions
  (`observer_position:`, `sun_position:`) instead of `instant:` and `ephem:`
  ([#334])
* Topocentric positions move by up to 0.4″ and their distances by up to
  600 m. Horizontal coordinates of deep-sky objects without an ephemeris and
  from `HorizontalTransformation` move by up to 0.32″ ([#353])
* The astrometric, apparent and topocentric velocities of deep-sky objects
  with proper motion, parallax and radial velocity, and
  `StellarPropagation#velocity_vector` with an Earth frame, change sign. With
  an ephemeris, those of deep-sky objects with only coordinates are the
  opposite of the Earth's velocity instead of zero ([#354])
* Propagated positions of stars with a negative proper motion move by up to
  0.03″ over a few decades, and `AngularVelocity#milliarcseconds_per_year`
  returns different values for negative angular velocities and for those
  beyond a full turn per second ([#355])
* `Angle#str(:dms)`, `Angle#str(:hms)`, `Dms#format` and `Hms#format` round
  the seconds instead of truncating them, so the last digit can go up by
  one. A value rounding up to a full turn prints as `+360° 0′ 0.0″` or
  `24h 0m 0.0s` ([#359])
* `SolarSystemBody#elongation` and greatest elongations are measured between
  the astrometric directions of the body and the Sun, as IMCCE does, instead of
  their apparent positions, and so are `#eastern?` and `#western?`.
  Elongations move by up to 42″, and Venus's January 2025 greatest elongation
  by 17 s. Venus's and Mercury's 2025 greatest elongations now match IMCCE to
  a quarter of a second and 1e-6°. Without aberration and deflection to
  compute, greatest elongation searches are about 3 times faster ([#366])
* Greatest eclipse of a lunar eclipse is the least angular distance of the
  Moon's centre from the axis of Earth's shadow, as IMCCE dates it, instead of
  the least distance in kilometres. The Moon's distance changes during the
  eclipse, so greatest eclipse moves by up to 12 s for penumbral eclipses and
  5 s for partial ones, and now matches Opale within 0.8 s from 1973 to 2099.
  The magnitudes, gamma and geometry at greatest eclipse follow ([#368])
* Measure the phase angle at the body, as IMCCE does for apparent places,
  between the Sun seen from the body when the light left it, aberrated by the
  body's velocity around the Sun, and the centre of the Earth opposite the
  apparent direction of the body. The triangle of Meeus used until now, built
  from the apparent directions of the Sun and the body seen from the Earth,
  left out the body's aberration. Phase angles of the planets move by up to
  23″ and the Moon's by up to 0.84″, and all now match Opale within 1.3 mas.
  Illuminated fractions move by up to 0.00005 and apparent magnitudes by up to
  0.001 ([#371])
* Lunar eclipse contacts and magnitudes use a lunar radius of 1737.9 km and
  a 64.15 km atmosphere around Earth's shadow, fitted together against IMCCE
  over the 290 eclipses from 1973 to 2099, instead of the IAU eclipse constant
  k (1738.09 km) and 64 km fitted from 2026 to 2048. The second and third
  contacts move by up to 7.3 s, the other contacts by up to 1.6 s, and every
  contact now matches Opale within 1.3 s instead of 6.5 s. Umbral magnitudes
  move by up to 0.0002 and penumbral ones by up to 0.0003. The kind of eclipse
  changes only for one grazing the edge of the umbra or the penumbra by less
  than 350 m ([#372])

[#333]: https://github.com/rhannequin/astronoby/pull/333
[#334]: https://github.com/rhannequin/astronoby/pull/334
[#345]: https://github.com/rhannequin/astronoby/pull/345
[#346]: https://github.com/rhannequin/astronoby/pull/346
[#347]: https://github.com/rhannequin/astronoby/pull/347
[#349]: https://github.com/rhannequin/astronoby/pull/349
[#350]: https://github.com/rhannequin/astronoby/pull/350
[#351]: https://github.com/rhannequin/astronoby/pull/351
[#353]: https://github.com/rhannequin/astronoby/pull/353
[#354]: https://github.com/rhannequin/astronoby/pull/354
[#355]: https://github.com/rhannequin/astronoby/pull/355
[#356]: https://github.com/rhannequin/astronoby/pull/356
[#357]: https://github.com/rhannequin/astronoby/pull/357
[#358]: https://github.com/rhannequin/astronoby/pull/358
[#359]: https://github.com/rhannequin/astronoby/pull/359
[#360]: https://github.com/rhannequin/astronoby/pull/360
[#361]: https://github.com/rhannequin/astronoby/pull/361
[#362]: https://github.com/rhannequin/astronoby/pull/362
[#363]: https://github.com/rhannequin/astronoby/pull/363
[#365]: https://github.com/rhannequin/astronoby/pull/365
[#366]: https://github.com/rhannequin/astronoby/pull/366
[#367]: https://github.com/rhannequin/astronoby/pull/367
[#368]: https://github.com/rhannequin/astronoby/pull/368
[#369]: https://github.com/rhannequin/astronoby/pull/369
[#370]: https://github.com/rhannequin/astronoby/pull/370
[#371]: https://github.com/rhannequin/astronoby/pull/371
[#372]: https://github.com/rhannequin/astronoby/pull/372
[#373]: https://github.com/rhannequin/astronoby/pull/373
[#374]: https://github.com/rhannequin/astronoby/pull/374
[#377]: https://github.com/rhannequin/astronoby/pull/377
[#378]: https://github.com/rhannequin/astronoby/pull/378
[#379]: https://github.com/rhannequin/astronoby/pull/379
[#382]: https://github.com/rhannequin/astronoby/pull/382
[#384]: https://github.com/rhannequin/astronoby/pull/384
[#386]: https://github.com/rhannequin/astronoby/pull/386
[#388]: https://github.com/rhannequin/astronoby/pull/388
[#389]: https://github.com/rhannequin/astronoby/pull/389
[#390]: https://github.com/rhannequin/astronoby/pull/390
[#391]: https://github.com/rhannequin/astronoby/pull/391

## 0.12.0 - 2026-11-24

_If you are upgrading: please see [UPGRADING.md]._

### Bug fixes

* Compute atmospheric refraction with Bennett's formula, inverted to start
  from the true altitude that Astronoby gives it, as NOVAS does. The
  low-altitude formula used until now expects the apparent altitude but was
  given the true one, so refraction was too large near the horizon, by 5′ at a
  true altitude of 0° and 2.4′ at 1°, and the apparent horizon fell at a true
  altitude of -47′ instead of the -34′ that rise and set times use. Below -1°
  the refraction is now kept constant instead of growing up to 79′ ([#324])
* Refract the limb rather than the centre in `AltitudeCrossingCalculator` with
  `refraction: true` and a limb reference. Near the horizon, refraction changes
  by a few arcminutes across the Sun's semi-diameter, which put upper-limb
  crossings 20 to 30 seconds away from sunrise and sunset ([#324])
* Raise the minimum `ephem` version from 0.5.1 to 0.5.2. Downloading IMCCE
  kernels with `Ephem.download` or `Orientation.download` failed when
  `Encoding.default_internal` was set, as it is in Rails apps ([#330])

### Features

* Add `Temperature` and `Pressure` value objects, used for the observer's
  atmospheric conditions ([#324])
* Add `Horizontal#refracted?` and `Horizontal#refract` ([#324])
* Add `Airmass`, with `Horizontal#airmass` and `AltitudeExtreme#airmass`. It
  uses Young (1994) for a true altitude and Kasten and Young (1989) for an
  apparent one ([#323], [#329])
* Add `AltitudeExtreme#refracted?` ([#329])

### Improvements

* Document refraction in `docs/refraction.md` ([#324])

### Backward-incompatible changes

* Refracted altitudes are lower than before near the horizon, by up to 5′ at a
  true altitude of 0°. Above 5° they move by less than 10″, and rise, set and
  twilight times are unchanged ([#324])
* `Observer` takes a `Temperature` for `temperature:` and a `Pressure` for
  `pressure:`, and returns them from `#temperature` and `#pressure`. Passing a
  number raises `IncompatibleArgumentsError` ([#324])
* Remove `Observer::PRESSURE_AT_SEA_LEVEL`, `PASCAL_PER_MILLIBAR`,
  `EARTH_GRAVITATIONAL_ACCELERATION`, `MOLAR_MASS_OF_AIR` and
  `UNIVERSAL_GAS_CONSTANT` ([#324])
* `Refraction` is a module with a single method,
  `Refraction.angle(altitude:, observer:)`. `Refraction.new`, `#refract`,
  `#refraction_angle`, `.correct_horizontal_coordinates` and the
  `LOW_ALTITUDE_BODY_ANGLE` and `ZENITH` constants are removed ([#324])

**Full Changelog**: https://github.com/rhannequin/astronoby/compare/v0.11.1...v0.12.0

[#323]: https://github.com/rhannequin/astronoby/issues/323
[#324]: https://github.com/rhannequin/astronoby/pull/324
[#329]: https://github.com/rhannequin/astronoby/pull/329
[#330]: https://github.com/rhannequin/astronoby/pull/330
[UPGRADING.md]: https://github.com/rhannequin/astronoby/blob/main/UPGRADING.md

## 0.11.1 - 2026-11-24

_If you are upgrading: please see [UPGRADING.md]._

### Improvements

* Raise the minimum `ephem` version from 0.5.0 to 0.5.1, which drops its
  `minitar` dependency. `bundle audit` reports GHSA-r6vf-943r-2wvw against
  every `minitar` release Astronoby could resolve, a path traversal when
  extracting a crafted tarball on Windows. Astronoby was not exposed, since
  `ephem` only read one known entry from IMCCE archives and wrote it to the
  target path, but applications depending on Astronoby no longer get the
  warning ([#325])
* `Astronoby::Ephem.download` and `Astronoby::Orientation.download` now raise
  `Ephem::DownloadError` when the server answers with an error, instead of
  saving the error page as the kernel, and a failed download no longer leaves
  a partial file behind or replaces an existing one ([#325])
* Use the lockfile's Bundler in CI ([#326])
* Add recent Ruby patch releases to CI ([#327])

[#325]: https://github.com/rhannequin/astronoby/pull/325
[#326]: https://github.com/rhannequin/astronoby/pull/326
[#327]: https://github.com/rhannequin/astronoby/pull/327
[UPGRADING.md]: https://github.com/rhannequin/astronoby/blob/main/UPGRADING.md

## 0.11.0 - 2026-10-31

_If you are upgrading: please see [UPGRADING.md]._

### Bug fixes

* Apply nutation after precession for a `DeepSkyObject` without an ephemeris.
  The two rotations were composed in the wrong order, so the apparent position
  was off by up to about 0.1 arcsecond depending on the date, and the velocity
  had the same error. The rotation now matches ERFA and Skyfield, and is the
  one used when an ephemeris is given. Without an ephemeris there is still no
  aberration correction ([#316])
* Let the rise, transit and set refinement move an estimate back in time. The
  correction was clamped to be positive, so an estimate that overshot its event
  could never be brought back, and settings and transits came out up to a few
  minutes late depending on the window asked for ([#301])
* Refer equatorial coordinates to the epoch of the frame they come from
  ([#302])
* Return real Barycentric Dynamical Time from `Instant#tdb`, which returned
  Terrestrial Time unchanged. The two scales differ by up to about 1.7
  milliseconds ([#304])
* Keep ΔT at its last measured value past the end of the IERS series. `iers`
  0.3.0 stopped attaching an `available_range` to the `OutOfRangeError` it
  raises for an uncovered date, and the fallback read that absence as "no data
  at all" and answered 0. Every date after the bundled series, currently
  2027-09-04, was off by about 69 seconds ([#304])
* Read the constellation data files as UTF-8, so that `Constellations::Finder`
  and `Constellations::Repository` work when the default external encoding is
  not UTF-8, as under `LANG=C`

### Features

* Add `HorizontalTransformation`, which converts equatorial coordinates at
  J2000 epoch into horizontal coordinates for one observer and one instant. The
  rotation and the sidereal time are computed once, which makes converting many
  points, like the stars of a catalogue, about 70 times faster than going
  through `DeepSkyObject#at(instant).observed_by(observer).horizontal`. Points
  are treated as fixed directions, as for a `DeepSkyObject` without an
  ephemeris. `refraction:` is an option ([#317])
* Add `AltitudeCrossingCalculator`, which finds when a body reaches any
  altitude, with unrounded instants, the crossing direction, a grazing flag and
  the culminations. `refraction:` and `reference:` (`:center`, `:upper_limb`,
  `:lower_limb`) are options ([#311])
* Expose lunar eclipse shadow geometry at greatest eclipse and at every contact
  ([#300])
* Add lunar eclipse local circumstances with `LunarEclipse#visibility_from`
  ([#302])
* Expose the Moon's apparent place at every lunar eclipse contact ([#302])

### Improvements

* Cache Greenwich mean and apparent sidereal times when the cache is enabled.
  The cache is still disabled by default, which is now stated in the README
  ([#320])
* Compute the TAI and TDB time scales with the horologium gem, which owns the
  scales that convert by definition or by model. UT1 stays in Astronoby
  ([#304])
* Read `Instant#tai` and `#tdb` as a `Rational`, which a `Float` Julian Date is
  too coarse to hold ([#304])
* Evaluate `Precession` in TT, as SOFA and ERFA do ([#304])
* Raise the minimum `iers` version from 0.1 to 0.3.1, which `horologium`
  requires ([#304])
* Share the rise and set horizon convention through `Astronoby::Horizon`
  ([#311])
* Derive a lunar eclipse's magnitudes, axis distance and gamma from its
  geometry ([#300], [#302])
* Resolve the lunar eclipse shadow axis offset with vectors ([#302])
* Reduce the Moon to the observer by vectors for lunar eclipse visibility
  ([#302])
* Answer lunar eclipse phase coverage in the words the whole eclipse uses
  ([#302])
* Pin CI runner to ubuntu-24.04 ([#312])
* Fix CI for the standard and simplecov bumps ([#319])
* Bump rubyzip from 3.4.0 to 3.7.0 by @dependabot ([#285], [#299], [#305],
  [#308])
* Bump standard from 1.55.0 to 1.56.0 by @dependabot ([#288])
* Bump simplecov from 0.22 to 1.0.3 by @dependabot ([#287], [#289], [#291])
* Bump iers from 0.1.0 to 0.2.0 by @dependabot ([#284], [#294])
* Update json to 2.21.2 ([#296])

### Backward-incompatible changes

* `TwilightCalculator` is based on `AltitudeCrossingCalculator`. Times change
  slightly: up to about 30 seconds at the standard angles, and up to about 100
  seconds with `time_for_zenith_angle` and custom angles. The new values match
  IMCCE, Horizons and Skyfield. Twilight that exists is returned when the Sun
  doesn't rise or set, as in a polar night, instead of `nil`. Results are still
  rounded to the second. `#event_on` is about 1.8 times slower than before,
  because it solves for the real crossing instead of approximating the Sun's
  position from a single evaluation ([#311])
* Equatorial coordinates carry the epoch of the frame they come from ([#302])
* `Instant#tdb` returns real TDB, and `#tai` and `#tdb` return a `Rational`
  ([#304])
* Remove `Constants::TAI_TT_OFFSET` ([#304])
* `Util::Time.terrestrial_universal_time_delta` is replaced by `DeltaT.at`
  ([#295])
* `EclipsePhase` is now `LunarEclipsePhase`, `LunarEclipse#greatest_eclipse` is
  now `#greatest_eclipse_instant`, `LunarEclipse.new` no longer accepts the
  magnitudes, gamma or shadow axis distance, and `LunarEclipsePhase#duration` is
  no longer rounded ([#300], [#302])
* Remove `LunarEclipseVisibility#altitude_at` ([#302])
* Lunar eclipse contacts are reduced with the IAU eclipse constant k. Contact
  times may shift by a second or two, and magnitudes by up to about 0.001
  ([#302])
* Bisect to a millisecond rather than to a second when locating an event in
  time. Conjunction and opposition times may move by a fraction of a second, and
  searches are about 20% slower ([#302])

**Full Changelog**: https://github.com/rhannequin/astronoby/compare/v0.10.0...v0.11.0

[#284]: https://github.com/rhannequin/astronoby/pull/284
[#285]: https://github.com/rhannequin/astronoby/pull/285
[#287]: https://github.com/rhannequin/astronoby/pull/287
[#288]: https://github.com/rhannequin/astronoby/pull/288
[#289]: https://github.com/rhannequin/astronoby/pull/289
[#291]: https://github.com/rhannequin/astronoby/pull/291
[#294]: https://github.com/rhannequin/astronoby/pull/294
[#295]: https://github.com/rhannequin/astronoby/pull/295
[#296]: https://github.com/rhannequin/astronoby/pull/296
[#299]: https://github.com/rhannequin/astronoby/pull/299
[#300]: https://github.com/rhannequin/astronoby/pull/300
[#301]: https://github.com/rhannequin/astronoby/pull/301
[#302]: https://github.com/rhannequin/astronoby/pull/302
[#304]: https://github.com/rhannequin/astronoby/pull/304
[#305]: https://github.com/rhannequin/astronoby/pull/305
[#308]: https://github.com/rhannequin/astronoby/pull/308
[#311]: https://github.com/rhannequin/astronoby/pull/311
[#312]: https://github.com/rhannequin/astronoby/pull/312
[#316]: https://github.com/rhannequin/astronoby/pull/316
[#317]: https://github.com/rhannequin/astronoby/pull/317
[#319]: https://github.com/rhannequin/astronoby/pull/319
[#320]: https://github.com/rhannequin/astronoby/pull/320
[UPGRADING.md]: https://github.com/rhannequin/astronoby/blob/main/UPGRADING.md

## 0.10.0 - 2026-06-26

_If you are upgrading: please see [UPGRADING.md]._

### Bug fixes

* Fix constant name typo ([#245])
* Fix matrix multiplication order in Apparent frame ([#250])
* Remove spurious N·P from observer ECEF-to-TOD transformation ([#251])
* Apply aberration in GCRS before precession/nutation rotation ([#253])
* Fix Moon magnitude ([#254])
* Fix astrometric position for Deep Sky Objects ([#272])

### Features

* Defer Solar System body computations lazily ([#244])
* Integrate `iers` gem for Delta T and GMST ([#249])
* Add IERS polar motion correction to observer ECEF-to-TOD transformation ([#252])
* Fall back to polynomial GMST for dates outside IERS EOP range ([#255])
* Add ICRS frame bias to precession matrix ([#257])
* Extract `EarthRotation` class from `Observer` ([#260])
* Add TEME reference frame for satellite tracking ([#261])
* Add ECEF to geodetic conversion (WGS-84) ([#262])
* Memoize per-instant conversions on `Instant` ([#268])
* Add `ReferenceFrame#separation_from` for angular separation ([#269])
* Introduce `Center`, `Body` and `Position` domain objects ([#270])
* Add planetary phenomena ([#271])
* Add lunar libration, position angle of axis and bright limb ([#273])
* Add `Astronoby::Orientation` for arcsecond lunar libration ([#279])
* Add Lunar eclipses ([#280])
* Add `Astronoby::Duration` ([#281])

### Improvements

* Optimize nutation loop by eliminating array allocations ([#246])
* Reuse single Nutation instance in observer matrix computation ([#247])
* Memoize Observer geodetic computation methods ([#248])
* Update documentation with recent values ([#256])
* Update referential frames documentation ([#258])
* YARD documentation update ([#259])
* Update zlib, JSON and ERB for security reasons
* Add references to README
* Bump actions/checkout from 5 to 7 by @dependabot ([#239], [#276])
* Bump rubyzip from 3.2.1 to 3.4.0 by @dependabot ([#237], [#267], [#275])
* Bump irb from 1.15.2 to 1.17.0 by @dependabot ([#242])
* Bump standard from 1.51.1 to 1.55.0 by @dependabot ([#243], [#274])
* Bump rake from 13.3.1 to 13.4.2 by @dependabot ([#264])
* Bump ephem from 0.4.1 to 0.5.0 by @dependabot ([#278])
* Upgrade default Ruby to 4.0.5 ([#277])

### Backward-incompatible changes

* Minimum Ruby version bumped to 3.2.0 ([#249])
* Delta T and GMST now use IERS data ([#249])
* Defer Solar System body computations lazily ([#244])
* `SolarSystemBody#ephem` is now publicly accessible ([#244])
* `ReferenceFrame#center_identifier` replaced by `#center` ([#270])
* `Sun#equation_of_time` now returns a `Duration` ([#281])

**Full Changelog**: https://github.com/rhannequin/astronoby/compare/v0.9.0...v0.10.0

[#237]: https://github.com/rhannequin/astronoby/pull/237
[#239]: https://github.com/rhannequin/astronoby/pull/239
[#242]: https://github.com/rhannequin/astronoby/pull/242
[#243]: https://github.com/rhannequin/astronoby/pull/243
[#244]: https://github.com/rhannequin/astronoby/pull/244
[#245]: https://github.com/rhannequin/astronoby/pull/245
[#246]: https://github.com/rhannequin/astronoby/pull/246
[#247]: https://github.com/rhannequin/astronoby/pull/247
[#248]: https://github.com/rhannequin/astronoby/pull/248
[#249]: https://github.com/rhannequin/astronoby/pull/249
[#250]: https://github.com/rhannequin/astronoby/pull/250
[#251]: https://github.com/rhannequin/astronoby/pull/251
[#252]: https://github.com/rhannequin/astronoby/pull/252
[#253]: https://github.com/rhannequin/astronoby/pull/253
[#254]: https://github.com/rhannequin/astronoby/pull/254
[#255]: https://github.com/rhannequin/astronoby/pull/255
[#256]: https://github.com/rhannequin/astronoby/pull/256
[#257]: https://github.com/rhannequin/astronoby/pull/257
[#258]: https://github.com/rhannequin/astronoby/pull/258
[#259]: https://github.com/rhannequin/astronoby/pull/259
[#260]: https://github.com/rhannequin/astronoby/pull/260
[#261]: https://github.com/rhannequin/astronoby/pull/261
[#262]: https://github.com/rhannequin/astronoby/pull/262
[#264]: https://github.com/rhannequin/astronoby/pull/264
[#267]: https://github.com/rhannequin/astronoby/pull/267
[#268]: https://github.com/rhannequin/astronoby/pull/268
[#269]: https://github.com/rhannequin/astronoby/pull/269
[#270]: https://github.com/rhannequin/astronoby/pull/270
[#271]: https://github.com/rhannequin/astronoby/pull/271
[#272]: https://github.com/rhannequin/astronoby/pull/272
[#273]: https://github.com/rhannequin/astronoby/pull/273
[#274]: https://github.com/rhannequin/astronoby/pull/274
[#275]: https://github.com/rhannequin/astronoby/pull/275
[#276]: https://github.com/rhannequin/astronoby/pull/276
[#277]: https://github.com/rhannequin/astronoby/pull/277
[#278]: https://github.com/rhannequin/astronoby/pull/278
[#279]: https://github.com/rhannequin/astronoby/pull/279
[#280]: https://github.com/rhannequin/astronoby/pull/280
[#281]: https://github.com/rhannequin/astronoby/pull/281

## 0.9.0 - 2025-10-31

_If you are upgrading: please see [UPGRADING.md]._

### Features

* Add `#approaching_primary?` and `#receding_from_primary?` to solar system bodies ([#211])
* Calculate apoapsis and periapsis events ([#213])
* Improve precision of ΔT ([#219])
* Deep Sky Object: Compute astrometric position ([#217])
* Deep Sky Object: Compute apparent position ([#220])
* Deep Sky Object: Handle velocities properly ([#222])
* Deep Sky Object: Compute topocentric position ([#226])
* Deep Sky Object: difference between the body and the position ([#227])
* Deep Sky Object: Add support for RiseTransitSetCalculator ([#228])

### Improvements

* Drop `Astronoby::Apparent#angular_diameter` ([#221])
* Bump rubyzip from 3.0.2 to 3.2.1 by @dependabot ([#210], [#215], [#223], [#233])
* Bump standard from 1.50.0 to 1.51.1 by @dependabot ([#212], [#214])
* Be proud about the precision achieved ([#218])
* Use local apparent instead of local mean sidereal time for hour angle ([#225])
* Bump rspec from 3.13.1 to 3.13.2 by @dependabot ([#229])
* Bump benchmark from 0.4.1 to 0.5.0 by @dependabot ([#230])
* Add documentation for deep-sky objects ([#232])
* Bump rake from 13.3.0 to 13.3.1 by @dependabot ([#235])

### Backward-incompatible changes

* Drop `Astronoby::Apparent#angular_diameter` ([#221])
* Use local apparent instead of local mean sidereal time for hour angle ([#225])

**Full Changelog**: https://github.com/rhannequin/astronoby/compare/v0.8.0...v0.9.0

[#210]: https://github.com/rhannequin/astronoby/pull/210
[#211]: https://github.com/rhannequin/astronoby/pull/211
[#212]: https://github.com/rhannequin/astronoby/pull/212
[#213]: https://github.com/rhannequin/astronoby/pull/213
[#214]: https://github.com/rhannequin/astronoby/pull/214
[#215]: https://github.com/rhannequin/astronoby/pull/215
[#217]: https://github.com/rhannequin/astronoby/pull/217
[#218]: https://github.com/rhannequin/astronoby/pull/218
[#219]: https://github.com/rhannequin/astronoby/pull/219
[#220]: https://github.com/rhannequin/astronoby/pull/220
[#221]: https://github.com/rhannequin/astronoby/pull/221
[#222]: https://github.com/rhannequin/astronoby/pull/222
[#223]: https://github.com/rhannequin/astronoby/pull/223
[#225]: https://github.com/rhannequin/astronoby/pull/225
[#226]: https://github.com/rhannequin/astronoby/pull/226
[#227]: https://github.com/rhannequin/astronoby/pull/227
[#228]: https://github.com/rhannequin/astronoby/pull/228
[#229]: https://github.com/rhannequin/astronoby/pull/229
[#230]: https://github.com/rhannequin/astronoby/pull/230
[#232]: https://github.com/rhannequin/astronoby/pull/232
[#233]: https://github.com/rhannequin/astronoby/pull/233
[#235]: https://github.com/rhannequin/astronoby/pull/235

## 0.8.0 - 2025-09-01

_If you are upgrading: please see [UPGRADING.md]._

### Bug fixes

* Fix UPGRADING documentation ([#178])
* Fix possible division by zero in RTS ([#185])

### Features

* Introduce performance benchmark ([#183])
* Cache positions in RTS calculator ([#182])
* Internal global LRU cache ([#186])
* Global configuration ([#187])
* Compute the constellation a body is in ([#199])
* Add `#phase_angle` and `#illuminated_fraction` to planets ([#200])
* Apparent magnitude ([#201])
* Add #events_between to TwilightCalculator with better accuracy ([#204])
* `#angular_diameter` on Solar System bodies ([#207])
* Fix constellation boundaries near 24h right ascension ([#209])

### Improvements

* Bump standard from 1.49.0 to 1.50.0 by @dependabot ([#177])
* Bump ephem from 0.3.0 to 0.4.1 by @dependabot ([#181], [#191])
* Bump irb from 1.14.3 to 1.15.2 by @dependabot ([#184])
* Bump rspec from 3.13.0 to 3.13.1 by @dependabot ([#188])
* Bump benchmark from 0.4.0 to 0.4.1 by @dependabot ([#189])
* Bump rake from 13.2.1 to 13.3.0 by @dependabot ([#190])
* Bump matrix from 0.4.2 to 0.4.3 by @dependabot ([#193])
* Update rubyzip requirement from ~> 2.3 to ~> 3.0 by @dependabot ([#194])
* Bump rubyzip from 3.0.0 to 3.0.2 by @dependabot ([#202], [#206])
* Exclude benchmarks from release ([#196])
* `Epoch` refactoring into `JulianDate` ([#197])
* Support Ruby 3.4.4 ([#198])
* Bump actions/checkout from 4 to 5 ([#203])
* Internal documentation ([#205])

### Backward-incompatible changes

* `Epoch` refactoring into `JulianDate` ([#197])
* `#angular_diameter` on Solar System bodies ([#207])
* Rename "epoch" ([#208])

### Closed issues

* Consider adding typical usage/deployment info ([#179])
* Performance degradation in v0.7 ([#180])

**Full Changelog**: https://github.com/rhannequin/astronoby/compare/v0.7.0...v0.8.0

[#177]: https://github.com/rhannequin/astronoby/pull/177
[#178]: https://github.com/rhannequin/astronoby/pull/178
[#179]: https://github.com/rhannequin/astronoby/pull/179
[#180]: https://github.com/rhannequin/astronoby/pull/180
[#181]: https://github.com/rhannequin/astronoby/pull/181
[#182]: https://github.com/rhannequin/astronoby/pull/182
[#183]: https://github.com/rhannequin/astronoby/pull/183
[#184]: https://github.com/rhannequin/astronoby/pull/184
[#185]: https://github.com/rhannequin/astronoby/pull/185
[#186]: https://github.com/rhannequin/astronoby/pull/186
[#187]: https://github.com/rhannequin/astronoby/pull/187
[#188]: https://github.com/rhannequin/astronoby/pull/188
[#189]: https://github.com/rhannequin/astronoby/pull/189
[#190]: https://github.com/rhannequin/astronoby/pull/190
[#191]: https://github.com/rhannequin/astronoby/pull/191
[#193]: https://github.com/rhannequin/astronoby/pull/193
[#194]: https://github.com/rhannequin/astronoby/pull/194
[#196]: https://github.com/rhannequin/astronoby/pull/196
[#197]: https://github.com/rhannequin/astronoby/pull/197
[#198]: https://github.com/rhannequin/astronoby/pull/198
[#199]: https://github.com/rhannequin/astronoby/pull/199
[#200]: https://github.com/rhannequin/astronoby/pull/200
[#201]: https://github.com/rhannequin/astronoby/pull/201
[#202]: https://github.com/rhannequin/astronoby/pull/202
[#203]: https://github.com/rhannequin/astronoby/pull/203
[#204]: https://github.com/rhannequin/astronoby/pull/204
[#205]: https://github.com/rhannequin/astronoby/pull/205
[#206]: https://github.com/rhannequin/astronoby/pull/206
[#207]: https://github.com/rhannequin/astronoby/pull/207
[#208]: https://github.com/rhannequin/astronoby/pull/208
[#209]: https://github.com/rhannequin/astronoby/pull/209

## 0.7.0 - 2025-05-12

_If you are upgrading: please see [UPGRADING.md]._

### Bug fixes

* Fix Moon monthly phase events calculation by @valeriy-sokoloff in ([#124])

### Features

* Add `Instant` value object ([#121])
* Introduce barycentric position of Solar System major bodies ([#127])
* Introduce Astrometric position for planets ([#129])
* Rename Barycentric into Geometric ([#130])
* Rename IRCF and remove module Position ([#131])
* Geometric and Astrometric reference frames with coordinates ([#132])
* Ecliptic coordinates for Geometric and Astrometric reference frames ([#134])
* Add Geometric and Astrometric positions for `Sun` and `Moon` ([#135])
* Implement new aberration correction ([#136])
* Precession matrix for 2006 P03 model ([#137])
* Introduce `MeanOfDate` reference frame ([#138])
* New nutation model ([#141])
* Light deflection correction ([#142])
* Introduce `Apparent` reference frame ([#143])
* Introduce `Topocentric` reference frame ([#145])
* Improve Vector integration with value objects ([#146])
* Handle refracted topocentric horizontal coordinates ([#147])
* Add `#angular_diameter` to apparent and topocentric reference frames ([#149])
* Introduce new calculator for rising, transit and setting times ([#148])
* Clean code after Ephem refactoring ([#152])
* Improve `RisingTransitSettingEventsCalculator` ([#155])
* Simplify `RisingTransitSettingEventsCalculator` ([#156])
* Lazy-load reference frames ([#157])
* Overall performance improvements ([#163])
* Add support for IMCCE INPOP by @JoelQ and @rhannequin ([#166])
* Update INPOP excerpt in spec data ([#167])
* Introduce a better rise/transit/set calculator ([#168])
* Drop `Astronoby::Observer#observe` ([#174])

### Improvements

* Bump standard from 1.42.1 to 1.49.0 by @dependabot ([#123], [#128], [#150], [#165])
* Bump rubyzip from 2.3.2 to 2.4.1 by @dependabot ([#120])
* Add more tests for Julian Date conversion ([#122])
* Upgrade main Ruby version and supported ones ([#125])
* Update email address and gem description ([#126])
* Increase precision of mean obliquity ([#133])
* Add supported Rubies ([#139])
* Set Ruby 3.4.2 as default version ([#140])
* Fix dependency secutiry patch ([#151])
* Improve HMS/DMS formats ([#153])
* Use excerpts ephemerides for specs of Sun and Moon ([#154])
* Add link to deprecated documentation ([#160])
* Default Ruby 3.4.3 and support recent rubies ([#169])
* Better Moon phases test coverage ([#172])
* Optimize Observer with GMST from Instant ([#173])
* Update README about documentation location ([#175])
* Add GitHub Actions permissions ([#176])

### New Contributors

* @valeriy-sokoloff made their first contribution in https://github.com/rhannequin/astronoby/pull/124
* @JoelQ made their first contribution in https://github.com/rhannequin/astronoby/pull/166

**Full Changelog**: https://github.com/rhannequin/astronoby/compare/v0.6.0...v0.7.0

[#120]: https://github.com/rhannequin/astronoby/pull/120
[#121]: https://github.com/rhannequin/astronoby/pull/121
[#122]: https://github.com/rhannequin/astronoby/pull/122
[#123]: https://github.com/rhannequin/astronoby/pull/123
[#124]: https://github.com/rhannequin/astronoby/pull/124
[#125]: https://github.com/rhannequin/astronoby/pull/125
[#126]: https://github.com/rhannequin/astronoby/pull/126
[#127]: https://github.com/rhannequin/astronoby/pull/127
[#128]: https://github.com/rhannequin/astronoby/pull/128
[#129]: https://github.com/rhannequin/astronoby/pull/129
[#130]: https://github.com/rhannequin/astronoby/pull/130
[#131]: https://github.com/rhannequin/astronoby/pull/131
[#132]: https://github.com/rhannequin/astronoby/pull/132
[#133]: https://github.com/rhannequin/astronoby/pull/133
[#134]: https://github.com/rhannequin/astronoby/pull/134
[#135]: https://github.com/rhannequin/astronoby/pull/135
[#136]: https://github.com/rhannequin/astronoby/pull/136
[#137]: https://github.com/rhannequin/astronoby/pull/137
[#138]: https://github.com/rhannequin/astronoby/pull/138
[#139]: https://github.com/rhannequin/astronoby/pull/139
[#140]: https://github.com/rhannequin/astronoby/pull/140
[#141]: https://github.com/rhannequin/astronoby/pull/141
[#142]: https://github.com/rhannequin/astronoby/pull/142
[#143]: https://github.com/rhannequin/astronoby/pull/143
[#145]: https://github.com/rhannequin/astronoby/pull/145
[#146]: https://github.com/rhannequin/astronoby/pull/146
[#147]: https://github.com/rhannequin/astronoby/pull/147
[#148]: https://github.com/rhannequin/astronoby/pull/148
[#149]: https://github.com/rhannequin/astronoby/pull/149
[#150]: https://github.com/rhannequin/astronoby/pull/150
[#151]: https://github.com/rhannequin/astronoby/pull/151
[#152]: https://github.com/rhannequin/astronoby/pull/152
[#153]: https://github.com/rhannequin/astronoby/pull/153
[#154]: https://github.com/rhannequin/astronoby/pull/154
[#155]: https://github.com/rhannequin/astronoby/pull/155
[#156]: https://github.com/rhannequin/astronoby/pull/156
[#157]: https://github.com/rhannequin/astronoby/pull/157
[#160]: https://github.com/rhannequin/astronoby/pull/160
[#163]: https://github.com/rhannequin/astronoby/pull/163
[#165]: https://github.com/rhannequin/astronoby/pull/165
[#166]: https://github.com/rhannequin/astronoby/pull/166
[#167]: https://github.com/rhannequin/astronoby/pull/167
[#168]: https://github.com/rhannequin/astronoby/pull/168
[#169]: https://github.com/rhannequin/astronoby/pull/169
[#172]: https://github.com/rhannequin/astronoby/pull/172
[#173]: https://github.com/rhannequin/astronoby/pull/173
[#174]: https://github.com/rhannequin/astronoby/pull/174
[#175]: https://github.com/rhannequin/astronoby/pull/175
[#176]: https://github.com/rhannequin/astronoby/pull/176

## 0.6.0 - 2024-12-10

_If you are upgrading: please see [UPGRADING.md]._

[UPGRADING.md]: https://github.com/rhannequin/astronoby/blob/main/UPGRADING.md

### Bug fixes

* Fix `ObservationEvents` infinite loop in ([#110])
* Fix observation events times with local time dates in ([#105])
* Fix `IncompatibleArgumentsError` on Moon's observation events in ([#111])

### Features

* Add `Astronoby::Moon#current_phase_fraction` in ([#115])
* Add sources and results for comparison in ([#114])

### Improvements

* Bump standard from 1.36.0 to 1.39.2 by @dependabot in ([#95])
* Bump standard from 1.39.2 to 1.40.0 by @dependabot in ([#96])
* Bump dependencies in ([#100])
* Move dependencies to development ones in ([#99])
* Bump standard from 1.40.0 to 1.41.1 by @dependabot in ([#104])
* Bump standard from 1.41.1 to 1.42.0 by @dependabot in ([#107])
* Bump standard from 1.42.0 to 1.42.1 by @dependabot in ([#108])
* Bump dependencies in ([#116])
* Add supported Ruby versions in ([#117])

**Full Changelog**: https://github.com/rhannequin/astronoby/compare/v0.5.0...v0.6.0

[#95]: https://github\.com/rhannequin/astronoby/pull/95
[#96]: https://github\.com/rhannequin/astronoby/pull/96
[#99]: https://github\.com/rhannequin/astronoby/pull/99
[#100]: https://github\.com/rhannequin/astronoby/pull/100
[#104]: https://github\.com/rhannequin/astronoby/pull/104
[#105]: https://github\.com/rhannequin/astronoby/pull/105
[#107]: https://github\.com/rhannequin/astronoby/pull/107
[#108]: https://github\.com/rhannequin/astronoby/pull/108
[#110]: https://github\.com/rhannequin/astronoby/pull/110
[#111]: https://github\.com/rhannequin/astronoby/pull/111
[#114]: https://github\.com/rhannequin/astronoby/pull/114
[#115]: https://github\.com/rhannequin/astronoby/pull/115
[#116]: https://github\.com/rhannequin/astronoby/pull/116
[#117]: https://github\.com/rhannequin/astronoby/pull/117

## 0.5.0 - 2024-06-11

_If you are upgrading: please see [UPGRADING.md]._

[UPGRADING.md]: https://github.com/rhannequin/astronoby/blob/main/UPGRADING.md

### Features

* Make `Sun#mean_anomaly` public ([#72])
* Moon ecliptic coordinates ([#73])
* Moon apparent geocentric equatorial coordinates ([#75])
* Moon horizontal coordinates ([#76])
* Assume Moon's equatorial coordinates are geocentric ([#77])
* Use observer object for geocentric parallax ([#79])
* Moon's phase angle and illuminated fraction ([#80])
* Monthly Moon phases ([#82])
* Rationalize negative degree angles ([#83])
* Factorize Moon phases periodic terms ([#85])
* Introduce observation events for Moon ([#86])

[#72]: https://github.com/rhannequin/astronoby/pull/72
[#73]: https://github.com/rhannequin/astronoby/pull/73
[#75]: https://github.com/rhannequin/astronoby/pull/75
[#76]: https://github.com/rhannequin/astronoby/pull/76
[#77]: https://github.com/rhannequin/astronoby/pull/77
[#79]: https://github.com/rhannequin/astronoby/pull/79
[#80]: https://github.com/rhannequin/astronoby/pull/80
[#82]: https://github.com/rhannequin/astronoby/pull/82
[#83]: https://github.com/rhannequin/astronoby/pull/83
[#85]: https://github.com/rhannequin/astronoby/pull/85
[#86]: https://github.com/rhannequin/astronoby/pull/86

### Improvements

* Create FUNDING.yml ([#70])
* Bump standard from 1.35.1 to 1.36.0 ([#71])
* Bump rexml from 3.2.6 to 3.2.8 ([#74])
* Expand the number of tested Ruby versions ([#84])
* Add Ruby 3.1.6 and 3.3.2 coverage ([#88])
* Improve and update documentation ([#87])
* Update UPGRADING.md ([#89])

[#70]: https://github.com/rhannequin/astronoby/pull/70
[#71]: https://github.com/rhannequin/astronoby/pull/71
[#74]: https://github.com/rhannequin/astronoby/pull/74
[#84]: https://github.com/rhannequin/astronoby/pull/84
[#88]: https://github.com/rhannequin/astronoby/pull/88
[#87]: https://github.com/rhannequin/astronoby/pull/87
[#89]: https://github.com/rhannequin/astronoby/pull/89

### Backward-incompatible changes

* Use Observer in Horizontal coordinates ([#69])
* Introduce `Astronoby::Distance` value object ([#78])

[#69]: https://github.com/rhannequin/astronoby/pull/69
[#78]: https://github.com/rhannequin/astronoby/pull/78

**Full Changelog**: https://github.com/rhannequin/astronoby/compare/v0.4.0...v0.5.0

## 0.4.0 - 2024-04-29

_If you are upgrading: please see [UPGRADING.md]._

[UPGRADING.md]: https://github.com/rhannequin/astronoby/blob/main/UPGRADING.md

### Bug fixes

* Fix ecliptic to equatorial epoch ([#56])

[#56]: https://github.com/rhannequin/astronoby/pull/56

### Features

* Add twilight times ([#49])
* Add interpolation method ([#52])
* Add decimal_hour_to_time util ([#53])
* Calculate leap seconds for an instant ([#54])
* Add `Angle#-@` ([#55])
* Enable equivalence and hash equality to `Observer` ([#57])
* Twilight events dedicated class ([#61])

[#49]: https://github.com/rhannequin/astronoby/pull/49
[#52]: https://github.com/rhannequin/astronoby/pull/52
[#53]: https://github.com/rhannequin/astronoby/pull/53
[#54]: https://github.com/rhannequin/astronoby/pull/54
[#55]: https://github.com/rhannequin/astronoby/pull/55
[#57]: https://github.com/rhannequin/astronoby/pull/57
[#61]: https://github.com/rhannequin/astronoby/pull/61

### Improvements

* Upgrade bundler from 2.3.11 to 2.5.7 by @dorianmariecom ([#45])
* Drop `BigDecimal` ([#46])
* Bump rake from 13.1.0 to 13.2.0 ([#47])
* Increase Ruby versions support ([#48])
* Bump rake from 13.2.0 to 13.2.1 ([#51])
* Dedicated constants class ([#62])
* Improve accuracy of equation of time ([#63])
* Twilight times better accuracy ([#65])
* Update UPGRADING.md ([#66])
* release: Bump version to 0.4.0 ([#67])

[#45]: https://github.com/rhannequin/astronoby/pull/45
[#46]: https://github.com/rhannequin/astronoby/pull/46
[#47]: https://github.com/rhannequin/astronoby/pull/47
[#48]: https://github.com/rhannequin/astronoby/pull/48
[#51]: https://github.com/rhannequin/astronoby/pull/51
[#62]: https://github.com/rhannequin/astronoby/pull/62
[#63]: https://github.com/rhannequin/astronoby/pull/63
[#65]: https://github.com/rhannequin/astronoby/pull/65
[#66]: https://github.com/rhannequin/astronoby/pull/66
[#67]: https://github.com/rhannequin/astronoby/pull/67

### Backward-incompatible changes

* More accurate rising, transit and setting times ([#50])
* Observation events dedicated and centralized class ([#60])
* Change `Astronoby::Sun` constructor ([#64])

[#50]: https://github.com/rhannequin/astronoby/pull/50
[#60]: https://github.com/rhannequin/astronoby/pull/60
[#64]: https://github.com/rhannequin/astronoby/pull/64

### New Contributors

* @dorianmariecom made their first contribution in [#45]

[#45]: https://github.com/rhannequin/astronoby/pull/45

**Full Changelog**: https://github.com/rhannequin/astronoby/compare/v0.3.0...v0.4.0

## 0.3.0 - 2024-03-29

_If you are upgrading: please see [UPGRADING.md]._

### Improvements

* Drop `Angle#==` ([#42])
* Improved accuracy with Sun's location predictions ([#41])

### Breaking changes

* **breaking:** Difference between true and apparent ecliptic and equatorial
  coordinates ([#41])
* **breaking:** Rename `Angle::as_*` into `Angle::from_*` ([#43])

[#41]: https://github.com/rhannequin/astronoby/pull/41
[#42]: https://github.com/rhannequin/astronoby/pull/42
[#43]: https://github.com/rhannequin/astronoby/pull/43

## 0.2.0 - 2024-03-24

_If you are upgrading: please see [UPGRADING.md]._

### Features

* Angle comparison ([#21])
* Add `#distance` and `#angular_size` to `Astronoby::Sun` ([#30])
* Add geocentric parallax `Astronoby::GeocentricParallax` ([#31])
* Ability to calculate equinoxes and solstices times ([#32])
* Round rising and setting times to the second ([#38])
* Provide sunrise and sunset times ([#35])
* Provide sunrise and sunset azimuths ([#39])
* Ability to calculate the equation of time ([#40])

### Breaking changes

* **breaking:** Accurate setting and rising times for punctual bodies ([#29])
* **breaking:** Drop `Astronoby::Util::Time` in favor of
  `Astronoby::GreenwichSiderealTime` and `Astonoby::LocalSiderealTime` ([#36])

### Improvements

* Add Dependabot for Bundler and GitHub Actions ([#24])
* Add bundler-audit GitHub Action ([#25])
* Bump actions/checkout from 3 to 4 ([#26])
* Bump standard from 1.29.0 to 1.35.1 ([#27], [#37])
* Bump rspec from 3.12.0 to 3.13.0 ([#28])

[#21]: https://github.com/rhannequin/astronoby/pull/21
[#24]: https://github.com/rhannequin/astronoby/pull/24
[#25]: https://github.com/rhannequin/astronoby/pull/25
[#26]: https://github.com/rhannequin/astronoby/pull/26
[#27]: https://github.com/rhannequin/astronoby/pull/27
[#28]: https://github.com/rhannequin/astronoby/pull/28
[#29]: https://github.com/rhannequin/astronoby/pull/29
[#30]: https://github.com/rhannequin/astronoby/pull/30
[#31]: https://github.com/rhannequin/astronoby/pull/31
[#32]: https://github.com/rhannequin/astronoby/pull/32
[#35]: https://github.com/rhannequin/astronoby/pull/35
[#36]: https://github.com/rhannequin/astronoby/pull/36
[#37]: https://github.com/rhannequin/astronoby/pull/37
[#28]: https://github.com/rhannequin/astronoby/pull/38
[#39]: https://github.com/rhannequin/astronoby/pull/39
[#40]: https://github.com/rhannequin/astronoby/pull/40

## 0.1.0 - 2024-02-28

### Features

* Support angles in hours
* Support coordinates
  * `Astronoby::Coordinates::Horizontal`
  * `Astronoby::Coordinates::Equatorial`
  * `Astronoby::Coordinates::Ecliptic`
* Add new body `Astronoby::Sun`
* Add `Astronoby::Aberration`
* Add `Astronoby::Epoch`
* Add `Astronoby::MeanObliquity`
* Add `Astronoby::TrueObliquity`
* Add `Astronoby::Nutation`
* Add `Astronoby::Precession`
* Add `Astronoby::Refraction`
* Add utils
  * `Astronoby::Util::Astrodynamics`
  * `Astronoby::Util::Time`
  * `Astronoby::Util::Trigonometry`

## 0.0.1 - 2022-04-20

* Add `Astronoby::Angle`
* Support angles in degrees and radians

[UPGRADING.md]: https://github.com/rhannequin/astronoby/blob/main/UPGRADING.md
