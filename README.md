# Astronoby

[![Tests](https://github.com/rhannequin/astronoby/workflows/Ruby/badge.svg)](https://github.com/rhannequin/astronoby/actions?query=workflow%3ARuby)

Ruby library for astronomy and astrometry. It computes where the Sun, the Moon,
the planets and the stars are, as seen from the centre of the Earth or from an
observer on its surface, and when the events they produce happen.

Positions are read from [IMCCE] or [NASA/JPL] ephemerides and reduced with the
current [IAU] and [IERS] models. Given the same ephemeris, they agree with the
Paris Observatory within 10 milliarcseconds. Events agree within about two
seconds, except the perihelia and aphelia of Jupiter and the planets beyond
it, which are up to 23 seconds apart, see [Precision](#precision).

## Features

- Positions of the Sun, the Moon and the planets at every step of the
  reduction: geometric, astrometric, mean of date, apparent and topocentric,
  in equatorial, ecliptic and horizontal coordinates
- Stars and deep-sky objects, with proper motion, parallax and radial velocity
- Rise, transit and set times, twilights, culminations and crossings of any
  altitude, with or without refraction
- Equinoxes and solstices, Moon phases, lunar eclipses, conjunctions,
  oppositions, greatest elongations, perigees and apogees, perihelia and
  aphelia
- Phase angle, illuminated fraction, magnitude, angular diameter and
  constellation of a body, and the libration of the Moon
- Time scales (UTC, TAI, TT, TDB) and mean and apparent sidereal time
- The [TEME] reference frame, to track Earth-orbiting satellites with an
  SGP4/SDP4 orbit propagator

## Models

- IAU 2006 precession, with the IAU 2000B nutation or the full IAU 2006/2000A
  one
- Earth rotation from the IERS Conventions (2010), with UT1 and polar motion
  measured by the IERS
- Light time, relativistic light deflection by the Sun and aberration
- Atmospheric refraction from Bennett's formula

Some algorithms come from _Astronomical Algorithms_ by Jean Meeus,
_Celestial Calculations_ by J. L. Lawrence and _Practical Astronomy with your
Calculator or Spreadsheet_ by Peter Duffett-Smith and Jonathan Zwart.

## Content
- [Features](#features)
- [Models](#models)
- [Installation](#installation)
- [Usage Documentation](#usage-documentation)
- [Precision](#precision)
- [Development](#development)
- [Contributing](#contributing)
- [License](#license)
- [Code of Conduct](#code-of-conduct)

## Installation

Install the gem and add to the application's Gemfile by executing:

    $ bundle add astronoby

If [Bundler] is not being used to manage dependencies, install the gem by
executing:

    $ gem install astronoby

## Usage Documentation

Since version 0.7.0, the usage documentation resides in [`docs/`]. For
previous versions, you can access the documentation in the README for each
[release].

```rb
sky = Astronoby::Sky.load("tmp/de440s.bsp")
instant = Astronoby::Instant.from_time(Time.utc(2025, 10, 1, 21))
observer = Astronoby::Observer.new(
  latitude: Astronoby::Angle.from_degrees(48.836614),
  longitude: Astronoby::Angle.from_degrees(2.336675)
)

sky.saturn.at(instant).observed_by(observer).horizontal.altitude.str(:dms)
# => "+31° 31′ 1.4057″"
```

### See also
- [Quick Start Guide](docs/README.md) - for getting started examples
- [Sky](docs/sky.md) - for loading an ephemeris once and sharing it
- [Solar System Bodies](docs/solar_system_bodies.md) - for understanding planets
  and objects
- [Reference Frames](docs/reference_frames.md) - for coordinate systems
- [Observer Setup](docs/observer.md) - for location configuration
- [Accuracy](docs/accuracy.md) - for how Astronoby compares with Opale, from the
  Paris Observatory, step by step and event by event
- [IERS Data](docs/iers.md) - for Delta T and Greenwich Mean Sidereal Time
  (GMST) data management
- [Glossary](docs/glossary.md) - for astronomical and technical terms

### Expected breaking changes notice

This library is still in heavy development. The public API is not stable, so
please be aware that new minor versions will probably lead to breaking changes
until a major one is released.

Changes are documented in the [CHANGELOG] and adapting to breaking changes is
described in the [UPGRADING] document.

## Precision

Given the same ephemeris, positions of the Sun, the Moon and the planets agree
with [Opale], the ephemeris service of the Paris Observatory (LTE, formerly
IMCCE), to a few milliarcseconds at every step of the reduction: within
0.02 mas and 2 cm for geometric and astrometric positions, 7.1 mas for apparent
positions between 1900 and 2100, and 0.86 mas for horizontal coordinates of the
Sun and the planets between 1973 and 2026 (9.3 mas for the Moon). Seasons,
greatest elongations, oppositions, lunar perigees and apogees, and rise,
transit, set and twilight times agree with Opale's phenomena to well under a
second. Phase angles of the Moon and the planets agree within 0.02 mas, and
illuminated fractions to Opale's three decimals. The
[accuracy documentation](docs/accuracy.md) gives the figures and explains each
remaining difference, including on Moon phases and lunar eclipses. These
figures are without the cache, see [configuration](docs/configuration.md).

The specs also compare results with [IMCCE], [JPL Horizons], [Stellarium] and
the [Skyfield] library.

## Performance

Astronoby has an internal cache for intermediate results like nutation,
precession and sidereal time. It is disabled by default. It helps when the same
computation is repeated at one instant, for example for many bodies or many
points seen by one observer, and can make it about 2.5 times faster:

```rb
Astronoby.configuration.cache_enabled = true
```

See the [configuration documentation](docs/configuration.md) for the details.

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run
`rake spec` to run the tests. You can also run `bin/console` for an interactive
prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To
release a new version, update the version number in `version.rb`, and then run
`bundle exec rake release`, which will create a git tag for the version, push
git commits and the created tag, and push the `.gem` file to [rubygems.org].

### Performance

The library is designed to be fast, but there is always room for improvement.
When comparing the performance of two implementations, please use the
performance benchmark in the console before and after your implementation.

    $ bin/console

```rb
require_relative "benchmarks/performance"

PerformanceBenchmark.new.run
```

For fast feedback, you can customise the parameters:

```rb
PerformanceBenchmark
  .new(warmup_runs: 1, measure_runs: 3, iterations_per_run: 5)
  .run
```

Performance is not absolute, which is why the results are not documented here.
What is important is to compare the relative performance of two implementations
and make sure new features do not degrade performance.

## Contributing

Please see [CONTRIBUTING.md].

## License

The gem is available as open source under the terms of the [MIT License].

[MIT License]: https://opensource.org/licenses/MIT

## Code of Conduct

Everyone interacting in the Astronoby project's codebases, issue trackers, chat
rooms and mailing lists is expected to follow the [code of conduct].

[NASA/JPL]: https://ssd.jpl.nasa.gov/planets/eph_export.html
[TEME]: https://github.com/rhannequin/astronoby/blob/main/docs/reference_frames.md#teme
[Bundler]: https://bundler.io
[`docs/`]: https://github.com/rhannequin/astronoby/blob/main/docs
[release]: https://github.com/rhannequin/astronoby/releases
[CHANGELOG]: https://github.com/rhannequin/astronoby/blob/main/CHANGELOG.md
[UPGRADING]: https://github.com/rhannequin/astronoby/blob/main/UPGRADING.md
[IMCCE]: https://www.imcce.fr
[IAU]: https://www.iau.org
[IERS]: https://www.iers.org
[Opale]: https://opale.imcce.fr/
[JPL Horizons]: https://ssd.jpl.nasa.gov/horizons.cgi
[Stellarium]: https://stellarium.org
[Skyfield]: https://rhodesmill.org/skyfield/
[rubygems.org]: https://rubygems.org
[CONTRIBUTING.md]: https://github.com/rhannequin/astronoby/blob/main/CONTRIBUTING.md
[code of conduct]: https://github.com/rhannequin/astronoby/blob/main/CODE_OF_CONDUCT.md
