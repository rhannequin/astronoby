# Accuracy

Astronoby is compared with [Opale], the ephemeris service of the Laboratoire Temps Espace (LTE, formerly IMCCE) at Paris Observatory. Opale is built on CALCEPH and OpenFA, and lets every step of the reduction be fixed on its own, so each step of Astronoby is compared separately and a difference can be traced to the step it comes from. The phase angle and the illuminated fraction are compared on their own, see [Illumination](#illumination). The events Astronoby finds, from Moon phases to rise and set times, are compared with Opale's phenomena in the same way, see [Events](#events).

## Method

Both sides read the same ephemeris, INPOP19a (`theory=INPOP19A` on Opale, `spec/support/data/inpop19a.bsp` on Astronoby), so ephemeris differences do not hide reduction differences.

Each layer is compared with one Opale configuration of the `/v1/positions` endpoint, as Cartesian coordinates in km:

| Layer | Step | Astronoby | Opale |
|---|---|---|---|
| `geometric` | Ephemeris and chaining of segments | `#geometric` | `places=geometric`, `frame=BCRF`, observer at the barycentre |
| `astrometric` | Light time | `#astrometric` | `places=astrometric`, `frame=GCRF` |
| `apparent_gcrs` | Deflection and aberration | `#apparent`, rotated back to the GCRS axes | `places=apparent`, `frame=GCRF` |
| `apparent` | Precession and nutation | `#apparent` | `places=apparent`, `frame=TrueOfDate` |
| `topocentric` | Parallax and UTC | `#observed_by` | `places=apparent`, `frame=TrueOfDate`, geodetic observer, `timescale=UTC` |
| `horizontal` | Earth rotation | `#observed_by(...).horizontal` | `places=apparent`, `frame=LocalCelestiodeticENU`, geodetic observer, `timescale=UTC` |

Bodies are the Sun, the Moon and the planets, with the Earth in the geometric layer. Planets are barycentres, as Astronoby reads them.

Dates in TT are spread over the span of the ephemeris file (1900 to 2100), with a denser sample from 2024 to 2028. Dates in UTC run from 1973-01-02, where the IERS series Astronoby reads begins, to August 2026, before the end of the measured values bundled with iers 0.4.0, so that UT1 is measured on both sides. The observers are on the equator, at 48.9° N, at 33.9° S and at 78.2° N.

The reference data lives in `accuracy/fixtures`, one CSV file per layer. It comes from OPALE - Space Service of the Paris Observatory, retrieved on 2026-11-27 for the layers, and is released under the [Licence Ouverte 2.0]. The comment lines at the top of each file repeat this credit and give the Opale API and library versions, the retrieval date and every request URL.

For every layer and body, the comparison reports the angle between the two position vectors, in milliarcseconds (mas), and the difference in range, in metres, each as maximum, root mean square and 99th percentile. A layer fails when a maximum goes over its tolerance. Tolerances are set in `accuracy/layers.rb` just above the differences explained below, with their own values for the Sun, the Moon, the Earth or Mercury where their differences are well apart from those of the other bodies, so that the comparison also catches regressions.

## Running the comparison

Compare Astronoby with the fixtures, for all layers or some of them:

```
bundle exec rake accuracy:compare
bundle exec rake accuracy:compare[apparent,horizontal]
```

The task runs in CI on pushes to `main`, on pull requests and when a release is published.

The task also writes the results to `tmp/accuracy/report.json`, for the checks it ran. The report gives the versions of Astronoby, Ruby, ephem, iers and horologium, the commit and whether the working tree had uncommitted changes, the ephemeris, and for each check the Opale endpoint, the fixture with the Opale versions and retrieval date it records, the configuration compared, and for each body and event the count, the maximum, root mean square and 99th percentile of each difference with its unit and tolerance. It is marked as complete when every check ran without error. A check that raised is recorded with its error, the checks after it still run, and the task fails once they are done. CI keeps it as the `accuracy-report` artifact of each run, with the pull request's head commit, although the code compared is that commit merged into `main`. It also attaches it to each GitHub release as `accuracy-report.json`, which [accuracy.siderealcode.net](https://accuracy.siderealcode.net/) is built from. The report is attached even when a check is over its tolerance or raised, since it says so.

Download the fixtures again from Opale (about 20 minutes for all of them, one request at a time with a pause of a second after each):

```
bundle exec rake accuracy:fetch
bundle exec rake accuracy:fetch[topocentric,moon_phases]
```

Event responses are kept in `tmp/accuracy` until their fixture is written, so a download that stops halfway and is started again within a day, while Opale's version is unchanged, does not request them again. A request Opale takes more than two minutes to answer is not sent again.

Every Monday, CI runs `bundle exec rake accuracy:opale_version`, which asks Opale's `/status` endpoint for its library version and compares it with the one the fixtures record. When they differ, it opens an issue to download the fixtures again, once per library version: an issue closed without fetching is not opened again until the library changes once more. When the versions match again, or a newer library replaces the one an open issue names, that issue is closed. A new API version alone does not open one. GitHub turns off scheduled workflows after 60 days without activity in the repository; the Actions tab turns this one back on.

UT1 values for past dates get revised, so the UTC layers can move slightly from one download to the next.

## Results

Fixtures retrieved on 2026-11-27, from Opale API 2026.11.09 and library 2026.10.3, compared with ephem 0.6.1, iers 0.4.1 and horologium 0.2.1. Maximum differences:

| Layer | Sun | Moon | Planets |
|---|---|---|---|
| `geometric` | < 0.001 mas, < 0.001 m | < 0.001 mas, 0.002 m | < 0.001 mas, 0.004 m |
| `astrometric` | < 0.001 mas, < 0.001 m | 0.010 mas, 0.018 m | 0.004 mas, 0.020 m |
| `apparent_gcrs` | < 0.001 mas, < 0.001 m | 0.011 mas, 0.018 m | 0.010 mas, 0.020 m |
| `apparent` | 7.0 mas, < 0.001 m | 7.0 mas, 0.018 m | 7.1 mas, 0.020 m |
| `topocentric` | 2.4 mas, 15 m | 9.6 mas, 15 m | 2.4 mas, 16 m |
| `horizontal` | 0.77 mas, 15 m | 9.3 mas, 15 m | 0.86 mas, 16 m |

Two planet samples behind the solar disk are left out of the topocentric and horizontal statistics and printed on their own, see below. The full tables are printed by `rake accuracy:compare`.

## Known differences

### Time argument of the ephemeris

Astronoby reads the ephemeris at TDB, as Opale does, with the Julian date split in two Floats. TDB differs from TT by up to 1.7 ms, in which Mercury moves up to 100 m around the barycentre, so reading at TT put the distances of the planets up to 81 m away from Opale's.

The light time is subtracted from that split TDB, and not from a single Float Julian date, which resolves about 40 µs. In that time the Moon moves about 1.2 m around the barycentre, 0.65 mas seen from the Earth, and a retarded instant rounded to a Float put the astrometric Moon up to 1.3 mas away from Opale.

### Nutation and precession

Astronoby uses the IAU 2000B nutation by default, the 77 largest terms of IAU 2000A. Between 1900 and 2100, its nutation in longitude is within 2.8 mas of IAU 2006/2000A and its nutation in obliquity within 1.2 mas. With the precession below, that makes the 2.4 mas of the topocentric layer.

With `config.nutation_model = :iau2006a`, Astronoby uses the full IAU 2000A nutation adjusted for the IAU 2006 precession, and its precession and nutation matrix is within 0.001 mas of ERFA's `pnm06a`. The apparent layer then goes down to 6.5 mas, the topocentric layer to 0.65 mas for the Sun and the planets and 9.4 mas for the Moon, and the horizontal layer to 0.26 mas and 9.3 mas. The `apparent_iau2006a`, `topocentric_iau2006a` and `horizontal_iau2006a` layers check these figures against the fixtures of the apparent, topocentric and horizontal layers.

What remains in the apparent and topocentric layers is the precession. Opale's true equator and equinox of date follows the IAU 2000 precession, as ERFA's `pnm00a`, and Astronoby the IAU 2006 precession, the current IAU model. The two frames are within 0.01 mas at J2000 and move apart away from it: 0.3 mas in 1973, 0.56 mas in 2025, 5.1 mas in 1900 and 6.4 mas in 2100.

### Polar motion of the observer

Unlike Opale, Astronoby applies polar motion when it places the observer in the celestial frame, as the IERS Conventions do. This moves the observer by up to 17 m, which changes the topocentric range by up to 16 m and moves the Moon by up to 9 mas. Without polar motion, every range would be within 0.2 m, and with the IAU 2006/2000A nutation the topocentric Moon would be within 0.63 mas, as close as the Sun.

### Sidereal time

Greenwich apparent sidereal time is Greenwich mean sidereal time plus the equation of the equinoxes: the nutation in longitude projected on the equator, Δψ cos εA, and the complementary terms of the IERS Conventions (2010), which reach 2.65 mas. With the IAU 2006/2000A nutation, it is within 0.01 mas of ERFA's `gst06a` between 1973 and 2026.

In horizontal coordinates, the hour angle is the apparent sidereal time minus the right ascension, so the motion of the equinox along the equator cancels out. The position of the true pole, set by the precession and the nutation, remains, which is why the horizontal layer is 0.86 mas with IAU 2000B and 0.26 mas with IAU 2006/2000A. That 0.26 mas grows away from J2000, 0.07 mas around 2000 and 0.26 mas in the 1970s, as the gap between the IAU 2000 and IAU 2006 precessions does.

### UT1

Opale and Astronoby both read UT1 for past dates from the IERS EOP 20 C04 series, Astronoby through iers 0.4. With `IERS.configure { |config| config.eop_source = :finals }`, UT1 comes from finals2000A, which differs from C04 by up to about 4.7 ms in the 1970s and 1980s and by tens of microseconds since 1994, and the horizontal layer goes up to 67 mas.

### Behind the solar disk

Two UTC samples have a planet 0.14° to 0.17° from the centre of the Sun, behind its disk: Mercury on 2002-11-14 and Uranus on 2026-05-22. The light of a target there never reaches the observer, and the deflection formula grows without bound towards the centre of the disk. Astronoby fades the deflection to zero from the limb inward, while Opale does not fade it, so the two differ by 286 mas for Mercury and 1064 mas for Uranus. These two samples are left out of the statistics of the topocentric and horizontal layers, so that Mercury and Uranus are held to the same tolerance as the other planets, and `rake accuracy:compare` prints them on their own.

### UT1 before 1973

The Earth orientation values that Astronoby reads start on 1973-01-02. Before that, and after the last predicted value, Greenwich mean sidereal time falls back to a polynomial in UT1, with UT1 taken from ΔT. The polynomial is within a few milliseconds of the IERS expression, and ΔT is only estimated before 1973 and held at its last value after the predictions. The UTC samples start in 1973 for that reason.

## Illumination

The `illumination` check compares `#phase_angle` and `#illuminated_fraction` of the Moon and the planets with Opale's `phase` and `il` quantities, for `places=apparent` seen from the centre of the Earth, on the TT dates of the geocentric layers. Its fixture is `accuracy/fixtures/illumination.csv`, with the same credit and comment lines as the positions, retrieved on 2026-11-30 from Opale API 2026.11.09 and library 2026.10.3.

Maximum differences:

| Body | Phase angle | Illuminated fraction |
|---|---|---|
| Moon | 0.011 mas | 0.00050 |
| Mercury | 0.010 mas | 0.00050 |
| Venus to Neptune | 0.006 mas | 0.00050 |

Opale gives the illuminated fraction to three decimals, so differences up to 0.0005 come from that rounding alone. The phase angle, given to 10⁻¹¹°, is where the comparison can tell the two apart. Its differences are of the size of those of the Moon and Mercury in the astrometric and `apparent_gcrs` layers.

## Events

### Method

Each set of events is compared with one endpoint of Opale's `/v1/phenomena` API. These endpoints take no `theory` parameter. The rise, transit and set and the eclipse responses name INPOP19A.

| Set | Events | Astronoby | Opale |
|---|---|---|---|
| `seasons` | Equinoxes and solstices | `sky.seasons` | `equinoxessolstices/399` |
| `moon_phases` | New moons, first quarters, full moons and last quarters | `sky.moon.phases` | `moonphases` |
| `greatest_elongations` | Greatest elongations of Mercury and Venus | `#greatest_elongations` | `elongations`, `extrema=max` |
| `oppositions` | Oppositions of Mars, Jupiter, Saturn, Uranus and Neptune | `#oppositions` | `oppositions` |
| `lunar_apsides` | Perigees and apogees of the Moon | `sky.moon.perigees`, `sky.moon.apogees` | `distances`, `bodies=399,301` |
| `planetary_apsides` | Perihelia and aphelia of Earth and the planets | `#perihelia`, `#aphelia` | `distances`, `bodies=10,399`, `10,1`, `10,2` and `10,4` to `10,8` |
| `lunar_eclipses` | Contacts P1, U1, U2, U3, U4, P2 and greatest eclipse | `sky.moon.eclipses` | `eclipses/301` |
| `rise_transit_set` | Rise, upper transit and set of the Sun and the Moon, civil, nautical and astronomical twilights | `LocalSky#crossings`, `#transits`, `#twilights` | `rts`, `twilight=true` |

All events are dated in UTC. Geocentric events are compared from 1973, as the UTC layers are, after UTC moved to whole leap seconds in 1972, to 2099, as Opale refuses the equinoxes of 2100, which reach into 2101. Rise, transit and set are compared at the four observers of the topocentric layers, on 120 dates between 1973 and 2026, where UT1 is measured.

For each event Opale gives, the comparison takes the nearest Astronoby event of the same kind, within an hour, and reports the difference in seconds as maximum, root mean square, 99th percentile and mean. An event found on one side only is reported as missing or extra and fails the set, as does a maximum over the tolerance. Opale gives seasons, Moon phases, rise, transit and set and eclipse contacts to the second, and elongations, oppositions and distances to a tenth of a second, so differences up to 0.5 s and 0.05 s come from that rounding alone.

The reference data lives in `accuracy/fixtures`, one CSV file per set, with the same credit and comment lines as the positions, retrieved on 2026-11-30, and on 2026-12-02 for `planetary_apsides`.

### Results

Compared with ephem 0.6.1, iers 0.4.1 and horologium 0.2.1:

| Set | Events | Maximum | Root mean square |
|---|---|---|---|
| `seasons` | 508 | 0.63 s | 0.30 s |
| `moon_phases` | 6283 | 2.1 s | 0.50 s |
| `greatest_elongations` | 958 | 0.32 s | 0.12 s |
| `oppositions` | 550 | 0.11 s | 0.04 s |
| `lunar_apsides` | 3366 | 0.08 s | 0.03 s |
| `planetary_apsides` | 1893 | 23 s | 0.88 s |
| `lunar_eclipses` | 1450 | 1.3 s | 0.33 s |
| `rise_transit_set` | 4974 | 0.57 s | 0.29 s |

No event is missing on either side, including the polar day and night at 78.2° N. Rise, transit, set and twilights are within the rounding of Opale's times. The seasons are too once the gap between Opale's IAU 2000 precession and Astronoby's IAU 2006 one is taken out, which shifts them by up to 0.15 s by 2099, see [Nutation and precession](#nutation-and-precession). Eclipse contacts are within 1.3 s, with a root mean square of 0.33 s against the 0.29 s the rounding alone gives. Grazing eclipses are the hardest to match, as a few tens of metres move their contacts by seconds, see [Lunar eclipses](lunar_eclipses.md#precision). The full tables, by event, are printed by `rake accuracy:compare`.

### Known differences

#### Rising and setting

Opale rises and sets the centre of the Sun and of the Moon at a true altitude of -36′36″, the horizontal refraction of Radau's tables. `LocalSky#risings` and `#settings` follow the upper limb at -34′, the convention of most almanacs, which puts sunrise earlier and sunset later, by about 55 s on the equator and 80 to 105 s in Paris. The comparison asks Astronoby for Opale's convention with `crossings(target.center, Altitude.true(degrees: -36.6 / 60))`.

#### Perihelia and aphelia

Mercury's perihelia and aphelia are within 0.09 s of Opale's. The other planets are further apart the flatter their distance is at its extremum: up to 0.74 s for Earth, Venus and Mars, 3.2 s for Jupiter, 7.7 s for Saturn, 19 s for Uranus and 23 s for Neptune. Astronoby finds the instant where the radial velocity is zero, and agrees with Skyfield's zero of the geometric radial velocity on the same kernel to 2 ms for Earth, Jupiter, Saturn, Uranus and Neptune. Opale's instants look limited by the precision of the distance itself: the 2026 perihelion of Earth is 17:15:38.0 when searched from 2025 and 17:15:38.1 when searched from 1973, and the differences grow as the square root of the distance's precision over its curvature, which gives about 0.8 s for Earth and 36 s for Uranus. The tolerances are the measured maxima, per planet, with a margin.

#### Moon phases

Moon phases are almost within the rounding of Opale's times around 2000, then the difference grows to about 1 s by 2035 and 2.1 s by 2099, changing sign within the year. It also grows before 2000, to about 0.8 s in the 1970s. The seasons, oppositions, elongations and lunar apsides do not show it.

Opale's own positions show the same difference. Finding the phases from the apparent geocentric longitudes of the Moon and the Sun given by Opale's `/v1/positions` endpoint, in the ecliptic of date, gives the instants Astronoby finds, within 0.03 s on the dates checked, and they differ from `/v1/phenomena/moonphases` just as Astronoby does:

| Event | `moonphases` | From `/v1/positions`, INPOP19A | Astronoby |
|---|---|---|---|
| Full moon | 1995-02-15T12:15:23 | -0.29 s | -0.29 s |
| First quarter | 2080-09-20T22:49:47 | -1.88 s | -1.88 s |
| Last quarter | 2091-09-06T03:49:08 | +1.92 s | +1.92 s |
| Last quarter | 2098-03-24T18:27:54 | -2.11 s | -2.11 s |

The positions give the same instants with `theory=INPOP19A` and with `theory=DE441`, within 0.03 s. The difference is therefore between the two Opale endpoints, and comes neither from Astronoby's reduction nor from the ephemeris file. The `moonphases` endpoint takes no `theory` parameter and covers the years -4700 to 2100, beyond the span of INPOP19a, so it may rely on another model. Where the difference comes from is not explained yet.

[Opale]: https://opale.imcce.fr/
[Licence Ouverte 2.0]: https://www.etalab.gouv.fr/wp-content/uploads/2018/11/open-licence.pdf
