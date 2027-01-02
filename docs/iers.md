# IERS Data

Astronoby relies on the [`iers`](https://github.com/rhannequin/iers) gem for
access to data published by the [International Earth Rotation and Reference
Systems Service (IERS)][IERS]. This data is used for:

- Delta T (TT - UT1), the difference between Terrestrial Time and Universal
  Time. It gives UT1, and converts between UTC and the internal TT time scale
  before 1961 (see [Instant](instant.md))
- Greenwich Mean Sidereal Time (GMST), computed from the Earth Rotation Angle
  (ERA) as in the [IERS Conventions (2010)]
- polar motion, to place the observer

## Data coverage

The `iers` gem ships with bundled IERS data files, so no network access is
required. The bundled data covers dates roughly from
1800 to late 2027. Delta T is measured from 1973 to the end of the IERS series
(the EOP 20 C04 series for past dates, finals2000A for the last weeks), predicted
by finals2000A for about a year after that, and estimated before 1973.

Before 1800, Delta T is not available and Astronoby returns 0. After the end of
the bundled data, Astronoby uses the last known Delta T value, which remains a
reasonable approximation for dates in the near future.

Outside the dates the Earth orientation data covers, Greenwich Mean Sidereal
Time is computed from a polynomial in UT1, with UT1 taken from Delta T.

## Updating data

The bundled data can be refreshed to extend coverage into the future:

```rb
IERS::Data.update!
```

This downloads the latest IERS data and stores it in the gem's cache directory.
Updated data is used automatically on subsequent calculations. Past dates are
read from the IERS EOP 20 C04 series, and the finals2000A series covers recent
dates and predictions.

## See also

- [Instant](instant.md) - for time scales and Delta T
- [Configuration](configuration.md) - for performance settings

[IERS]: https://www.iers.org
[IERS Conventions (2010)]: https://www.iers.org/IERS/EN/Publications/TechnicalNotes/tn36.html
