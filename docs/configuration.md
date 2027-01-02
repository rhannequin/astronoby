# Configuration

Astronoby handles an internal configuration to enable users to tweak the
performance and precision of computed data.

## Cache

Some calculations are expensive but also repetitive in the intermediate computed
data. To improve performance, an internal cache system has been developed.

➡️ **Please note caching is disabled by default.**

### Enable caching

You can turn caching on with the following command:

```rb
Astronoby.configuration.cache_enabled = true
```

Once caching is enabled, it will be used for the following parts of the library
with default precision values:

- [Geometric positions]
- [Topocentric positions] when computing rising/transit/setting times with the
  deprecated `RiseTransitSetCalculator`
- [Moon phases]
- Nutation
- Precession
- Greenwich mean and apparent sidereal times, which also cover the local
  apparent sidereal time

Geometric and topocentric positions are cached for each loaded ephemeris, so two
kernels never share positions, even when loaded in the same process. The same
file loaded twice is two ephemerides that don't share entries either: load a
`Sky` once and reuse it to get the most out of the cache.

Sidereal times are cached for the exact UTC time, with no rounding. The cache
helps when the same instant is used many times, for example when converting
many points to horizontal coordinates for one observer. Calling
`DeepSkyObject#at(instant).observed_by(observer).horizontal` repeatedly at one
instant is about 2.5 times faster with the cache enabled.

## Cache precision

When cache is enabled, some data is cached following a default precision
threshold so that precision doesn't noticeably decrease.

However, users may want to improve performance even more at the cost of some
precision.

It is possible to change the precision value for the following:

- Geometric position, default: `9`
- Topocentric position when computing rising/transit/setting times with the
  deprecated `RiseTransitSetCalculator` (`:rise_transit_set`), default: `9`
- Nutation, default: `2`
- Precession, default: `2`

### Precision value

The precision value is how much rounded instants are. Because instants are
stored as a [Julian Day], rounding may not seem very natural.

Let's take the example of `1`. Rounding a Julian Day with only one digit means
that all times within 8640 seconds will be rounded to the same instant, which
means a maximum rounding of 2.4 hours.

- `1`: 2.4 hours
- `2`: 14.4 minutes
- `3`: 86.4 seconds
- `4`: 8.6 seconds
- `5`: 0.86 seconds
- `6`: 0.086 seconds
- `7`: 0.0086 seconds
- ...

### Setting custom precision

To set up your own precision, you can use:

```rb
Astronoby.configure do |config|
  config.cache_precision(:geometric, 5)
end
```

All geometric positions of the same celestial body within 0.86 seconds will be
rounded and cached.

With the default precision of `9`, geometric positions within 86 microseconds
share an entry. That includes the iterations of the light-time correction, so
astrometric positions with the cache enabled can differ from those without it
by up to about 1 m for Mercury, 0.003 mas.

With the default precision of `2`, instants within 14.4 minutes of each other
can share the same nutation and precession, computed for the first one read.
Apparent and topocentric positions of the others can then be off by up to about
4 mas. This is more than the difference between the two nutation models
described below: to benefit from `:iau2006a`, leave the cache disabled or set
the `:nutation` and `:precession` precisions to `5`, which brings it under
0.01 mas. The figures of the
[accuracy documentation](accuracy.md) are without the cache.

## Cache size

Cache has limited and configurable capacity, set by default to 10,000 stored
items. This value can be changed to any positive number.

```rb
Astronoby.configuration.cache_enabled = true

Astronoby.cache.max_size
# => 10000

Astronoby.cache.max_size = 1000000

Astronoby.cache.max_size
# => 1000000
```

## Nutation model

Astronoby uses the IAU 2000B nutation by default, the 77 largest terms of the
IAU 2000A series. Between 1900 and 2100, its nutation in longitude is within
2.8 mas of IAU 2006/2000A and its nutation in obliquity within 1.2 mas.

For the full IAU 2000A series, adjusted for the IAU 2006 precession as in
ERFA's `eraNut06a`:

```rb
Astronoby.configuration.nutation_model = :iau2006a
```

Its 1,365 terms make apparent and horizontal positions up to about three times
slower for instants read hours apart or more. Instants read close together, as
in a search, are interpolated between nodes half a day apart, within
0.1 microarcseconds of the full series. Whether an instant is interpolated
depends on the instants read before it in the process, so its angles can
differ by up to about 0.05 microarcseconds from one process to another. Tests
that compare exact values can call `Astronoby::Nutation.reset` first.

Changing the model empties the cache, so everything computed after the change
uses the new model. Objects you already hold, such as a position computed
before the change, keep the values they were computed with: compute them again,
or set the model before computing anything. The
[accuracy documentation](accuracy.md) gives the figures with both models.


[Geometric positions]: reference_frames.md#geometric
[Topocentric positions]: reference_frames.md#topocentric
[Moon phases]: moon_phases.md
[Julian Day]: https://en.wikipedia.org/wiki/Julian_day

## See also

- [Reference Frames](reference_frames.md) - for understanding position calculations
- [Ephemerides](ephem.md) - for data sources
- [Performance Benchmarks](../benchmarks/README.md) - for measuring changes in speed
