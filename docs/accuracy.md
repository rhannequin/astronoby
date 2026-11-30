# Accuracy

Astronoby is compared with [Opale], the ephemeris service of the Laboratoire Temps Espace (LTE, formerly IMCCE) at Paris Observatory. Opale is built on CALCEPH and OpenFA, and lets every step of the reduction be fixed on its own, so each step of Astronoby is compared separately and a difference can be traced to the step it comes from.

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

The reference data lives in `accuracy/fixtures`, one CSV file per layer. It comes from OPALE - Space Service of the Paris Observatory, retrieved on 2026-11-27, and is released under the [Licence Ouverte 2.0]. The comment lines at the top of each file repeat this credit and give the Opale API and library versions, the retrieval date and every request URL.

For every layer and body, the comparison reports the angle between the two position vectors, in milliarcseconds (mas), and the difference in range, in metres, each as maximum, root mean square and 99th percentile. A layer fails when a maximum goes over its tolerance. Tolerances are set in `accuracy/layers.rb` just above the differences explained below, with their own values for the Sun, the Moon, the Earth or Mercury where their differences are well apart from those of the other bodies, so that the comparison also catches regressions.

## Running the comparison

Compare Astronoby with the fixtures, for all layers or some of them:

```
bundle exec rake accuracy:compare
bundle exec rake accuracy:compare[apparent,horizontal]
```

The task runs in CI on pushes to `main` and on pull requests.

Download the fixtures again from Opale (a few minutes, one request a second):

```
bundle exec rake accuracy:fetch
bundle exec rake accuracy:fetch[topocentric]
```

UT1 values for past dates get revised, so the UTC layers can move slightly from one download to the next.

## Results

Fixtures retrieved on 2026-11-27, from Opale API 2026.11.09 and library 2026.10.3, compared with ephem 0.6.0, iers 0.4.0 and horologium 0.1.1. Maximum differences:

| Layer | Sun | Moon | Planets |
|---|---|---|---|
| `geometric` | 0.04 mas, 0.02 m | 0.07 mas, 2.6 m | 0.43 mas, 18 m |
| `astrometric` | 0.07 mas, 0.9 m | 1.3 mas, 0.7 m | 0.14 mas, 81 m |
| `apparent_gcrs` | 0.07 mas, 0.9 m | 1.3 mas, 0.7 m | 0.14 mas, 81 m |
| `apparent` | 7.0 mas, 0.9 m | 7.0 mas, 0.7 m | 7.1 mas, 81 m |
| `topocentric` | 2.4 mas, 15 m | 10 mas, 19 m | 2.4 mas, 85 m |
| `horizontal` | 2.8 mas, 15 m | 12 mas, 19 m | 2.8 mas, 85 m |

Two planet samples behind the solar disk are left out of the topocentric and horizontal statistics and printed on their own, see below. The full tables are printed by `rake accuracy:compare`.

## Known differences

### Ephemeris read at TT

Astronoby reads the ephemeris at TT, Opale at TDB, as the ephemeris expects. The two differ by up to 1.7 ms, in which Mercury moves up to 18 m around the barycentre, and the distance between the Earth and a planet changes by up to 81 m. Reading the ephemeris at TDB, with the Julian date split in two Floats, brings the geometric layer below 0.001 mas and 0.05 m, and the astrometric planet ranges to about 2 m. Read at TDB as a single Float, 0.2 m remain for Mercury in the geometric layer.

The astrometric Moon differs by up to 1.3 mas. Reading at TDB brings it to 0.65 mas, and the rest is not explained yet.

### Nutation

Astronoby uses the IAU 2000B nutation (77 terms), Opale the IAU 2000A. The difference stays below 2.3 mas between 1973 and 2026 and grows away from J2000, up to 7 mas in 1900 and 2100. IAU 2000B is specified to 1 mas between 1995 and 2050. It is the 2.4 mas of the topocentric layer.

### Polar motion of the observer

Astronoby applies polar motion when it places the observer in the celestial frame, as the IERS Conventions do. Opale does not. The observer moves by about 12 m, which changes the topocentric range by up to 14 m and moves the Moon by up to 5 mas. Without polar motion, the topocentric Moon would be within 5.1 mas and the Sun's range within 2 m.

### UT1

Opale and Astronoby both read UT1 for past dates from the IERS EOP 20 C04 series, Astronoby through iers 0.4. The horizontal layer comes within 0.4 mas of the topocentric one at its maximum for the Sun and the planets (2.8 mas against 2.4 mas) and within 1.8 mas for the Moon (12.3 mas against 10.5 mas). Its root mean square is about twice as large, 1.35 mas against 0.63 mas for the Sun, and where that comes from is not explained yet. With `IERS.configure { |config| config.eop_source = :finals }`, UT1 comes from finals2000A, which differs from C04 by up to about 4.7 ms in the 1970s and 1980s and by tens of microseconds since 1994, and the horizontal layer goes up to 69 mas.

### Behind the solar disk

Two UTC samples have a planet 0.14° to 0.17° from the centre of the Sun, behind its disk: Mercury on 2002-11-14 and Uranus on 2026-05-22. The light of a target there never reaches the observer, and the deflection formula grows without bound towards the centre of the disk. Astronoby fades the deflection to zero from the limb inward, while Opale does not fade it, so the two differ by 286 mas for Mercury and 1064 mas for Uranus. These two samples are left out of the statistics of the topocentric and horizontal layers, so that Mercury and Uranus are held to the same tolerance as the other planets, and `rake accuracy:compare` prints them on their own.

### UT1 before 1973

The Earth orientation values that Astronoby reads start on 1973-01-02. Before that, Greenwich mean sidereal time falls back to a polynomial in UTC, which takes UTC for UT1. UT1 - UTC reached -0.45 s in 1972, enough to move horizontal positions by up to 7″. The UTC samples start in 1973 for that reason.

[Opale]: https://opale.imcce.fr/
[Licence Ouverte 2.0]: https://www.etalab.gouv.fr/wp-content/uploads/2018/11/open-licence.pdf
