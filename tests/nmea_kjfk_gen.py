#!/usr/bin/env python3
"""Generate a KJFK NMEA landing track for airport-diagram-on-landing tests.

AvareX consumes GPS at 1 Hz, so one fix is one second. FlightStatus averages
speed over 10 samples and treats > 20 kt as airborne. RMC speed is stored as
integer m/s, so taxi stays near 8 kt and airborne stays near 90 kt.

Track: hold RWY 04L → takeoff → short pattern → land RWY 04L → taxi/hold.
"""
from __future__ import annotations

import math
from datetime import datetime, timedelta, timezone

# airportrunways rows for KJFK (main.db)
RWY04L = (40.6220209444444, -73.7855841388889)
RWY22R = (40.6505093888889, -73.7633221111111)

FIELD_ALT_M = 4.0  # KJFK ARP elevation ~13 ft
TAXI_KT = 8.0
AIR_KT = 120.0
HOLD_SEC = 12
TAXI_AFTER_SEC = 15


def bearing(a, b):
    p1, p2 = math.radians(a[0]), math.radians(b[0])
    dl = math.radians(b[1] - a[1])
    y = math.sin(dl) * math.cos(p2)
    x = math.cos(p1) * math.sin(p2) - math.sin(p1) * math.cos(p2) * math.cos(dl)
    return math.degrees(math.atan2(y, x)) % 360


def offset(p, dist_m, hdg):
    r = 6371000.0
    q = math.radians(hdg)
    lat1, lon1 = math.radians(p[0]), math.radians(p[1])
    lat2 = math.asin(
        math.sin(lat1) * math.cos(dist_m / r)
        + math.cos(lat1) * math.sin(dist_m / r) * math.cos(q)
    )
    lon2 = lon1 + math.atan2(
        math.sin(q) * math.sin(dist_m / r) * math.cos(lat1),
        math.cos(dist_m / r) - math.sin(lat1) * math.sin(lat2),
    )
    return math.degrees(lat2), math.degrees(lon2)


def meters(a, b):
    return math.hypot(
        (b[0] - a[0]) * 111320,
        (b[1] - a[1]) * 111320 * math.cos(math.radians(a[0])),
    )


HDG04 = bearing(RWY04L, RWY22R)
HDG22 = (HDG04 + 180) % 360
LEFT = (HDG04 - 90) % 360

THR04 = offset(RWY04L, 80, HDG04)
ROTATE = offset(RWY04L, 700, HDG04)
DEPART = offset(RWY22R, 600, HDG04)
CROSSWIND = offset(DEPART, 700, LEFT)
DOWNWIND_END = offset(offset(RWY04L, 700, LEFT), 400, HDG22)
BASE = offset(DOWNWIND_END, 500, (HDG22 + 90) % 360)
FINAL = offset(RWY04L, 1200, HDG22)
AFTER = offset(THR04, 250, HDG04)

Fix = tuple[float, float, float, float, float]


def lerp(a, b, t):
    return a + (b - a) * t


def segment_ground(a, b, speed_kt, alt_m) -> list[Fix]:
    step_m = max(1.0, speed_kt * 0.514444)
    dist = meters(a, b)
    n = max(2, int(dist / step_m) + 1)
    hdg = bearing(a, b)
    out: list[Fix] = []
    for j in range(n):
        t = j / (n - 1)
        out.append((lerp(a[0], b[0], t), lerp(a[1], b[1], t), alt_m, speed_kt, hdg))
    return out


def segment_flight(a, b, speed_kt, alt0, alt1, hdg=None) -> list[Fix]:
    step_m = max(1.0, speed_kt * 0.514444)
    dist = meters(a, b)
    n = max(2, int(dist / step_m) + 1)
    if hdg is None:
        hdg = bearing(a, b)
    out: list[Fix] = []
    for j in range(n):
        t = j / (n - 1)
        out.append(
            (
                lerp(a[0], b[0], t),
                lerp(a[1], b[1], t),
                lerp(alt0, alt1, t),
                speed_kt,
                hdg,
            )
        )
    return out


def hold(p, sec, alt_m, hdg, speed_kt=0.0) -> list[Fix]:
    return [(p[0], p[1], alt_m, speed_kt, hdg)] * sec


def stitch(*parts: list[Fix]) -> list[Fix]:
    out: list[Fix] = []
    for part in parts:
        if not part:
            continue
        if not out:
            out.extend(part)
        else:
            out.extend(part[1:] if part[0][:2] == out[-1][:2] else part)
    return out


def ramp_speed(fixes: list[Fix], spd0: float, spd1: float) -> list[Fix]:
    if len(fixes) < 2:
        return fixes
    out = []
    for i, (lat, lon, alt, _spd, hdg) in enumerate(fixes):
        t = i / (len(fixes) - 1)
        out.append((lat, lon, alt, lerp(spd0, spd1, t), hdg))
    return out


def build_landing() -> list[Fix]:
    roll = ramp_speed(segment_ground(THR04, ROTATE, 50.0, FIELD_ALT_M), 12.0, 90.0)
    climb = segment_flight(ROTATE, DEPART, AIR_KT, FIELD_ALT_M, 300.0, HDG04)
    crosswind = segment_flight(DEPART, CROSSWIND, AIR_KT, 300.0, 400.0)
    downwind = segment_flight(CROSSWIND, DOWNWIND_END, AIR_KT, 400.0, 400.0, HDG22)
    base = segment_flight(DOWNWIND_END, BASE, 80.0, 400.0, 250.0)
    to_final = segment_flight(BASE, FINAL, 80.0, 250.0, 180.0, HDG04)
    final = segment_flight(FINAL, THR04, 70.0, 180.0, 20.0, HDG04)
    landing_roll = ramp_speed(segment_ground(THR04, AFTER, 40.0, FIELD_ALT_M), 50.0, TAXI_KT)
    return stitch(
        hold(THR04, HOLD_SEC, FIELD_ALT_M, HDG04),
        roll,
        climb,
        crosswind,
        downwind,
        base,
        to_final,
        final,
        landing_roll,
        hold(AFTER, TAXI_AFTER_SEC, FIELD_ALT_M, HDG04, TAXI_KT),
        hold(AFTER, HOLD_SEC, FIELD_ALT_M, HDG04),
    )


def nmea_lat(lat):
    hemi = "N" if lat >= 0 else "S"
    lat = abs(lat)
    d = int(lat)
    return f"{d:02d}{(lat - d) * 60:06.3f}", hemi


def nmea_lon(lon):
    hemi = "E" if lon >= 0 else "W"
    lon = abs(lon)
    d = int(lon)
    return f"{d:03d}{(lon - d) * 60:06.3f}", hemi


def sentence(body):
    c = 0
    for ch in body:
        c ^= ord(ch)
    return f"${body}*{c:02X}"


GSA = "GPGSA,A,3,01,02,03,04,05,06,07,08,09,10,11,12,1.0,1.0,1.0"


def write_nmea(fixes: list[Fix], filename: str):
    t0 = datetime(2026, 12, 23, 21, 0, 0, tzinfo=timezone.utc)
    lines = []
    for i, (lat, lon, alt, spd, hdg) in enumerate(fixes):
        t = t0 + timedelta(seconds=i)
        ts = t.strftime("%H%M%S.000")
        date = t.strftime("%d%m%y")
        lat_s, ns = nmea_lat(lat)
        lon_s, ew = nmea_lon(lon)
        lines.append(
            sentence(
                f"GPGGA,{ts},{lat_s},{ns},{lon_s},{ew},1,12,1.0,"
                f"{alt:.1f},M,0.0,M,,"
            )
        )
        lines.append(sentence(GSA))
        lines.append(
            sentence(
                f"GPRMC,{ts},A,{lat_s},{ns},{lon_s},{ew},"
                f"{spd:05.1f},{hdg:05.1f},{date},000.0,W"
            )
        )
    with open(filename, "w") as f:
        f.write("\n".join(lines) + "\n")
    print(f"{filename}: {len(fixes)} fixes (~{len(fixes) // 60}m {len(fixes) % 60}s)")


if __name__ == "__main__":
    write_nmea(build_landing(), "tests/nmea_kjfk_land_rwy04l.txt")
