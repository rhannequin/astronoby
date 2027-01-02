# Changelog

## 0.13.0 - 2027-01-02

_If you are upgrading: please see [UPGRADING.md]._

### Bug fixes

* Convert between UTC and Terrestrial Time with the leap seconds instead of
  ΔT, which put TT off by up to 0.9 s ([#333])
* Return TT - UTC from `Instant#utc_offset`, as documented, instead of ΔT
  ([#333])
* Apply the Sun's light deflection to apparent positions, which were off by
  up to 1.6″ near the Sun ([#334])
* Fade the light deflection to zero for a target behind the solar disk, where
  the formula grows without bound ([#334])
* Return the position unchanged instead of raising `TypeError` for a target in
  line with the Sun ([#334])
* Find greatest elongations where the elongation stops growing, so that they
  no longer depend on the search range ([#349])
* Find lunar apsides where the Moon's radial velocity is zero, so that they no
  longer depend on the search range ([#350])
* Find culminations of a body whose hour angle runs faster than the sidereal
  rate, such as a retrograde planet, up to the end of the search window
  ([#350])
* Use the semidiameter seen by the observer for limbs in altitude crossings
  ([#351])
* Build topocentric positions from the astrometric frame, which adds the
  aberration from the observer's velocity ([#353])
* Give deep-sky objects their velocity relative to the Earth ([#354])
* Keep the precision of negative proper motions in
  `AngularVelocity#milliarcseconds_per_year` ([#355])
* Apply the relativistic terms of ERFA's `starpv` to star velocities ([#355])
* Normalise negative angles exactly in `Angle.from_radians` ([#356])
* Apply the `starpm` light-time term to stellar propagation ([#357])
* Apply the polar motion matrix transposed to the observer, which was about
  20 m off ([#358])
* Round DMS and HMS seconds instead of truncating them ([#359])
* Close the kernel when `Ephem.load` rejects its type ([#360])
* Return `out_of_range_times` as an Array in the `Ephem::OutOfRangeError` of
  event searches ([#360])
* Include Saturn's rings in its magnitude ([#373])
* Fix the third-order phase coefficient of Mercury's magnitude ([#373])
* Leave the `Time` given to `Instant.from_time` and
  `Equatorial#compute_hour_angle` unchanged, and accept a frozen one ([#374])
* With the cache enabled, cache positions per ephemeris instead of sharing
  them between kernels ([#377])
* With the cache enabled, keep the requested instant on geometric positions
  read from the cache ([#377])
* Fix the keys of the `RiseTransitSetCalculator` cache and make it follow the
  `:rise_transit_set` precision, whose default is now 9 instead of 5 ([#377])
* Raise `IncompatibleArgumentsError` for Earth as the target of an observer on
  Earth ([#382])
* Read the ephemeris at TDB instead of TT ([#388])
* End `Ephem#coverage` 2 ms before the kernels ([#388])
* Add the complementary terms of the equation of the equinoxes to Greenwich
  apparent sidereal time ([#390])
* Use the exact change in light time for topocentric positions ([#391])
* Find apsides and greatest elongations next to the start or the end of the
  ephemeris ([#402])
* Fix ecliptic longitudes above 86° of declination and for directions on an
  equatorial axis ([#402])
* Return horizontal coordinates at the zenith and for an observer at a pole
  ([#402])
* Give the whole name of constellations named with two words, such as Ursa
  Major ([#402])
* Find the constellation of the north celestial pole ([#402])
* Keep `Sun#equation_of_time` within minutes after the March equinox ([#402])
* Give the same sidereal time for a `Time` in any time zone ([#402])
* Take UT1 from ΔT for sidereal times outside the Earth orientation data,
  which stepped by 0.35 s after the last prediction ([#402])
* Keep sidereal times outside the Earth orientation data under 24 hours
  ([#402])
* Apply the proper motion of a deep-sky object without a radial velocity
  ([#402])
* Close the orientation kernel with `Sky#close`, and the kernels already
  opened when `Sky.load` fails ([#402])
* Give equal hashes to equal angles, distances, velocities, durations and
  instants built from integers and floats ([#402])
* Empty the cache with `Astronoby.reset_configuration!` and when the cache is
  disabled in `Astronoby.configure` ([#402])

### Features

* Add `Astronoby::Sky`, which holds the ephemeris and gives the Solar System
  bodies and deep-sky objects of that ephemeris. The `ephem:` arguments keep
  working ([#346])
* Add `DeepSkyObject#equatorial_coordinates` ([#346])
* Add `Astronoby::LocalSky`, from `sky.over(observer)`, with passes, risings,
  transits, settings, crossings and twilights as event series. Event series
  raise `Ephem::OutOfRangeError` for a range the ephemeris does not cover
  ([#347], [#351], [#386])
* Add oppositions, conjunctions, greatest elongations, lunar eclipses and Moon
  phases to `Sky` targets ([#349])
* Add `MoonPhase#instant` ([#349])
* Add equinoxes and solstices with `sky.seasons` ([#349])
* Add lunar apogees and perigees with `sky.moon.apogees` and
  `sky.moon.perigees` ([#350])
* Add `LocalSky#culminations` ([#350])
* Add `Instant.from` ([#350])
* Accept instants in `RiseTransitSetCalculator#events_between` and
  `AltitudeCrossingCalculator#crossings_between` ([#347]), and in
  `ConjunctionOppositionCalculator`, `GreatestElongationCalculator` and
  `LunarEclipseCalculator` ([#349])
* Add perihelia and aphelia of the Earth and the planets ([#378])
* Add `ExtremumEvent#distance` ([#378])
* Add `LocalSky#rise_transit_set` for the risings, transits and settings of a
  day in one search ([#379])
* Add the IAU 2006/2000A nutation as an option, with
  `Astronoby.configuration.nutation_model = :iau2006a` ([#389])
* Add `Nutation.reset` to forget the nutation angles already computed
  ([#389])
* Accept a `Time` in `Sky::Target#at` ([#402])
* Add `Angle.atan2` ([#402])
* Add `Hms#sign` ([#402])
* Accept `precession_matrix:` and `nutation_matrix:` in
  `Apparent.build_from_astrometric`, and `precession_matrix:` in
  `MeanOfDate.build_from_geometric` ([#345])

### Improvements

* Share Earth's and the Sun's positions, precession and nutation between bodies
  at the same instant ([#345])
* Speed up altitude crossings, twilights, passes and transits ([#351])
* Compute aberration on plain numbers instead of value objects ([#371])
* Compute nutation once per instant ([#389])
* Keep the list of supported kernel types in Astronoby ([#360])
* Add a `CITATION.cff` ([#361])
* Raise the minimum `ephem` version to 0.6.0 ([#362])
* Raise the minimum `horologium` version to 0.2.0 ([#388])
* Compare each step of the reduction with Opale in CI, see `docs/accuracy.md`
  ([#365])
* Compare events with Opale's phenomena ([#367])
* Replace the accuracy benchmark with the Opale comparison ([#369])
* Time the event searches of `Sky` and `LocalSky` in the performance benchmark
  ([#369])
* Compare phase angles and illuminated fractions with Opale ([#370])
* Write the comparison with Opale to a JSON report, attached to each GitHub
  release and shown on https://accuracy.siderealcode.net ([#393], [#395])

### Deprecations

These print a warning naming their replacement, if any, once per process, and
will be removed in 0.14.0 ([#350], [#384]):

* `ephem:` and `orientation:` arguments, replaced by `Astronoby::Sky`
* The event methods of `SolarSystemBody`, `Moon`, `Sun` and
  `EquinoxSolstice`, replaced by the event series of `Sky` and `LocalSky`
* `ConjunctionOppositionCalculator`, `GreatestElongationCalculator`,
  `LunarEclipseCalculator` and `ExtremumCalculator` searches, replaced by the
  event series of `Sky` targets
* `RiseTransitSetCalculator`, `TwilightCalculator` and
  `AltitudeCrossingCalculator` searches, replaced by `Astronoby::LocalSky`.
  `RiseTransitSetEvent`, `RiseTransitSetEvents`, `TwilightEvent` and
  `TwilightEvents` are removed with them
* `Topocentric.build_from_apparent`, replaced by
  `Topocentric.build_from_astrometric` or `observed_by` ([#353])
* `ExtremumEvent#value`, replaced by `ExtremumEvent#distance` ([#378])

### Backward-incompatible changes

* Instants built from UTC move by up to 0.9 s ([#333])
* Apparent positions include light deflection, and the ephemeris must include
  the Sun ([#334])
* `Deflection.new` takes positions instead of the instant and the ephemeris
  ([#334])
* Topocentric positions move by up to 0.4″ ([#353])
* Star velocities change sign ([#354])
* `AngularVelocity#milliarcseconds_per_year` changes for negative values and
  beyond a full turn ([#355])
* `Angle#str`, `Dms#format` and `Hms#format` round the seconds ([#359])
* Raise the minimum `iers` version to 0.4.0, which reads Earth orientation from
  the IERS EOP 20 C04 series ([#363])
* Measure elongations between astrometric directions ([#366])
* Date greatest lunar eclipse by angular distance from the shadow axis
  ([#368])
* Measure the phase angle at the body ([#371])
* Use a lunar radius of 1737.9 km and a 64.15 km shadow atmosphere for lunar
  eclipses ([#372])
* Move the IAU 2000B nutation constants to `Nutation::IAU2000B` ([#389])
* Raise for an event series range that ends before it starts, and for an
  event series read from before the ephemeris ([#402])
* Raise for an `Observer` whose latitude, longitude or elevation is not a
  value object, or whose latitude is beyond a pole ([#402])
* Apply a negative hour of `Angle.from_hms` to the whole angle, and show the
  sign of a negative angle in `Angle#str(:hms)` and `Hms#format` ([#402])

**Full Changelog**: https://github.com/rhannequin/astronoby/compare/v0.12.0...v0.13.0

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
[#393]: https://github.com/rhannequin/astronoby/pull/393
[#395]: https://github.com/rhannequin/astronoby/pull/395
[#402]: https://github.com/rhannequin/astronoby/pull/402

## 0.12.0 - 2026-11-24

_If you are upgrading: please see [UPGRADING.md]._

### Bug fixes

* Fix refraction near the horizon, now computed with Bennett's formula
  inverted from the true altitude ([#324])
* Refract the limb rather than the centre in `AltitudeCrossingCalculator`
  ([#324])
* Raise the minimum `ephem` version to 0.5.2, which fixes kernel downloads
  when `Encoding.default_internal` is set ([#330])

### Features

* Add `Temperature` and `Pressure` value objects for the observer's
  atmospheric conditions ([#324])
* Add `Horizontal#refracted?` and `Horizontal#refract` ([#324])
* Add `Airmass`, with `Horizontal#airmass` and `AltitudeExtreme#airmass`
  ([#323], [#329])
* Add `AltitudeExtreme#refracted?` ([#329])

### Improvements

* Document refraction in `docs/refraction.md` ([#324])

### Backward-incompatible changes

* Refracted altitudes are lower near the horizon, by up to 5′ at 0° ([#324])
* `Observer` takes `Temperature` and `Pressure` objects ([#324])
* Remove the atmospheric constants of `Observer` ([#324])
* `Refraction` is a module with a single method, `Refraction.angle` ([#324])

**Full Changelog**: https://github.com/rhannequin/astronoby/compare/v0.11.1...v0.12.0

[#323]: https://github.com/rhannequin/astronoby/issues/323
[#324]: https://github.com/rhannequin/astronoby/pull/324
[#329]: https://github.com/rhannequin/astronoby/pull/329
[#330]: https://github.com/rhannequin/astronoby/pull/330
[UPGRADING.md]: https://github.com/rhannequin/astronoby/blob/main/UPGRADING.md

## 0.11.1 - 2026-11-24

_If you are upgrading: please see [UPGRADING.md]._

### Improvements

* Raise the minimum `ephem` version to 0.5.1, which drops `minitar` and its
  security advisory ([#325])
* Raise `Ephem::DownloadError` when a kernel download fails, without leaving a
  partial file behind ([#325])
* Use the lockfile's Bundler in CI ([#326])
* Add recent Ruby patch releases to CI ([#327])

[#325]: https://github.com/rhannequin/astronoby/pull/325
[#326]: https://github.com/rhannequin/astronoby/pull/326
[#327]: https://github.com/rhannequin/astronoby/pull/327
[UPGRADING.md]: https://github.com/rhannequin/astronoby/blob/main/UPGRADING.md

## 0.11.0 - 2026-10-31

_If you are upgrading: please see [UPGRADING.md]._

### Bug fixes

* Apply nutation after precession for a `DeepSkyObject` without an ephemeris
  ([#316])
* Let the rise, transit and set refinement move an estimate back in time
  ([#301])
* Refer equatorial coordinates to the epoch of the frame they come from
  ([#302])
* Return Barycentric Dynamical Time from `Instant#tdb` ([#304])
* Keep ΔT at its last measured value past the end of the IERS series ([#304])
* Read the constellation data files as UTF-8

### Features

* Add `HorizontalTransformation` to convert many J2000 coordinates for one
  observer and one instant ([#317])
* Add `AltitudeCrossingCalculator` to find when a body reaches any altitude
  ([#311])
* Expose lunar eclipse shadow geometry at greatest eclipse and at every contact
  ([#300])
* Add lunar eclipse local circumstances with `LunarEclipse#visibility_from`
  ([#302])
* Expose the Moon's apparent place at every lunar eclipse contact ([#302])

### Improvements

* Cache Greenwich mean and apparent sidereal times when the cache is enabled
  ([#320])
* Compute the TAI and TDB time scales with the horologium gem ([#304])
* Read `Instant#tai` and `#tdb` as a `Rational` ([#304])
* Evaluate `Precession` in TT, as SOFA and ERFA do ([#304])
* Raise the minimum `iers` version to 0.3.1 ([#304])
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

* `TwilightCalculator` is based on `AltitudeCrossingCalculator`, and twilight
  times move by up to 100 s ([#311])
* Equatorial coordinates carry the epoch of the frame they come from ([#302])
* `Instant#tdb` returns real TDB, and `#tai` and `#tdb` return a `Rational`
  ([#304])
* Remove `Constants::TAI_TT_OFFSET` ([#304])
* `Util::Time.terrestrial_universal_time_delta` is replaced by `DeltaT.at`
  ([#295])
* `EclipsePhase` is now `LunarEclipsePhase`, `LunarEclipse#greatest_eclipse` is
  now `#greatest_eclipse_instant`, and `LunarEclipse.new` takes fewer values
  ([#300], [#302])
* Remove `LunarEclipseVisibility#altitude_at` ([#302])
* Lunar eclipse contacts are reduced with the IAU eclipse constant k ([#302])
* Bisect to a millisecond rather than to a second when locating an event in
  time ([#302])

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
[#38]: https://github.com/rhannequin/astronoby/pull/38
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
