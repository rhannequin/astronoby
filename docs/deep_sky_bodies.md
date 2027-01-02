# Deep-sky Bodies

Deep-sky objects represent celestial object that are not part of the Solar
System, like stars, nebulae, clusters, galaxies. They are not affected by any
body of the Solar System.

Because we know billions of there objects, it is impossible for Astronoby to
store a full catalogue. Therefore, it is up to the developer to build
the object they need, based on equatorial coordinates from official catalogues
at J2000 epoch. The [SIMBAD Astronomical Database] is an example of database
where such coordinates can be found.

Astronoby makes the difference between the body and the position.
`Astronoby::DeepSkyObject` represent the body in itself, defined by fixed
coordinates. It can also be support proper motion parameters, also given from
official catalogues, which provides a bit more precision.

```rb
vega_j2000 = Astronoby::Coordinates::Equatorial.new(
  right_ascension: Astronoby::Angle.from_hms(18, 36, 56.33635),
  declination: Astronoby::Angle.from_dms(38, 47, 1.2802),
  epoch: Astronoby::JulianDate::J2000
)

vega = Astronoby::DeepSkyObject.new(equatorial_coordinates: vega_j2000)

vega_with_proper_motion = Astronoby::DeepSkyObject.new(
  equatorial_coordinates: vega_j2000,
  proper_motion_ra: Astronoby::AngularVelocity
    .from_milliarcseconds_per_year(200.94),
  proper_motion_dec: Astronoby::AngularVelocity
    .from_milliarcseconds_per_year(286.23),
  parallax: Astronoby::Angle.from_degree_arcseconds(130.23 / 1000.0),
  radial_velocity: Astronoby::Velocity.from_kilometers_per_second(-13.5)
)
```

The proper motion is applied when both of its components and the parallax are
given. The radial velocity is optional and taken as zero when it is missing.

From a `DeepSkyObject` instance, it is possible to get the position of the
body at a given instant. Taken from a sky (`sky[object]`), the position is more
precise: Earth and the Sun are read from the sky's ephemeris, so that
parallax, aberration and light deflection are applied.

A `DeepSkyObjectPosition` object exposes `astrometric`, `apparent` and
`topocentric` reference frames.

```rb
time = Time.utc(2025, 10, 1)
instant = Astronoby::Instant.from_time(time)

sky = Astronoby::Sky.load("tmp/inpop19a.bsp")

vega
  .at(instant)
  .apparent
  .equatorial
  .right_ascension
  .str(:hms)
# => "18h 37m 48.278s"

sky[vega_with_proper_motion]
  .at(instant)
  .apparent
  .equatorial
  .right_ascension
  .str(:hms)
# => "18h 37m 48.6973s"
```

You can learn more about the [sky], [ephemerides] and [reference frames].

A deep-sky object can also be observed from a local sky, for its risings,
transits, settings and altitude crossings.

```rb
observer = Astronoby::Observer.new(
  latitude: Astronoby::Angle.from_degrees(51.5072),
  longitude: Astronoby::Angle.from_degrees(-0.1276)
)
date = Date.new(2025, 10, 1)

sirius = Astronoby::DeepSkyObject.new(
  equatorial_coordinates: Astronoby::Coordinates::Equatorial.new(
    right_ascension: Astronoby::Angle.from_hms(6, 45, 8.917),
    declination: Astronoby::Angle.from_dms(-16, 42, 58.02)
  )
)

sky.over(observer).risings(sirius).on(date).first.to_time.round
# => 2025-10-01 01:31:25 UTC
```

You can learn more on the [Local sky page].

## Many points at once

Getting the horizontal coordinates of a single object goes through the whole
chain of reference frames. Doing so for thousands of points at the same instant
for the same observer, like the stars of a catalogue for a sky chart, repeats
the same work for each of them: the rotation from the ICRS to the true equator
and equinox of date, and the sidereal time only depend on the observer and the
instant.

`Astronoby::HorizontalTransformation` computes them once, and then converts
any equatorial coordinates at J2000 epoch into horizontal coordinates. It is
about 70 times faster per point than going through
`DeepSkyObject#at(instant).observed_by(observer).horizontal`.

```rb
observer = Astronoby::Observer.new(
  latitude: Astronoby::Angle.from_degrees(51.5072),
  longitude: Astronoby::Angle.from_degrees(-0.1276)
)
instant = Astronoby::Instant.from_time(Time.utc(2025, 10, 1, 3))

sirius = Astronoby::Coordinates::Equatorial.new(
  right_ascension: Astronoby::Angle.from_hms(6, 45, 8.917),
  declination: Astronoby::Angle.from_dms(-16, 42, 58.02)
)

transformation = Astronoby::HorizontalTransformation.new(
  observer: observer,
  instant: instant
)
horizontal = transformation.apply(sirius)

horizontal.altitude.str(:dms, precision: 0)
# => "+10° 36′ 28″"
horizontal.azimuth.str(:dms, precision: 0)
# => "+134° 56′ 25″"
```

The result is the same as the one of a `DeepSkyObject` without an ephemeris,
which means the points are treated as fixed directions: there is no proper
motion, no parallax, and only the aberration from the observer's velocity due
to the Earth's rotation, up to 0.32″. Atmospheric refraction is not applied by
default, and can be requested with `transformation.apply(sirius, refraction:
true)`. The coordinates must be at J2000 epoch, otherwise an
`Astronoby::IncompatibleArgumentsError` is raised.

[sky]: sky.md
[Local sky page]: local_sky.md
[ephemerides]: ephem.md
[reference frames]: reference_frames.md
[SIMBAD Astronomical Database]: https://simbad.u-strasbg.fr/simbad/
