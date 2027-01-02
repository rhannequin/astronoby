# Upgrading

Astronoby is still in development phase and no major version has been
released yet. Please consider the public API as unstable and expect breaking
changes to it as long as a major version has not been released.

If you are already using Astronoby and wish to follow the changes to its
public API, please read the upgrading notes for each release.

## Unreleased

### `ephem:` and the calculators are deprecated in favour of `Sky`

`Astronoby::Sky` holds the ephemeris, so that it is given once instead of to
every call, and `sky.over(observer)` gives what an observer sees. The `ephem:`
arguments and the calculators they replace still work, print a warning naming
their replacement once per process, and will be removed in 0.14.0. When Ruby
shows deprecation warnings, with `Warning[:deprecated] = true`, `-w` or
`-W:deprecated`, these come with the `:deprecated` category, for a
`Warning.warn` override to filter them.

Load a sky once and share it:

```rb
# Before
ephem = Astronoby::Ephem.load("tmp/de440s.bsp")
orientation = Astronoby::Orientation.load("tmp/moon_pa_de440_200625.bpc")

# After
sky = Astronoby::Sky.load(
  "tmp/de440s.bsp",
  orientation: "tmp/moon_pa_de440_200625.bpc"
)
local_sky = sky.over(observer)
```

| Before | After |
| --- | --- |
| `Astronoby::Mars.at(instant, ephem: ephem)` | `sky.mars.at(instant)` |
| `Astronoby::Mars.new(ephem: ephem, instant: instant)` | `sky.mars.at(instant)` |
| `Astronoby::Moon.new(ephem: ephem, instant: instant, orientation: orientation)` | `sky.moon.at(instant)` |
| `body.at(instant, ephem: ephem)`, with `body` a class such as `Astronoby::Mars` | `sky[body].at(instant)` |
| `vega.at(instant, ephem: ephem)` | `sky[vega].at(instant)` |
| `Astronoby::Mars.rise_transit_set_events(observer:, ephem:, date:)` | `local_sky.rise_transit_set(sky.mars).on(date)` |
| `Astronoby::Mars.rise_transit_set_events(observer:, ephem:, start_time:, end_time:)` | `local_sky.rise_transit_set(sky.mars).between(start_time, end_time)` |
| `RiseTransitSetCalculator#event_on`, `#events_on`, `#events_between` | `local_sky.rise_transit_set(target)` for the events of a day, `local_sky.passes(target)` for whole passages, or `risings`, `transits` and `settings` |
| `Astronoby::Sun.twilight_events(observer:, ephem:, date:)` | `local_sky.twilights.on(date)` |
| `TwilightCalculator#event_on`, `#events_between` | `local_sky.twilights` |
| `TwilightCalculator#time_for_zenith_angle(date:, period_of_the_day:, zenith_angle:)` | `local_sky.crossings(sky.sun, Astronoby::Altitude.true(degrees: 90 - zenith_angle.degrees)).on(date).find { _1.direction == :rising }`, or `:setting` for `:evening` |
| `AltitudeCrossingCalculator#crossings_between`, `#crossing_on` | `local_sky.crossings(target, altitude)` |
| `AltitudeCrossingCalculator#multiple_crossings_between` | one `local_sky.crossings` per altitude, each running its own search |
| `AltitudeCrossingCalculator#extremes_between` | `local_sky.culminations(target)` |
| `Astronoby::Mars.opposition_events(ephem:, start_time:, end_time:)` | `sky.mars.oppositions.between(start_time, end_time)` |
| `Astronoby::Venus.conjunction_events(...)` | `sky.venus.conjunctions.between(...)` |
| `Astronoby::Venus.greatest_elongation_events(...)` | `sky.venus.greatest_elongations.between(...)` |
| `Astronoby::Moon.eclipse_events(...)` | `sky.moon.eclipses.between(...)` |
| `Astronoby::Moon.apoapsis_events(...)` | `sky.moon.apogees.between(...)` |
| `Astronoby::Moon.periapsis_events(...)` | `sky.moon.perigees.between(...)` |
| `ConjunctionOppositionCalculator#conjunction_events_between`, `#opposition_events_between` | `sky.mars.conjunctions`, `sky.mars.oppositions` |
| `GreatestElongationCalculator#greatest_elongation_events_between` | `sky.venus.greatest_elongations` |
| `LunarEclipseCalculator#events_between` | `sky.moon.eclipses` |
| `ExtremumCalculator#apoapsis_events_between`, `#periapsis_events_between`, `#find_extrema` | `sky.moon.apogees`, `sky.moon.perigees` for the Moon around Earth, `sky.earth.aphelia`, `sky.earth.perihelia` for a planet around the Sun. Other pairs of bodies have no replacement |
| `ExtremumEvent#value` | `ExtremumEvent#distance` |
| `Astronoby::Sun.june_solstice(year, ephem: ephem)` | `sky.seasons.in(year).june_solstice` |
| `Astronoby::EquinoxSolstice.june_solstice(year, ephem)` | `sky.seasons.in(year).june_solstice` |
| `Astronoby::EquinoxSolstice.new(year, event, ephem).time` | `sky.seasons.in(year)` |

The new methods differ from the old ones in a few ways:

- Event series are read with `on(date, utc_offset: 0)`, `between(start,
  finish)` or `from(start)`, the last one returning a lazy enumerator.
- Events carry an unrounded `Astronoby::Instant` instead of a `Time` rounded to
  the second. `instant.to_time.round` gives the former value.
- Risings, transits and settings come grouped by pass, as `Astronoby::Pass`
  objects dated by their transit, instead of in three separate arrays.
- Twilights are `Astronoby::TwilightCrossing` objects with a `kind`, `dawn?`
  and `dusk?`, instead of six named times.
- Crossings take an `Astronoby::Altitude`, apparent or true, instead of an
  angle and a `refraction:` option, and a limb is given as
  `sky.moon.upper_limb` instead of `reference: :upper_limb`.
- Moon phases, equinoxes and solstices are searched in the ephemeris.
  Equinoxes and solstices agree with the previous values to about a second,
  and Moon phases with `Astronoby::Events::MoonPhases.phases_for` to about ten
  seconds. `Astronoby::Events::MoonPhases.phases_for` is not deprecated and
  still gives the phases without an ephemeris.

### UTC and Terrestrial Time are converted with the leap seconds

`Instant.from_time`, `Instant.from_utc_julian_date`, `Instant#to_time`,
`#to_datetime` and `#to_date` convert between UTC and Terrestrial Time with
the leap seconds, TT - UTC = 32.184 s + TAI - UTC, instead of ΔT = TT - UT1.
An instant built from a UTC time moves by UT1 - UTC, up to 0.9 seconds, and so
does every event time read back in UTC. Instants built from Terrestrial Time do
not move, but their UTC times do. Before 1961, when UTC did not run yet, ΔT is
still used.

`Instant#utc_offset` returns TT - UTC in days, as documented, instead of ΔT.
`Instant#delta_t` still gives ΔT, in seconds.

### Apparent positions include light deflection

Apparent and topocentric positions of planets and of deep-sky objects given an
ephemeris now include the Sun's gravitational light deflection. They move by
up to 1.75″ near the Sun and by a few milliarcseconds elsewhere. The Sun and
the Moon are not affected.

Computing them needs the Sun's position, so the ephemeris must include target
`10`. With an excerpt built by `ruby-ephem excerpt --targets` that leaves it
out, these positions now raise `KeyError`. Add the Sun to the targets:

```
ruby-ephem excerpt --targets 4,10,399 2024-12-31 2026-01-01 inpop19a.bsp inpop19a_2025_mars.bsp
```

### `Deflection` takes positions instead of the ephemeris

`Deflection.new` takes the observer's and the Sun's barycentric positions
instead of the instant and the ephemeris:

```rb
# Before
Astronoby::Deflection.new(
  instant: instant,
  target_astrometric_position: position,
  ephem: ephem
)

# After
Astronoby::Deflection.new(
  target_astrometric_position: position,
  observer_position: sky.earth.at(instant).geometric.position,
  sun_position: sky.sun.at(instant).geometric.position
)
```

### `Topocentric` is built from the astrometric frame

Topocentric positions now include the aberration from the observer's velocity
and take the observer's position before aberration. They move by up to 0.4″,
and their distances by up to 600 m. Deep-sky objects without an ephemeris and
`HorizontalTransformation` include the aberration from the observer's velocity
as well, and move by up to 0.32″.

`Topocentric.build_from_apparent` is deprecated, as it leaves this aberration
out. `observed_by` is the usual way to get a topocentric frame and is
unchanged, and `Topocentric.build_from_astrometric` builds one from the
astrometric frame:

```rb
# Before
Astronoby::Topocentric.build_from_apparent(
  apparent: moon.apparent,
  observer: observer,
  instant: instant,
  target_body: Astronoby::Moon
)

# After
moon.observed_by(observer)

# Or
Astronoby::Topocentric.build_from_astrometric(
  instant: instant,
  target_astrometric: moon.astrometric,
  observer: observer,
  target_body: Astronoby::Moon,
  earth_geometric: moon.earth_geometric
)
```

### Star velocities are relative to the Earth

The astrometric, apparent and topocentric velocities of deep-sky objects with
proper motion, parallax and radial velocity were the Earth's velocity minus the
star's. They are now the star's velocity minus the Earth's, like those of solar
system bodies, so they change sign. `StellarPropagation#velocity_vector`
changes sign as well when given `earth_geometric:`. Code that negated these
velocities to make up for it should stop doing so.

With an ephemeris, the velocities of deep-sky objects given only coordinates
are now the opposite of the Earth's velocity instead of zero. Positions do not
change.

### Earth orientation comes from the IERS EOP 20 C04 series

iers 0.4.0 reads UT1 and polar motion for past dates from the IERS EOP 20 C04
series instead of finals2000A. From 1973, UT1 moves by tens of microseconds
since 1994 and by up to about 5 ms in the 1970s and 1980s, and sidereal time
and horizontal coordinates move by up to 70 mas. To keep the previous values:

```rb
IERS.configure { |config| config.eop_source = :finals }
```

### Elongations are measured between astrometric directions

`SolarSystemBody#elongation`, `#eastern?`, `#western?` and the angle of
greatest elongations were measured between the apparent positions of the body
and the Sun. They are now measured between their astrometric directions,
corrected for light time but not for aberration or light deflection, as IMCCE
computes elongations. Elongations move by up to 42″, most for bodies far from
the Sun in the sky, and Venus's January 2025 greatest elongation by 17
seconds. This does not change `#phase_angle`, `#illuminated_fraction` and
`#apparent_magnitude`, which move for another reason, see below.

### Greatest eclipse follows the angular distance from the shadow axis

`LunarEclipse#instant`, also `#greatest_eclipse_instant`, was the least
distance in kilometres between the Moon's centre and the axis of Earth's
shadow. It is now the least angular distance, as seen from Earth's centre, as
IMCCE dates greatest eclipse. The instant moves by up to 12 seconds for
penumbral eclipses where the Moon passes far from the axis, and by a few
seconds for partial ones. The magnitudes, `#gamma`, `#shadow_axis_distance`
and `#geometry` are taken at the new instant. This change alone does not move
the contacts, which move for another reason, see below. The kind of eclipse
still follows the magnitudes at greatest eclipse, as IMCCE classifies it, so
it changes only for an eclipse that grazes the edge of the umbra or the
penumbra by a few metres.

### The phase angle is measured at the body

`SolarSystemBody#phase_angle` solved the triangle of Meeus with the apparent
directions of the Sun and the body seen from the Earth. It is now the angle at
the body between the Sun, seen from the body when the light left it and
aberrated by the body's velocity around the Sun, and the centre of the Earth,
opposite the apparent direction of the body, as IMCCE computes it for apparent
places. Phase angles of the planets move by up to 23″ and the Moon's by up to
0.84″. `#illuminated_fraction` moves by up to 0.00005 and
`#apparent_magnitude` by up to 0.001.

### Lunar eclipse contacts use a calibrated lunar radius

Lunar eclipse contacts and magnitudes used the IAU eclipse constant k, which
puts the Moon's radius at 1738.09 km, with a 64 km atmosphere added to Earth's
radius for the shadow. Both are now fitted together against IMCCE over the
eclipses from 1973 to 2099: a lunar radius of 1737.9 km and a 64.15 km
atmosphere. The second and third contacts move by up to 7.3 seconds for the
shortest totalities, the other contacts by up to 1.6 seconds, umbral
magnitudes by up to 0.0002 and penumbral ones by up to 0.0003. Greatest
eclipse does not change. The kind of eclipse follows the magnitudes, so it
changes only for an eclipse that grazes the edge of the umbra or the penumbra
by less than 350 metres, and such an eclipse can also appear or disappear.

### Angles round their seconds when formatted

`Angle#str(:dms)`, `Angle#str(:hms)`, `Dms#format` and `Hms#format` round the
seconds to the precision instead of truncating them, so the last digit can go
up by one. A rounding to 60 carries into the minutes and the degrees or hours,
and a value rounding up to a full turn prints as `+360° 0′ 0.0″` or
`24h 0m 0.0s`.

### Event series check their range

`between` raises `Astronoby::IncompatibleArgumentsError` when the range ends
before it starts, for every series. The series of `Sky` targets and
`sky.seasons` used to return an empty array.

`from` raises `Ephem::OutOfRangeError` when it starts before the first date
the ephemeris covers, for every series. Some of them used to start at the
first date covered.

### `Observer` checks its latitude, longitude and elevation

`Observer.new` raises `Astronoby::IncompatibleArgumentsError` when the
latitude or the longitude is not an `Astronoby::Angle`, when the elevation is
not an `Astronoby::Distance`, and when the latitude is beyond 90° north or
south.

### A negative hour applies to the whole angle

`Angle.from_hms(-1, 30, 0)` is now -1.5 hours instead of -0.5, like
`Angle.from_dms`. A negative minute or second does the same, so
`Angle.from_hms(-1, -30, 0)` is still -1.5 hours. `Angle#str(:hms)` and
`Hms#format` show the sign of a negative angle: `"-1h 30m 0.0s"` instead of
`"1h 30m 0.0s"`.

### IAU 2000B nutation constants have moved

`Nutation::NUTATION_TERMS`, `Nutation::IAU2000B_DPSI_CORRECTION` and
`Nutation::IAU2000B_DEPS_CORRECTION` are now `Nutation::IAU2000B::TERMS`,
`Nutation::IAU2000B::PLANETARY_DPSI` and `Nutation::IAU2000B::PLANETARY_DEPS`.
The terms are Floats instead of Integers, still in 0.1 microarcseconds.

### `Util::Maths.quadratic_maximum` and `Util::Maths.linear_interpolate` are removed

The library no longer used them, and they have no replacement. If you call
them, copy them from 0.12.0 into your own code.

### `MeanObliquity::OBLIQUITY_OF_REFERENCE` is removed

Use `MeanObliquity.obliquity_of_reference`, which returns the mean obliquity
at J2000.0 as an `Angle`.

## Upgrading from 0.11.1 to 0.12.0

### Refraction has changed near the horizon

Atmospheric refraction is now computed with Bennett's formula, inverted to
start from the true altitude, as NOVAS does. The formula used until now
expected the apparent altitude below 15° but was given the true one.

Refracted altitudes above 5° move by less than 10″. Closer to the horizon they
are lower than before, by up to 5′ at a true altitude of 0°, and below the
horizon the refraction is now kept at its value at -1°. This affects
`Topocentric#horizontal(refraction: true)`,
`HorizontalTransformation#apply(refraction: true)` and
`AltitudeCrossingCalculator` with `refraction: true`. Rise, set and twilight
times are unchanged.

### `Observer` takes value objects for the temperature and the pressure

`temperature:` is now an `Astronoby::Temperature` and `pressure:` an
`Astronoby::Pressure`, and `Observer#temperature` and `#pressure` return them.
Passing a number raises `Astronoby::IncompatibleArgumentsError`, and so does a
temperature at or below absolute zero or a negative pressure.

```rb
# Before
Astronoby::Observer.new(
  latitude: latitude,
  longitude: longitude,
  temperature: 283.15,
  pressure: 1013.25
)

# After
Astronoby::Observer.new(
  latitude: latitude,
  longitude: longitude,
  temperature: Astronoby::Temperature.from_celsius(10),
  pressure: Astronoby::Pressure.from_millibars(1013.25)
)
```

`Observer::DEFAULT_TEMPERATURE` is now a `Temperature`. The constants used for
the default pressure, `Observer::PRESSURE_AT_SEA_LEVEL`,
`PASCAL_PER_MILLIBAR`, `EARTH_GRAVITATIONAL_ACCELERATION`, `MOLAR_MASS_OF_AIR`
and `UNIVERSAL_GAS_CONSTANT`, have been removed. The default pressure is
`Pressure.at_elevation(elevation, temperature:)`.

### `Refraction` has a single method

`Astronoby::Refraction` is now a module with one method,
`Refraction.angle(altitude:, observer:)`, which takes the true altitude as an
`Angle` instead of horizontal coordinates.

`Refraction.correct_horizontal_coordinates(coordinates:)` has been removed. Use
`Horizontal#refract` instead:

```rb
# Before
Astronoby::Refraction.correct_horizontal_coordinates(coordinates: horizontal)

# After
horizontal.refract
```

`Refraction.new`, `#refract` and `#refraction_angle` have been removed as well,
along with the `LOW_ALTITUDE_BODY_ANGLE` and `ZENITH` constants.

## Upgrading from 0.11.0 to 0.11.1

### Downloads raise on failure

`Astronoby::Ephem.download` and `Astronoby::Orientation.download` now raise
`::Ephem::DownloadError` when the server answers with an error or an IMCCE
archive does not contain the requested kernel. They used to return `true`
either way: after saving the error page in place of the kernel, which only
failed later when loading the file, or without writing anything when the
archive lacked the kernel. If you download kernels at runtime, rescue
`::Ephem::DownloadError` where you handle other download failures. The leading
`::` matters inside `module Astronoby`, where `Ephem` is `Astronoby::Ephem`.

## Upgrading from 0.10.0 to 0.11.0

### Lunar eclipse contacts and magnitudes have changed slightly

Lunar eclipse contacts are now reduced with the IAU eclipse constant
k = 0.2725076 Earth radii, putting the Moon's radius at 1738.09 km, instead of
its physical equatorial radius of 1737.4 km. This is what IMCCE and NASA reduce
eclipses with. The atmospheric enlargement of Earth's shadow has been
recalibrated alongside it, from 1/99 of Earth's radius to a 64 km shell.

The two constants have to move together: either one alone makes agreement with
IMCCE worse, because the old 1/99 enlargement was partly compensating for the
smaller lunar radius. Together they cut the contact-time error against IMCCE by
more than half, and the worst case over the 2026 to 2048 eclipses from 8.9
seconds to 2.2 seconds.

Contact times may shift by a second or two, and the magnitudes by up to about
0.001. Greatest eclipse, `#gamma` and `#shadow_axis_distance` are unaffected,
since they depend on neither constant.

### `EclipsePhase` is now `LunarEclipsePhase`

`Astronoby::EclipsePhase` has been renamed to `Astronoby::LunarEclipsePhase`.
Its geometry is a `LunarEclipseGeometry`, so the class was never general to
every kind of eclipse, and the old name reserved a place that solar eclipses
will need.

### A lunar eclipse and its phases are built from fewer values

`Astronoby::LunarEclipsePhase.new` requires `starting_geometry:` and
`ending_geometry:`, and `Astronoby::LunarEclipse.new` requires `geometry:`,
each an `Astronoby::LunarEclipseGeometry`.

`LunarEclipse.new` no longer accepts `umbral_magnitude:`,
`penumbral_magnitude:`, `gamma:` or `shadow_axis_distance:`. All four are now
read off the geometry at greatest eclipse, so an eclipse can no longer be
built holding values that contradict its own geometry. The readers are
unchanged.

Both objects are built by `Astronoby::LunarEclipseCalculator`, so this only
affects code constructing them directly.

### `LunarEclipse#greatest_eclipse` is now `#greatest_eclipse_instant`

The method returns an `Astronoby::Instant`, not an eclipse. `#instant` remains
available and is the same value.

### `LunarEclipsePhase#duration` is no longer rounded

The duration was rounded to whole seconds. It is now measured on the
terrestrial time scale, which is continuous, so it is unaffected by a leap
second falling inside the phase, and it keeps the fraction of a second.
`#duration.seconds` may now return a Float with a fractional part.

### Equatorial coordinates carry the epoch of the frame they came from

`#equatorial` reported the J2000 epoch on every reference frame, including
frames referred to the equator and equinox of date. Precessing a mean of date,
apparent, topocentric or TEME place was therefore a no operation rather than
removing the precession accumulated since J2000, and `GeocentricParallax`
carried the wrong epoch into anything derived from one.

`MeanOfDate`, `Apparent`, `Topocentric` and `Teme` now report their own
instant as the epoch, through a new `#epoch` reader on `ReferenceFrame`.
`Geometric` and `Astrometric` are unchanged, since both are built on the ICRS
and were already right.

Code passing an of date coordinate to
`Precession.for_equatorial_coordinates` will now get a precessed result where
it previously got the coordinate back nearly unchanged.

### Twilight times are computed from altitude crossings

`TwilightCalculator` is now built on `AltitudeCrossingCalculator`, which finds
the instant the Sun's centre reaches each altitude directly. The previous
approach was an approximation that could be off by tens of seconds.

Times change slightly: up to about 30 seconds at the standard angles, and up to
about 100 seconds with `time_for_zenith_angle` and custom angles. The new
values agree with IMCCE, JPL Horizons and Skyfield. Results are still rounded
to the second.

When the Sun doesn't rise or set, as in a polar night, the twilight that does
happen is now returned instead of `nil`. A twilight that never happens, such as
astronomical twilight at high latitude in midsummer, is still `nil`.

`TwilightCalculator#event_on` is about 1.8 times slower than before, from around
4 to around 7.5 milliseconds for one day. The previous version approximated the
Sun's position from a single evaluation, which could be off by up to 30
seconds. This one solves for the real crossing, evaluating the Sun's position
about 20 times, and agrees with IMCCE, JPL Horizons and Skyfield to the second.

### Rise, transit and set times are no longer late

The refinement of a rise, transit or set time could only move its estimate
forward in time. An estimate that overshot its event was never brought back, so
settings and transits came out up to a few minutes late depending on the window
asked for. Moon transits now agree with Skyfield to the second. Expect Moon
times to move by up to a few minutes, and Sun and planet times by a few
seconds.

### Event times are located more precisely

Bisection accepted a root once its bracket fell under 0.864 seconds, so a
reported time could sit up to 0.43 seconds from the root of the model it came
from. It now bisects to under a millisecond. Conjunction and opposition times
may move by a fraction of a second, and a time that sat near a whole second
may round to the next one.

A sample landing exactly on a root is also no longer missed, and bisection
stops if a bracket reaches the resolution of a Float rather than looping.

### New `horologium` dependency, and `iers` raised to 0.3.1

The TAI and TDB time scales are now computed by the
[`horologium`](https://github.com/rhannequin/horologium) gem, which owns the
scales that convert by definition or by model. UT1 stays in Astronoby: it
follows the actual rotation of the Earth rather than a definition, and comes
from `Astronoby::DeltaT`. Nothing else about time changes, and `Instant#tt`,
`#to_time`, `#to_date`, `#to_datetime`, `#delta_t`, `#gmst`, `#gast`, `#lmst`
and `#last` are untouched.

`horologium` requires `iers` 0.3.1, so the minimum `iers` version is raised
from 0.1 to 0.3.1. One `iers` API Astronoby used did change on the way: `iers`
0.3.0 stopped attaching an `available_range` to the `OutOfRangeError` that
`DeltaT.at` raises for a date it cannot answer. Astronoby reads the end of the
published series directly now, so ΔT past that end still comes back as the last
measured value rather than 0.

Astronoby pins the precision it asks `horologium` for, so an application that
calls `Horologium.configure` for its own purposes cannot change what Astronoby
computes.

### `Instant#tdb` now returns Barycentric Dynamical Time

`tdb` previously returned Terrestrial Time unchanged, documented in the source
as an approximation. It now returns real TDB, from the Fairhead and Bretagnon
series that ERFA uses. The two scales differ by up to about 1.7 milliseconds.

```rb
instant = Astronoby::Instant.from_terrestrial_time(2460796)

# Before
instant.tdb          # => 2460796

# After
instant.tdb.to_f     # => 2460796.000000017
```

`Precession` is now evaluated in TT, as SOFA and ERFA do. It read `tdb` before,
which was TT under another name, so precession results are unchanged.

### `Instant#tai` and `#tdb` return a `Rational`

Both are read as a `Rational` rather than a `Float`. A Julian Date is around
2.46 million, so a single `Float` rounds to about 47 microseconds of the day,
which is more than the whole TDB - TT correction. Call `to_f` where a `Float`
is what you want.

`tai` is now exactly 32.184 seconds behind TT. It was within a few femtoseconds
of that for an instant built from an `Integer` or a `Rational`, the offset
having been built from a `Float` literal, and up to 47 microseconds off for one
built from a `Float`, where the result came back as a `Float` too. So the type
changes in that last case, and `tai.to_f` can land one `Float` step from where
it used to, closer to the true value.

### Drop of `Constants::TAI_TT_OFFSET`

`Astronoby::Constants::TAI_TT_OFFSET` has been removed. The offset between TAI
and TT is `horologium`'s to hold now, and Astronoby no longer names it.

### `Util::Time.terrestrial_universal_time_delta` replaced by `DeltaT.at`

Delta T (TT - UT1) now has its own namespace instead of living in
`Astronoby::Util::Time`. The returned value is unchanged.

```rb
# Before
Astronoby::Util::Time.terrestrial_universal_time_delta(time)

# After
Astronoby::DeltaT.at(time)
```

`Astronoby::Util::Time` keeps `decimal_hour_to_time`.

## Upgrading from 0.9.0 to 0.10.0

### Minimum Ruby version bumped to 3.2.0

The minimum required Ruby version is now 3.2.0 (previously 3.0.0), due to the
new `iers` gem dependency.

### Delta T and GMST now use IERS data

Delta T (TT - UT1) is now computed from IERS data via the
[`iers`](https://github.com/rhannequin/iers) gem instead of hardcoded lookup
tables. Greenwich Mean Sidereal Time (GMST) is now computed using the IERS
Conventions 2010 ERA-based expression instead of the Duffett-Smith polynomial.

Both changes improve accuracy significantly (Delta T error reduced from ~0.5s
to ~0.001s, GMST error reduced by 600-2200x vs Skyfield). As a result,
computed values for sidereal times, horizontal coordinates, and
rise/transit/set times may differ slightly from previous versions.

The `iers` gem ships with bundled data files. See
[IERS Data](docs/iers.md) for details on data coverage and updates.

### `SolarSystemBody` initialization is now lazy

`SolarSystemBody#initialize` no longer eagerly computes geometric positions,
light-time corrections, or Sun data. All computations are now deferred until
the corresponding method is first called. This means ephemeris-related errors
will surface on first property access rather than during instantiation.

### `SolarSystemBody#geometric` is now a lazy method

`geometric` was previously exposed via `attr_reader` and eagerly computed in
`initialize`. It is now a lazy memoized method. The public interface is
unchanged: `body.geometric` still returns a `Geometric` object.

### `SolarSystemBody#ephem` is now publicly accessible

The `ephem` object passed to `initialize` is now exposed via `attr_reader`.

### `ReferenceFrame#center_identifier` replaced by `#center`

Every reference frame previously exposed `#center_identifier`, an `Integer`
(e.g. `Astronoby::SolarSystemBody::EARTH`) for barycentric/geocentric frames or
a `[longitude, latitude]` array for topocentric frames. It is replaced by
`#center`, which returns an `Astronoby::Center` value object.

```rb
# Before
frame.center_identifier # => 399 or [longitude, latitude]

# After
frame.center                 # => #<Astronoby::Center ...>
frame.center.geocentric?     # => true
frame.center == Astronoby::Center.geocentric # => true
frame.center.observer        # => the Observer, for topocentric frames
```

Two topocentric centers are equal when their observers share the same
latitude, longitude and elevation (atmospheric parameters are ignored).

### `Sun#equation_of_time` now returns a `Duration`

Lengths of time are now wrapped in a new `Astronoby::Duration` value object,
consistent with `Angle`, `Distance` and `Velocity`. As a result,
`Sun#equation_of_time` returns an `Astronoby::Duration` instead of an
`Integer` of seconds. Call `#seconds` to get the previous value.

```rb
# Before
sun.equation_of_time # => -185

# After
sun.equation_of_time         # => #<Astronoby::Duration ...>
sun.equation_of_time.seconds # => -185
sun.equation_of_time.minutes # => -3.08...
```

A `Duration` can be built with `from_seconds`, `from_minutes`, `from_hours`
and `from_days`, and read back in any of those units. It is immutable,
comparable, and supports `+` and `-`.

`EclipsePhase#duration`, also introduced in this release, returns an
`Astronoby::Duration` as well.

## Upgrading from 0.8.0 to 0.9.0

### Constant `MINUTES_PER_DEGREE` renamed

The constant `Constants::MINUTES_PER_DEGREE` has been renamed to
`Constants::ARC_MINUTES_PER_DEGREE` to clarify its purpose. The value remains
unchanged (`60.0`).

### Signature change in `RiseTransitSetCalculator`

The `RiseTransitSetCalculator` constructor's `ephem` key argument is not
mandatory anymore. This allows to support bodies that don't require ephemerides
(e.g. deep-sky objects).

### Sidereal time API change

It is is now preferred to use `Instant#gmst`, `Instant#gast`, `Instant#lmst` and
`Instant#last` to get sidereal times.

It is also possible to use dedicated classes:
- `GreenwichMeanSiderealTime`
- `GreenwichApparentSiderealTime`
- `LocalMeanSiderealTime`
- `LocalApparentSiderealTime`

## Upgrading from 0.7.0 to 0.8.0

### Benchmark directory changed

The precision benchmark has been moved to `benchmarks`.

### `Epoch` refactored into `JulianDate`

The `Epoch` class has been removed and replaced by `JulianDate`. This change is
meant to clarify the purpose of the class, which is to represent a Julian date
and not an epoch.

* Method `#to_utc` has been dropped in favor as is was ambiguous regarding the
  timescale used.
* Therefore, constant `JULIAN_DAY_NUMBER_OFFSET` has also been dropped.
* `MeanObliquity::for_epoch` was renamed to `::at` and now takes an `instant` as
  parameter
* `MeanObliquity::obliquity_of_reference_in_milliarcseconds` was renamed to
  `::obliquity_of_reference_in_arcseconds`
* `TrueObliquity::for_epoch` was renamed to to `::at` and now takes an
  `instant` as parameter
* `Coordinates::Equatorial#to_ecliptic` method now takes an `instant` as
  parameter

### `#angular_diameter` moved from topocentric position to body

Previously accessible from the topocentric reference frame, the angular diameter
of a Solar System body is now accessible from the body itself.

## Upgrading from 0.6.0 to 0.7.0

### Signature change for `Sun` and `Moon`

Both classes are now initialized with the key arguments `ephem` and `instant`.
`ephem` comes from `Ephem.load` which provides the raw geometric data for Solar
System bodies. `instant` is an instance of `Instant`, the new concept for
representing an instant in time.

```rb
Astronoby::Ephem.download(name: "de421.bsp", target: "tmp/de421.bsp")
ephem = Astronoby::Ephem.load("tmp/de421.bsp")

time = Time.utc(2025, 6, 19, 12, 0, 0)
instant = Astronoby::Instant.from_time(time)

sun = Astronoby::Sun.new(instant: instant, ephem: ephem)
```

Learn more on [ephem].

[ephem]: https://github.com/rhannequin/astronoby/wiki/Ephem

### Drop of methods for `Sun`

`Sun` doesn't expose the following class and instance methods anymore:
* `::equation_of_time` (replaced with `#equation_of_time`)
* `#epoch` (replaced with `#instant`)
* `#true_ecliptic_coordinates` (replaced with `#ecliptic` on reference frames)
* `#apparent_ecliptic_coordinates` (replaced with `#ecliptic` on reference frames)
* `#horizontal_coordinates` (replaced with `#horizontal` on the Topocentric reference frame)
* `#observation_events`
* `#twilight_events`
* `#earth_distance` (replaced with `#distance` on referential frames)
* `#angular_size` (replaced with `#angular_diameter` on referential frames)
* `#true_anomaly`
* `#mean_anomaly`
* `#longitude_at_perigee`
* `#orbital_eccentricity`

Learn more on [reference frames].

[reference frames]: https://github.com/rhannequin/astronoby/wiki/Reference-Frames

### Drop of instance methods for `Moon`

`Moon` doesn't expose the following nstance methods anymore:
* `#apparent_ecliptic_coordinates` (replaced with `#ecliptic` on reference frames)
* `#apparent_equatorial_coordinates` (replaced with `#equatorial` on reference frames)
* `#horizontal_coordinates` (replaced with the Apparent and Topocentric reference frames)
* `#distance` (replaced with `#distance` on referential frames)
* `#mean_longitude`
* `#mean_elongation`
* `#mean_anomaly`
* `#argument_of_latitude`
* `#phase_angle`
* `#observation_events`

### Signature change for `Aberration`

`Aberration` is now initialized with the key arguments `astrometric_position`
and `observer_velocity`. `astrometric_position` is a position vector
(`Astronoby::Vector<Astronoby::Distance>`) available from any referential frame
with the `#position` method.`observer_velocity` is a velocity vector
(`Astronoby::Vector<Astronoby::Distance>`) available from any referential frame
with the `#velocity` method.

`observer_velocity` is meant to be a geometric velocity, while
`astrometric_position` is meant to be an astrometric position.

```rb
time = Time.utc(2025, 4, 1)
instant = Astronoby::Instant.from_time(time)
ephem = Astronoby::Ephem.load("de421.bsp")
earth = Astronoby::Earth.new(instant: instant, ephem: ephem)
mars = Astronoby::Mars.new(instant: instant, ephem: ephem)
earth_geometric_velocity = earth.geometric.velocity
mars_astrometric_position = mars.astrometric.position

aberration = Astronoby::Aberration.new(
  astrometric_position: mars_astrometric_position,
  observer_velocity: earth_geometric_velocity
)
```

### Signature change for `Angle#to_dms` and `Angle#to_hms`

`Angle#to_dms` and `Angle#to_hms` don't have arguments anymore. The angle value
is now taken from the object itself. This was a misbehavior in the previous
implementation.

```rb
angle = Astronoby::Angle.from_degrees(45.0)
dms = angle.to_dms

dms.format
# => "+45° 0′ 0.0″"
```

### Signature change for `EquinoxSolstice`

`EquinoxSolstice.new` now takes an additional argument expected to be an ephem
(`Astronoby::Ephem`).

### Signature change for `Nutation`

The expected `epoch` (`Astronoby::Epoch`) argument has been replaced by an
`instant` (`Astronoby::Instant`) key argument.

### Drop of `Nutation::for_ecliptic_longitude` and `Nutation::for_obliquity_of_the_ecliptic`

`Nutation::for_ecliptic_longitude` and `Nutation::for_obliquity_of_the_ecliptic`
methods have been removed. The `Nutation` class now exposes the
`#nutation_in_longitude` and `#nutation_in_obliquity` instance methods which 
both return an angle (`Astronoby::Angle`).

### Signature change for `Precession`

The expected `coordinates` and `epoch` (`Astronoby::Epoch`) key arguments have
been replaced by an `instant` (`Astronoby::Instant`) key argument.

### Drop of `Precession#for_equatorial_coordinates` and `Precession#precess`

`Precession#for_equatorial_coordinates` and `Precession#precess` methods have
been refactoed into class methods.

### Drop of `Coordinates::Horizontal#to_equatorial`

`Coordinates::Horizontal#to_equatorial` has been removed as equatorial
coordinates are now available from the reference frames.

### Drop of instance methods for `Coordinates::Ecliptic`

`Coordinates::Ecliptic#to_true_equatorial` and
`Coordinates::Ecliptic#to_apparent_equatorial` have been removed as
equatorial coordinates are now available from the reference frames.

### Drop of `Coordinates::Equatorial#to_epoch`

`Coordinates::Equatorial#to_epoch` has been removed.

### Drop of `Events::ObservationEvents`

`Events::ObservationEvents` has been removed. The rising, transit and setting 
times can now be calculated using `RiseTransitSetCalculator`.

```rb
ephem = Astronoby::Ephem.load("inpop19a.bsp")
observer = Astronoby::Observer.new(
  latitude: Astronoby::Angle.from_degrees(48),
  longitude: Astronoby::Angle.from_degrees(2)
)
date = Date.new(2025, 4, 24)

calculator = Astronoby::RiseTransitSetCalculator.new(
  body: Astronoby::Sun,
  observer: observer,
  ephem: ephem
)

event = calculator.event_on(date)

event.rising_time
# => 2025-04-24 04:45:42 UTC

event.transit_time
# => 2025-04-24 11:50:04 UTC

event.setting_time
# => 2025-04-24 18:55:24 UTC
```

### Drop of `RiseTransitSetIteration`

`RiseTransitSetIteration` has been removed as it was only used by
`Events::ObservationEvents`.

### Drop of `Events::TwilightEvents`

`Events::TwilightEvents` has been removed. The twilight times can now be
calculated using `TwilightCalculator`.

```rb
ephem = Astronoby::Ephem.load("inpop19a.bsp")
observer = Astronoby::Observer.new(
  latitude: Astronoby::Angle.from_degrees(48),
  longitude: Astronoby::Angle.from_degrees(2)
)
date = Date.new(2025, 4, 24)

calculator = Astronoby::TwilightCalculator.new(
  observer: observer,
  ephem: ephem
)

event = calculator.event_on(date)
# Returns a Astronoby::TwilightEvent object

event.morning_astronomical_twilight_time
# => 2025-04-24 02:43:38 UTC

event.morning_nautical_twilight_time
# => 2025-04-24 03:30:45 UTC

event.morning_civil_twilight_time
# => 2025-04-24 04:12:38 UTC

event.evening_civil_twilight_time
# => 2025-04-24 19:27:34 UTC

event.evening_nautical_twilight_time
# => 2025-04-24 20:09:27 UTC

event.evening_astronomical_twilight_time
# => 2025-04-24 20:56:34 UTC
```

### Drop of `EphemerideLunaireParisienne`

`EphemerideLunaireParisienne` has been removed.

### Drop of `Util::Astrodynamics`

`Util::Astrodynamics` has been removed.

### Drop of `Util::Maths.interpolate` and `Util::Maths.normalize_angles_for_interpolation`

`Util::Maths.interpolate` and `Util::Maths.normalize_angles_for_interpolation`
have been removed.

### Drop of `Constants::SECONDS_PER_DEGREE`

`Constants::SECONDS_PER_DEGREE` has been removed.

## Upgrading from 0.5.0 to 0.6.0

No breaking changes.

## Upgrading from 0.4.0 to 0.5.0

### `Sun#horizontal_coordinates` method signature changed ([#69])

`Astronoby::Sun#horizontal_coordinates` expects an `observer`
(`Astronoby::Observer`) key argument instead of `latitude` and `longitude`
angles.

[#69]: https://github.com/rhannequin/astronoby/pull/69

### `Sun#distance` now returns an `Astronoby::Distance` ([#78])

[#78]: https://github.com/rhannequin/astronoby/pull/78

### `Coordinates::Equatorial#to_horizontal` method signature changed ([#69])

`Astronoby::Coordinates::Equatorial#to_horizontal` expects an `observer`
(`Astronoby::Observer`) key argument instead of `latitude` and `longitude`
angles.

### `Coordinates::Horizontal` constructor and attributes changed ([#69])

`Astronoby::Coordinates::Horizontal::new` now expects an `observer`
(`Astronoby::Observer`) key argument instead of `latitude` and `longitude`,
and therefore now exposes `#observer` instead of `#latitude` and `#longitude`.

### `GeocentricParallax#angle` method signature changed ([#78])

`Astronoby::GeocentricParallax#angle`'s key argument `distance` is now
expected to be an instance of `Astronoby::Distance` instead of a `Numeric`.

### `GeocentricParallax#for_equatorial_coordinates` method signature changed ([#69])

`Astronoby::GeocentricParallax#for_equatorial_coordinates` expects an
`observer` (`Astronoby::Observer`) key argument instead of `latitude`,
`longitude` and `elevation`.

### `Observer` constructor changed ([#78])

`Astronoby::Observer::new`'s key argument `distance` is now expected to be
an instance of `Astronoby::Distance` instead of a `Numeric`.

### `Refraction` methods signatures changed ([#69])

`Astronoby::Refraction`'s constructor doesn't accept the `observer` key
argument anymore. Therefore, the methods `::angle` and
`::correct_horizontal_coordinates` neither.

## Upgrading from 0.3.0 to 0.4.0

### `Body` class removed ([#50])

The different behaviors from `Body` have been moved to other classes like
`Events::ObservationEvents`.

[#50]: https://github.com/rhannequin/astronoby/pull/50

### Rising and setting times and azimuths removed from `Sun` ([#60])

`#rising_time`, `#rising_azimuth`, `#setting_time` and `#setting_azimuth`
have been removed from `Astronoby::Sun` and moved to
`Astronoby::Events::ObservationEvents`.

[#60]: https://github.com/rhannequin/astronoby/pull/60

### `Sun` constructor changed ([#64])

The `Sun` constructor now doesn't accept the `epoch` key argument anymore,
but only a new `time` key argument.

[#64]: https://github.com/rhannequin/astronoby/pull/64

## Upgrading from 0.2.0 to 0.3.0

### `Sun#ecliptic_coordinates` method removed (#41)

Removed in favor of `#true_ecliptic_coordinates` and
`#apparent_ecliptic_coordinates`.

### `Coordinates::Ecliptic#to_horizontal` method removed (#41)

Removed in favor of `#to_true_horizontal` and
`#to_apparent_horizontal`.

### `Sun#true_ecliptic_coordinates` method added (#41)

Returns the true ecliptic coordinates for the date's epoch.

### `Sun#apparent_ecliptic_coordinates` method added (#41)

Returns the apparent ecliptic coordinates for the date's epoch, including
corrections for the nutation and aberration.

### `Coordinates::Ecliptic#to_true_horizontal` method added (#41)

Returns the true equatorial coordinates for ths date's epoch.

### `Coordinates::Ecliptic#to_apparent_horizontal` method added (#41)

Returns the apparent equatorial coordinates for the date's epoch, including
corrections for the obliquity.

### `Angle::as_radians` renamed into `Angle::from_radians` (#43)

Behaviour not changed.

### `Angle::as_degrees` renamed into `Angle::from_degrees` (#43)

Behaviour not changed.

### `Angle::as_hours` renamed into `Angle::from_hours` (#43)

Behaviour not changed.

### `Angle::as_dms` renamed into `Angle::from_dms` (#43)

Behaviour not changed.

### `Angle::as_hms` renamed into `Angle::from_hms` (#43)

Behaviour not changed.

## Upgrading from 0.1.0 to 0.2.0

### `Observer` class added (#29)

The `Observer` class aims to represent an observer's location and local
parameters such as the temperature and astmospheric pressure.

### `Refraction` constructor changed (#29)

`Refraction.new` now takes the following arguments:

* `coordinates` (`Coordinates::Horizontal`)
* `observer` (`Observer`)

### `Refraction::for_horizontal_coordinates` removed (#29)

Please now use `Refraction.correct_horizontal_coordinates`.

### `Refraction::angle` added (#29)

This returns a refraction angle (`Angle`) based on an observer (`Observer`)
and the horizontal coordinates (`Coordinates::Horizontal`) of a body in the sky.

### `apparent` argument added to `Body::rising_time` (#29)

With a default value of `true`, this new argument will make consider a
default vertical refraction angle or not.

### `apparent` argument added to `Body::setting_time` (#29)

With a default value of `true`, this new argument will make consider a
default vertical refraction angle or not.

### `Sun::equation_of_time` method added (#40)

Returns the equation of time for a given date.

### `Sun#distance` method added (#30)

Returns the approximate Earth-Sun distance in meters (`Numeric`).

### `Sun#angular_size` method added (#30)

Returns the apparent Sun's angular size (`Angle`).

### `Sun#true_anomaly` method added (#32)

Returns the apparent Sun's true anomaly (`Angle`).

### `Sun#longitude_at_perigee` method added (#32)

Returns the apparent Sun's longitude (`Angle`) at its perigee.

### `Sun#rising_time` method added (#35)

Returns the UTC `Time` of the sunrise.`

### `Sun#rising_azimuth` method added (#39)

Returns the Sun's azimuth (`Angle`) at sunrise.

### `Sun#setting_time` method added (#35)

Returns the UTC `Time` of the sunset.

### `Sun#setting_azimuth` method added (#39)

Returns the Sun's azimuth (`Angle`) at sunset.

### Added comparison methods to `Angle` (#21)

With the inclusion of `Comparable`, comparison methods such as `#==`, `#<`,
`#>`, `#<=`, `#>=`, `#!=`, `#<=>` have been added to `Angle`.

### `GeocentricParallax` class added

Calculates the equatorial horizontal parallax for an observed body. The
class provided two class methods:
- `::angle` which returns the parallax angle
- `::for_equatorial_coordinates` which correct equatorial coordinates with
  the parallax correction

### `EquinoxSolstice` class added

This class exposes `::march_equinox`, `::june_solstice`,
`::september_equinox` and `::december_soltice` that all require a year
(`Integer`) as parameter and return a date-time (`Time`) computed for the event.

### `Util::Time` class dropped

Time-related utility functions have been deleted, in favor of new classes
(see below).

### `GreenwichSiderealTime` class added

Enables to instantiate a GST from UTC, or convert a GST to UTC.

### `LocalSiderealTime` class added

Enables to instantiate a LST from GST, or convert a LST to GST.
