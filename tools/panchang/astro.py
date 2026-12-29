"""Ephemeris layer for the Panchangam generator.

Everything astronomical goes through this module so that the independent
cross-check (tools/validate/crosscheck.py) can swap in a different ephemeris.

Conventions (also recorded in metadata.json):
  * Geocentric apparent longitudes, true ecliptic and equinox of date
    (astronomy-engine EclipticGeoMoon / SunPosition).
  * Lahiri (Chitra-paksha) ayanamsa, defined as in Swiss Ephemeris
    SE_SIDM_LAHIRI: 23.245524743 deg at JD 2435553.5 TT (1956-03-21),
    carried forward with IAU 2006 general precession in longitude.
    The "true" ayanamsa adds nutation in longitude, so that
    sidereal = true_longitude - (mean_ayanamsa + dpsi).
  * Rise and set: upper limb of the disc touching the horizon with standard
    atmospheric refraction, observer at sea level (astronomy-engine default).
"""
from __future__ import annotations

import math
from datetime import datetime, timedelta, timezone

import astronomy as ae
from astronomy.astronomy import _e_tilt  # nutation (IAU 2000B), used for true ayanamsa

IST = timezone(timedelta(hours=5, minutes=30))
J2000_UTC = datetime(2000, 1, 1, 12, 0, 0, tzinfo=timezone.utc)

LAHIRI_T0_JD_TT = 2435553.5
LAHIRI_T0_DEG = 23.250182778 - 0.004658035
JD_J2000 = 2451545.0


def to_time(dt: datetime) -> ae.Time:
    """Convert an aware datetime to an astronomy-engine Time (UT)."""
    delta = dt.astimezone(timezone.utc) - J2000_UTC
    return ae.Time(delta.total_seconds() / 86400.0)


def to_datetime(t: ae.Time) -> datetime:
    return (J2000_UTC + timedelta(days=t.ut)).astimezone(IST)


def _general_precession_arcsec(T: float) -> float:
    """IAU 2006 general precession in longitude p_A, arcsec, T in Julian centuries TT from J2000."""
    return (5028.796195 * T + 1.1054348 * T**2 + 0.00007964 * T**3
            - 0.000023857 * T**4 - 0.0000000383 * T**5)


def lahiri_mean(t: ae.Time) -> float:
    T = t.tt / 36525.0
    T0 = (LAHIRI_T0_JD_TT - JD_J2000) / 36525.0
    return LAHIRI_T0_DEG + (_general_precession_arcsec(T) - _general_precession_arcsec(T0)) / 3600.0


def lahiri_true(t: ae.Time) -> float:
    return lahiri_mean(t) + _e_tilt(t).dpsi / 3600.0


def sun_tropical(t: ae.Time) -> float:
    return ae.SunPosition(t).elon % 360.0


def moon_tropical(t: ae.Time) -> float:
    return ae.EclipticGeoMoon(t).lon % 360.0


class Ephemeris:
    """Default ephemeris: astronomy-engine."""

    name = "astronomy-engine"

    def __init__(self, lat: float, lon: float, height_m: float = 0.0):
        self.observer = ae.Observer(lat, lon, height_m)

    def longitudes(self, dt: datetime) -> tuple[float, float, float]:
        """Return (sun_sidereal, moon_sidereal, elongation) in degrees."""
        t = to_time(dt)
        ay = lahiri_true(t)
        s = sun_tropical(t)
        m = moon_tropical(t)
        return (s - ay) % 360.0, (m - ay) % 360.0, (m - s) % 360.0

    def rise_set(self, body: str, direction: int, start: datetime, limit_days: float = 1.0):
        b = ae.Body.Sun if body == "sun" else ae.Body.Moon
        d = ae.Direction.Rise if direction > 0 else ae.Direction.Set
        r = ae.SearchRiseSet(b, self.observer, d, to_time(start), limit_days)
        return None if r is None else to_datetime(r)


def bisect_change(f, t0: datetime, t1: datetime, tol_s: float = 0.5) -> datetime:
    """f(t0) != f(t1); return the instant where f changes, to tol_s seconds."""
    v0 = f(t0)
    while (t1 - t0).total_seconds() > tol_s:
        mid = t0 + (t1 - t0) / 2
        if f(mid) == v0:
            t0 = mid
        else:
            t1 = mid
    return t1
