# Glossary

This glossary defines key astronomical and technical terms used throughout the Astronoby documentation.

## Astronomical Terms

### **Aberration**

The apparent displacement of a celestial object due to the finite speed of light and the motion of the observer. In Astronoby, this is automatically corrected in apparent reference frames.

### **Airmass**

The length of the path light travels through Earth's atmosphere, relative to the path at the zenith. It is 1 at the zenith and grows towards the horizon, and drives how much a body is dimmed and blurred by the atmosphere. See the [Coordinates page](coordinates.md#airmass).

### **Altitude**

The angular distance of a celestial object above the observer's local horizon, measured in degrees from 0° (horizon) to 90° (zenith).

### **Apogee and Perigee**

The points of the Moon's orbit farthest from and closest to the Earth. Astronoby finds them where the Moon's distance stops growing or shrinking, with `sky.moon.apogees` and `sky.moon.perigees`.

### **Apparent Position**

The position of a celestial object as it appears in the sky, corrected for light-time, aberration, and other effects. This is what you actually see when looking through a telescope.

### **Arc Second**

A unit of angular measurement equal to 1/3600th of a degree. Often used to describe the precision of astronomical calculations.

### **Azimuth**

The angular distance around the horizon from north, measured clockwise in degrees. North is 0°, east is 90°, south is 180°, and west is 270°.

### **Barycentre**

The centre of mass of a system of bodies. In the Solar System, this is the point around which all planets orbit, which is usually close to but not exactly at the Sun's centre.

### **Celestial Equator**

The projection of Earth's equator onto the celestial sphere. It's the reference plane for equatorial coordinates.

### **Celestial Sphere**

An imaginary sphere surrounding Earth, on which all celestial objects appear to be located. Used as a reference system for astronomical coordinates.

### **Conjunction**

The instant when a planet and the Sun have the same apparent ecliptic longitude, seen from the Earth's centre.

### **Constellation**

A region of the sky containing a group of stars that form a recognizable pattern. Astronoby can determine which constellation a celestial body appears to be in.

### **Declination**

The angular distance north or south of the celestial equator, measured in degrees. Positive values are north, negative values are south.

### **ΔT (Delta T)**

The difference TT - UT1 between Terrestrial Time and the time given by the Earth's rotation. It grows irregularly as the Earth's rotation slows, and is about 69 seconds in 2025.

### **Ecliptic**

The apparent path of the Sun across the celestial sphere throughout the year. It's the plane of Earth's orbit around the Sun.

### **Elongation**

The angle between a planet and the Sun seen from the Earth. Astronoby measures it between astrometric directions, as IMCCE does. A greatest elongation is the largest elongation of Mercury or Venus on one side of the Sun.

### **Ephemeris**

A table or file containing the calculated positions of celestial objects at specific times. Astronoby uses ephemeris files from JPL and IMCCE for high-precision calculations.

### **Equinox**

The two times each year when the Sun crosses the celestial equator, making day and night approximately equal in length. The March (vernal) and September (autumnal) equinoxes.

### **Geocentric**

As seen from the centre of Earth. Geocentric coordinates are useful for calculations but don't account for an observer's specific location.

### **Greatest Eclipse**

The instant of a lunar eclipse when the Moon's centre is closest, in angle, to the axis of Earth's shadow, seen from Earth's centre.

### **Horizon**

The apparent boundary between Earth and sky as seen by an observer. The local horizon depends on the observer's location and elevation.

### **Illuminated Fraction**

The portion of a celestial body's disk that appears illuminated as seen from Earth. For the Moon, this varies from 0 (new moon) to 1 (full moon).

### **Julian Date**

A continuous count of days since January 1, 4713 BCE. Used in astronomy for precise time measurements and calculations.

### **Leap Second**

A second added to UTC, at the end of June or December, to keep it within 0.9 seconds of UT1. Terrestrial Time does not have them, so TT - UTC grows by one second at each.

### **Light Deflection**

The bending of light from a star or a planet by the Sun's gravity, up to 1.75″ at the solar limb and a few milliarcseconds elsewhere in the sky. Apparent positions include it.

### **Light-Time Correction**

The adjustment made to account for the time it takes light to travel from a celestial object to Earth. Important for accurate position calculations.

### **Lunar Eclipse Contacts**

The instants when the Moon's limb touches the edge of Earth's penumbra or umbra: P1 and P4 (P2 at IMCCE) for the penumbra, U1 to U4 for the umbra.

### **Magnitude**

A measure of a celestial object's brightness. Lower numbers indicate brighter objects (e.g., -4 is brighter than +2). Apparent magnitude is as seen from Earth, absolute magnitude is intrinsic brightness.

### **Meridian**

An imaginary line passing through the observer's zenith and the north and south celestial poles. Objects transit (cross) the meridian when they reach their highest point in the sky.

### **Nutation**

Small periodic variations in the orientation of Earth's rotation axis, caused by gravitational forces from the Sun and Moon.

### **Obliquity**

The angle between Earth's equatorial plane and the ecliptic plane. Currently about 23.4° and slowly decreasing.

### **Opposition**

The instant when a superior planet's apparent ecliptic longitude is 180° from the Sun's, seen from the Earth's centre.

### **Parallax**

The apparent shift in position of a nearby object when viewed from different locations. Important for calculating distances to nearby stars.

### **Perihelion and Aphelion**

The points of a planet's orbit closest to and farthest from the Sun. Astronoby finds them where the planet's distance from the Sun's centre stops shrinking or growing, with `sky.earth.perihelia` and `sky.earth.aphelia`, and the same for every planet.

### **Phase Angle**

The angle between the Sun, a celestial object, and Earth. For planets, this determines how much of the disk is illuminated.

### **Polar Motion**

The wander of the Earth's rotation axis relative to its crust, within about ten metres at the poles, measured by the IERS. It relates the terrestrial frame fixed to the crust (ITRS) to the axis the Earth turns around, and Astronoby applies it when placing the observer in the celestial frame.

### **Precession**

The slow, continuous change in the orientation of Earth's rotation axis, causing the positions of the equinoxes to shift over time.

### **Refraction**

The bending of light as it passes through Earth's atmosphere, causing celestial objects to appear slightly higher in the sky than they actually are. See the [Refraction page](refraction.md).

### **Right Ascension**

The angular distance eastward along the celestial equator from the vernal equinox, measured in hours (0-24h) or degrees (0-360°).

### **Solstice**

The two times each year when the Sun reaches its northernmost (June) or southernmost (December) position relative to the celestial equator.

### **Topocentric**

As seen from a specific location on Earth's surface. Topocentric positions account for the observer's latitude, longitude, and elevation.

### **TEME (True Equator, Mean Equinox)**

The reference frame used by the SGP4/SDP4 satellite orbit propagators. It shares the true equator with the apparent frame but uses the mean equinox (tracked by GMST) instead of the true equinox (tracked by GAST).

### **Transit**

The moment when a celestial object crosses the observer's meridian, reaching its highest point in the sky for that day.

### **TT (Terrestrial Time)**

The uniform time scale in which Astronoby keeps every instant. It runs 32.184 seconds ahead of International Atomic Time, so TT - UTC = 32.184 s + TAI - UTC, which is 69.184 s since 2017.

### **Twilight**

The period before sunrise and after sunset when the sky is partially illuminated by scattered sunlight. Civil, nautical, and astronomical twilight have different definitions based on the Sun's position below the horizon.

### **UT1**

The time given by the Earth's rotation, which sidereal time and the observer's place in the sky follow. It stays within 0.9 seconds of UTC.

### **Zenith**

The point directly above an observer on Earth, at an altitude of 90°.

## Technical Terms

### **API (Application Programming Interface)**

The set of methods and classes that programmers use to interact with the Astronoby library.

### **Body**

A catalog definition that can position itself at an instant, returning a Position. Solar system bodies (the classes themselves, e.g. `Astronoby::Saturn`) and deep-sky objects (`Astronoby::DeepSkyObject` instances) both fulfil this role.

### **Cache**

A temporary storage system that stores frequently used calculation results to improve performance.

### **Centre**

The point a reference frame is relative to, modelled by the `Astronoby::Center` value object: barycentric (Solar System barycentre), geocentric (Earth's centre), or topocentric (a specific observer's location).

### **Coordinate System**

A system for specifying the position of objects in space. Astronoby supports equatorial, ecliptic, and horizontal coordinate systems.

### **Ephemeris File**

A binary file (usually with .bsp extension) containing orbital data for Solar System bodies. These files are produced by JPL and IMCCE.

### **Floating-Point Precision**

The accuracy of decimal number calculations. Higher precision values in Astronoby provide more accurate results but may be slower.

### **BCRS (Barycentric Celestial Reference System)**

A coordinate system centered on the Solar System barycentre with axes aligned to the ICRS. In Astronoby, this corresponds to the geometric reference frame.

### **ECEF (Earth-Centered Earth-Fixed)**

A Cartesian coordinate system that rotates with the Earth. Equivalent to ITRS. In Astronoby, observer positions are expressed in ECEF.

### **Equation of the Equinoxes**

The difference between Greenwich Apparent Sidereal Time (GAST) and Greenwich Mean Sidereal Time (GMST), equal to the nutation in longitude projected onto the equator (Δψ cos εA) plus the complementary terms, a series that reaches 2.65 mas (IERS Conventions 2010, equation 5.30). It defines the angular offset between the mean and true equinoxes.

### **GAST (Greenwich Apparent Sidereal Time)**

The hour angle of the true vernal equinox at the Greenwich meridian. Equal to GMST plus the equation of the equinoxes. Used to rotate observer positions from ECEF into the true-equinox celestial frame.

### **GCRS (Geocentric Celestial Reference System)**

A coordinate system centered on the Earth's centre with axes aligned to the ICRS. In Astronoby, this corresponds to the astrometric reference frame.

### **GMST (Greenwich Mean Sidereal Time)**

The hour angle of the mean vernal equinox at the Greenwich meridian. It measures Earth's rotation relative to the mean equinox, without nutation corrections. Used in the TEME ↔ ECEF conversion.

### **ICRS (International Celestial Reference System)**

The standard celestial reference system adopted by the IAU. Its axes are defined by the positions of extragalactic radio sources and are practically fixed in space. JPL ephemeris data is given in ICRS-aligned coordinates.

### **Instant**

A moment in time, `Astronoby::Instant`, kept as a Julian Date in Terrestrial Time and converted from and to UTC.

### **ITRS (International Terrestrial Reference System)**

The standard Earth-fixed reference system, also known as ECEF (Earth-Centered Earth-Fixed). Observer positions in Astronoby are expressed in ITRS before being rotated into the celestial frame.

### **Local Sky**

The sky seen by one observer, `Astronoby::LocalSky`, returned by `sky.over(observer)`. It gives the events that depend on where the observer stands: passes, risings, transits and settings, apart or in one search with `rise_transit_set`, altitude crossings, culminations and twilights.

### **Pass**

One passage of a body across the observer's meridian, `Astronoby::Pass`: its transit, with the rising before it and the setting after it.

### **Position**

A target resolved at a specific instant, exposing the reference frame chain (astrometric, apparent, topocentric, ...) for a Body. Solar system body instances and `Astronoby::DeepSkyObjectPosition` instances fulfil this role.

### **Reference Frame**

A coordinate system used to specify positions. Astronoby provides geometric, astrometric, mean of date, apparent, and topocentric reference frames for celestial bodies, plus TEME for satellite tracking. See [Reference Frames](reference_frames.md) for how they map to IAU/IERS standard systems.

### **WGS-84 (World Geodetic System 1984)**

The geodetic reference system used by GPS and Astronoby for specifying observer latitude, longitude, and elevation. Observer coordinates are converted from WGS-84 geodetic to ITRS geocentric Cartesian internally.

### **Series**

The events of one phenomenon over time, `Astronoby::Events::Series`, read for a civil day with `on`, over a range with `between`, or one at a time from an instant with `from`.

### **Sky**

The ephemeris loaded once, `Astronoby::Sky`, through which every body and event is reached: `sky.mars.at(instant)`, `sky.seasons`, `sky.over(observer)`.

### **SPICE**

A NASA toolkit for computing positions and orientations of Solar System bodies. Astronoby uses SPICE binary kernels (.bsp files) for ephemeris data.

### **Target**

A body in the sky, `Astronoby::Sky::Target`, returned by `sky.mars` or `sky[deep_sky_object]`. It has no instant: `at(instant)` gives the body at an instant, and its methods give the series of its events.

### **UTC (Coordinated Universal Time)**

The primary time standard used worldwide, kept within 0.9 seconds of UT1 by leap seconds. Astronoby takes and gives times in UTC, and converts them to Terrestrial Time for its calculations.

## Units and Measurements

### **Angular Units**

- **Degree (°)**: 1/360th of a circle
- **Arc Minute (′)**: 1/60th of a degree
- **Arc Second (″)**: 1/60th of an arc minute
- **Hour (h)**: 15 degrees (used for right ascension)
- **Radian**: 180/π degrees (≈57.3°)

### **Distance Units**

- **Astronomical Unit (AU)**: The average distance between Earth and Sun (≈149.6 million km)
- **Kilometre (km)**: Standard metric unit for distances
- **Metre (m)**: Standard metric unit for elevations

### **Time Units**

- **Julian Day**: Continuous day count since 4713 BCE
- **Terrestrial Time (TT)**: Astronomical time scale used for calculations
- **International Atomic Time (TAI)**: The atomic time scale TT is defined against, 32.184 seconds behind it
- **Barycentric Dynamical Time (TDB)**: Time at the Solar System barycentre, within about 1.7 milliseconds of TT
- **UTC**: Coordinated Universal Time, the standard for civil time

## See also

- [Quick Start Guide](README.md) - for getting started
- [Coordinates](coordinates.md) - for coordinate systems
- [Reference Frames](reference_frames.md) - for position calculations
- [Angles](angles.md) - for angular measurements
