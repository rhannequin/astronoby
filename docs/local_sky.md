# Local sky

`sky.over(observer)` returns an `Astronoby::LocalSky`: the sky as seen by one observer, with everything that depends on where they stand. You can learn how to load a sky on the [Sky page] and how to define an observer on the [Observer page].

```rb
sky = Astronoby::Sky.load("tmp/de440s.bsp")
observer = Astronoby::Observer.new(
  latitude: Astronoby::Angle.from_degrees(48.836614),
  longitude: Astronoby::Angle.from_degrees(2.336675)
)
local_sky = sky.over(observer)
```

## Event series

Each method of the local sky returns an `Astronoby::Events::Series`, which searches nothing until it is read with one of these:

- `on(date, utc_offset: 0)` returns the events of a civil day, from midnight to the next midnight in the given offset.
- `between(start, finish, utc_offset: 0)` returns the events between two instants (or `Time` objects), both ends included. It raises `Astronoby::IncompatibleArgumentsError` when the range ends before it starts. A `Date` stands for its whole civil day: a start date for its midnight, an end date up to the next midnight.
- `from(start, utc_offset: 0)` returns a lazy enumerator that searches one day at a time, as events are asked for, from an instant, a `Time`, or the midnight of a `Date`. Started at the instant of an event, it gives that event first.

```rb
local_sky
  .risings(sky.sun)
  .between(Date.new(2025, 10, 1), Date.new(2025, 10, 3), utc_offset: "+02:00")
  .size
# => 3
```

```rb
local_sky
  .risings(sky.moon)
  .from(Astronoby::Instant.from_time(Time.utc(2025, 10, 1)))
  .first(3)
  .map { |instant| instant.to_time.round }
# => [2025-10-01 15:17:42 UTC, 2025-10-02 15:43:31 UTC, 2025-10-03 16:04:03 UTC]
```

`from` stops at the end of the ephemeris or after a year, whichever comes first, and returns nothing when a fixed star never reaches the altitude. It raises `Ephem::OutOfRangeError` when the ephemeris does not cover its start.

Events come sorted by time, and their instants are not rounded.

## Passes

A pass is one passage of a target across the observer's meridian, with the rising before it and the setting after it. `passes` returns `Astronoby::Pass` objects, dated by their transit, so a pass is complete even when the target sets after midnight:

```rb
pass = local_sky.passes(sky.saturn).on(Date.new(2025, 10, 1)).first

pass.rising.to_time.round
# => 2025-10-01 17:14:45 UTC

pass.transit.to_time.round
# => 2025-10-01 23:02:27 UTC

pass.setting.to_time.round
# => 2025-10-02 04:50:04 UTC
```

`rising` is `nil` when the target does not rise between the previous transit and this one, and `setting` when it does not set before the next transit: for a circumpolar star, or on the first day of the midnight sun. Both are `nil` for a target that stays below the horizon, and either can be `nil` next to the start or the end of the ephemeris, where the search stops. A target that dips below the horizon for a few minutes, such as the Moon near the polar circles, ends one pass with that setting and starts the next one with that rising.

Risings and settings follow each body's standard horizon, as on the [Rise, transit and setting times page]: the upper limb of the Sun and the Moon, refraction included.

Use `passes` to follow a target through the whole passage, such as Saturn from its rising in the evening to its setting the next morning. To list what happens on a calendar day, use `rise_transit_set` below: a pass dated on a day can rise the day before, and a rising on that day can belong to the next pass.

## Rise, transit and set of a day

`rise_transit_set` returns the risings, transits and settings of a target as `Astronoby::RiseTransitSetCrossing` objects with an `instant` and a `kind`, sorted by time. Unlike passes, each crossing is dated by its own instant, so `on(date)` gives what happens on that day, as an almanac does, whichever passage it belongs to:

```rb
local_sky
  .rise_transit_set(sky.moon)
  .on(Date.new(2025, 12, 6))
  .map { |crossing| [crossing.kind, crossing.instant.to_time.round] }
# => [[:transit, 2025-12-06 00:47:12 UTC],
#     [:setting, 2025-12-06 09:39:17 UTC],
#     [:rising, 2025-12-06 17:05:09 UTC]]
```

`passes(sky.moon).on(Date.new(2025, 12, 6))` gives something else: a single pass, the one that transits at 00:47, with its rising on the 5th. The rising at 17:05 is not in it, because it belongs to the pass that transits on the 7th. `rising?`, `transit?` and `setting?` tell the crossings apart.

## Risings, transits and settings

`risings`, `transits` and `settings` return the instants of one kind of event:

```rb
local_sky
  .settings(sky.sun)
  .on(Date.new(2025, 10, 1), utc_offset: "+02:00")
  .map { |instant| instant.to_time.round }
# => [2025-10-01 17:29:15 UTC]
```

Each of them runs its own search. When you need more than one kind, `rise_transit_set` finds the three in one search.

## Crossings

`crossings` returns when a target crosses any altitude, as `Astronoby::AltitudeCrossing` objects. The altitude is either apparent, refraction included, or true:

```rb
Astronoby::Altitude.apparent(degrees: 5)
Astronoby::Altitude.true(degrees: -18)
```

The target's centre crosses the altitude, unless one of its limbs is given:

```rb
crossings = local_sky
  .crossings(sky.moon.upper_limb, Astronoby::Altitude.apparent(degrees: 5))
  .on(Date.new(2025, 10, 1))

crossings.map { |crossing| [crossing.direction, crossing.instant.to_time.round] }
# => [[:rising, 2025-10-01 16:03:59 UTC], [:setting, 2025-10-01 22:41:09 UTC]]
```

You can learn more about crossings, and about grazing ones, on the [Altitude crossings page].

## Culminations

`culminations` returns the upper and lower culminations of a target, its highest and lowest points as it crosses the meridian, as `Astronoby::AltitudeExtreme` objects with a `kind`, an `instant` and an `altitude`. The altitude is the true one, unless `refraction: true` is given:

```rb
local_sky
  .culminations(sky.sun)
  .on(Date.new(2025, 10, 1))
  .map { |culmination| [culmination.kind, culmination.altitude.str(:dms)] }
# => [
#   [:upper_culmination, "+37° 46′ 5.6907″"],
#   [:lower_culmination, "-44° 45′ 6.7886″"]
# ]
```

Like `crossings`, it accepts a limb of a Solar System body. Refraction is held at its value at -1° below that altitude, as on the [Refraction page], so a refracted altitude far below the horizon, like most lower culminations, has no physical meaning.

## Twilights

`twilights` returns the civil, nautical and astronomical dawns and dusks, as `Astronoby::TwilightCrossing` objects: the Sun's centre crossing 6°, 12° and 18° below the horizon.

```rb
local_sky.twilights.on(Date.new(2025, 10, 1)).select(&:dusk?).map do |twilight|
  [twilight.kind, twilight.instant.to_time.round]
end
# => [
#   [:civil, 2025-10-01 18:00:38 UTC],
#   [:nautical, 2025-10-01 18:37:12 UTC],
#   [:astronomical, 2025-10-01 19:14:28 UTC]
# ]
```

## Targets

Every method accepts a target of the sky (`sky.saturn`, `sky[vega]`), or directly a Solar System body class (i.e. `Astronoby::Saturn`) or a deep-sky object. `crossings` and `culminations` also accept a point of a Solar System body: `sky.moon.center`, `sky.moon.upper_limb` or `sky.moon.lower_limb`. Every method raises `Astronoby::UnsupportedEventError` for Earth, given as `sky.earth`, `Astronoby::Earth` or `sky.earth.center`, since the observer stands on Earth.

[Sky page]: sky.md
[Observer page]: observer.md
[Rise, transit and setting times page]: rise_transit_set_times.md
[Altitude crossings page]: altitude_crossings.md
[Refraction page]: refraction.md
