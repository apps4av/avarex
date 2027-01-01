# AvareX User Manual

This manual documents all features in the current AvareX app, including:

- **What features exist**
- **How to reach them in the UI**
- **What each feature does**
- **Platform-specific availability**
- **Annotated screenshots of every major screen**
- **A Quick Start for the first map tasks**
- **Step-by-step walkthroughs for common workflows**

> Tip: Screenshots in this manual were captured from the macOS desktop build. Mobile builds (iOS/Android) reflow some controls into bottom sheets, but the labels and workflow remain the same.

---

## Quick Start

Use these steps for a first look at the map: set Direct-To, turn layers on or off, change the chart, find an airport, then open its plates and Chart Supplement.

Before you open plates or CSUP, make sure **Plates** and **CSUP** for your area are downloaded. On first start, after the GPS fix, the line above `Menu` downloads the local region's Sectional, Plates, CSUP, and Elevation. For another region, or if those files are missing, open `MAP` → `Menu` → `Download`, expand `Plates` and `CSUP`, pick your area, and tap `Download`. Without those downloads, plates and Chart Supplement pages for that airport will not show.

![Download screen — expand Plates and CSUP, pick your area, then tap Download](assets/docs/screenshots/05_download_screen.png)

### Set Direct-To by long-pressing an airport

1. On `MAP`, **long-press** the airport on the chart. The destination popup opens. If several places are nearby, tap the airport in the Nearby list.
2. Tap `→D`. AvareX sets that airport as Direct-To, centers the map on it, and returns to `MAP`.

![MAP tab — long-press an airport on the chart to open the destination popup](assets/docs/screenshots/01_map_tab.png)

![Destination popup at KBVY — tap →D to set Direct-To. Plates and CSUP are on the same row.](assets/docs/screenshots/36_destination_popup.png)

### Turn layers on or off

1. On `MAP`, tap `Layers` at the bottom-right (layers icon).
2. Move a layer's opacity slider. `0` turns the layer off. A value above `0` turns it on.
3. Tap the close (`X`) icon, or tap outside the popup, to dismiss it.

![Map Layers popup — move a slider to 0 to turn a layer off, or above 0 to turn it on](assets/docs/screenshots/02_map_layers_popup.png)

### Change the chart type

1. On `MAP`, tap `Chart Type` at the bottom-right (map icon).
2. Tap the chart you want, such as `Sectional`, `TAC`, `IFR Low`, or `IFR High`.
3. The map switches to that chart.

![Chart Type picker — tap a chart type to switch the map](assets/docs/screenshots/03_map_chart_types.png)

### Find an airport

1. Tap the `FIND` tab.
2. Tap `Search` and type the airport identifier, such as `KBOS`.
3. Tap the left icon on the airport row to open the destination popup. Tap the row itself to set Direct-To and return to `MAP`. Long-press the row to move the map viewport to that airport and open `MAP`.

![FIND search for KBOS — tap the left icon for the destination popup, tap the row for Direct-To, or long-press the row to move the map viewport there](assets/docs/screenshots/30_find_tab_search_kbos.png)

### Check plates of the airport

Make sure **Plates** for that airport's area are downloaded. Then:

1. Open the destination popup for the airport (long-press on `MAP`, or the left icon on `FIND`).
2. Tap `Plates`. The `PLATE` tab opens for that airport.
3. Use the plate selector at the bottom-left to choose the airport diagram, an approach, or another plate.

![PLATE tab at KBVY — airport diagram, with the plate selector at the bottom-left](assets/docs/screenshots/31_plate_tab.png)

### Check CSUP of the airport

Make sure **CSUP** for that airport's area is downloaded. Then:

1. From the same destination popup, tap `CSUP`.
2. The `CSUP` tab opens for that airport. The first page is the airport text page. The airport name is at the top, then frequencies, runways, and remarks.
3. Use the page selector at the bottom-left for the other Chart Supplement pages.

![CSUP tab at KBVY — airport name at the top of the text page, with the page selector at the bottom-left](assets/docs/screenshots/34_csup_tab.png)

---

## 1) Before You Start

### 1.1 Safety and intended use

AvareX displays an in-app Terms of Use in a popup on the `MAP` tab. A notice under the title tells you to scroll down. **I Agree & Sign** stays off until the end of the privacy notice is on screen, then tap it. The popup closes after you sign. The terms state that AvareX is **not an FAA-certified GPS** or approved navigation, weather, traffic, terrain, or flight-planning system; that you must assume the software and its data will fail or be wrong; that **you as pilot in command** are solely responsible for the flight; and that **Apps4Av Inc.** and the people who write, publish, or distribute the software have no liability for its use. The same popup includes the account privacy notice. After you sign, the popup does not appear on its own again.

### 1.2 Internet and GPS requirements

- Internet is required for:
  - Chart/database downloads
  - Weather/doc products
  - Flight Intelligence (AI)
  - FAA plan services / cloud backup
  - Street-address search on `FIND` (see UC-18b)
  - Downloading the user manual from `Help`
- GPS can come from:
  - Internal device GPS
  - External ADS-B / GPS streams over **UDP ports 4000, 43211, 49002**
  - X-Plane's mapping-app broadcast (position, attitude, and traffic) on UDP **49002**. See UC-29.
  - External Bluetooth stream (Android IO screen)

### 1.3 Terms of Use and privacy

On the `MAP` tab, until you have signed, a popup shows **Sign the Terms of Use** together with the account privacy notice. A notice under the title tells you to scroll down to read the entire notice. **I Agree & Sign** stays off until the end is on screen, then tap it. The popup cannot be dismissed before that, and it does not appear again after you sign.

![Terms of Use popup on MAP. The notice under the title stays until the privacy text is scrolled to the end, and I Agree & Sign stays off until then.](assets/docs/screenshots/35_terms_of_use.png)

Open the same popup later from `MAP` → `Menu` → `Terms`.

When **DatabasesX** is missing, a line above `Menu` downloads it. After the first GPS fix, that same line downloads the **Sectional**, **Plates**, **CSUP**, and **Elevation** for the region you are in, one at a time. It names the item, for example `Northeast sectional`. Tap the line to open `Download`. The map stays usable, and the line stays hidden once that region has been downloaded. Other regions and later updates are installed from `MAP` → `Menu` → `Download`. `Dark theme On` / `Dark theme Off` and distance units are in `MAP` → `Map Settings`. Support is `support@apps4av.com`. Tap that address in the `MAP` menu header to open an email.

---

## 2) Platform Feature Availability

| Feature                                                                                          | Availability |
|--------------------------------------------------------------------------------------------------|---|
| Core app (Map/Plate/Plan/Find, downloads, documents, aircraft & performance, checklist, logbook) | All supported platforms |
| Track Viewer with 2D/3D views (KML files)                                                        | All supported platforms |
| Vector map layer with airspace                                                                   | All supported platforms |
| CAP Grid layer                                                                                   | All supported platforms |
| Bluetooth IO screen                                                                              | **Android only** |
| Device Link (one device shares the plan with the others over Wi-Fi)                             | Not available on web |
| Plan Transfer to/from Avidyne IFD (Wi-Fi)                                                        | All supported platforms |
| Avidyne IFD ADS-B traffic & weather (Capstone GDL90 over Wi-Fi)                                  | All supported platforms |
| Flight Intelligence (Pro)                                                                        | **iOS and Android only** |
| Internet drawer section (Account, Backup/Sync, Community, Aircraft Scheduler)                    | **iOS, Android, Windows, and macOS** |
| Apps4Av messages (popup, and Menu `Messages` until you delete one)                               | **iOS, Android, Windows, and macOS** |
| Airport Businesses & Reviews (free, sign-in required)                                            | **iOS, Android, Windows, and macOS** |
| PDF viewing in Documents/Help                                                                    | Not available on Linux |
| File sharing from Documents/Logbook export                                                       | Not available on Linux |

---

## 3) Main Navigation

The app opens to `MainScreen` with:

- **Bottom tabs**: `MAP`, `PLATE`, `CSUP` (shown as `CS`), `PLAN`, `FIND`
- **Left drawer menu** (opened by `Menu` button on map)
- **Warnings drawer** (right side, opened by red warning icon when issues exist)

### 3.1 Bottom tabs

1. **MAP** — moving map, overlays, weather, traffic, route visualization, tools.
2. **PLATE** — approach plates/airport diagrams/minimums with ownship overlay.
3. **CSUP** — Chart Supplement pages and airport text page for the `PLATE` airport.
4. **PLAN** — build, edit, brief/file, and manage flight plans.
5. **FIND** — search destinations, recent list, nearest-airport shortcuts.

Each tab fills its part of the bar, so a tap anywhere on that tab selects it. The tabs sit flush, with square corners and no gap between them. The selected tab is dull amber with white text. In landscape the bar is shorter. With `Dark theme Off`, an unselected tab is white with black text. With `Dark theme On` it is black with white text.

### 3.2 Drawer menu entries

Open from MAP with **Menu** button (bottom-left). Items are grouped by section headers:

- **DATA**: `Download` (Charts & databases), `Documents` (Weather, manuals, notes, tracks)
- **FLIGHT**: `Write a Note`, `Check Lists`, `Aircraft & Performance`, `3D`, `3D Weather`, `PFD`
- **RECORDS**: `Log Book`
- **INTERNET** (iOS/Android/Windows/macOS): `Account` (Sign in, profile, sign out), `Backup/Sync`, `Community` (unread notifications bell), `Scheduler`, and `Flight Intelligence` (iOS/Android only; Pro)
- **CONNECTIVITY**: `Link` (share the active plan with other AvareX devices on the same Wi-Fi). `IO` (Android only; Bluetooth & connections)
- **SUPPORT**: `Messages` (Notices from Apps4Av; iOS, Android, Windows, and macOS), `Help` (Downloads the user manual PDF from the AvareX website, then opens it; not available on Linux), `Terms` (Terms of Use and privacy; the map popup also opens this until you sign)

The drawer header is blue. It shows the support email, `support@apps4av.com`, under the logo. Tap it to open an email to that address.

`3D`, under `Aircraft & Performance`, opens the same airspace view as the destination popup, centered on the aircraft, without the yellow long-press mark. Downloaded Elevation tiles are drawn as terrain (brown, and red within 500 ft of altitude). Shelf floors sit on that surface instead of extending below it. ADS-B traffic inside 25 NM is drawn as dots. The active plan is drawn at each leg's altitude. The glide ring, and `TFR` and `Game TFR` volumes, are drawn here too, whatever the map layers are set to. Each airport inside 25 NM is drawn as its runway diagram at the field. See Section 9.8. For winds aloft and 3D radar, use `3D Weather` (Section 9.8.1).

`PFD`, under `3D Weather`, opens the same Primary Flight Display as the map `PFD` layer, on its own screen. The map layer is unchanged. See Section 9.9.

![Drawer menu opened from MAP](assets/docs/screenshots/04_drawer_menu.png)

---

## 4) MAP Tab (Primary Flight Display + Map Tools)

### 4.1 How to access

Tap bottom tab **MAP**.

![MAP tab with sectional chart, ownship, instruments including DTL, and bottom controls](assets/docs/screenshots/01_map_tab.png)

The **instruments** float as a movable overlay over the map (GS, ALT, MT, PRV, NXT, DIS, BRG, GEL, ETA, ETE, VSR, UPT, DTL…); each instrument can be dragged anywhere and its position is remembered. All map controls sit on a single bottom row: **Menu** (drawer) and **Map Settings** at the left, **Center** in the middle, and **Chart Type, Layers** at the right, plus the warning icon top-right.

When **DatabasesX** is missing, a line above `Menu` downloads it. After the first GPS fix, that line downloads the **Sectional**, **Plates**, **CSUP**, and **Elevation** for the region you are in, one at a time, and names the item (for example `Northeast sectional`). Tap it to open `Download`. The map stays usable. The line stays hidden once that region has been downloaded.

### 4.2 Core interactions

- Pan/zoom map
- Track-up or North-up orientation toggle (`Map Settings`, or tap the `MT` instrument)
- Long-press behavior:
  - If ruler mode OFF: opens destination popup near pressed location
  - If ruler mode ON: drops ruler points for distance/bearing measurement
  - Two-finger zoom or pan does not count as a long-press
- Two-finger zoom or pan on the map shows the `DTL` instrument with the distance between the fingers. Lift either finger and `DTL` shows `---`
- Single tap dismisses pop-up toasts

### 4.3 Map controls (buttons and menus)

#### Top-right
- **Pro icon** (iOS/Android): opens `Flight Intelligence` when you are signed in, or the `Account` sign-in screen if you are not. Manage the account from `MAP → Menu → Internet → Account`.
- **Red warning icon** (if active): opens troubleshooting drawer.

#### Bottom center
- **Center** button:
  - Tap: recenter on ownship (current zoom)
  - Long press: recenter and zoom to chart max zoom

#### Bottom-left
- **Menu** button: opens drawer list (Download, Documents, etc.)
- **Map Settings popup** (gear icon, immediately right of `Menu`): opens the `Map Settings` list described below.

#### Bottom-right, above the Layers button
- **Altitude slider** (when Cloud tops, Icing, Turbulence, Ceiling, or Wind vectors are on): vertical slider, 0 to 30,000 ft MSL. The chosen altitude shows above it, labeled `MSL`. `0 MSL` is zero feet MSL.

#### Bottom-right control row (scrollable)
- **Chart type popup**: selects chart source type.
- **Layers popup**: per-layer on/off via opacity slider.

#### Map Settings popup
Tap the gear icon to the right of `Menu` to open the `Map Settings` list on the left. Each label shows that setting's current state, and active settings are highlighted. Tap the close (X) icon or outside the popup to dismiss it.

- **Profiles** (top of the Map Settings list, above all the settings, with a divider under it): tap the `Profiles` heading to open the Profile screen, where a name can be saved and a profile deleted. Saved profiles are listed under the heading by name. Tap a name to apply the items that were checked for that profile. The red `Emergency` profile is always first. It opens the Emergency map instead of applying settings (see 9.4.2).
- **Measure Distance On / Measure Distance Off**: toggles measure mode; long-press map to add points.
- **Rubber Banding On / Rubber Banding Off**: toggles dragging route waypoints directly on map.
- **Audible Alerts On / Audible Alerts Off**: toggles audible alerts (traffic, GPWS, runway awareness).
- **Track Up On / Track Up Off**: shows whether the map is track-up. Tap to switch. Tapping the **MT** instrument does the same thing. The instrument is olive in track-up and the normal instrument color in north-up.
- **Night Charts On / Night Charts Off**: inverts the `Chart` and `Topo` map tiles (also on the Emergency map), the plate picture on the `PLATE` tab, and the plate drawn on the map, and shows them in shades of red. White areas become black and dark ink becomes bright red. Ownship, routes, terrain warnings, and other layers keep their normal colors. Off by default, and the choice is remembered.
- **Dark theme On / Dark theme Off**: switches the app between dark and light. Dark theme Off is the default. The choice is remembered.
- **Nautical Miles / Knots** or **Statute Miles / MPH**: switches distance and speed units. The choice is remembered.

#### Top-left
- **Radar timeline** (when the internet **Radar** weather product is on): shows the UTC time of the first and last radar frame with one bar segment per frame. The frame on screen is highlighted. Instrument sizing, lock, rearrange, reset, and show/hide are under `Layers` → `Instruments`.

All floating buttons and instruments on the `MAP`, `PLATE`, and `CSUP` screens have an outline so they stay visible over light or dark backgrounds.

#### Nav sub-layers (in the Layers popup)
- With the **Nav** layer above 0%, **Obstacles**, **Tape**, **Circles**, and **CAP Grid** appear indented under it, each with its own opacity slider.
- Each one's effective opacity is its own slider multiplied by the **Nav** slider, so turning **Nav** off hides the route and all four.

#### Weather products (in the Layers popup)
- With the **Weather** layer above 0%, the weather products appear indented under it, each with its own opacity slider. Enable any combination of **ADS-B Radar**, **ADS-B Cloud Tops**, **ADS-B Icing**, **ADS-B Turbulence**, **ADS-B Lightning**, **Radar**, **Ceiling**, and **Wind Vectors**. ADS-B items show an antenna icon; Radar, Ceiling, and Wind Vectors show an internet/radar icon. **Radar** is internet Mesonet radar animation. You can also ask `Flight Intelligence` to turn `Weather` or `Radar` on (iOS/Android).
- Each product's effective opacity is its own slider multiplied by the **Weather** layer slider, so turning **Weather** down dims all products.

#### Traffic volume (in the Layers popup)
- With the **Traffic** layer above 0%, a **Volume** row appears indented under it with three choices:
  - `S`: 20 aircraft, 3000 ft, 10 NM
  - `M`: 200 aircraft, 6000 ft, 50 NM
  - `L`: 1000 aircraft, 30000 ft, 500 NM

#### Altitude slider (above the Layers button)
- Appears at the bottom right, above the **Layers** button, with the **Weather** layer when a product needing an altitude is on: Cloud tops, Icing, Turbulence, Ceiling, or Wind vectors.
- Range: 0 to 30,000 ft MSL (1,000 ft increments). The current altitude shows above the slider as `0 MSL` or `3K MSL`, and the label is larger while you drag. This altitude is for the weather products only. PLAN cruise altitude stays on the plan.
- Winds aloft, ADS-B icing, ADS-B turbulence, and ADS-B cloud tops use this MSL altitude. METAR ceilings are reported AGL; the Ceiling overlay adds each station's field elevation and shades a cell when the slider altitude is above that MSL cloud base.

### 4.4 Map chart types

Selectable map chart types with max zoom levels:

| Chart Type | Max Zoom | Description |
|------------|----------|-------------|
| Sectional | 10 | VFR sectional charts |
| TAC | 11 | Terminal Area Charts (metro areas) |
| IFR Low | 10 | IFR Enroute Low Altitude charts |
| IFR High | 9 | IFR Enroute High Altitude charts |
| IFR Area | 11 | IFR Area charts |
| Helicopter | 12 | Helicopter route charts |
| Flyway | 11 | VFR Flyway planning charts |

![Chart type picker — tap a chart type to switch the map base](assets/docs/screenshots/03_map_chart_types.png)

### 4.5 Map layers and what they do

Layer list from settings (with per-layer opacity 0-100%):

| Layer | Description |
|-------|-------------|
| **Nav** | Route lines (cyan=passed, purple=current, gray=next), runway depiction, waypoint markers/labels, ownship symbol, wind barb, north indicator. **Obstacles**, **Tape**, **Circles**, and **CAP Grid** are listed under **Nav** in this popup, each with its own opacity slider. |
| **Circles** (under Nav) | Range rings (10/5/2 NM dark rings with a white edge), an orange icon with a white edge one minute of travel ahead of the aircraft, and the glide circle (white with an orange halo, power-off glide range at the selected aircraft's best glide speed) + labels. The 10 NM ring carries a magnetic compass rose with ticks and labels at the eight major points: `N`, `NE`, `E`, `SE`, `S`, `SW`, `W`, `NW`. |
| **Chart** | Downloaded FAA chart tiles (offline chart base). |
| **Vector Map** | NASR vector tiles from MBTiles files. A new install leaves this layer off. It draws Class B/C/D airspace and SUA (MOA, Restricted, Warning, Alert, Prohibited, NSA) with standard aviation colors. Zoomed out, only Class B is drawn. MOAs, restricted areas, and warning areas appear next, then Class C. Class D, smaller special-use areas, and each sector altitude (`25-43`, `05` is 500 ft, `SF` is the surface) appear up close. The airport name, such as `KMHT`, is at the center. |
| **CAP Grid** (under Nav) | Civil Air Patrol grid overlay with grid identifiers (e.g., BOS42, SEA123). Only visible at zoom level 9+. |
| **Topo** | USGS topo online base map (max zoom 16). |
| **Elevation** | Downloaded elevation tiles with color-coded terrain. |
| **Weather** | METAR/TAF/PIREP/AIRMET/SIGMET symbols plus selectable weather products (multiple at once) listed under **Weather** in this popup: ADS-B Radar, ADS-B Cloud Tops, ADS-B Icing, ADS-B Turbulence, ADS-B Lightning, Radar (internet), Ceiling, and Wind Vectors — each with its own opacity slider like map layers. Use the altitude slider (feet MSL) when tops/icing/turbulence/ceiling/winds are on. |
| **TFR** | Temporary flight restriction shapes/markers with time validity. Red=active, orange=future. |
| **Game TFR** | Stadium / motor speedway TFRs (14 CFR 99.7): orange 3 NM rings and a stadium marker at NFL, MLB, NCAA Division I football, and major speedway venues. Applies when the event is in progress, SFC–3000 ft AGL. Tap a marker for the venue name. |
| **Cameras** | FAA WeatherCams (weathercams.faa.gov) camera sites as a black camera icon at each site (grey if the site is in maintenance). Icons show at zoom level 10+. Needs internet; not on the web build. Tap an icon to open that site's latest picture from every camera. |
| **Plate** | Georeferenced plate overlay on map (when loaded). `Night Charts` shows this picture in inverted red shades, the same way as on the `PLATE` tab. |
| **Traffic** | On by default. Avare-style traffic circles with a 1-minute projection line drawn in the direction of travel. The line is cyan for normal traffic and red for a threat, drawn on a black background. Cyan circle for normal/proximate traffic, red circle for threat traffic (advisory or resolution alert), with a black outline. Only the red circle blinks black and white. Each one is annotated in cyan with a black border, showing the relative flight-level offset. Tap a circle or its label to open a box with the traffic report. Callsign and aircraft type share the first line, then relative altitude, distance, altitude, track, ground speed, and vertical speed with climbing, descending, or level, then the other fields in the message. A receiver traffic alert is last when present. Integrates with audible alerts. |
| **Obstacles** (under Nav) | Obstacle markers (red squares) in your vicinity. |
| **Tape** (under Nav) | Distance tape labels from ownship upward in NM. |
| **GeoJSON** | Imported user GeoJSON polygons/markers. |
| **Instruments** | Ownship instruments (GS, ALT, and the rest). The slider sets how transparent they are, the same way as the other layers. Under the slider: **Expand**, **Contract**, **Lock**/**Unlock**, **Rearrange**, **Reset Layout**, and each instrument as `Show Altitude` or `Hide Altitude`. A green title means that instrument is on the screen. A tap leaves the list open. The close (X) on this popup dismisses it. |
| **PFD** | Inset Primary Flight Display panel (artificial horizon, speed/altitude tapes, VSI, compass, CDI/VDI, AOA indicator, turn coordinator). Requires AHRS data. Downloaded Elevation tiles are drawn in 3D behind the horizon (brown ground, red within 500 ft of altitude like the map Elevation layer). Within 10 NM of a runway you are lined up with, the runway is drawn in 3D on top of that terrain (pavement, edges, displaced threshold arrows and bar, threshold stripes, 1000-ft aiming point markers, centerline dashes, runway numbers). |
| **Tracks** | Ownship breadcrumb/polyline track recording (green line). |

![Map Layers popup — adjust opacity sliders for each layer](assets/docs/screenshots/02_map_layers_popup.png)

Notes:

- Turning **Tracks** layer OFF saves a KML track file into Documents/tracks and clears active track recording.
- **PFD** requires AHRS data from GDL90-compatible devices to show attitude. Two black **OBS** knobs sit on the bottom of the PFD under the speed and altitude tapes (white rings, circular arrows). Hold the right knob to turn the selected course clockwise, or the left knob counterclockwise (the course box and CDI needle follow; the knobs turn white). The brown plane-to-destination line on the **Nav** map layer rotates with that course through a full 360° and runs from the waypoint toward an aircraft flying inbound (it does not extend past the waypoint). Double-tap either knob to return to the GPS/route course. OBS clears when the active waypoint changes.
- The **PFD** synthetic runway is picked automatically from the closest airport (or the plan's active airport waypoint): the runway end whose heading is within 45° of your track, with you inside 35° of its extended centerline, up to 10 NM out. It is positioned from GPS position and altitude and the runway's database coordinates, elevation, and displaced threshold. With live AHRS it moves with pitch, roll, and heading exactly like the horizon line; without AHRS it is drawn level along the GPS track. It is an aid, not a substitute for an approved approach.
- **PFD** terrain uses the same Elevation tiles as the map. Ground is the usual brown; terrain is red when it is within 500 ft of your altitude or higher — the same red threshold as the map Elevation layer. Sky stays blue. Download Elevation charts or the mesh is omitted and the brown ground remains. It is an aid, not a TAWS.

### 4.6 Instruments

Instruments float as a full-screen overlay on top of the map. Each instrument can be **dragged independently** to any position on the screen, and its position is remembered across app restarts (separate layouts are kept for portrait and landscape orientation). By default only the first few instruments are shown. Open `Layers` → `Instruments` to change them. You can also ask `Flight Intelligence` to add an instrument such as `VSR` (iOS/Android). The slider sets their transparency. Each instrument is a row titled with its code, such as `ALT`, with `Show Altitude` or `Hide Altitude` underneath. The title of a `Hide` row is green, because that instrument is already on the screen. A tap leaves the list open. Available instruments include:

| Instrument | Description | Tap Action |
|------|-------------|------------|
| **GS** | Ground speed (knots/mph) | — |
| **ALT** | GPS altitude (feet) | — |
| **MT** | Magnetic track (degrees). Olive while the map is track-up; normal instrument color while north-up. | Toggle Track Up On / Track Up Off |
| **PRV** | Previous waypoint identifier | Jump to previous waypoint |
| **NXT** | Next waypoint identifier | Jump to next waypoint |
| **DIS** | Distance to next waypoint (NM/mi) | — |
| **BRG** | Bearing to next waypoint (magnetic) | — |
| **GEL** | Ground elevation (requires Elevation charts) | — |
| **ETA** | Estimated time of arrival (HH:MM) | — |
| **ETE** | Estimated time en-route (HH:MM) | — |
| **VSR** | VSI required to arrive 1000ft above destination | — |
| **UPT** | Up timer (count up, green when running) | Start/stop timer |
| **DNT** | Down timer (count down from 30min, red when expired) | Start/stop timer |
| **UTC** | Current UTC time (HH:MM) | — |
| **SRC** | GPS source mode. Shows `Internal`, `External`, `Internal-A`, or `External-A` (A=Auto mode) | Tap to cycle modes: Auto, Internal, External. Green=Internal, Blue=External |
| **FLT** | Total flight time in hours | Reset timer |
| **ADSB** | ADS-B receiver status (from GDL90 heartbeat + FIS-B uplinks). Shows your own tail number when the receiver reports it; otherwise a status circle — green filled circle ● = connected with GPS, yellow filled circle ● = connected without GPS (partial), empty circle ○ = disconnected. Only the text/circle is colored; the instrument background is unchanged. Enable from `Layers` → `Instruments`. | Open the **ADS-B Status** screen |
| **RES** | App memory use (resident set size) in MB. First line is current, second line is the maximum since the app started. Enable from `Layers` → `Instruments`. | — |
| **DTL** | Distance tool. Two-finger zoom or pan on the map shows the distance between the fingers (NM/mi). Lift either finger and the readout is `---`. That gesture does not open the destination popup. | — |

Interactions:

- **Drag** any instrument to move it anywhere on the screen; its position is saved automatically.
- **`Layers` → `Instruments`**: an opacity slider, then a list with a leading icon on every row. The slider fades the instruments the same way as the other layers. **Expand**/**Contract** change the size, **Lock**/**Unlock** prevent or allow moving instruments (locked by default), **Rearrange** lines the instruments that are showing into even rows (their left-to-right order is kept), and **Reset Layout** restores the default instruments and positions. Those rows are a title only. Under those, each instrument is titled with its code, such as `ALT`, and the line under the title is `Show Altitude` or `Hide Altitude`. The title of a `Hide` row is green, because that instrument is already on the screen. Tapping a row leaves the list open. The close (X) dismisses the layers popup.
- **Tap the `ADSB` instrument** to open the **ADS-B Status** screen (back button in the app bar). It shows live receiver status (connected, GPS position valid, UTC timing OK, UAT initialized, ground stations received) and a scrolling log of the **last 50 received messages**, newest first. Use the **filter** button (funnel icon) to choose which message types appear in the log — toggle Heartbeat, Uplink, Ownship, Traffic, Basic/Long report, AHRS, Device, and more. **AHRS is off by default** because it arrives many times per second and would crowd out other messages. For FIS-B uplinks, the collapsed row also shows a short summary of the products carried (e.g. `uplink (0x07) — METAR, NEXRAD, TFR`). **Tap any message** to expand its decoded fields along with the **raw bytes** (selectable hex). Decoded detail per message type includes:
  - **Heartbeat**: GPS position valid, maintenance required, GPS battery low, UTC timing OK, UAT initialized, receiver UTC time, and uplink/traffic message counts.
  - **Traffic**: alert status, address type (ADS-B/TIS-B/surface/beacon), NIC/NACp integrity and accuracy, emergency/priority code, callsign, ICAO, position, altitude, ground speed, track/heading, vertical speed, emitter category, and airborne state.
  - **Basic/Long report**: target type, NIC, address qualifier, plus the common traffic fields above.
  - **Ownship**: ICAO, position, altitude, ground speed, track/heading with track type, vertical speed, NIC/NACp, report (updated/extrapolated), and airborne state.
  - **FIS-B uplink**: ground station position, position-valid flag, slot ID, TIS-B site ID, and each weather product carried in the frame, decoded individually:
    - **METAR/SPECI/TAF/PIREP/Winds Aloft**: the full textual report.
    - **NOTAM / NOTAM-TFR**: NOTAM text, or for TFRs the report number, polygon vertex count, altitude band (`AGL` or `MSL`), and effective/expiry times.
    - **D-ATIS / TWIP**: airport digital ATIS and terminal weather text (also stored for the airport **NOTAM** tab).
    - **NEXRAD radar** (regional or CONUS): the bin block number and whether the block carries precipitation or is empty.
    - **Icing / Turbulence / Cloud tops / Lightning**: block number, scale, altitude band (icing and turbulence), and whether the block carries data or is empty.
    - **SIGMET / AIRMET / SUA**: location, polygon vertex count, effective times, and any embedded text.
  - **Device report**: battery charge percentage and charging state.

  Each message type has its own **color**, so you can tell types apart at a glance. The same colors are used in the **filter** list (funnel icon) next to each message type, so the log and the filter selector stay in sync. When a traffic target is suppressed, the row also carries a text tag — `filtered: ownship` (its ID matched yours, so it was treated as "us") or `filtered: out of range` (outside the current S/M/L traffic distance/altitude window). This makes it easy to confirm whether a nearby aircraft (for example one received via **TIS-B**) is being received but suppressed rather than never received at all.

  Use **Pause**/**Resume** to freeze or continue the live log. Leaving the screen automatically pauses the log (it resumes when you reopen the screen).

- **Ground stations**: under the **Ground stations received** count, each currently-heard FIS-B ground station (tower) is listed, nearest first, showing its identity (**TIS-B site** number when it provides TIS-B, plus its UAT **slot**), its **distance and bearing** from your position, its latitude/longitude, and how many seconds ago it was last heard. Distance/bearing are shown only when your position is known.

- **Stratus Open ADS-B Mode**: a one-shot command via the antenna icon (top-right of the ADS-B Status screen) that broadcasts the command to put an Appareo **Stratus 3 / 3i** into Open ADS-B (standard GDL90) mode so AvareX can receive its traffic and weather. Join the Stratus Wi-Fi network first (and grant **Local Network** on iOS). Tap the icon once; a toast confirms the command was sent. Official configuration is also available in Appareo's **Stratus Horizon Pro** app.

- **Diagnostics** (expandable card under the receiver status): reception-quality counters to help debug ADS-B problems. It shows the total decoded messages and average message rate, per-type counts (Heartbeat, Ownship, Traffic, Uplink), how long ago the last heartbeat/ownship/traffic message was seen, the uplink/traffic counts reported by the latest heartbeat, how many aircraft are currently tracked, how many traffic targets were filtered (ownship-match vs out-of-range), and error counts (**CRC**, **frame**, and **parse** errors — highlighted red when non-zero). Tap **Reset** to zero the counters. Use these to tell, for example, whether traffic is simply not being received versus being received but filtered.

### 4.7 GPWS (Ground Proximity Warning System)

- Monitors terrain ahead in direction of flight
- Predicts collisions within 3-minute lookahead
- Audible "PULL UP" alerts
- Requires: 30+ knot ground speed, Elevation data downloaded

### 4.7.1 Runway awareness (crossing alert)

Announces "approaching runway" when your ground track is about to meet a runway centerline, so you get a callout before taxiing onto an active runway.

Runways come from the **closest airport** to ownship (updated with the normal area refresh).

The callout fires when all of these hold:

- Ownship flight phase is **Taxi** (not Airborne) and moving at least 3 knots.
- Within about 250 ft of the runway centerline, or already on the pavement.
- Tracking across the runway rather than along it (heading more than 25° off the runway heading).
- The projected path meets the centerline within about 15 seconds, between the two runway ends.

A takeoff or landing roll — aligned on a runway above 15 knots — suppresses the alert, so rolling through an intersecting runway stays quiet. Once the flight phase is Airborne there is no crossing callout. Each runway announces once per approach and re-arms after you are clear of it.

Alerts share the global **Audible Alerts** control (`MAP → Map Settings`) with traffic and GPWS. This is an advisory aid only, not a substitute for ATC clearances or looking outside.

### 4.8 Weather marker interactions

- **METAR tap**: Shows full METAR text with flight category icon
- **TAF tap**: Shows TAF forecast
- **PIREP tap**: Shows pilot report
- **AIRMET/SIGMET tap**: Shows advisory text. **Long-press**: toggles shape visibility on map
- **TFR tap**: Shows TFR details, including whether each altitude is `AGL` or `MSL`. Start and end times are Zulu.
- **Game TFR tap**: Shows venue name and `Game TFR (3 NM, SFC-3000' AGL when active)`
- **Cameras tap**: Opens the pictures from that camera site. Each camera shows its direction (with an arrow for the bearing), the age and UTC time of the picture, and a note if it is out of order or in maintenance. Tap a picture to open it full screen with pinch zoom. Pull down to reload.

### 4.8.1 Traffic marker interactions

- **Traffic tap**: Tap a traffic circle or its relative-altitude label. A box like the METAR box shows the traffic report as a two-column list. Callsign and aircraft type share the first line. Next come the collision fields: relative altitude, distance, altitude, track, ground speed, and vertical speed with climbing, descending, or level. After that: ICAO, address type, and NIC/NACp. Report status and airborne or on ground follow. An emergency is shown under the callsign when present. A receiver traffic alert is last when present.

### 4.9 Ruler/measurement tool

- Activate via `Measure Distance Off` in the `Map Settings` popup (the row reads `Measure Distance On` and is highlighted when active)
- Long-press map to add measurement points
- Shows distance (NM) and bearing (degrees) between points in a large label on the chart
- Multiple segments supported
- For a quick span, zoom or pan the map with two fingers. The `DTL` instrument shows the distance between the fingers until either finger lifts, then `DTL` shows `---`. Two-finger zoom or pan does not add ruler points

### 4.10 Rubber banding

- Activate via `Rubber Banding Off` in the `Map Settings` popup (the row reads `Rubber Banding On` and is highlighted when active)
- Long-press a waypoint marker or its label and drag to reposition it. The waypoint stays above your finger while you drag. Airway and procedure waypoints do not move
- While you drag, black crosses with a white outline mark nearby airports, seaplane bases, navaids, and fixes within about 10 NM of the waypoint. In track-up they turn with the map
- On release, snaps to the nearest chart place when one is close, otherwise the waypoint stays where you let go, and the route is rebuilt
- Must be explicitly enabled to prevent accidental edits

---

## 5) Destination Popup (Map Long-Press or Find Icon)

### 5.1 How to access

- Long press on map (when ruler mode is off), or
- Tap the left icon on a FIND list item

### 5.2 Top action buttons

- **→D**: set Direct-To destination, center map there, return to map
- **+Plan**: insert destination into current plan at the current waypoint position
- **↓Plan**: append destination to the end of the plan
- **Plates** (airport only): jump to the `PLATE` tab for that airport, even when it is not the active waypoint
- **CSUP** (airport only, right after `Plates`): jump to the `CSUP` tab for that airport

### 5.3 Information pages (shown when data exists)

Possible tabs:

- **Main**: destination summary (airport info, runway diagram, or VOR/navaid info with nearby VORs). Each runway end is a circle (green is best for the current wind). Right traffic shows `RP` under the runway number; left traffic has no pattern mark. For a fix, navaid, or GPS point, the name and type (such as `YREPPOINT, GPS`) has **Hold** beside it. That opens a dialog for a holding pattern at this fix: inbound course, **Right** (standard) or **Left** turns, and a straight-leg length of **1.5**, **2**, **3**, or **4 NM** (default 4). **Draw on Map** draws a standard-rate racetrack; the turns use your ground speed (90 kt if you are slower than 60). Arrows on the two turns show the direction of flight. An orange dot on the fix is the entry point. Parallel and teardrop draw that entry from the fix, with arrows along it for the direction of travel. **Clear hold** removes it. One hold at a time. The steps are in UC-30.
- **AD**: airport diagram/runway depiction (interactive viewer with zoom)
- **METAR**: METAR + TAF text. Each card starts with the same received line as the map toast, such as `*Internet received 12-27 16:19Z*`, then the report. The flight category indicator is at the top right of each card
- **NOTAM**: fetched NOTAM list from the FAA production NOTAM service (downloaded async). On iOS/Android, each NOTAM has a **Plain English** button on the left. Press it to open `Flight Intelligence` with only that NOTAM, asking for a plain-English translation (Pro).
- **SUA**: special-use airspace data for the area
- **Wind**: nearest winds-aloft station data at multiple altitudes. When those winds are saved, the nearest METAR is used to correct the winds-aloft level nearest the elevation of the nearest airport to that METAR. At a METAR near sea level, such as KBOS, that corrects the surface winds-aloft level.
- **3D**: Class B, C, and D shelves, plus restricted, warning, prohibited, and MOA areas, within 25 NM of this place, from the Vector Map database. Drag to rotate, pinch to zoom, and drag with two fingers to pan. Class colors match the Vector Map (B blue, C magenta, D light blue). Restricted areas are red, warning areas are brown, prohibited areas are purple, and MOAs are olive. Each shelf is labeled with its altitude range, for example `25-43`. An airport with surface airspace is named on the ground, such as `KMHT`. Each airport inside 25 NM is also drawn as its runway diagram on the ground at the field. The pavement follows the runway ends. A field with one runway and no ends uses that runway's length and heading. Pavement matches the AD tab, with the runway numbers at the ends. Areas without an airport, such as `R-4101A SF-25`, keep the name on the shelf. Altitudes are hundreds of feet MSL (`25-43` is 2500–4300; `05` is 500; `SF` is the surface; `UNL` is unlimited). Anything above 10,000 ft is cut there so a tall area does not cover the airport. The cut is an open dashed top with a fading outline and upward marks, and the label still shows the real ceiling (`R-5203 SF-500`). Obstacles from the main database are red lines from the ground to the obstacle top. A yellow line marks the long-press point. Downloaded Elevation tiles are drawn as terrain, brown and red within 500 ft of altitude. A shelf floor that is below that terrain, including surface Class D, is drawn from the ground up so the volume does not continue under the surface. The ownship is a larger white dot with a black ring that pulses once a second, so it is not a traffic dot, and it moves with the aircraft while it is inside this 25 NM area. A red-to-white arrow on the dot points along the track and lines up with the north crosshair. With a live attitude heading, the arrow follows that heading. The label beside the dot shows the magnetic direction and heading, such as `E 090°`. The active plan is drawn at each leg's altitude: cyan for the part already flown, purple for the current leg, and grey ahead, matching the map. The line leaves a departure airport at field elevation and arrives at a destination airport at field elevation. The glide ring is a white circle with an orange halo on the surface, and an orange cone from the aircraft down to that circle. When the `TFR` layer is on, areas in effect are red volumes and later ones are brown. A TFR whose floor is above the picture is a dashed outline at the top of the scale with arrows pointing up. When `Game TFR` is on, each venue is an orange cylinder 3 NM across, from the surface to 3000 ft above the ground. Chips along the bottom show or hide Class `B`, `C`, and `D`, `SUA` (restricted, warning, prohibited, and MOA), terrain, `TFR`, `Game TFR`, the plan, and obstacles. **Reset** restores the view. If Vector Map is not downloaded, the page says so.
- **3DW**: the same 3D box as 3D Weather, for weather instead of airspace, centered on this place, with the yellow long-press mark. It shows the terrain, the runway diagrams, the aircraft with the same track arrow and heading label as `3D`, and the winds aloft. Use the build buttons for 3D radar, lightning, icing, and turbulence. See Section 9.8.1.
- **ST**: sounding chart/image for the area (Skew-T diagram)
- **Business**: for airports, lists the crowd-sourced businesses/FBOs for that airport inline (free; sign-in required) with details and reviews shown in place — see Section 11.7. When none are listed, the tab shows `No businesses listed` for that airport, using the same empty-message layout as `No plates available`.

If nearby alternatives exist, a horizontal "Nearby" selector appears.

---

## 6) PLATE Tab

### 6.1 How to access

- Bottom tab **PLATE**, or
- From destination popup using **Plates**, or
- Ask `Flight Intelligence` to show plates for an airport (iOS/Android)

![PLATE tab at KBVY — airport diagram on screen, plate selector and Plate Settings bottom-left, airport selector bottom-right](assets/docs/screenshots/31_plate_tab.png)

### 6.2 What it does

- Displays downloaded plates/diagrams (CSUP is on the `CSUP` tab, see 6.8)
- If no airport is selected, shows `No plates available`. If an airport is selected but has no downloaded plates, shows the same message and leaves the plate controls in place. A downloaded `APS-AERIAL VIEW` counts as a plate
- Draws ownship and heading on georeferenced plates
- Can overlay a selected business marker on airport diagrams (from the crowd-sourced Airport Businesses directory; iOS/Android/Windows/macOS, sign-in required)
- Supports zoom/pan via InteractiveViewer (up to 8x)

### 6.3 Controls

- **Airport selector** (bottom-right): choose airport from recent airports list
- **Plate selector** (bottom-left, always shown): choose plate within airport (color-coded by type). Always contains an `APS-AERIAL VIEW` entry — once downloaded it loads the georeferenced Google Maps satellite picture like any other plate; until then it appears as an `APS-AERIAL VIEW (Get)` placeholder that downloads the image when selected. When downloaded, a trash icon on that entry **deletes** the stored picture immediately; you can download it again later. The picture is stored in the airport's plates folder as `APS-AERIAL VIEW.png` with ownship drawn on it
- **Procedure menu** (plus icon near bottom-right):
  - Tap a procedure to show its profile, draw the CIFP route on georeferenced plates (progress-colored), and add its waypoint sequence to the plan
- **Plate Settings popup** (gear icon, immediately right of the plate selector): opens the `Plate Settings` list on the left. Active settings are highlighted. Tap the close (X) icon or outside the popup to dismiss it.
  - **Instruments On / Instruments Off**: each label shows whether the floating instrument overlay on `PLATE` is shown. Tap to toggle.
  - **Auto switch to airport diagram on landing On / Auto switch to airport diagram on landing Off**: shown on every plate. Each label shows the current landing setting. On shows the nearest airport diagram after landing. Off leaves the current plate in place. Tap to switch.
  - **Auto switch to destination On / Auto switch to destination Off**: shown on every plate. Each label shows the current switch setting. On follows the active waypoint when that waypoint changes to a different airport, including while you are on another tab. The plate becomes that airport's diagram when one is downloaded, otherwise its first plate. A plate already open for that same airport stays. Off leaves whatever plate is showing. Opening `Plates` for a long-pressed airport still shows that airport. Tap to switch.
- **Night charts**: plates follow the `Night Charts` setting in `MAP → Map Settings`. Only the plate picture is shown in inverted red shades; ownship, route, and terrain overlays keep their colors.
- **Profile close (X)** closes procedure profile card and clears the route overlay
- **IAF chips** (black with white text, above profile when multiple transitions exist): switch IAF without re-adding to the plan

### 6.3a Procedure route on plate

When you select a procedure from the plate procedure menu (`+` / road icon):

- The vertical profile card appears
- On **georeferenced** plates, the CIFP route is drawn with colors counted back from the final fix (same on the vertical profile):
  - **Green** — final leg
  - **Yellow** — 1 before final
  - **Brown** — 2 before final
  - **Blue** — 3 before final
  - **Red** — 4 before final
  - **Orange** — 5+ before final
- Fix names are not drawn on the plate (keeps chart symbology clear)
- When the chart has multiple IAFs, **black chips** (white text) above the profile switch transitions (without re-adding to the plan)
- Closing the profile (X), or changing airport, removes the overlay
- Non-georeferenced plates show the profile only (no route overlay)

Route geometry follows the CIFP fix sequence in the databases (great-circle chords between fixes). Path-terminator arcs/holds are not drawn until those ARINC fields ship in a future DatabasesX cycle.

### 6.4 Plate type color coding

| Color | Plate Type |
|-------|------------|
| Green | Airport Diagram (APD) |
| Pink | Departure Procedure (DP) |
| Purple | Instrument Approach (IAP) |
| Cyan | STAR |
| Brown | Minimums (MIN) |
| Red | Hot Spots (HOT), Land and Hold Short (LAH) |
| Teal | Satellite View (`APS-AERIAL VIEW`) |

### 6.5 Terrain caution overlay on plates

When map **Elevation** layer has opacity > 0, plate rendering can include colored terrain risk cells:

- **Yellow**: terrain within 500-1000 ft below aircraft
- **Red**: terrain within 500 ft or above aircraft

### 6.6 Business selector

On airport diagrams, when businesses with a known location exist for the airport, a right-side selector (business icon) lets you:
- Select a business from the crowd-sourced Airport Businesses directory
- See its location marked on the airport diagram, with its name labeled next to the marker

The businesses come from the shared Firestore directory (see Section 11.7), so this selector appears only on iOS/Android/Windows/macOS and when you are signed in.

### 6.7 Automatic plate changes

Two controls in `PLATE → Plate Settings` can change which airport is shown. Anything else leaves the current plate alone.

- **Auto switch to airport diagram on landing On**: after landing, switch to the nearest airport diagram when that airport has one.
- **Auto switch to destination On**: when the active waypoint changes to a different airport, switch to that airport. This runs on the `PLATE` tab and while another tab is showing. A fix, navaid, airway, or a plate already open for that same airport does not change. `Plates` on a long-pressed airport still opens that airport.

Turning a control off stops only that automatic change. The airport selector, plate selector, and long-press `Plates` button still work.

### 6.8 CSUP tab

Bottom tab **CSUP** (right of `PLATE`) shows the Chart Supplement for the airport the `PLATE` tab is showing. CSUP pages are no longer in the `PLATE` plate selector. You can also ask `Flight Intelligence` to show CSUP for an airport (iOS/Android).

![CSUP tab at KBVY — airport name at the top of the text page, then frequencies, runways, and remarks; page selector bottom-left, airport selector bottom-right](assets/docs/screenshots/34_csup_tab.png)

- Same layout as `PLATE`: zoom/pan picture, `Center` button, airport selector (bottom-right), page selector (bottom-left).
- **Airport selector**: changing the airport here also changes it on `PLATE`, and the other way around.
- **Page selector**: the first item, **CSUP**, shows the airport text page. The airport name is at the top, then the same frequencies, runways, and remarks as the `Main` tab of a long press on the map. The other items are the airport's CSUP pages. The `CSUP` text page opens whenever the airport changes. If you pick a CSUP image, it stays on screen (also when you leave the tab and come back) until you change the airport. The last items in the list are the regional Chart Supplement books you have downloaded, such as `Northeast PDF`. Tap one to open it in the PDF viewer; closing it returns to the page you were on. These items are not shown on Linux.
- The `CSUP` tab has no title bar and never shows the instrument bar, whatever `Instruments On` / `Instruments Off` in `PLATE → Plate Settings` is set to.
- `Night Charts` also shows the CSUP picture in inverted red shades.

---

## 7) PLAN Tab

### 7.1 How to access

Tap bottom tab **PLAN**.

![PLAN tab — empty state with Dist, Crs, Time, Alt totals and the floating analytics button](assets/docs/screenshots/19_plan_tab_empty.png)

After waypoints are added (e.g. `KBOS BOS CMK KHPN`), each row shows distance, course, time, and altitude:

![PLAN tab populated with a route — Dist, Crs, Time, Alt columns, ACTIVE leg highlighted in purple, floating analytics button at the bottom right](assets/docs/screenshots/22_plan_with_route.png)

### 7.2 Main plan editor

- Reorderable waypoint list (long-press and drag to reorder)
- Edit button on the right of each waypoint: opens a dialog with the waypoint name at the top, a close cross at the top right, then a divider, then two columns. The left column shows **Change altitude**, then **Delete this waypoint**, **Insert a new waypoint**, and **Insert a new waypoint**. The right column shows the altitude field, a red **Delete** button, **Before** with a plus icon, then **After** with a plus icon. The dialog opens without focusing the altitude field. Tap the altitude field to clear it. Type a new altitude and tap Done on the keyboard to keep it. The dialog stays open. If the field is empty, Done leaves the current altitude unchanged. Tap **Delete** to remove that waypoint. **Before** opens `FIND` and the next selection is inserted before that waypoint. **After** opens `FIND` and the next selection is inserted after that waypoint. The close cross leaves the row unchanged. For a fix inside an airway or procedure, the **Delete**, **Before**, and **After** controls are grayed out
- Tap row to set current waypoint. The current waypoint name is purple and shows an **ACTIVE** badge
- When this device is a **Slave** in `Link`, the plan and the active waypoint follow the master. Edits made on the slave are replaced by the master's next update.
- **Insert waypoint**: tap the edit button on a waypoint row, then **Before** or **After**. That opens `FIND`; the next selection is inserted before or after that waypoint, even when a different waypoint is ACTIVE
- Long press (grab) a waypoint to move it up and down
- Header row shows plan-wide calculated totals (Distance, Course, Time). Column labels are **Dist**, **Crs**, **Time**, **Alt**, and those columns line up with the waypoint rows. Ground speed and fuel stay on the Navigation Log. The active waypoint's row, including the first one, is measured from your GPS position, and the totals add the legs from that waypoint to the end.
- Each waypoint row shows **Alt** (feet): the altitude at that waypoint. It starts at the plan default (3000 ft). The first waypoint, when it is an airport, uses that airport's field elevation. Moving an airport into the first row sets Alt back to field elevation. The last waypoint, when it is an airport, also uses that airport's field elevation. After the altitude icon runs, Alt is the altitude the airplane has reached there while it is still climbing. Once it levels at a cruise altitude, Alt stays on that altitude, and the arrival descent does not replace it with an in-between number. Climb and descent follow best climb speed and rate, so a one-mile leg stays near the altitude it started at and the climb continues on the next leg. The path still descends to the runway at the last airport. Tap the edit button on the right of the row to open a dialog prefilled with that altitude. Tap the altitude field to clear it, type a new altitude, and tap Done on the keyboard to aim that leg at it (ground speed, time, and fuel update). The dialog stays open. The row shows the altitude reached there. Legs after that one keep the altitudes already chosen. If the altitude field is empty, Done leaves the current altitude unchanged. The waypoint name is at the top of the dialog, with a divider under it. **Change altitude** is the first action, with the altitude field on the right. Under it, **Delete this waypoint** is on the left and a red **Delete** button is on the right. Tap **Delete** to remove the waypoint. The next two rows say **Insert a new waypoint** on the left, with **Before** and **After** on the right. Those open `FIND` and insert the next selection before or after that waypoint. The close cross at the top right closes the dialog. Fixes inside an airway or procedure each have their own **Alt** and edit button. Changing the altitude on the airway or procedure itself sets that altitude on every nested fix. A nested fix can still be changed on its own. On those nested fixes, the **Delete**, **Before**, and **After** controls are grayed out.
- **Delete entire plan** (trash icon in the heading, above the edit-button column): confirms, then removes all waypoints from the active plan (hidden when the plan is empty)
- Airways and procedures show as expandable items with nested waypoints. Tap the airway or procedure row to show or hide those nested waypoints. An expanded airway or procedure has a vertical line on the left of those nested waypoints. The current nested fix name is purple. If a Victor airway or procedure does not fit the plan, its name turns red. Changing the altitude on the airway or procedure sets that altitude on every nested fix

The **tab row** at the bottom switches what the PLAN tab shows; the active tab is highlighted. Opening PLAN reads cruise speed and fuel flow once from the selected aircraft. That aircraft is the **Performance** screen app-bar **dropdown** (latest selection). Cruise is interpolated at the plan default altitude using the **saved cruise power %** from the Performance **Cruise** tab (ISA deviation 0; custom *My Aircraft* cruise table when that tail is selected, otherwise built-in POH when a template is selected). If no power has been saved yet, **65%** is used. If you have never opened Performance, aircraft selection falls back to the map aircraft setting when set.

On the **Plan** tab, a floating **analytics** button sits at the bottom right, above the tab row. It opens the full-screen Navigation Log. The waypoint list has extra space at the bottom so the last row can scroll above that button.

The tab row:

- **Plan** (first tab): the waypoint list / plan editor (default)
- **Load & Save**, **Create**, **Brief & File**, **Manage**, **Transfer**: each shows the matching action sub-page inline; tap **Plan** to return to the waypoint list

### 7.3 Navigation Log dialog

Open from the PLAN tab by tapping the floating **analytics** button (graph, tooltip *"Navigation log and terrain"*) at the bottom right, above the tab row.

![Navigation Log full-screen dialog — per-leg grid on top, Wind Forecast and the altitude icon under the table, Winds & Terrain En Route diagram on the bottom; back/save/copy icons in the app bar](assets/docs/screenshots/23_plan_navlog.png)

Includes:

- **Wind Forecast** label, then the forecast selector and **altitude icon**, under the per-leg table and above the altitude profile. The selector is 06H / 12H / 24H for the winds aloft forecast period. The altitude icon (tooltip *"Calculate altitudes"*) chooses cruise altitudes for the shortest time from winds aloft and the selected aircraft, at the saved cruise power % and standard-day (ISA deviation 0). The route starts at the departure field elevation and ends with a descent to the arrival field elevation. A climb is the fastest altitude for the rest of the route, at least 1,000 ft above the highest terrain in the next 50 miles, and then it waits 50 miles. A descent can begin 20 miles after the airplane is at that altitude, when the lower altitude is faster over those miles. Climb and descent use **Best Climb Speed** and **Best Climb Rate** from the aircraft. When those fields are empty, the selected built-in aircraft supplies its handbook climb speed and rate. If they are still empty, climb uses three quarters of cruise speed and a rate that slows from about 700 ft/min near the surface to about 100 ft/min at the top of the cruise table. Time and fuel on each leg use climb speed while the altitude is changing and cruise speed while level. Alt at each waypoint is the altitude reached there while the airplane is still climbing, so a short leg stays low while the climb continues. After the airplane levels off, Alt stays on that cruise altitude through the arrival descent. That altitude is a multiple of 500 ft: an odd thousand when the course from the first waypoint to the last is east, and an even thousand when that course is west. Terrain is read every mile, the same spacing as the plan chart. The cruise altitude and the wind used for ground speed stay at least 1,000 ft above the terrain. The altitude line climbs to that clearance at best climb rate, so the first miles of a departure are only as high as that rate allows. The path still meets the runway at the departure and arrival airports. A waypoint **Alt** you type yourself changes that leg to that altitude, using the cruise speed and fuel flow read when PLAN opened. Legs after it keep the altitudes the icon chose. A toast says: Calculated altitudes for shortest flight time based on winds aloft and performance of the aircraft name. If winds aloft are not available, it still picks the fastest altitudes.
- **Per-leg log grid** with columns: FM (from), TO (to), AL (altitude), TC (true course), VR (variation), MC (magnetic course), WD (wind direction@speed), CA (wind correction angle), MH (magnetic heading), DT (distance), GS (ground speed), TM (time), FC (fuel consumption). AL is the altitude at the waypoint you are flying to. On a short leg that is only as high as the climb has reached, and the cyan line keeps climbing after that waypoint. After the airplane levels off, AL stays on that cruise altitude, and the line still descends to the runway. The last row stays on the cruise altitude its leg leaves. The grid starts at the first plan waypoint and ends at the last. Each leg is the planned segment between those waypoints. The bottom row of the grid totals DT/TM/FC for the whole plan. When the plan has no waypoints, the grid shows `No route created` with `Add waypoints to see navigation log`, and the altitude profile shows `No route for winds aloft`. Both use the same empty-message layout as `No plates available`.
  - Grid is zoomable/pannable; **double-tap** to reset zoom
- **Winds & Terrain En Route diagram**: combined visualization showing wind components and terrain profile from the first plan waypoint to the last:
  - **Wind heat map**: color-coded cells at altitudes 0-18000 ft along the planned route (green = tailwind, red = headwind, darker = lighter winds, brighter = stronger winds up to 50 kt scale). The last forecast stays on the chart while a newer one downloads
  - **Plan altitude line**: cyan line of the altitude flown. After the altitude icon runs, it climbs and descends at best climb speed and rate, levels off at the altitude that is fastest for the rest of the route, and can step down after 20 miles. A short leg rises only as far as that rate allows, and the climb continues after that waypoint. It ends at the arrival field elevation in one steady descent when the wind changes along the way. Saving a new altitude from the waypoint edit dialog moves that leg to the altitude you entered. The line after that leg stays on the altitudes already chosen and still ends at the arrival field elevation
  - **Terrain profile overlay**: terrain elevation curve. Green where terrain is below that leg's altitude, red where it is at or above it
  - **Waypoint markers**: cyan tick marks at the bottom showing waypoint positions along the planned route, from the first waypoint to the last
  - **Interactive tap**: tap anywhere on the diagram to display a tooltip with:
    - Nearest waypoint (if within 5% of route position)
    - Altitude at tap position (snaps to altitude bands: 0, 3000, 6000, 9000, 12000, 18000 ft)
    - Terrain elevation at that point
    - Course direction
    - Wind direction and speed
    - Tailwind/headwind component in knots
- **Copy plan to clipboard** button (app bar)

### 7.4 Plan actions (inline sub-pages)

The action sub-pages are shown inline in the PLAN tab by tapping one of the tab buttons at the bottom. The first tab, **Plan**, is the waypoint list / editor; the remaining tabs are **Load & Save**, **Create**, **Brief & File**, **Manage**, and **Transfer**. The tapped button is highlighted while its sub-page is displayed; tap **Plan** (or complete an action such as loading/creating a plan) to return to the waypoint list.

![Plan Actions — Load & Save tab is the default landing](assets/docs/screenshots/24_plan_actions_load_save.png)

#### A) Load & Save
- Save current plan by name
- Load saved plan
- Load reversed (loads plan in reverse order)
- Delete saved plan
- Tap any plan to load immediately
- When no plans are saved, the list shows `No saved plans` with `Save your current plan above`, using the same empty-message layout as `No plates available`

#### B) Create
- **Create As Entered**: parse typed route string (space-separated waypoints/airways, e.g., `KBOS V123 KHPN`)
- **Create IFR Route**: build a plan between two airports (enter `DEPART DEST`) using the built-in offline route generator, which produces a waypoint route over all airways — joining near the departure, following the airway network, and leaving near the destination
- **Create IFR LA Route**: same as above but restricted to low altitude airways
- **Show IFR ATC Routes**: show recent ATC routes between departure/destination from 1800wxbrief with last departure times. When none are found, the list shows `No routes found`, using the same empty-message layout as `No plates available`
- Flight Intelligence can run the same Create actions when you ask it to make a plan. The first change asks once: `Flight Intelligence will need permission to modify AvareX's internal data.` Tap **Allow** or **Deny**. After **Allow**, a created or loaded plan becomes the active plan on `MAP` and `PLAN`. You can also ask it to load or save a plan.

![Plan Actions → Create — type a route string and use one of the create buttons](assets/docs/screenshots/25_plan_actions_create.png)

#### C) Brief & File (FAA)

![Plan Actions → Brief & File — Register form for a 1800wxbrief.com email until that email is saved](assets/docs/screenshots/26_plan_actions_brief_file.png)

- Detailed ICAO form fields:
  - Aircraft ID, Type, Flight Rule (VFR/IFR), Flight Type, Number of Aircraft
  - Wake Turbulence (LIGHT/MEDIUM/HEAVY)
  - Aircraft Equipment, Surveillance Equipment
  - Departure, Departure Date/Time Zulu
  - Cruising Speed, Altitude, Route
  - Destination, Total Elapsed Time
  - Alternate Airports (1 & 2)
  - Fuel Endurance, People On Board
  - Aircraft Color, Remarks
  - Pilot in Command, Pilot Information
- Quick-fill buttons from current plan and stored aircraft
- Buttons:
  - **Get Email Brief**: sends briefing request to 1800wxbrief (50nm corridor)
  - **Send to FAA**: files flight plan via LMFS API
- Status indicator (check mark=success, info icon with tooltip=error)

Until a 1800wxbrief.com email is saved, this page is a **Register** form. Use the same email you use at 1800wxbrief.com. After you register, that email stays at the top of the page with **Unregister**, and the ICAO form is shown below it.

#### D) Manage (FAA)
- Retrieve filed plans
- When none are on file, the list shows `No flight plans on file` with `File a plan in Brief & File`, using the same empty-message layout as `No plates available`
- State-aware actions with color coding:
  - **PROPOSED** (blue): **Cancel** or **Depart** (activate with chosen time - opens time picker with sunrise/sunset)
  - **ACTIVE** (green): **Close**
  - **CLOSED** (grey): view only

![Plan Actions → Manage — asks you to register a 1800wxbrief.com email under Brief & File before filed plans appear](assets/docs/screenshots/27_plan_actions_manage.png)

#### E) Transfer

The `Transfer` sub-page exchanges flight plans with a panel-mounted **Avidyne IFD440/540/550** over Wi-Fi, in both directions.

- Connect your device to the **same Wi-Fi network** as the IFD (use the IFD's Maintenance-mode network page to configure it).
- AvareX automatically searches for IFDs; tap the **search icon** (top-right of the Avidyne section) to re-broadcast discovery. Discovered units appear in a list showing their IP address and software version. Each has two buttons:
  - **Send** — uploads the active AvareX plan to the IFD as a stored route. Requires a route with at least 2 waypoints, and the IFD must have flight-plan input enabled (the list notes when it is not). The uploaded route reproduces the AvareX waypoints on the IFD ("stick route"); review and activate it on the IFD.
  - **Get** — downloads the IFD's flight plan and loads it into the active AvareX plan (replacing the current one). Each downloaded waypoint is matched to the AvareX database by identifier (closest to the IFD's coordinate); waypoints that cannot be matched are added as GPS coordinate points. Airway/procedure legs are reproduced as their coordinate waypoints.
- Below the device list, a scrolling **Messages** log shows the last 50 WiFiCrChannel packets exchanged with the IFD during Send/Get — **TX** (AvareX → IFD) and **RX** (IFD → AvareX), newest first. Tap a row to expand the **raw bytes** as selectable hex. Use **Pause** / **Resume** to freeze the log, and **Clear** to empty it.
- **iOS only**: the **Local Network** permission must be granted for discovery and transfer to work.

**Avidyne ADS-B (Capstone):** While AvareX is running on the same Wi-Fi network as an IFD equipped with an ADS-B receiver, it also receives the IFD's **Capstone** ADS-B stream automatically. Capstone is GDL90-format data, so traffic, ADS-B weather (NEXRAD/METAR/TAF/D-ATIS/TWIP/icing/turbulence/cloud tops/lightning/AIRMET/SIGMET via FIS-B), and receiver status appear the same way as with any other GDL90 device — no separate setup is needed beyond being on the IFD's network (and, on iOS, the **Local Network** permission).

### 7.5 Route building details

**Waypoint types supported:**

| Type | Description |
|------|-------------|
| GPS | User-entered lat/lon coordinates |
| Airport | Airport from database |
| Navaid | VOR/NDB |
| Fix | Named fixes/intersections |
| Airway | Victor (V) and Jet (J) routes |
| Procedure | SID/STAR/Approach (format: `AIRPORT.PROCEDURE.TRANSITION`) |

A bearing-and-distance point is one word in the `Route` field: an airport, navaid, or fix, then a 3-digit magnetic bearing, then a 3-digit distance. `BOS270015` is bearing 270 and distance 015 from `BOS`. Distance uses the unit in `MAP` → `Map Settings`. Details are in Section 8.4 and UC-18c. A street address is typed on `FIND`, not in this field, because `Create` splits the route on spaces.

**Airway processing:**
- Automatically finds entry and exit points when airway is between two waypoints
- If the airway does not fit those neighboring waypoints, the airway name on `PLAN` turns red
- Max segment length: 500nm (separates AK/HI from lower 48)
- Populates actual fix names asynchronously

### 7.6 Automatic waypoint passage

When within 2nm of a waypoint and moving away from it, the plan automatically advances to the next waypoint.

### 7.7 Automatic plan resume after restart or crash

The active plan and the waypoint you are currently flying to are saved automatically as they change. If the app is closed or crashes, the next launch **reloads the same plan and resumes on the waypoint** (and airway/procedure leg) you were on. No action is required; there is no button to press. Clearing the plan clears the saved copy as well.

---

## 8) FIND Tab

### 8.1 How to access

Tap bottom tab **FIND**.

![FIND tab — Recent button selected, with footer filter buttons (Recent/Nearest/Nearest 2K/Nearest 4K)](assets/docs/screenshots/28_find_tab_recent.png)

### 8.2 What it does

- Search destinations by text (airports, navaids, fixes, procedures, GPS coordinates, a street address, or a bearing and distance). The codes are in Section 8.4.
- Browse:
  - Recent (previously viewed destinations)
  - Nearest (nearest airports)
  - Nearest 2K (runway >= 2000 ft)
  - Nearest 4K (runway >= 4000 ft)

![Nearest filter — airports nearest to your position, with type on the left and distance with bearing on the right](assets/docs/screenshots/29_find_tab_nearest.png)

Type into the **Search** box to find airports, navaids, fixes, or procedures by identifier:

![Search results for `KBOS` showing airport plus matching procedures](assets/docs/screenshots/30_find_tab_search_kbos.png)

### 8.3 Row actions

- Tap row: **Direct-To** the destination (same as the `→D` button on the destination popup) — sets it as your active target, shows it on the map, and switches to MAP
- When Find was opened from **Before** or **After** in a waypoint edit dialog, tapping a row **inserts** it into the plan instead and returns to `PLAN`
- Tap left icon (the airport or place icon): opens destination popup/details
- Each of these actions shows a toast with an icon, such as `KBVY inserted in the plan`, `KBVY appended to the plan`, or `Destination set to KBVY`
- The type line shows the type on the left and distance with bearing on the right, such as `AIRPORT` and `2 NM 80°`. Distance is `NM` or `miles` from `MAP` → `Map Settings`
- Long-press a list item: moves the map viewport to that place and opens `MAP`
- Swipe right-to-left to delete recent entry
- For a `GPS` row, tap the pencil icon to change the name shown beside the coordinate

### 8.4 Address, GPS coordinate, and bearing/distance

The `Search` box takes three exact codes in addition to an identifier. The row that comes back is a `GPS` point: the bold text is the coordinate, and the address or code is the name beside it. Tap the row for Direct-To. Long-press the row to move the map viewport to that point and open `MAP`. Tap the left icon for the destination popup, then `+Plan` or `↓Plan` to put it in the plan. If `FIND` was opened from **Before** or **After**, tapping the row inserts it and returns to `PLAN`.

**Street address** (internet required):

Wrap the whole address in `!` on both ends. Spaces and commas stay inside the marks.

`!123 Main Street, Beverly, MA!`

**GPS coordinate:**

Degrees, minutes, and seconds. Latitude degrees are padded to 3 digits.

`0422134N,0710012W`

That is 42°22'13"N, 071°00'12"W. The text is 3 degree digits, 2 minute digits, 2 second digits, `N` or `S`, a comma, then the same for longitude with `E` or `W`.

**Bearing and distance:**

An airport, navaid, or fix of 2 to 4 characters, then a 3-digit magnetic bearing, then a 3-digit distance. No spaces. Use leading zeros.

`BOS270015`

That point is magnetic bearing 270 and distance 015 from `BOS`. Distance uses the unit in `MAP` → `Map Settings`: nautical miles when that row says `Nautical Miles / Knots`, statute miles when it says `Statute Miles / MPH`. The place must be in the database. A VOT is not used.

The same word works in a route. On `PLAN` → `Create`, type `KBED BOS270015 KBVY` and tap `Create As Entered`.

---

## 9) Drawer Features

### 9.1 Download

Open: **Menu → Download**

![Download screen — Status summary at top, categories (Databases, Sectional, TAC, IFR Low, IFR High…), bottom toggles for cycle and server](assets/docs/screenshots/05_download_screen.png)

Purpose:

- Install/update/delete downloadable data sets by chart category and region
- Monitor progress with per-item progress ring and stop button
- Each download is checked for size and damage before it replaces the old copy. If a download stops early, is cancelled, or is damaged, the old data stays in place and the item is left as not installed so it can be tried again. The warning drawer shows the reason a download failed.
- A redownload closes the databases the map has open, then replaces them. `Vector Map` and `3D` wait until that replace finishes.

**Status Summary Card:**
- Shows counts of Current, Expired, To Download, and To Delete items

**State Indicators:**
- Green = Current (up-to-date)
- Orange = Expired (needs update)
- Gray = Absent (not downloaded)

Controls:

- Tap chart item to queue for download/update/delete
- **Download** button processes all queued items
- **Update** button automatically updates all expired charts
- Toggle **This Cycle / Next Cycle**
- Toggle **Main Server / Backup Server**
- Info map icon shows regional coverage image

Tap a category (e.g. **Sectional**) to expand and see regional charts that can be selected individually:

![Sectional category expanded — pick one or more regions, then press Download](assets/docs/screenshots/06_download_sectional_expanded.png)

Major download categories include:

- **Databases**: DatabasesX (required for core nav data; the `MAP` tab downloads it when it is missing, then the local region's Sectional, Plates, CSUP, and Elevation)
- **VFR Charts**: Sectional, TAC, Flyway, Helicopter
- **IFR Charts**: IFR Low, IFR High, IFR Area
- **Procedures**: Plates, CSUP
- **Terrain**: Elevation

Regional coverage (9 regions): Northeast, North Central, Northwest, Southeast, South Central, Southwest, East Central, Alaska, Pacific

### 9.2 Documents

Open: **Menu → Documents**

![Documents screen — header with Import (download icon) and folder controls; list of weather products and user files](assets/docs/screenshots/07_documents_screen.png)

Includes:

- Built-in weather/prog chart products (fetched from aviationweather.gov):
  - WPC Surface Analysis & Prognostic charts (6/12/18/24/30/36/48/60/72HR)
  - SigWx Low Level & Mid Level charts (00/06/12/18HR)
  - Radar & SIGMETs
  - AIRMET Tango (turbulence), Sierra (mountains/IFR), Zulu (icing) - 00/03/06/09/12HR
  - Surface Forecast charts (03-18HR)
  - Clouds Forecast charts (03-18HR)
  - Winds/Temperature at altitudes 5000-30000ft (06/12HR)
- User documents (imported or generated)
- This version's user manual, after `Help` has downloaded it (`User Manual`, named with the version). A copy from an older install is removed then
- User database file (`user.db`) entry, shown with a cover picture
- Subfolders for organization. `notes/`, `tracks/`, and the FAA folders show a cover picture. A PDF shows its first page.
  - `tracks/` — saved flight tracks (KML files)
  - `notes/` — saved notes screenshots
  - `AIM/`, `CFR14/` (14 CFR), `Handbooks/`, `ACS/`, and `AC/` — FAA documents from Download. Specialty handbooks are stored in `Handbooks/`.

**Folder management:**

- **Create folder**: tap folder icon in app bar to create a new subfolder
- **Delete folder**: use delete icon below folder to remove folder and contents
- **Move files**: use move icon on user files to relocate to a folder or back to root
- **Export folder**: use share icon below folder to export all folder contents (not Linux)
- **Navigate**: tap folder to enter, use back arrow to go up

**Filter dropdown:** Filter by document category (All Documents, User Docs, WPC, SigWx, etc.)

Import button supports:

- `.txt` — text files
- `.adsb` — ADS-B capture logs (daily files written by external ADS-B/GDL90 receivers)
- `.geojson` — GeoJSON geographic data
- `.kml` — KML track files
- `.pdf` (except Linux)
- `user.db` — user database backup

Document behavior:

- Text: in-app text reader
- PDF: in-app PDF viewer (if supported)
- GeoJSON: parsed into map shapes (visible when GeoJSON layer is on). Flight Intelligence can create a `.geojson` file in Documents after you allow modifications. Tap that file to load it.
- KML: opens Track Viewer with 2D map, altitude profile, and 3D terrain view
- Images: zoomable preview
- Internet pictures (WPC, SigWx, and others): tap one to open it full screen. Swipe left or right (or use the left and right arrow keys on a computer) to slide to the previous or next picture in the current filter; the app bar shows `n / total`. Pinch to zoom. While a picture is zoomed in, dragging pans it; zoom back out to swipe again.
- Share button available where supported (not Linux)
- Swipe delete for user files (preserves User Data entry)

#### Track Viewer (KML files)

Open `MAP` → `Menu` → `Documents`. A track AvareX saved is in the `tracks` folder. A `.kml` you bring in with **Import** is copied into the folder you are viewing. **Tap the KML file.** Track Viewer opens with three view modes (toggle via app bar icons):

- **2D Map** (map icon): displays the track on a USGS topo background with:
  - Flight track polyline (blue)
  - Start marker (green takeoff icon)
  - End marker (red landing icon)
  - **Log Flight** FAB button to create logbook entry

- **Altitude Profile** (chart icon): shows altitude vs. distance graph:
  - Line chart of altitude (ft) over distance (NM)
  - Min/max altitude display
  - Total distance in nautical miles
  - Shaded area under curve

- **3D View** (AR icon): interactive 3D visualization:
  - Terrain grid with elevation data (fetched for 20nm buffer)
  - Topo map texture projected onto terrain mesh
  - Flight path with color gradient (green→yellow→orange→red)
  - Drop lines connecting track to terrain surface
  - Vertical scale with altitude tick marks (1000ft increments)
  - Drag to pan, two-finger rotate, pinch to zoom
  - Reset View button

**Auto Logbook Entry Creation (Log Flight button):**
- Uses nearest airports for route (takeoff and landing)
- Calculates flight time from track timestamps or from distance/cruise TAS
- Creates entry with aircraft make/model and tail from selected aircraft profile

### 9.3 Aircraft & Performance

Open: **Menu → Aircraft & Performance**

![Aircraft & Performance — My Aircraft tab showing saved profiles and current aircraft specs](assets/docs/screenshots/09_aircraft_performance.png)

A unified screen with tabs for managing aircraft profiles, performance calculations, and weight & balance:

#### Tabs Overview

| Tab             | Purpose |
|-----------------|---------|
| **My Aircraft** | Create, edit, and save your own aircraft profiles (POH-style tables and flight-plan fields) |
| **T/O**         | Calculate takeoff ground roll and 50ft obstacle clearance distances |
| **L/D**         | Calculate landing ground roll and 50ft obstacle clearance distances |
| **Cruise**      | Calculate cruise performance (TAS, fuel flow) at altitude/power settings |
| **W&B**         | Weight and balance calculations with CG envelope |

**Helicopter (map icon):** When the **selected** aircraft uses the helicopter icon (per-aircraft in **My Aircraft**, or the app-wide default in settings if that aircraft has no saved profile row), the **T/O**, **L/D**, and **Cruise** tabs are hidden—only **My Aircraft** and **W&B** remain. The same applies to takeoff, landing, and cruise **POH-style performance tables** when **adding or editing** a profile whose **Aircraft Icon** is **Helicopter**.

#### Aircraft Selection

Use the dropdown at the top to select from:
- **Built-in aircraft**: C152, C172S, C182T, PA-28-181, PA-28-161, PA-44, Beech A36, Cirrus SR22, Diamond DA40, Van's RV-9A
- **My Aircraft profiles**: User-created profiles saved in your database (same list as in **My Aircraft** tab)

#### Takeoff Tab

![T/O tab — enter conditions, see Ground Roll / Over 50ft Obstacle / Density Altitude](assets/docs/screenshots/10_aircraft_takeoff.png)

Enter conditions to calculate takeoff performance:
- **Pressure Altitude** (ft)
- **Temperature** (°C)
- **Weight** (lbs)
- **Headwind** (negative for tailwind)

Results show:
- Ground Roll
- Distance to clear 50ft obstacle
- Density altitude (ft) — computed as pressure altitude plus 120 × (OAT − ISA temperature), with ISA 15°C at sea level and −2°C per 1000 ft pressure altitude
- Soft field adjustments (if configured)

Speed and distance values follow the app unit setting (`MAP` → `Map Settings`) and are shown without unit suffixes.

#### Landing Tab

![L/D tab — same input/output layout as Takeoff but for landing distances](assets/docs/screenshots/11_aircraft_landing.png)


Enter conditions to calculate landing performance:
- **Pressure Altitude** (ft)
- **Temperature** (°C)
- **Weight** (lbs)
- **Headwind** (negative for tailwind)

Results show:
- Ground Roll
- Distance to clear 50ft obstacle
- Density altitude (ft) — same formula as takeoff (OAT vs ISA at that pressure altitude)
- Soft field adjustments (if configured)

Speed and distance values follow the app unit setting and are shown without unit suffixes.

#### Cruise Tab

![Cruise tab — TAS and fuel-flow estimate at altitude and power setting](assets/docs/screenshots/12_aircraft_cruise.png)

Enter cruise conditions:
- **Altitude** (ft) — prefilled from the plan default altitude when you open the Cruise tab (or open Aircraft & Performance); you can still edit it for what-if
- **Temperature deviation** (°C from standard)
- **Power setting** (%) — remembered between app sessions in app settings, not the aircraft database table

Below altitude and temperature deviation, the screen shows **density altitude** (ft) for those inputs (read-only).

Results show:
- True Airspeed
- Fuel Flow (GPH)
- Range (with 45 min reserve)

Speed and range follow the app unit setting and are shown without unit suffixes.

#### W&B Tab

![W&B tab — Status card and CG envelope chart with ramp (green) and landing (orange) markers](assets/docs/screenshots/13_aircraft_wnb.png)

**Status Card**: Green "Within Limits" only when **both** ramp and landing CG are inside the envelope; otherwise red "Outside Limits". Shows ramp and landing lines (CG in inches, weight in lbs, each with ✓ or ✗).

**Helicopter map icon**: If the aircraft’s **map icon** is set to helicopter (per-aircraft in **My Aircraft**, or the app default in settings when no saved profile applies), the W&B tab adds **lateral** CG alongside **longitudinal**: a second status line for ramp and landing, a **Lateral CG** chart (weight vs inches from centerline), and extra table columns (**Lateral** arm, **Longitudinal moment**, **Lateral moment**). Longitudinal behavior is unchanged. "Within limits" requires **all four** checks (ramp longitudinal, ramp lateral, landing longitudinal, landing lateral). Re-open the **W&B** tab after changing the icon so the layout refreshes.

**Interactive CG Envelope Chart**:
- Chart showing weight (Y-axis) vs arm (X-axis); helicopter mode labels this chart **Longitudinal CG**
- Blue dots joined by a line: envelope boundary
- Large **green/red** dot: ramp / takeoff CG (uses all stations except **Landing fuel**)
- Large **orange/purple** dot: landing CG (uses **Landing fuel** instead of **Fuel (lbs)**)
- For custom aircraft: in edit mode, tap the chart to add or remove envelope points, or drag a blue point to move it. A box next to the dragged point shows its x/y coordinates. CG dots are not removable.

**Weight Stations Table**:
- Editable weight entries for each station
- Name, weight (lbs), arm (inches); helicopter mode also **Lateral** (lateral arm, inches from centerline) and a **Longitudinal** column for longitudinal arm
- **Landing fuel (lbs)**: expected fuel remaining at landing (same fuel arms as **Fuel (lbs)** by default); excluded from ramp totals
- Auto-calculated **longitudinal** moment (weight × longitudinal arm); helicopter mode also **lateral** moment (weight × lateral arm)
- **TOTAL (ramp)** and **TOTAL (landing)** rows with weight, CG arm(s), and summed moment(s)

For **custom aircraft**: Use **Edit/Save** button to modify envelope points and station definitions.

For **built-in aircraft**: W&B data is from POH (read-only envelope, editable weights).

#### My Aircraft tab

![My Aircraft tab — list with slide Delete left of the edit icon, "Add from <selected>" template button, and Current Aircraft Specs](assets/docs/screenshots/14_aircraft_my.png)

Create and manage your saved aircraft profiles:

When none are saved, the list shows `No saved aircraft profiles yet`, using the same empty-message layout as `No plates available`.

**Aircraft list**: Tap a row to select that profile for the other tabs. Slide **Delete** left, the same control as in `Documents`, to remove a profile from the database. That control sits left of the **edit** (pencil) icon. Use **edit** to change an existing profile. The top bar title becomes **Performance - Edit Aircraft**. Use the floating **Save changes** button to store the profile, or the back button to return to **Performance** without saving.

**Add from template**: Starts a new profile using the currently selected built-in or saved aircraft as a starting point. The top bar title becomes **Performance - New Aircraft**. Use the floating **Save aircraft** button to store it, or the back button to return to **Performance** without saving. A built-in template fills Cruise Speed, Fuel Endurance, Best Glide Speed, Sink Rate, Best Climb Speed, and Best Climb Rate from that airplane's handbook figures. Speeds use the app speed units from `MAP` → `Map Settings`.

**Aircraft Identification:**
- Tail Number, Type, Wake Turbulence
- Color & Markings, Mode S Code
- Map icon selection (plane, helicopter, canard)

**Pilot Information:**
- PIC name and contact info
- Home Base

**Flight Plan Fields:**
- Equipment codes, Surveillance codes
- Cruise Speed, Fuel Endurance
- Other Information

**Glide circle (MAP `Circles` layer):**
- **Best Glide Speed** — POH best-glide speed of the **selected** aircraft (Performance dropdown). Used instead of current GPS ground speed. Entered in the same speed units as the rest of the app (`MAP` → `Map Settings`).
- **Sink Rate** (fpm) — power-off sink rate at best glide
- If Best Glide Speed and Sink Rate are empty, the selected built-in aircraft supplies its handbook best glide and sink rate. If Best Glide Speed is still empty, Cruise Speed is used; if that is also empty, 65 is assumed.
- **Best Climb Speed** — best-rate-of-climb speed, in the same speed units as the rest of the app. The plan altitude icon uses it to climb and descend
- **Best Climb Rate** (fpm) — best rate of climb and descent. The plan altitude icon uses it, and time and fuel use the climb speed while the altitude is changing. If either climb field is empty, the selected built-in aircraft supplies its handbook climb speed and rate. If they are still empty, climb uses three quarters of cruise speed and a rate that slows from about 700 ft/min to about 100 ft/min

**Current Aircraft Specs** (under the template button) shows max gross weight, usable fuel, and, for a built-in aircraft, cruise speed, fuel endurance, best glide, sink rate, and best climb.

**Performance Data:**
- Max Gross Weight, Usable Fuel, Empty Weight
- Takeoff/Landing correction factors (headwind %, tailwind %, soft field %)
- Custom performance tables (altitude, temperature, weight entries)

**Performance Tables**: Add rows for takeoff, landing, and cruise performance at various conditions (omitted when **Aircraft Icon** is **Helicopter**). The app interpolates between entries for accurate calculations. Under each row, a read-only **density altitude** (ft) is shown from that row’s altitude and temperature (takeoff/landing use °C OAT; cruise uses the same ISA temperature deviation convention as the Cruise tab).

### 9.4 Check Lists

Open: **Menu → Check Lists**

![Check Lists screen — Import button, info icon, and the dropdown for selecting an active checklist](assets/docs/screenshots/08_checklists_screen.png)

- **Progress bar**: shows completion percentage with completed/total count
- **Checkbox items**: tap to check off steps
- **Visual feedback**:
  - Checked items: green background, strikethrough text
  - All complete: green progress bar and background
- **Reset button**: reset all items to unchecked
- **Multiple checklists**: dropdown to switch between saved checklists
- Import checklist from `.txt` (first line is title, following lines are steps)
- When no checklists are available, the screen shows `No checklists available` with `Import a checklist`, using the same empty-message layout as `No plates available`
- Slide the larger **Delete** control at the bottom of the checklist left to remove it
- Info tooltip explaining import format
- Persistent state during session

### 9.4.1 Profile

Open: **MAP → Map Settings → Profiles**

Each checkbox stores the current value with the profile. **Layers**, **Weather**, **Traffic volume**, and **Instruments** start checked. **Plan**, **Plate**, **Chart Type**, **Aircraft**, and **Checklist** start unchecked. Applying the profile restores the checked items. The value in use is shown under each checkbox.

- **Profile name**: text box for the profile name
- **Save**: stores the checked items under that name. Saving an existing name replaces it.
- **Profile list**: tap the three-dot menu on a profile and choose **Delete** to remove it. A profile shows the items it will restore under its name.
- Apply a saved profile from the same `Profiles` list in `MAP → Map Settings` by tapping its name. That list shows the profile name. The `Profiles` heading opens this screen.
- **Emergency** is a permanent profile at the top of the list. It cannot be saved over, renamed, or deleted. Its tile looks like the others, in red, and shows the checklist in use. Its three-dot menu lists the checklists imported under `MAP → Menu → Check Lists`. `Default` uses a built-in engine-out checklist. Choosing a checklist here changes only the Emergency profile, not the checklist chosen on the `Check Lists` screen.

### 9.4.2 Emergency Mode

Open: **MAP → Map Settings → Profiles → Emergency** (the red entry at the top of the list)

Emergency mode is for an engine failure, a fire, or running out of fuel. It opens a simple map and four cards, A, B, C, and D, that follow the usual emergency steps: **A**viate with best glide speed, pick the best place to land (**B**), run the **C**hecklist, and **D**eclare the emergency.

It is an aid. It does not replace flying the airplane: fly first, then navigate, then communicate.

**The map**

- The map shows the chart you were using, always north up, with ownship at the center and the glide ring around it.
- It opens at the same zoom as a long-press on `Center`.
- Pinch or scroll to zoom. The map cannot be panned or rotated, and ownship stays centered.
- Emergency mode changes none of your settings: layers, weather, chart type, zoom, plan, and your checklist choice all stay as they were. `EXIT`, or the Back button, asks `Exit emergency mode?` with `Yes` and `No`. `No` is the default, and tapping outside the dialog also answers No. `Yes` returns to the map exactly as you left it.

**The aircraft**

The aircraft is the one chosen in the dropdown on `MAP → Menu → Aircraft & Performance`. The glide ring, the glide speed on A, and the landing length that B needs all use that aircraft. If nothing was ever chosen there, the Cessna 172SP is used. Check before a flight that the right aircraft is chosen and has a best glide speed.

**A, top left: best glide speed**

- Shows the best glide speed of the aircraft in your speed units, with your current indicated airspeed under it. Airspeed is estimated from GPS ground speed and the winds aloft.
- The card flashes red when the airspeed is more than 5 knots from best glide.

**B, top right: best place to land**

- **Which runways count**: any runway at an airport (public or private) whose landing end is inside the glide ring. The far end of the runway can be outside the ring. Helipads, heliports, and seaplane bases are never chosen.
- **How one is chosen**: among runways at least as long as the aircraft needs to land, B picks the one with the most headwind, and the nearest if tied. The length needed is the landing distance over a 50 ft obstacle at the field's elevation on a standard day, at maximum gross weight, from the aircraft's landing data. If the aircraft has no landing data, length is not checked.
- **On the map**: a red line runs from ownship to the runway, and a large red outlined arrow at the landing end points the landing direction. The outline lets you see the airport under it.
- **The card**: airport, runway, length (and the length needed), headwind or tailwind and crosswind, distance, bearing, and landing heading.
- **Short runway**: if no reachable runway is long enough, B shows the longest one and flashes with `SHORT RUNWAY`.
- **No runway data**: many fields, private ones especially, publish no usable runway. If no runway is in reach but such an airport is inside the glide ring, B flashes `NO RUNWAY DATA` with that airport. The arrow points into the wind, or straight to the field if there is no wind data.
- **Nothing in range**: B flashes `No runway identified` and shows an arrow pointing directly into the wind. Without wind data the arrow shows the current track.
- **Lock**: tap `LOCK` on the B card to hold the current choice so it stops changing as you fly. The distance and bearing keep updating. Tap `LOCKED` to release it and choose again. If a locked runway is no longer inside the glide ring, B flashes and shows `OUTSIDE GLIDE RING`.

**C, bottom right: checklist**

- Shows the emergency checklist one step at a time, as `step/total`. Tap the card for the next step. After the last step it goes back to the first. Swipe right on the card to go back one step (from the first step it goes to the last). Swipe left to go forward.
- `EXIT` is on this card. It asks for confirmation before leaving.
- The checklist is the one chosen for the Emergency profile (below), or a built-in engine-out checklist.

**D, bottom left: declare**

- The CTAF or UNICOM frequency of the airport of the runway shown on B, then `121.5` and squawk `7700`.

**Before you need it**

1. Choose your aircraft on `Aircraft & Performance`. Fill in its Best Glide Speed and Sink Rate under `My Aircraft`, and its landing table if you have one.
2. To use your own checklist, import it under `MAP → Menu → Check Lists`. Open the `Profiles` heading, tap the three dots on the `Emergency` tile, and pick it. `Default` uses the built-in checklist.
3. Open Emergency mode once on the ground to see the layout, then `EXIT`.

### 9.5 Log Book

Open: **Menu → Log Book**

![Log Book — empty state with summary card (Total Hours, Landings, Approaches), Details (chart) button, Import/Export icons in the app bar, and FAB to add a new entry](assets/docs/screenshots/15_logbook_screen.png)

When there are no entries, the list shows `No log entries yet` with **Add your first entry**, using the same empty-message layout as `No plates available`.

Features:

- **Summary Card**:
  - Total Hours, Total Landings, Total Approaches
  - Analytics button to view dashboard

- **Flight List**:
  - Flight time (hours), aircraft make/model (tail)
  - Date, route
  - Day/Night landings, instrument approaches
  - Tap entry to edit, or use FAB to add new entry

- **Log Entry Form** (sections):
  - Flight Info: Date, Aircraft Tail, Type, Route
  - Flight Time: Total, Day, Night, Cross Country, Solo
  - Pilot Function: PIC, SIC, Dual Received, Instructor, Examiner
  - Instrument: Actual IMC, Simulated, Approaches, Holds
  - Landings: Day, Night
  - Training & Simulation: Ground Time, Simulator, Instructor Name/Certificate
  - Remarks: Free-form notes

- **CSV Import/Export**:
  - Import from CSV file (header row required)
  - Export to CSV (share via system share sheet, not Linux)
  - Info tooltip explaining format

#### Logbook Dashboard (Details)

Open by tapping **Details** button:

- **Currency Status Card**: Day currency (3 landings/90 days), Night currency (3 landings/90 days), IFR currency (6 approaches/6 months)
- **Summary Card**: Total hours, PIC, Night, XC, Landings, Approaches
- **Filters**: Year, Aircraft Type, Tail Number, Remarks keywords (Check Ride, IPC, Flight Review, Favorite)
- **Bar Charts**:
  - Flight Hours by Year
  - Hours by Aircraft Type
  - Hours by Tail Number
  - Hours by Category (Solo, Dual, PIC, SIC, Day, Night, IMC, XC, etc.)
  - Landings & Approaches
- **Filtered flight list**: scrollable list of filtered entries

### 9.6 IO (Bluetooth) — Android only

Open: **Menu → IO**

Functions:

- **Device Discovery**: auto-discovery starts when screen opens. If Bluetooth is missing or discovery cannot start, the screen stays open and shows the reason
- **Device List**: shows device name, address, signal strength (RSSI in dBm)
  - RSSI color-coded: green = strong, red = weak
  - Icons indicate connection status: connected (↔), paired/bonded (link icon)
- **Device Operations** (tap device for dialog):
  - **Pair**: bond with unpaired device
  - **Unpair**: remove device bond
  - **Connect**: establish Bluetooth SPP connection (for paired devices)
- **Connection Status Bar**: shows currently connected device with disconnect button

Connected stream feeds external data input into app parser for GPS, traffic, weather, AHRS.
Also used for autopilot output of navigation data.

### 9.7 Help

Open: **Menu → Help**

- Downloads this version's User Manual PDF from `https://avarex.apps4av.org/USER_MANUAL.pdf` into `Documents`, then opens it. A spinner shows while the download runs. The app bar says `User Manual`. The file is named with this version, and a copy from an older install is removed at that time.
- If the download fails and this version's manual is already in `Documents`, Help opens that saved copy.
- If the download fails and this version's manual is not saved, a message says `Could not download the user manual`.
- The same PDF is published on the AvareX website.
- Available on platforms that support PDF viewing (not Linux).
- `Flight Intelligence` can read this manual as text when you ask how to use AvareX. Pictures in the manual are omitted.

### 9.8 3D

Open: **Menu → 3D** (under `Aircraft & Performance`)

![3D screen — airspace around the aircraft, terrain from downloaded Elevation, and ADS-B traffic dots](assets/docs/screenshots/33_airspace_3d.png)

Same view as the destination popup `3D` tab, centered on the aircraft, without the yellow long-press mark.

- **Terrain**: downloaded Elevation tiles, brown, and red within 500 ft of altitude. Shelf floors sit on that surface instead of extending below it
- **Airports**: each airport inside 25 NM is a runway diagram on the ground at the field. Pavement matches the AD tab, with the runway numbers at the ends. A surface Class B, C, or D airport still has its name
- **Traffic**: ADS-B targets inside 25 NM, drawn as dots
- **North**: a red crosshair above the top of the altitude scale. `N`, `E`, `S`, and `W` sit on the arms and turn with the view. It is on `3D` and `3D Weather`
- **Track**: a red-to-white arrow on the ownship dot points along the aircraft's track and lines up with that crosshair. With a live attitude heading, the arrow follows that heading. The label shows the magnetic direction and heading, such as `E 090°`. The long-press `3D` tab uses the same mark
- **Plan**: the active plan at each leg's altitude, cyan behind, purple on the current leg, and grey ahead. The line leaves a departure airport at field elevation and arrives at a destination airport at field elevation
- **Glide ring**: the map glide circle on the surface, and a cone from the aircraft down to it
- **TFR**: when the `TFR` filter is on, red if in effect and brown if later. `AGL` is height above the terrain, and the picture grows to include that ground. `MSL` is a fixed altitude, and the floor still sits on the ground when the terrain is higher. A floor above the picture, such as 15,000–17,999 ft MSL, is a dashed outline at the top of the scale with arrows pointing up. The map marker text uses the same `AGL` or `MSL` label
- **Game TFR**: when the `Game` filter is on, an orange 3 NM cylinder from the surface to 3000 ft above the ground
- **Filters**: `B`, `C`, `D`, `SUA`, `TFR`, `Game`, `Plan`, `Obstacles`, and `Terrain` show or hide those parts. `SUA` is restricted, warning, prohibited, and MOA. The filters alone decide what is drawn. The map layer settings do not affect this view
- **Build Lightning**: flashes from the last 10 minutes, from the GOES lightning mapper (GOES-East east of 105°W, GOES-West west of it). Each flash is a bright jagged bolt standing on the ground. The mapper reports where and when, not how high, so every bolt is drawn up to 15,000 ft or the top of the box. Newest flashes are light purple, then medium purple, then dark purple as they age. The key at the top right shows the satellite, the flash count, and `Built 1542Z  rebuild in 7 min`. A build downloads about 30 small files, around 6 MB, and is good for 10 minutes like radar
- **Build Icing**: the NOAA in-flight icing forecast (IFI), from the 3 km hourly grid, every 1000 ft from 1,000 to 30,000 ft within 60 NM. The key shows the forecast hour (`NOAA IFI  valid 1500Z`). Colors: pale teal is trace, teal is light, violet is moderate, and magenta is heavy. The `Ice` menu next to it sets the weakest severity shown: `Trace+`, `Light+` (the default), or `Moderate+`. A build downloads only those altitudes, a few MB, and is good for 60 minutes because the forecast is hourly
- **Build Turbulence**: the NOAA graphical turbulence guidance (GTG), the eddy dissipation rate (EDR) at 11 altitudes from 1,000 to 30,000 ft, blended between them, within 60 NM. Contiguous US only. The key shows the forecast hour (`NOAA GTG  valid 1500Z`). Colors: amber is light (EDR 0.15), orange is moderate (0.30), and dark red is severe (0.50). The `Turb` menu sets the weakest level shown, `Light+` (the default), `Moderate+`, or `Severe+`. The thresholds are for a medium airliner, so a small aircraft feels the same EDR more strongly. A build downloads about 10 MB, so use Wi-Fi, and is good for 60 minutes
- **Rebuild**: when a build runs out, its layer hides, its button changes to `Rebuild Lightning`, `Rebuild Icing`, or `Rebuild Turbulence`, and a red note says it is old. Pressing a build button always downloads fresh data. If a layer cannot load, the note says why. Icing and turbulence are for the continental US only
- **Drag** to rotate, **pinch** to zoom, **two fingers** to pan
- **Reset** restores the view
- Shelf colors, altitude labels, obstacles, and the ownship dot match the destination `3D` tab (Section 5.3)

### 9.8.1 3D Weather

Open: **Menu → 3D Weather** (under `3D`), or the destination popup `3DW` tab (after `3D`, before `ST`)

The same 3D box as `3D`, for weather instead of airspace. It shows the terrain, the runway diagrams, the aircraft, the winds aloft, and four layers you build when you want them: 3D NEXRAD radar, lightning, icing, and turbulence. It has no airspace shelves, SUA, TFRs, plan, obstacles, glide ring, or traffic. The menu screen follows the aircraft. The popup tab is centered on that place, with the yellow long-press mark. The box is at least 12,000 ft tall. It grows to hold storm tops when radar is on, and icing or turbulence up to 18,000 ft. Higher cells are clipped.

- **Buttons**: a column down the left side, one button per row. A layer's setting menu (`dBZ`, `Ice`, `Turb`) sits indented under its button. The column scrolls when the screen is short
- **Aircraft**: the same pulsing dot, track arrow, and heading label as `3D`, such as `E 090°`
- **Terrain**: plain brown shading by height. Unlike `3D`, it is not turned red by the aircraft's altitude
- **Winds aloft**: on as soon as the screen opens. The `Hide Wind` button at the top of the left column hides the arrows and their key, and `Show Wind` brings them back. Winds inside 25 NM, drawn at their altitude and not under the terrain, from the 6-hour forecast. The arrow points downwind. The `Winds aloft` key at the bottom right shows the colors: blue is light wind, then cyan, green, yellow, and orange, and red is 60 kt or more
- **Build NEXRAD**: turns on 3D radar from the nearest WSR-88D radar. Nothing is downloaded until you press it. The button shows `Building 2/5` while it loads, and then `Hide NEXRAD`. Press it again to hide the radar
- **10-minute life**: the radar keeps the time it was built. The NEXRAD key shows `Built 1542Z  rebuild in 7 min`. Ten minutes after the build the radar hides, and the button changes to `Rebuild NEXRAD` with a red note, `NEXRAD is 10 min old. Rebuild for current radar.` Press it to download the newest scans and build again
- **dBZ**: sets the weakest echo shown, 10, 20, 30, 40, or 50 dBZ. The setting is kept between openings
- **NEXRAD key**: at the top left, with the radar, the scan time in UTC, and how many minutes it is behind the newest scan. The color bar runs from 10 to 70 dBZ, from light blue and green for rain to yellow, orange, and red for heavy rain, and pink for the strongest echoes
- **Loop**: the radar plays the last 30 minutes, one frame per radar scan (every 4 to 10 minutes), and rests on the newest frame before it starts over. The pause button stops it, and the slider steps to a frame
- **Radar data**: needs an internet connection. The first build downloads the last 30 minutes of scans from NOAA, usually 3 to 15 MB each, newest first, so use Wi-Fi when you can. The radar is a snapshot and does not update itself. A second radar fills in the gap above the antenna when you are close to the first. A radar sees up to about 230 NM away. A radar that is offline for 90 minutes is skipped, and a scan that stops at a low tilt can leave a gap overhead or at the top of a tall storm
- **Drag** to rotate, **pinch** to zoom, **two fingers** to pan
- **Reset** restores the view

### 9.9 PFD

Open: **Menu → PFD** (under `3D Weather`)

The same `PFD` drawn by the map layer, sized to this screen. The map `PFD` layer is unchanged.

- Attitude, speed and altitude tapes, VSI, compass, CDI/VDI, AOA, and turn coordinator
- Hold the **OBS** knobs to set a course; double-tap either knob to return to the GPS course (Section 4)
- Elevation terrain and the lined-up runway are drawn the same way as on the map `PFD`

### 9.10 Link

Open: **Menu → Link** (under `Connectivity`). Not available on web.

Shares the active flight plan with other phones and tablets running AvareX on the same Wi-Fi. One device is the **Master**. The others are **Slave** and copy the master's plan, including which waypoint is active.

- **Off**: this device does not announce itself and does not follow a plan. Master, Slave, and Off are remembered after the app restarts.
- **Master**: sends this device's plan only when it changes. That includes a waypoint added, removed, or reordered, and a change of the active waypoint (including the fix inside an airway or procedure). Discovery still goes out about every 10 seconds.
- **Slave**: copies the master's plan and sets the same active waypoint. Edits made on a slave are replaced when the master sends the next update.
- **Name**: the name other devices show for this one.
- **Devices**: this device, and every other AvareX device heard in the last minute, with its role and address. Masters and slaves announce about every 10 seconds. Off does not. A device leaves the list after a minute with no message.
- **Messages**: debug log of the JSON going back and forth. **TX** is this device, **RX** is another. Tap a row to read the JSON. **Pause** freezes the log. **Clear** empties it. The antenna icon announces immediately.
- Every device must be on the same Wi-Fi. On iOS, allow **Local Network** for AvareX. On Windows, allow AvareX on private networks if the firewall asks.
- Use one master. If two devices are master, slaves follow whichever plan arrives last, and `Link` shows a warning.

---

## 10) Notes Screen

### 10.1 How to access

On MAP tab, open **Menu** (bottom-left) and tap `Write a Note` under the `Flight` section.

![Notes screen — blank canvas with color picker, broom-eraser, dialpad, undo/redo, eraser, and save (disk) icons](assets/docs/screenshots/16_notes_screen.png)

### 10.2 Features

- **Freehand drawing** with finger or stylus
- **Color choices**: Black/White (theme-adaptive), Red, Green
- **Eraser mode**: tap cleaning services icon in toolbar (wide stroke eraser)
- **Undo/Redo**: full stroke history
- **Clear canvas**: eraser icon in app bar
- **Save snapshot**: saves to Documents/notes as `notes_<timestamp>.png`
- **Auto-save**: current sketch autosaves on exit and reloads next time

### 10.3 Aviation background sheets

Use the sheet icon in the app bar to select a background template for common aviation communications:

![Aviation background-sheet picker — None / Cost / ATIS / CRAFT / Clearance / Ground Taxi / Tower Takeoff / Departure / Approach / Tower Landing / Ground Landed](assets/docs/screenshots/17_notes_sheet_picker.png)


| Sheet | Purpose |
|-------|---------|
| None | Blank canvas |
| Cost | Flight times (Hobbs, Tach, Fuel, Oil) |
| ATIS | VFR ATIS copydown fields (Airport, ATIS letter, weather, runways, NOTAMs) |
| CRAFT | IFR clearance (Clearance limit, Route, Altitude, Frequency, Transponder) |
| Clearance | VFR flight following clearance |
| Ground Taxi | Ground control taxi instructions |
| Tower Takeoff | Tower takeoff clearance |
| Departure | Departure control contact |
| Approach | Approach control contact |
| Tower Landing | Tower arrival/landing |
| Ground Landed | Ground control after landing |

![CRAFT sheet — Clearance Limit / Route / Altitude / Frequency / Transponder + Remarks/Readback/Notes](assets/docs/screenshots/18_notes_craft_sheet.png)

Each sheet maintains its own saved sketch state. Switching sheets saves the current sheet and loads the new one.

### 10.4 Number keypad

Tap the dialpad icon in the toolbar to display an on-screen keypad:

**Number pad (default):**
- Digits 0-9, decimal point
- Space, newline, backspace
- **C** (Clear): removes the last text entry; press repeatedly to remove more
- **ABC**: switches to QWERTY letter keyboard

**QWERTY keyboard:**
- Letters A-Z in standard QWERTY layout
- Space, backspace, newline
- **C** (Clear): removes the last text entry
- **123**: switches back to number pad

**General usage:**
- **Tap anywhere on canvas** while keypad is active to create a new text entry at that location
- Type to add text at the current location, then tap elsewhere to add text at another spot
- Supports multiple text entries at different positions on the same sheet
- All text entries are saved with the sheet and persist across sessions

---

## 11) Account and Cloud Features

### 11.1 Access

Cloud features (Backup/Sync, Community, Scheduler, Airport Businesses) run on **iOS, Android, Windows, and macOS**. Flight Intelligence runs on **iOS and Android** only. Cloud features are not available on Linux or Snap.

They are reached from:

- **Account screen** — `MAP → Menu → Internet → Account`. Sign in, view profile, sign out, or delete the account. The screen title is `Account`. After you **Sign out** (or delete the account), the same `Account` screen switches to the sign-in form — you are not sent back to the map.
- **Pro icon** (iOS/Android) — `MAP top-right account icon`. Opens `Flight Intelligence` when signed in (paywall if needed), or the `Account` sign-in screen if not. Some features also route here on demand (e.g., translate actions).
- **`INTERNET` drawer section** — `MAP → Menu → Internet`. Holds `Account`, `Backup/Sync`, `Community`, `Scheduler`, and `Flight Intelligence`. `Account`, `Backup/Sync`, `Community`, and `Scheduler` are free (sign-in only). `Flight Intelligence` still uses the Pro paywall.

### 11.2 Login and subscription flow

- Sign in/register with email authentication (Firebase) on the `Account` screen
- While signed in, `Account` shows your profile (avatar, display name, sign-in methods), **Sign out**, and **Delete account**
- After sign-out, `Account` shows the sign-in form again (same route, title still `Account`)
- Cloud features (`Backup/Sync`, `Community`, `Scheduler`, Airport Businesses) need a signed-in account only — they are free on iOS, Android, Windows, and macOS
- `Flight Intelligence` uses the RevenueCat entitlement (`Pro`) paywall
- After login, open `Flight Intelligence` from the MAP top-right account icon or from `MAP → Menu → Internet → Flight Intelligence`

### 11.3 Flight Intelligence (AI)

Screen title: **Flight Intelligence**

**Access**: `MAP → Menu → Internet → Flight Intelligence`, or `MAP top-right account icon` (opens `Flight Intelligence` when signed in, or `Account` sign-in if not)

Flight Intelligence reads AvareX data when a question needs it and can search the public web for information AvareX does not store.

Capabilities:

- Ask free-form aviation/trip questions (internet required)
- Question must be 2048 characters or less
- Each signed-in user has a $4 monthly Flight Intelligence limit. The screen shows monthly use. When the limit is reached, Ask stops until the next month. The app also checks remaining use before each Flight Intelligence turn.

Flight Intelligence requests AvareX data when a question needs it. Tools can read GPS, destination, the active flight plan, saved aircraft and performance, logbook entries, METAR/TAF/NOTAM and winds, PIREPs stored in AvareX, nearby airports, airport details, checklists, weight and balance, TFRs, and AIRMET/SIGMET products. Ask for PIREPs near an airport or within a radius, such as 100 miles of KBOS, and Flight Intelligence reads the reports already downloaded in AvareX. Ask about an airport, such as everything about KBVY, and Flight Intelligence reads the aviation database, weather, NOTAMs, procedures, and nearby PIREPs stored in AvareX. Flight Intelligence can read the user database, weather database, and main database, including logbook, aircraft, plans, settings, METARs, TAFs, NOTAMs, TFRs, airports, navaids, fixes, airways, and procedures. Weather, TFR, and NOTAM records stay read-only; AvareX downloads update them. Ask Flight Intelligence to create a plan as entered, create an IFR or IFR LA route, show IFR ATC routes, or load and save a plan. The first change asks once for permission to modify AvareX internal data. After you allow it, a created or loaded plan becomes the active plan on `MAP` and `PLAN`. Ask Flight Intelligence to create a GeoJSON shape file of points, polygons, or circles. After permission is granted, the file is saved in `Documents`. Open `MAP → Menu → Documents`, tap the file, and turn on the `GeoJSON` map layer. Ask Flight Intelligence to show plates for an airport, and it opens that airport on the `PLATE` tab. Ask it to show Chart Supplement or CSUP, and it opens that airport on the `CSUP` tab. Ask how to use AvareX, and Flight Intelligence reads the Help manual as text. Pictures in the manual are omitted. Ask Flight Intelligence to turn on the `Weather` layer, turn on `Radar`, or add the `VSR` instrument, and it changes the map. Flight Intelligence can search the public web with Google Search grounding only for current information the app does not have. Flight Intelligence uses that data to recommend altitudes, alternates, fuel, weather, and procedures. When a search is used, sources are listed under the answer. Database records change only when you ask Flight Intelligence to add, update, or delete something, and only after you allow Flight Intelligence to modify AvareX internal data.

**Query/answer workflow**:
- Type question in text box
- Tap **Ask** to submit
- Response appears in text box with disclaimer
- Monthly use is shown under the disclaimer. Ask is blocked after $4 of use in the current month. Remaining use is also checked before each Flight Intelligence turn.
- The first change to saved data, the active plan, or a shape file shows: `Flight Intelligence will need permission to modify AvareX's internal data.` Tap **Allow** or **Deny**. After **Allow**, later changes in that Flight Intelligence visit do not ask again.
- History drawer (clock icon): view previous questions/answers, choose question, show answer, delete history item
- **Clear (X)** button clears text box
- **NOTAM translate**: on the destination popup `NOTAM` tab, press the **Plain English** button on a NOTAM to open this screen with a plain-English translation question for that NOTAM

**Disclaimer**: Responses are generated by an AI model and may not be accurate or reliable. Do not use when life, health, property are at stake.

### 11.4 Pilot Community

Screen title: **Pilot Community**

**Access**: `MAP → Menu → Internet → Community`

A pilot-only social network backed by Firebase. Pilots can build a public profile, create groups, and join existing ones. **Private** groups require owner approval; **public** groups are open to all signed-in users. This is a free Cloud feature (sign-in required, no Pro subscription).

**Disclaimer** (shown as a strip at the top of the screen and via the info icon in the app bar):

- Apps4Av is **not responsible for data loss** in the Pilot Community. Keep your own copies of anything you want to retain.
- **Do not share sensitive information** (passwords, government IDs, financial details, medical records, etc.). Anything you post may be visible to other pilots.
- Apps4Av **does not moderate** community activity. Group owners are responsible for their own groups.
- Apps4Av **will not share community data with third parties**. Data is stored only in the project's Firebase backend to operate this feature.

**Tabs**:

- **My Groups**: groups you own or have been approved to join. When you have none, the tab shows `No groups yet`, using the same empty-message layout as `No plates available`.
- **Discover**: searchable list of public groups, sorted by member count. When none match, the tab shows `No public groups yet` or `No groups match` that search, using the same empty-message layout.
- **Profile**: your shared pilot profile (display name, home airport, ratings, aircraft, bio).

**Top action**:

- **New Group** (floating action button): create a new group with name, description, optional home airport (ICAO), and visibility (Public or Private).

**Group detail screen tabs**:

- **Feed**: scrollable list of topics (top-level posts). Active members can **Post** (floating action button) up to 1000 characters and optionally attach:
  - **Photos** (up to 4 per post, JPEG/PNG, automatically downscaled to 1920px wide and re-encoded at quality 80, which also strips EXIF). Tap a photo to zoom.
  - **A flight plan** — tap **Attach plan** to share your current PLAN. Other members see the route inline with a **Load** button that imports the plan into their PLAN tab (after a confirmation dialog).
  - **An airport ICAO** quick-tag.

  **Threaded discussions**: each topic keeps its own thread of replies. Tap **Reply** on a topic to add a reply (text and/or photos), or **tap the topic** to open its discussion thread — the topic at the top followed by all replies, oldest first, with a **Reply** button. The reply count is shown on each topic in the feed. Replies stay attached to their topic, so a conversation never gets mixed up with unrelated posts.

  **Unread topics**: topics posted since you last opened a group's feed are shown in **bold**. Opening the feed marks it read, so they return to normal weight on your next visit (your own posts are never shown as unread).

  Authors can delete their own posts; the group owner can delete any post. Deleting a topic also deletes all of its replies. Deleting a post removes its attached photos from cloud storage on a best-effort basis.
- **Members**: list of active members with their home airport. The owner sees a separate **Pending requests** section at the top with **Approve** / **Reject** controls and can **Remove** any non-owner member.
- **About**: owner, visibility, home airport, member/post counts, creation date.

**Membership controls** (shown as a banner inside each group):

- **Join** (public group): immediate active membership.
- **Request to Join** (private group): puts you in `pending`; owner must approve before you see the feed or can post.
- **Requested**: you have a pending request; tap to cancel.
- **Leave**: removes you from the group. Owners cannot leave — they must **Delete group** from the app bar (deletes all posts and memberships).

**Visibility rules**:

- Public groups are discoverable and any signed-in user can read the feed.
- Private groups are discoverable by name but the feed is hidden from non-members. Owners get a red badge over the **Members** tab when pending requests exist.

**Notifications**: in-app only (no push). A **bell icon** appears both in the `Pilot Community` app bar and on the `Community` row in the drawer's `INTERNET` section; it shows an unread count and opens the **Notifications** screen. You are notified when:

- someone **replies to a topic you started**, or
- someone **replies to any post in a group you own**.

On the Notifications screen, unread items are shown in **bold** with a dot. You can **tap** a notification to jump straight to that discussion thread (which marks it read), **swipe** a notification away to dismiss it, **mark all read** (`✓✓` icon), or open **notification settings** (gear icon). Settings let you turn reply notifications **off globally**, or **mute individual groups** — muted groups and a global "off" stop counting toward the unread badge and are hidden from the list. Pending join requests still appear as a red badge over the **Members** tab when you open a group you own.

### 11.5 Aircraft Scheduler

Screen title: **Aircraft Scheduler**

**Access**: `MAP → Menu → Internet → Scheduler`

This is a free Cloud feature (sign-in required, no Pro subscription).

A shared booking calendar and club dispatch board for flying clubs, partnerships, and flight schools, backed by Firebase. It works like the Pilot Community: an owner creates a scheduler, members request to join, and members reserve the resources the owner adds. **All schedulers are private** — they are discoverable by name, but the owner approves every member, and the schedule and roster are hidden from non-members.

**Tabs**:

- **My Schedulers**: schedulers you own or have been approved to join. When you have none, the tab shows `No schedulers yet`, using the same empty-message layout as `No plates available`.
- **Discover**: type a name to find a scheduler to request to join. There is no public browse list because all schedulers are private. When none match, the tab shows `Search for a scheduler` or `No schedulers match` that search, using the same empty-message layout.

**Top action**:

- **New Scheduler** (floating action button): create a scheduler with name, description, and optional home airport (ICAO). The creator becomes the owner. Every scheduler is private; set booking limits afterwards from the **Booking Rules** screen.

**Scheduler detail screen tabs**:

- **Schedule**: the booking timeline. Resources are stacked **vertically** (one row each) and time runs **horizontally** across the day. Colors indicate slot state:
  - **Green** = available (free) slot on an in-service resource.
  - **Blue** = booked. A solid block is the main reservation; a thin lighter-blue bar at the bottom of the row is a backup. Your own reservations have a white border.
  - **Red** = unavailable (the resource is marked out of service by the owner/dispatcher).
  
  Use the date bar (**‹ / ›**, the date button to pick a day, and **Today**) to change days. Tap a **green** slot to open the **Book** dialog, which pre-fills the tapped day/time as the start; choose a **start date + time** and **end date + time**. Bookings may span **multiple days** (up to 14 days). A multi-day reservation appears as a booked (blue) block on every day it covers. If the resource is already booked for any of that time, you are added to the **backup queue** instead. When booking an aircraft you can optionally assign an **instructor** and/or link a **lesson pack**. Tap any reservation block to see details (including training assignment) and cancel it. Aircraft with an open **grounding squawk** or overdue **100-hour** hobbs cannot be booked.
- **Dispatch**: club ops board for the shared fleet (members only):
  - **Fleet**: status cards for each aircraft (READY / ATTENTION / MX DUE / GROUNDED / OUT OF SERVICE) with hobbs, tach, annual / 100-hour / transponder / ELT due, open squawk counts, and MX notes. Tap a card to view details. Owners and **dispatchers** can **Update meters / MX** and toggle availability; any member can **File squawk**.
  - **Squawks**: open and resolved discrepancy reports (Grounding / Caution / Info). An open **Grounding** squawk blocks booking and shows the aircraft as GROUNDED on the fleet board. The reporter, owner, or dispatcher can **Resolve** a squawk.
  - **Lessons**: prepaid **lesson packs** (hour blocks) assigned to students. Owners create packs and can cancel/delete them. The student, assigned instructor, owner, or dispatcher can **Log hours**; when used hours reach the total, the pack completes automatically.
- **Mine**: your own reservations in this scheduler, split into **Upcoming** and **Past**. Upcoming entries can be cancelled here directly. When the owner has set booking limits, chips at the top show your current usage (e.g. `2/3 active`, `1/1 weekend`). Weekend reservations and backups are tagged.
- **Members**: list of active members with **club roles** (Pilot / Student / Instructor / Dispatcher). The owner sees a **Pending requests** section with **Approve** / **Reject** controls, can **Remove** any non-owner member, and can set club role via the badge icon. Students can be linked to an **assigned instructor**; that instructor is pre-selected when the student books.
- **About**: owner, visibility, home airport, member/resource counts, booking limits, creation date, and a short explanation of how booking and dispatch work.

**Owner app-bar actions**:

- **Booking rules** (tune icon): open the **Booking Rules** screen to set limits.
- **Delete scheduler** (trash icon): remove the scheduler and all resources/reservations/memberships/squawks/lesson packs.

**Resources** (owner only): tap **Add resource** on the Schedule tab to add an **Aircraft** or **Instructor** (name plus optional tail number/identifier). Tap a resource's name in the left column to **toggle availability** (mark it out of service for maintenance — shown in red) or **Delete** it (which also removes its reservations). Hobbs/tach and MX due dates are edited from the **Dispatch → Fleet** board (owner or dispatcher).

**Booking Rules screen** (owner only): set limits that apply to members (the owner is exempt). A value of **0 means unlimited**.

- **Reservations per member**: the most current/upcoming reservations a member may hold at once.
- **Weekend reservations**: the most Saturday/Sunday reservations a member may hold at once.

Limits are enforced when a member books; exceeding a limit shows an explanatory message and the booking is blocked.

**Booking and backups**:

- Any active member can book an available resource that is not already taken, subject to the owner's booking limits and dispatch holds (OOS, grounding squawk, overdue 100-hour).
- If a resource is already booked for an overlapping time, the new request joins the **backup queue** (Backup #1, #2, …).
- When a **main** reservation is cancelled, the next backup in line is automatically **promoted** to the main reservation.
- **Only the member who made a reservation or the scheduler owner can cancel it.** The owner can cancel any member's reservation.

**Club roles**:

| Role | Typical use |
|------|-------------|
| Pilot | Default member; can book and file squawks |
| Student | Linked to an assigned instructor; bookings can carry that instructor and a lesson pack |
| Instructor | Appears in booking and lesson-pack instructor pickers |
| Dispatcher | Same fleet/MX/squawk resolve powers as the owner (without owning the scheduler) |

### 11.6 Backup/Sync

Screen title: **Backup/Sync**

**Access**: `MAP → Menu → Internet → Backup/Sync`

This is a free Cloud feature (sign-in required, no Pro subscription).

Cloud operations for `user.db` using Firebase Storage:

- **Backup** (upload icon): upload local database to cloud storage
  - Warning: overwrites existing cloud backup
- **Restore** (download icon): download cloud backup over local database
  - Warning: overwrites existing local data
- Progress indicator shows transfer percentage
- Both actions show confirmation warnings before proceeding
- Data stored under user's Firebase UID

### 11.7 Airport Businesses & Reviews

A crowd-sourced directory of airport businesses/FBOs that pilots build together.
Business names are pre-seeded from the app's built-in business database;
everything else is contributed by signed-in pilots.

**This is a free feature** — it is **not** part of a Pro subscription. It only
requires a signed-in account (the same Cloud `Account`) so that
contributions are accountable rather than anonymous. It is available on iOS, Android, Windows, and macOS.

**Access**: destination popup → `Business` tab. When you are signed in, the
airport's businesses are listed **directly inside the tab** — there is no
separate screen to open. If you are not signed in, the tab shows a sign-in
prompt; tapping it takes you to the sign-in screen (the only time this feature
navigates away), and no subscription or paywall is involved. Once signed in the
tab refreshes to show the businesses in place. When the airport has no listings,
the tab shows `No businesses listed` for that airport, using the same empty-message
layout as `No plates available`.

**What you can do** (all in place, without leaving the tab):

- **Add**: tap **Add** to create a new listing at the airport with its name,
  services, fuel types, operating hours, phone number, and radio frequency.
- **View details & reviews**: tap a listing to expand it inline and see its
  fuel, services, operating hours, phone number, radio frequency, and reviews.
- **Edit details**: on an expanded listing, tap **Edit details** to add/update
  its services, fuel available, operating hours, phone number, and radio
  frequency. The phone number and radio frequency fields use a numeric keypad.
  Details are community-owned, so any signed-in pilot can enrich a listing.
- **Set fuel prices**: on an expanded listing, tap **Set fuel prices** to enter
  a price per gallon for any fuel type. Each price is shown with the date it was
  last set; leave a field blank to clear that fuel's price.
- **Add Review**: on an expanded listing, tap **Add** next to *Reviews*, choose
  a **1–5 star** rating and optional text. You can post **one review per
  business** — reviews are permanent and can't be edited or deleted.

**Ordering**: listings that pilots have created, updated or reviewed are
floated to the top of both the `Business` tab list and the `PLATE` business
selector (most recently touched first), marked with a small verified-user
icon. The remaining (seeded) listings follow **nearest-first** from the
airport, so the most relevant businesses appear before distant ones. The
“interacted” status is stored on the listing in the cloud, so that part of the
ordering is the same for everyone.

**Accountability**: every listing and review is tagged with your profile display
name — nothing is anonymous, and each display name is **unique** across pilots
so it can't be used to impersonate someone else. To keep a durable, attributable
record, **listings and reviews cannot be deleted or edited once posted** (only
detail fields like services/fuel/hours can be updated), and each pilot may post
**one review per business**. A listing's average rating and review count update
automatically as reviews are added.

**Offline**: businesses are cached on your device, so airports you've already
opened stay browsable without a connection. An **offline banner** appears when
you're viewing cached data. While offline: airports you've never opened may show
nothing until you reconnect, star ratings show **"Ratings offline"** (they're
computed on the server), and anything you add or edit is **saved on your device
and uploads automatically when you're back online** (you'll see a note instead
of the usual confirmation).

**On the airport diagram**: listings that carry a location (e.g. those seeded
from the built-in business database) can be pinned on the `PLATE` airport
diagram using its business selector — see Section 6.6.

### 11.8 Messages from Apps4Av

On iOS, Android, Windows, and macOS, AvareX checks for a message from Apps4Av when you open the app and again when you bring it back to the foreground. If one is waiting, a popup shows its title and text. No account is required. These messages are separate from the Community reply notifications in Section 11.4.

Each current message is also kept on this device. Open `MAP → Menu → Messages`. The list stays until you delete a message. Swipe a row left to delete it on this device. Deleting does not change the message Apps4Av published. When there are no saved messages, the list shows `No messages` with an icon, using the same empty-message layout as `No plates available`.

- **OK**: closes the popup. The message stays in `Messages`.
- Select the title, the text, or the web address to copy. A web address, when the message includes one, appears under the text.
- An update from Apps4Av shows the popup again and replaces the saved copy.
- Nothing new appears in the popup when you have already tapped `OK`. A message that has expired is not shown in the popup. One already saved stays in `Messages` until you delete it.

---

## 12) Warnings and Troubleshooting Drawer

When warning state is active, a red alert icon appears on MAP top-right.
Tap it to open issues drawer.

Possible issue items:

- GPS permission denied (opens app settings)
- GPS disabled (opens location settings)
- No GPS lock
- Critical data/charts missing (shortcut to Download)
- Data expired (shortcut to Download)
- Terms of Use not signed (opens the Terms popup). This row is listed when the drawer is open and you have not signed
- Runtime exception notices

### iOS: traffic / ADS-B weather / external GPS not appearing

If AvareX shows ownship moving but no traffic, no FIS-B weather, and no external GPS lock from your receiver — even though other apps on the same phone work — iOS has blocked AvareX's local network access.

Fix: `Settings → Privacy & Security → Local Network → AvareX → ON`, then force-quit and relaunch AvareX. See FAQ-16 for full details.

This is the most common cause of "AvareX traffic doesn't work" on iPhone/iPad and only affects iOS, not Android. The same permission is required for `Link` (other AvareX devices on UDP `49090`).

---

## 13) Data Lifecycle and Auto-Update Behavior

- When **DatabasesX** is missing, a line above `Menu` downloads it. After the first GPS fix, that line downloads the Sectional, Plates, CSUP, and Elevation for the region you are in, one at a time. Tap the line to open `Download`. The map stays usable, and the line stays hidden once that region has been downloaded. Other regions and later updates are installed from `MAP` → `Menu` → `Download`. The warning drawer opens that screen when critical data is missing or expired. A failed download also puts the reason in that drawer.
- Charts and databases are stored in the app Documents folder on iOS and Android, and in the app support folder on Windows, macOS, and Linux.
- Weather downloads refresh periodically (10-minute cycle in storage timer).
- Device GPS starts again after you leave AvareX and come back. On macOS, allow location in System Settings if the GPS permission warning stays on.
- GPS source modes (tap `SRC` instrument to cycle):
  - **Auto**: Prefers external GPS when available, falls back to internal after 30s timeout. Shows `Internal-A` or `External-A`.
  - **Internal**: Uses only internal GPS, discards external GPS data. Shows `Internal` with green background.
  - **External**: Uses only external GPS, discards internal GPS data. Shows `External` with blue background.
- Flight status tracks taxi/airborne transitions and accumulates flight time.
- External autopilot/NMEA sentence output is generated continuously while app is running and IO connection exists.
- X-Plane's mapping-app broadcast on UDP `49002` is an external GPS source. See UC-29.
- Track recording continues while Tracks layer is enabled; saves to KML when layer is turned off.

---

## 14) Quick Feature Path Index

| Feature | Path |
|---------|------|
| Download charts/data | `MAP → Menu → Download` |
| Read weather docs / import files | `MAP → Menu → Documents` |
| View saved tracks (KML) | `MAP → Menu → Documents → tracks folder → tap KML file`. See UC-10a |
| Create logbook from track | `Documents → tracks → tap KML → 2D Map → Log Flight` |
| Create folder for documents | `MAP → Menu → Documents → folder icon in app bar` |
| Build or modify plan | `PLAN tab` |
| Delete entire plan | `PLAN tab` → trash icon in the heading, above the edit buttons |
| Change waypoint altitude or delete a waypoint | `PLAN tab` → edit button on the right of the waypoint |
| Insert waypoint before or after a specific row | `PLAN tab` → edit button → **Before** or **After** → `FIND` → select destination |
| File FAA plan | `PLAN → Brief & File` |
| Manage filed plans | `PLAN → Manage` |
| Load reversed plan | `PLAN → Load & Save → 3-dot menu → Load Reversed` |
| Create IFR preferred route | `PLAN → Create → Create IFR Route` |
| Show recent ATC routes | `PLAN → Create → Show IFR ATC Routes` |
| Create, load, or save a plan with AI | `MAP → Menu → Internet → Flight Intelligence` (iOS/Android) |
| Create a GeoJSON shape file with AI | `MAP → Menu → Internet → Flight Intelligence` (iOS/Android). The file is in `MAP → Menu → Documents`. |
| Show plates or CSUP with AI | `MAP → Menu → Internet → Flight Intelligence` (iOS/Android). Flight Intelligence opens the `PLATE` or `CSUP` tab. |
| Ask how to use AvareX with AI | `MAP → Menu → Internet → Flight Intelligence` (iOS/Android). Flight Intelligence reads the Help manual as text. |
| Turn on Weather, Radar, or VSR with AI | `MAP → Menu → Internet → Flight Intelligence` (iOS/Android). Flight Intelligence changes the map. |
| Send plan to / get plan from Avidyne IFD (Wi-Fi) | `PLAN → Transfer` |
| Destination details | Long-press on map or tap the left icon on a FIND row |
| Move the map viewport to a FIND result | `FIND` → long-press the list item |
| Search a street address | `FIND` → `Search` → `!123 Main Street, Beverly, MA!` (internet). See UC-18b |
| Search a GPS coordinate | `FIND` → `Search` → `0422134N,0710012W`. See Section 8.4 |
| Waypoint at bearing and distance | `FIND` → `Search`, or `PLAN` → `Create` → `Create As Entered`, using `BOS270015`. See UC-18c |
| View a KML track | `MAP` → `Menu` → `Documents` → `tracks` → tap the file, or **Import** a `.kml` and tap it. See UC-10a |
| 3D Class B/C/D, restricted, warning, prohibited, and MOA airspace, plus obstacles and runway diagrams | Destination popup `3D` tab (after `Wind`, before `ST`) |
| 3D winds aloft, NEXRAD radar, lightning, icing, and turbulence, with terrain and runway diagrams | Destination popup `3DW` tab (after `3D`, before `ST`) |
| 3D airspace around the aircraft, with terrain, runway diagrams, and ADS-B traffic | `MAP → Menu → 3D` (under `Aircraft & Performance`) |
| 3D winds aloft, NEXRAD radar, lightning, icing, and turbulence around the aircraft | `MAP → Menu → 3D Weather` (under `3D`) |
| PFD on its own screen | `MAP → Menu → PFD` (under `3D Weather`) |
| Draw a holding pattern | Long-press a fix, navaid, or GPS point → `Main` → `Hold` → `Draw on Map`. See UC-30 |
| Show plates for airport | Destination popup `Plates` or `PLATE tab` |
| Show the Chart Supplement for an airport | Destination popup `CSUP` or `CSUP tab` |
| Auto switch plates to the destination airport | `PLATE → Plate Settings → Auto switch to destination Off` (label flips to `Auto switch to destination On`) |
| Airport diagram after landing | `PLATE → Plate Settings → Auto switch to airport diagram on landing Off` (label flips to `Auto switch to airport diagram on landing On`) |
| Get airport satellite view | `PLATE tab → Plate selector → APS-AERIAL VIEW (Get)` |
| Delete airport satellite view | `PLATE tab → Plate selector → APS-AERIAL VIEW → trash icon` |
| Configure aircraft | `MAP → Menu → Aircraft & Performance → My Aircraft tab` |
| Set best glide / sink rate | `MAP → Menu → Aircraft & Performance → My Aircraft tab` (Best Glide Speed, Sink Rate) |
| Set best climb speed and rate | `MAP → Menu → Aircraft & Performance → My Aircraft tab` (Best Climb Speed, Best Climb Rate) |
| Best cruise altitude | `PLAN tab` → floating analytics button → altitude icon under the navigation log table |
| Change aircraft map icon | `MAP → Menu → Aircraft & Performance → My Aircraft tab → icon dropdown` |
| Checklist operations | `MAP → Menu → Check Lists` |
| Save map settings as a profile | `MAP → Map Settings → Profiles` |
| Apply a saved profile | `MAP → Map Settings → Profiles` |
| Emergency mode (glide speed, best runway, checklist, declare) | `MAP → Map Settings → Profiles → Emergency` |
| Choose the Emergency checklist | `MAP → Map Settings → Profiles` heading → `Emergency` tile three-dot menu |
| Weight and balance | `MAP → Menu → Aircraft & Performance → W&B tab` |
| Takeoff performance | `MAP → Menu → Aircraft & Performance → Takeoff tab` (fixed-wing icon only; hidden for helicopter) |
| Landing performance | `MAP → Menu → Aircraft & Performance → Landing tab` (fixed-wing icon only; hidden for helicopter) |
| Cruise performance | `MAP → Menu → Aircraft & Performance → Cruise tab` (fixed-wing icon only; hidden for helicopter) |
| Runway crossing alert | Automatic when `Audible Alerts` is on; uses closest-airport runways |
| Fuel burn in plan | Opening `PLAN` reads fuel flow once from the selected aircraft |
| Logbook + dashboard | `MAP → Menu → Log Book` |
| Logbook statistics | `MAP → Menu → Log Book → Details` |
| Currency status | `MAP → Menu → Log Book → Details` (currency card) |
| Bluetooth pairing/connection | `MAP → Menu → IO` (Android) |
| Follow an X-Plane session | Same Wi-Fi; X-Plane `Settings → Network` → broadcast to all mapping apps. See UC-29 |
| Share the plan with other AvareX devices | `MAP → Menu → Link` |
| Check ADS-B receiver status | `MAP → ADSB instrument` (movable; tap opens ADS-B Status screen) |
| Enable Stratus 3 Open ADS-B Mode | `MAP → ADSB instrument → antenna icon (top-right)` |
| Notes/drawing | `MAP → Menu → Write a Note` |
| Notes with aviation sheet | `MAP → Menu → Write a Note → sheet icon → select template` |
| Notes number keypad | `MAP → Menu → Write a Note → dialpad icon` |
| Pro AI | `MAP → Menu → Internet → Flight Intelligence` or `MAP top-right account icon` (iOS/Android) |
| Translate a NOTAM (Pro) | `Destination popup → NOTAM → Plain English` on a NOTAM (iOS/Android) |
| Cloud account | `MAP → Menu → Internet → Account` (iOS/Android/Windows/macOS) |
| Sign out / delete account | `MAP → Menu → Internet → Account` → **Sign out** or **Delete account** (returns to the sign-in form on the same `Account` screen) |
| Community | `MAP → Menu → Internet → Community` |
| Create a pilot group | `MAP → Menu → Internet → Community → New Group` |
| Join a public group | `MAP → Menu → Internet → Community → Discover → tap group → Join` |
| Approve pending members (owner) | `Community → group → Members tab → Approve / Reject` |
| Edit your pilot profile | `MAP → Menu → Internet → Community → Profile → edit icon` |
| Post a photo to a group | `Community → group → Post → Photo → choose source` |
| Share your current flight plan | `Community → group → Post → Attach plan` |
| Load a shared flight plan into PLAN | `Community → group → tap Load on a post with a route` |
| Reply to a topic | `Community → group → tap topic → Reply` |
| View a topic's discussion thread | `Community → group → tap a topic in the Feed` |
| Apps4Av message | Shown automatically when you open the app (iOS, Android, Windows, macOS). Tap `OK`. Read again at `MAP → Menu → Messages` |
| View notifications | `Community → bell icon` (also shown on the `Community` row in the drawer's `INTERNET` section) |
| Turn reply notifications off / mute a group | `Community → bell icon → gear icon` |
| Aircraft Scheduler | `MAP → Menu → Internet → Scheduler` |
| Create a scheduler (private) | `MAP → Menu → Internet → Scheduler → New Scheduler` |
| Add an aircraft/instructor (owner) | `Scheduler → scheduler → Schedule tab → Add resource` |
| Book a resource | `Scheduler → scheduler → Schedule tab → tap a green slot → Book` |
| View / cancel my reservations | `Scheduler → scheduler → Mine tab` |
| Set booking limits (owner) | `Scheduler → scheduler → tune icon → Booking Rules` |
| Cancel a reservation | `Scheduler → scheduler → Schedule tab → tap reservation → Cancel` |
| Mark a resource out of service (owner) | `Scheduler → scheduler → Schedule tab → tap resource name → Available toggle` |
| Fleet / dispatch board | `Scheduler → scheduler → Dispatch tab` |
| Update hobbs/tach / MX due (owner/dispatcher) | `Scheduler → scheduler → Dispatch → Fleet → aircraft → Update meters / MX` |
| File a squawk | `Scheduler → scheduler → Dispatch → Squawks → File squawk` |
| Create a lesson pack (owner) | `Scheduler → scheduler → Dispatch → Lessons → New lesson pack` |
| Assign student → instructor (owner) | `Scheduler → scheduler → Members → badge icon` |
| Airport Businesses & Reviews | `Destination popup → Business tab` (inline; free; sign-in required) |
| Add an airport business | `Destination popup → Business tab → Add` |
| Add services/fuel/hours to a business | `Business tab → tap listing → Edit details` |
| Set fuel prices for a business | `Business tab → tap listing → Set fuel prices` |
| Review an airport business | `Business tab → tap listing → Reviews → Add` |
| Cloud backup/restore | `MAP → Menu → Internet → Backup/Sync` |
| User Manual (Help) | `MAP → Menu → Help` |
| PFD terrain and synthetic runway | `MAP → Layers → PFD > 0` (Elevation charts for terrain; runway when lined up within 10 NM) |
| Set an OBS course | `MAP → PFD → hold an OBS knob` (double-tap either knob to return to the GPS course) |
| Enable Game TFR overlay | `MAP → Layers → Game TFR slider > 0` |
| Enable Cameras overlay | `MAP → Layers → Cameras slider > 0` (zoom to level 10+, tap a camera icon) |
| CAP Grid overlay | `MAP → Layers → Nav > 0 → CAP Grid slider > 0` (zoom to level 9+) |
| Enable wind vectors | `MAP → Layers → Weather > 0 → Wind Vectors > 0` (use altitude slider, feet MSL) |
| Enable ceiling overlay | `MAP → Layers → Weather > 0 → Ceiling > 0` (use altitude slider, feet MSL) |
| Change traffic volume (S/M/L) | `MAP → Layers → Traffic > 0 → Volume` |
| Show traffic details | `MAP → tap a traffic circle or its label` |
| Change GPS source mode | Tap `SRC` instrument |
| Measure distances | `MAP → Map Settings → Measure Distance Off → long-press map to add points` |
| Measure a span between two fingers | `MAP → two-finger zoom or pan on the chart` (`DTL` instrument) |
| Rubber band waypoints | `MAP → Map Settings → Rubber Banding Off → long-press and drag waypoints` |
| Mute audible alerts | `MAP → Map Settings → Audible Alerts On` (label flips to `Audible Alerts Off`) |
| Night charts in red | `MAP → Map Settings → Night Charts Off` (label flips to `Night Charts On`) |
| Dark theme On / Dark theme Off | `MAP → Map Settings → Dark theme Off` (label flips to `Dark theme On`) |
| Nautical miles or statute miles | `MAP → Map Settings → Nautical Miles / Knots` (label flips to `Statute Miles / MPH`) |
| Terms of Use and privacy | `MAP → Menu → Terms` (also a popup on `MAP` until you sign) |
| Line up instruments | `MAP → Layers → Instruments → Rearrange` |
| North-up / track-up orientation | Tap the `MT` instrument, or `MAP → Map Settings → Track Up Off` (label flips to `Track Up On`; olive instrument = track up) |
| Insert waypoint at position | `PLAN → edit button → Before or After → FIND → select destination` |
| View winds & terrain analysis | `PLAN → floating analytics button → tap diagram for details` |

---

## 15) Step-by-Step Use Cases (Common Scenarios)

> Each use case is a numbered walkthrough you can follow end-to-end. Screen names match the labels in the app, and the screenshots above each step block show the exact place you should be.

### UC-00: Download charts and databases

Without **DatabasesX** the airport database is empty and the FIND/PLAN tabs return no results. The `MAP` tab downloads it when it is missing, then downloads Sectional, Plates, CSUP, and Elevation for the region of your first GPS fix. Use this walkthrough to add another region or to update charts.

![Step 1 — open the drawer with the **Menu** button on MAP](assets/docs/screenshots/04_drawer_menu.png)

1. On the **MAP** tab, tap **Menu** (bottom-left) to open the left drawer.
2. Tap **Download** under the **DATA** section.

![Step 3 — the Download screen with the status summary card and category list](assets/docs/screenshots/05_download_screen.png)

3. Confirm the **cycle** dropdown is on **This Cycle** (use **Next Cycle** only if a new cycle is published and you want to pre-stage it). Use **Main Server** unless it is unreachable; then switch to **Backup Server**.
4. Tap **Databases** to expand it, then tap **DatabasesX** so it shows a download icon (queued).
5. (Optional) Tap **Sectional**, **TAC**, **IFR Low**, **IFR High**, **Plates**, **CSUP**, **Elevation**, etc. to queue the chart products you need.

![Step 5 — Sectional category expanded; tap regions to queue them, then press Download](assets/docs/screenshots/06_download_sectional_expanded.png)

6. Tap individual regions inside each category (e.g. *NE_SEC*, *SE_SEC*) — each tap toggles the queue state (download icon → trash icon → cleared).
7. Press **Download** in the app bar. A progress ring appears next to each item; the **Status Summary Card** updates the **Current / Expired / To Download / To Delete** counts.
8. Wait for downloads to complete before leaving the screen — exiting can abort an in-flight download.
9. To refresh expired data later, just press **Update** instead — it queues every expired item automatically.

---

### UC-01: Connect an external ADS-B/GPS receiver over Wi-Fi UDP

Best when your receiver broadcasts GDL90/NMEA over local network.

1. Power on your ADS-B/GPS receiver.
2. Connect your tablet/phone/computer to the receiver's Wi-Fi network (or same LAN).
3. Open AvareX and go to `MAP`.
4. **iOS only — first launch on a new device**: when iOS shows the *"AvareX would like to find and connect to devices on your local network"* prompt, tap **Allow**. Without this permission iOS will silently drop all ADS-B/GPS UDP packets and traffic/weather will never appear, even though ownship over internal GPS still works. If the prompt was previously dismissed or denied, enable it under `Settings → Privacy & Security → Local Network → AvareX`.
5. Wait for incoming data on supported UDP ports: `4000`, `43211`, or `49002` (automatic listener).
6. **Stratus 3 / 3i only**: if the receiver is not in Open ADS-B mode, open `MAP → ADSB` instrument → **ADS-B Status**, then tap the antenna icon (top-right). Confirm the toast, then wait for the Receiver status to show Connected.
7. Turn on useful map layers:
   - `Traffic`
   - `Weather`
   - `Radar` (internet radar)
8. Verify data:
   - Ownship updates smoothly
   - Traffic symbols appear (if in range)
   - Tap a traffic symbol to see callsign, relative altitude, distance, and the rest of the report
   - Weather products populate
9. If needed, open warning drawer from red icon and resolve GPS/data warnings.

### UC-02: Connect an external ADS-B/GPS receiver over Bluetooth (Android)

1. Open `MAP → Menu → IO`.
2. Wait for device discovery to populate the list.
3. Select your receiver from list.
4. Pair (if needed), then tap **Connect**.
5. Confirm status line shows connected device.
6. Return to map and enable `Traffic` / `Weather` layers as needed.
7. To disconnect: `IO → Disconnect`.

### UC-03: Rubber-band a route directly on the map

Use this to adjust waypoints graphically.

1. Ensure your route has waypoints (`PLAN` tab or destination popup `+Plan`).
2. Go to `MAP`.
3. Tap the **gear** icon to the right of `Menu`, then tap `Rubber Banding Off` to enable it (the row changes to `Rubber Banding On` and is highlighted).
4. Long-press a waypoint marker or label and drag to a new position. The waypoint stays above your finger. Crosses mark nearby airports, navaids, and fixes as you drag.
5. Release to snap to a nearby chart place, or keep the point you released, and rebuild the route.
6. Turn rubber banding off when done to avoid accidental edits.

### UC-04: Build a flight plan from scratch (quick VFR workflow)

There are three ways to add a waypoint to the plan; the fastest for a brand-new VFR plan is **Plan → Create → Create As Entered**, shown below.

![Step 1 — empty PLAN tab; press **Create** at the bottom](assets/docs/screenshots/19_plan_tab_empty.png)

1. Tap the **PLAN** bottom tab. You'll see the empty plan view above (Dist / Crs / Time show `---`, and `No waypoints in plan` is displayed in the body).
2. Press **Create** at the bottom; the Create sub-page appears inline (the **Create** button is highlighted).

![Step 3 — the Create sub-page shown inline in the PLAN tab](assets/docs/screenshots/24_plan_actions_load_save.png)

3. If a different sub-page is showing, tap **Create** in the bottom row to switch.

![Step 4 — Create tab; type a route into the **Route** field](assets/docs/screenshots/25_plan_actions_create.png)

4. Tap into the **Route** text field and type your route as space-separated identifiers (airports, navaids, fixes, airways). Example: `KBOS BOS CMK KHPN`. A bearing-and-distance point is one word, such as `BOS270015` (see UC-18c).
5. Tap **Create As Entered**. The app parses each identifier, looks it up in the database, and returns to the main PLAN view.

![Step 6 — your route now populates with per-leg distance/course/time/altitude; the active leg is highlighted purple with **ACTIVE**](assets/docs/screenshots/22_plan_with_route.png)

6. Verify the totals header (Dist 148, Crs 0, Time 01:15 in the example).
7. Adjust the bottom controls as needed:
   - Cruise speed and fuel flow come from the selected aircraft, read once when PLAN opens
   - Each waypoint **Alt** column is the altitude reached at that waypoint while the airplane is still climbing. After it levels off, Alt stays on that cruise altitude. A short leg keeps climbing on the next leg. Tap the edit button, tap the altitude field to clear it, type a new altitude, and tap Done on the keyboard. The dialog stays open. If the field is empty, Done leaves the current altitude unchanged
   - Open the floating **analytics** button at the bottom right for the Navigation Log. Under the table, the **altitude icon** picks the fastest altitude for the rest of the route, at least 1,000 ft above the terrain in the next 50 miles. A climb waits 50 miles, and a descent can begin 20 miles after the airplane is at that altitude. Climb and descent use best climb speed and rate, and time and fuel use climb speed while the altitude is changing. A short leg shows the altitude reached there. Odd and even thousands follow the course from the first waypoint to the last
   - In that same Navigation Log row, set **Wind Forecast** to `06H / 12H / 24H` (winds aloft window for nav-log calculations)
8. To **reorder** legs: long-press and drag rows. To **set a different leg active**, tap its row. To **change altitude**, **delete**, or **insert a waypoint before or after** a leg, tap the edit button on the right of the row. Changing the altitude on an airway or procedure sets that altitude on every nested fix.
9. To **save** the plan: tap **Load & Save** at the bottom → press **Save** and give it a name.

Alternative add methods (used after the plan exists):

- From **MAP**: long-press near a destination → tap a row in the popup → `+Plan` (insert at current waypoint) or `↓Plan` (append to end).
- From **FIND**: search/select an item → on the destination popup tap `+Plan` or `↓Plan`.
- Tap the edit button on a waypoint row, then **Before** or **After**, to insert *before* or *after* that row (opens FIND; the next selection inserts there, even if another waypoint is ACTIVE).

> See **UC-21** below for using the **navigation log** (floating analytics button) to review leg calculations, winds, and terrain along the route.

### UC-05: Create an IFR route automatically

1. Open `PLAN → Create`.
2. In Route field:
   - Enter route text and use **Create As Entered**, or
   - Enter `DEPART DEST` and use **Create IFR Route**, or
   - Use **Show IFR ATC Routes** to view recent ATC route options.
3. When route is loaded, return to `PLAN` to review/reorder waypoints.

### UC-06: File a flight plan with the FAA

Prereq: register your 1800wxbrief.com email under `PLAN → Brief & File`.

1. Build/verify your route in `PLAN` (see UC-04).
2. Open `PLAN → Brief & File`.

![Brief & File tab — ICAO form fields with quick-fill placeholders on the right; **Get Email Brief** and **Send to FAA** buttons at the bottom-left](assets/docs/screenshots/26_plan_actions_brief_file.png)

3. Fill required fields (aircraft ID/type, rule, departure, destination, route, times, fuel, POB, etc.).
4. Use quick-fill buttons:
   - "Planned" buttons for departure/destination/route from current plan
   - Aircraft buttons (e.g. `N80251`) to fill from stored aircraft profiles
5. Tap:
   - **Get Email Brief** for briefing email, and/or
   - **Send to FAA** to file.
6. Check status indicator (checkmark=success, info icon=error with tooltip).

### UC-07: Activate, close, or cancel an FAA flight plan

1. Open `PLAN → Manage`.

![Manage tab — once filed, plans appear here with state-aware action buttons](assets/docs/screenshots/27_plan_actions_manage.png)

2. Find your plan in the list (color-coded by status).
3. Use action by state:
   - `PROPOSED` (blue): **Depart** (choose time with sunrise/sunset reference) to activate
   - `ACTIVE` (green): **Close** after landing
   - Non-active: **Cancel** if no longer needed

### UC-08: Quickly divert to a nearby airport

1. On `MAP`, long-press near destination area.
2. In popup, review nearby list and tap a candidate airport.
3. Tap `→D` to set Direct-To and center map.
4. Optional:
   - Tap `Plates` for immediate airport diagrams/procedures
   - Add to full route with `+Plan`

### UC-09: Use plates with procedure profile and add procedure to plan

1. Open `PLATE` tab.
2. Select airport (bottom-right selector).
3. Select desired plate (bottom-left selector, color-coded by type).
4. Use procedure menu (plus/road icon):
   - Choose a procedure to show its profile card, draw the **CIFP route** on georeferenced plates (green→yellow→brown→blue→red→orange from final back, matched on the vertical profile), and append it to the plan. Each fix that has an altitude on that profile gets that altitude in the plan **Alt** column.
5. If other IAFs exist for the same chart, tap a **black IAF chip** to switch transition (route and profile update; plan is not duplicated).
6. Fly the approach using the colored route overlay and vertical profile.
7. Keep instruments visible on plate. If the overlay is hidden, tap `PLATE → Plate Settings → Instruments Off` so the label becomes `Instruments On`.
8. Close profile card with X button when done (clears the route overlay).

### UC-10: Save your flown track and retrieve it from Documents

1. In `MAP`, keep `Tracks` layer on during flight (opacity > 0).
2. When done, set `Tracks` layer opacity to `0` in Layers menu.
3. App saves track automatically as KML in Documents/tracks folder.
4. Open `MAP → Menu → Documents → tracks` to access/share file.

### UC-10a: View a KML track file

A KML file is a flight track. Track Viewer draws it on a map, as an altitude profile, and in 3D.

1. Open `MAP` → `Menu` → `Documents`.
2. For a track AvareX recorded, tap the `tracks` folder (UC-10 saves it there when you turn the `Tracks` layer off).
3. To open a file from somewhere else, tap **Import** and choose a `.kml` file. It is copied into the folder you are viewing.
4. **Tap the KML file.** Track Viewer opens on **2D Map** (map icon): the track, a green start marker, and a red end marker, on a topo background.
5. Tap the chart icon for **Altitude Profile**: altitude against distance, with the minimum, maximum, and total distance.
6. Tap the 3D icon for **3D View**: terrain with the track colored from green to red. Drag to pan, pinch to zoom, and use two fingers to rotate. **Reset View** restores the camera.
7. On **2D Map**, tap **Log Flight** to create a logbook entry. The entry fills the route from the nearest airports, the time from the track timestamps or from distance and cruise TAS, and the aircraft from the selected profile.

### UC-10b: Use aviation sheets for IFR clearance copydown

1. On `MAP`, open **Menu** and tap `Write a Note` (under `Flight`).

![Step 2 — the Notes screen opens with a blank canvas](assets/docs/screenshots/16_notes_screen.png)

2. Tap the sheet icon (note_alt) in the app bar.

![Step 3 — sheet picker; CRAFT is selected for IFR clearance copydown](assets/docs/screenshots/17_notes_sheet_picker.png)

3. Select **CRAFT** for IFR clearance fields.

![Step 4 — CRAFT template loaded; fields for Clearance Limit, Route, Altitude, Frequency, Transponder, Remarks, Readback, Notes](assets/docs/screenshots/18_notes_craft_sheet.png)

4. Use the number keypad (dialpad icon) to type frequencies, altitudes, or squawk codes.
5. **Tap on the canvas** to position the typed text exactly where you want it (e.g., next to the frequency field).
6. Use freehand drawing to fill in route or other notes.
7. The sheet auto-saves when you exit or switch sheets.
8. Return anytime to continue where you left off; each sheet maintains its own state.

### UC-11: Import a GeoJSON overlay and display it on map

1. Open `MAP → Menu → Documents`.
2. Tap **Import** and select a `.geojson` file.
3. Open `MAP` and set `GeoJSON` layer opacity > 0.
4. Imported polygons/markers now draw on the map.
5. You can also ask `Flight Intelligence` to create a GeoJSON shape file. Allow modifications if asked, then the file is saved in `Documents`. Tap it, then turn on the `GeoJSON` layer.

### UC-12: Send your plan to, or get a plan from, an Avidyne IFD over Wi-Fi

Exchange flight plans with a panel-mounted Avidyne IFD440/540/550 in either direction.

1. Connect this device to the **same Wi-Fi network** as the IFD (configure the network on the IFD's Maintenance-mode page if needed). **iOS**: grant the **Local Network** permission.
2. Open `PLAN → Transfer`.
3. Under **Avidyne IFD (Wi-Fi)**, wait for the IFD to appear in the list.
4. To **send**: build your route with at least 2 waypoints, then tap **Send** next to the IFD. Wait for the success toast, then **review and activate** the uploaded route on the IFD.
5. To **get**: tap **Get** next to the IFD. AvareX downloads the IFD's flight plan and loads it into the active plan (replacing the current one). Matched waypoints keep their database type; unmatched ones become GPS coordinate points.

### UC-13: Back up and restore app data

1. Open `MAP → Menu → Internet → Backup/Sync`.
2. Sign in if prompted; the `Backup/Sync` screen opens right after.
3. Use:
   - **Backup** (upload icon) to upload local `user.db`
   - **Restore** (download icon) to overwrite local data from cloud copy
4. Confirm prompts carefully (both operations overwrite existing data).
5. Progress percentage shows during transfer.

### UC-14: Get flight help from support

1. Open `MAP` → `Menu` and tap `support@apps4av.com`. That opens an email to support. You can also write to that address from any mail app.
2. Include:
   - Platform/device
   - Receiver type
   - What screen/action failed
   - Any warning drawer messages

### UC-15: Use the CAP Grid overlay for search and rescue

1. Go to `MAP → Layers`.
2. Make sure **Nav** opacity > 0, then set **CAP Grid** opacity > 0 in the sub-list under **Nav**.
3. Zoom to level 9 or higher (grid only renders at sufficient zoom).
4. Grid squares appear with identifiers (e.g., BOS42, SEA123).
5. Use grid coordinates for communication with ground teams or other aircraft.

### UC-16: Choose a different aircraft icon on the map

1. Open `MAP → Menu → Aircraft & Performance`.
2. Go to the **Custom** tab.
3. Select or create an aircraft profile.
4. Use the icon dropdown to select from: plane, helicopter, or canard.
5. Save the aircraft profile.
6. The map will display your selected icon for ownship.

### UC-17: Load a plan in reverse order for a return flight

1. Open `PLAN → Load & Save`.
2. Find your saved outbound plan.
3. Tap the 3-dot menu on the plan.
4. Select **Load Reversed**.
5. The plan loads with waypoints in reverse order, ready for your return trip.

### UC-18: Check your pilot currency status

1. Open `MAP → Menu → Log Book`.
2. Tap the **Details** button.
3. View the Currency Status Card at the top showing:
   - Day currency: 3 landings in last 90 days
   - Night currency: 3 night landings in last 90 days
   - IFR currency: 6 approaches in last 6 months
4. Green = current, Red = not current

### UC-18a: Search and find a destination

The **FIND** tab is the fastest way to locate any airport, navaid, fix, or procedure and act on it.

![FIND tab — Recent button selected; bottom row of filter buttons (Recent / Nearest / Nearest 2K / Nearest 4K)](assets/docs/screenshots/28_find_tab_recent.png)

1. Tap the **FIND** bottom tab.
2. Use one of the four bottom filter buttons:
   - **Recent** — destinations you have viewed before
   - **Nearest** — every airport within range, sorted by distance from current ownship position
   - **Nearest 2K** — same, but only airports with ≥ 2000 ft of usable runway
   - **Nearest 4K** — same, but ≥ 4000 ft of runway

![Nearest filter active — type on the left and distance with bearing on the right of each row](assets/docs/screenshots/29_find_tab_nearest.png)

3. To search by identifier or text, tap into the **Search** field and start typing. Results appear immediately. A street address is UC-18b. A point at a bearing and distance is UC-18c. A GPS coordinate is Section 8.4.

![Search results for `KBOS` — airport at the top with type on the left and distance with bearing on the right; matching procedures listed below](assets/docs/screenshots/30_find_tab_search_kbos.png)

4. Each row supports several actions:
   - **Tap row** — Direct-To that destination and switch to MAP.
   - **Tap the left icon** — open the destination popup with airport info, plates, METAR/TAF, NOTAMs, etc.
   - **Long-press the list item** — move the map viewport to that place and open `MAP`.
   - The type line shows the type on the left and distance with bearing on the right, such as `AIRPORT` and `2 NM 80°`. Distance is `NM` or `miles` from `MAP` → `Map Settings`.
   - **Swipe right-to-left** — delete an entry from the Recent list.
   - For a `GPS` row, the **pencil** icon sets the name shown beside the coordinate.
5. From the destination popup you can:
   - **→D** Direct-To this destination
   - **+Plan** insert into the current plan after the active waypoint
   - **Hold** beside the name and type on the Main tab of a fix, navaid, or GPS point opens the holding-pattern dialog (UC-30)
   - **↓Plan** append to the end of the plan
   - **Plates** (airports) jump to the PLATE tab for that airport, even when it is not the active waypoint
   - **CSUP** (airports) jumps to the CSUP tab for that airport

---

### UC-18b: Search for a street address

`FIND` looks up a street address and returns it as a GPS point. This needs an internet connection.

1. Tap the **FIND** bottom tab.
2. Tap the **Search** field.
3. Type the address with `!` at the start and the end. Keep spaces and commas inside the marks. Example: `!123 Main Street, Beverly, MA!`
4. When the row appears, the bold text is the coordinate and the address is the name beside it. The type line starts with `GPS`.
5. **Tap the row** to Direct-To that point and switch to MAP. **Long-press the row** to move the map viewport to that point and open `MAP`.
6. To put it in the plan, tap the left icon, then `+Plan` or `↓Plan`. If you opened `FIND` from **Before** or **After**, tapping the row inserts the point and returns to `PLAN`.
7. Tap the pencil on the row to rename it.

### UC-18c: Set a waypoint at a bearing and distance

The code is an airport, navaid, or fix (2 to 4 characters), then a 3-digit magnetic bearing, then a 3-digit distance. No spaces. `BOS270015` is magnetic bearing 270 and distance 015 from `BOS`. Use leading zeros (`005` is 5). Distance follows `MAP` → `Map Settings`: nautical miles, or statute miles when that row says `Statute Miles / MPH`. The place must be in the database.

From `FIND`:

1. Tap the **FIND** bottom tab.
2. In **Search**, type the code, for example `BOS270015`.
3. The row is a `GPS` point named with that code.
4. **Tap the row** for Direct-To, **long-press the row** to move the map viewport to that point and open `MAP`, or tap the left icon and use `+Plan` or `↓Plan`. From **Before** or **After**, tapping the row inserts it.

From `PLAN`:

1. Open `PLAN` → `Create`.
2. In **Route**, type the code as one word among the other waypoints. Example: `KBED BOS270015 KBVY`.
3. Tap **Create As Entered**. The point is added as a GPS waypoint.

---

### UC-19: Measure distance and bearing on the map

1. On `MAP`, tap the gear icon, then tap `Measure Distance Off` to enable measure mode (the row changes to `Measure Distance On` and is highlighted).
2. Long-press on the map to place your first point.
3. Long-press again to add additional points.
4. Distance (NM) and bearing (degrees) are shown between points.
5. Tap `Measure Distance On` to disable and clear measurements.
6. For a quick span, zoom or pan the map with two fingers. `DTL` shows the distance between the fingers. Lift either finger and `DTL` shows `---`. That gesture does not open the destination popup or add ruler points.

### UC-20: Insert a waypoint at a specific position in your plan

1. Open `PLAN` tab with an existing route.
2. Find the waypoint you want to insert after.
3. Tap the **edit** button on that waypoint row.
4. Tap **Before** or **After**. The app switches to `FIND` tab.
5. Search for or select the waypoint you want to insert.
6. Tap the row. The new waypoint inserts before or after the edited waypoint, even if another waypoint is ACTIVE.

### UC-21: Get the navigation log (winds & terrain analysis)

The navigation log gives you per-leg headings, magnetic variation, wind correction, ground speed, time, and fuel; plus a wind-and-terrain heat map at planning altitudes.

1. Open the **PLAN** tab.
2. Ensure your route has at least 2 waypoints (build one with **UC-04** if needed).

![Step 3 — PLAN tab; the floating **analytics** button at the bottom right opens the Navigation Log](assets/docs/screenshots/22_plan_with_route.png)

3. Set each waypoint's altitude from the edit button on that row. The **Alt** column shows the altitude at that waypoint. The plan default is 3000 ft.
4. Cruise speed and fuel flow are read once from the selected aircraft when PLAN opens.
5. Tap the floating **analytics** button (graph, tooltip *"Navigation log and terrain"*) at the bottom right. The **Navigation Log** opens as a full-screen dialog.
6. Under the table, set the **Wind Forecast** dropdown (`06H / 12H / 24H`) so wind data matches your departure window. The **altitude icon** in that same row calculates cruise altitudes.

![Navigation Log — per-leg grid (top) and Winds & Terrain En Route diagram (bottom)](assets/docs/screenshots/23_plan_navlog.png)

7. The **per-leg grid** at the top has 13 columns:

   | Col | Meaning |
   |-----|---------|
   | **FM** | From waypoint |
   | **TO** | To waypoint |
   | **AL** | Cruise altitude for that leg (ft). A waypoint **Alt** when set, otherwise the plan **Alt** |
   | **TC** | True course (°) |
   | **VR** | Magnetic variation (°) |
   | **MC** | Magnetic course (°) |
   | **WD** | Wind direction@speed (e.g. `210@53`) |
   | **CA** | Wind correction angle (°) |
   | **MH** | Magnetic heading to fly (°) |
   | **DT** | Distance for this leg (NM/SM) |
   | **GS** | Ground speed for this leg (kt/mph) |
   | **TM** | Leg time (HH:MM) |
   | **FC** | Fuel consumed on this leg (gal) |

   The grid starts at the first plan waypoint and ends at the last. The bottom row of the grid is the **plan total** (sum of DT, TM, FC for the whole route).

   Double-tap the grid to reset zoom; pinch/scroll to focus on a specific leg.

8. Below the forecast and altitude controls, the **Winds & Terrain En Route** diagram is a single combined visualization from the first plan waypoint to the last:
   - Y-axis: altitude bands (0, 3000, 6000, 9000, 12000, 18000 ft)
   - X-axis: position along the planned route from the first waypoint (left) to the last (right)
   - **Wind heat map**: each cell colored by tailwind/headwind component — **green = tailwind**, **red = headwind** (darker = lighter winds, brighter = stronger winds, scaled up to 50 kt)
   - **Cyan altitude line**: the altitude flown. After the altitude icon runs, it climbs and descends at best climb speed and rate and ends at the arrival field elevation
   - **Green/red terrain curve**: terrain elevation; green where it is below that leg's altitude, red where it is at or above it
   - **Cyan tick marks** along the bottom edge: waypoint positions from the first plan waypoint to the last
9. **Tap anywhere on the diagram** to display a tooltip showing:
   - Nearest waypoint (only if your tap is within ~5% of that waypoint's position)
   - Altitude at the tap (snapped to one of the altitude bands)
   - Terrain elevation at that point along the route
   - Course direction
   - Wind direction and speed at that altitude
   - Tailwind/headwind component (kt)
10. Use the **Copy plan to clipboard** icon in the app bar (top-right) to share the per-leg data outside the app.
11. Press **Back** (top-left chevron) to dismiss the dialog and return to the PLAN editor.

> Tip: The route in the screenshot above (`KBOS → BOS → CMK → KHPN`, plan altitude 3000 ft) shows mostly **red** at the cruise band — this means a headwind across the whole route at the chosen altitude. Use the diagram to see if a higher altitude band gets you a tailwind, or change the **Wind Forecast** dropdown to align with your actual departure window.

### UC-22: Calculate takeoff and landing performance

1. Open `MAP → Menu → Aircraft & Performance`.

![Step 2 — pick the aircraft from the dropdown next to the screen title](assets/docs/screenshots/09_aircraft_performance.png)

2. Select your aircraft from the dropdown (built-in or custom). The dropdown is at the top-right of the screen.
3. Go to the **T/O** tab.

![Step 4 — Takeoff tab; results update as you edit the input fields](assets/docs/screenshots/10_aircraft_takeoff.png)

4. Enter current conditions:
   - **Pressure Altitude** (ft)
   - **Temperature** (°C)
   - **Takeoff Weight** (lbs)
   - **Headwind** (use a negative value for a tailwind)
5. View calculated **Ground Roll**, **Over 50ft Obstacle**, and **Density Altitude** distances at the top of the screen.
6. Switch to the **L/D** tab and repeat for landing performance.

![Step 6 — Landing tab uses the same input → result layout](assets/docs/screenshots/11_aircraft_landing.png)

7. Results account for aircraft POH data and any configured correction factors (headwind %, tailwind %, soft-field %) on the **My Aircraft** profile.

### UC-23: Check weight and balance before flight

1. Open `MAP → Menu → Aircraft & Performance`.
2. Select your aircraft from the dropdown.
3. Go to the **W&B** tab.

![W&B tab — green Status Card means both ramp and landing CG are inside the envelope](assets/docs/screenshots/13_aircraft_wnb.png)

4. Enter weights for each station in the table below the chart (passengers, baggage, fuel, plus Landing fuel).
5. The status card shows **Within Limits** (green) or **Outside Limits** (red), with a ✓ or ✗ for ramp and landing rows.
6. Read the CG Envelope chart:
   - Blue dots joined by a line = envelope boundary
   - Large green/red dot = ramp/takeoff CG
   - Large orange/purple dot = landing CG
7. Adjust loading until both dots are inside the envelope.
8. For custom aircraft, use **Edit** to modify envelope points and station definitions. Drag a blue envelope point to move it; the box beside the point shows x/y.
9. If your aircraft uses the **helicopter** map icon, check the lateral CG chart and lateral columns as well; all four CG checks must pass for a green status.

### UC-24: Create a pilot community group

1. Open `MAP → Menu → Internet → Community`.
2. Sign in if prompted.
3. Tap the **New Group** floating action button.
4. Fill in:
   - **Group name** (3–60 characters)
   - **Description** (optional, up to 280 characters)
   - **Home airport** (optional ICAO, e.g. `KBED`)
5. Choose **Visibility**:
   - **Public** — anyone can join immediately.
   - **Private** — discoverable by name, but you approve every new member.
6. Tap **Create Group**. You land on the new group's **Feed** tab as the owner.
7. Tap **Post** to share your first message; optionally attach an airport ICAO to the post.

### UC-25: Join a private pilot group

1. Open `Community → Discover` and search for the group by name.
2. Tap the group to open it. Private groups show a lock icon and the feed is hidden.
3. Tap **Request to Join**. The banner switches to **Requested** and your status is `pending`.
4. The group owner will see your request in the **Members** tab under **Pending requests**.
5. When approved, the **Feed** unlocks and you can post immediately. You can leave at any time with the **Leave** button.
6. To cancel a pending request, tap **Requested** to withdraw it.

### UC-26: Set up an aircraft scheduler and book a flight

1. Open `MAP → Menu → Internet → Scheduler`.
2. Sign in if prompted.
3. Tap the **New Scheduler** floating action button, fill in the name (and optional description/home airport), then tap **Create Scheduler**. Every scheduler is private; you land on the new scheduler as the owner.
4. On the **Schedule** tab, tap **Add resource** to add your aircraft (e.g. `Cessna 172`, tail `N12345`) and any instructors. They appear as rows, with time across the top.
5. (Optional) Tap the **tune** icon in the app bar to open **Booking Rules** and set how many reservations — and how many weekend reservations — each member may hold at once (0 = unlimited). The owner is exempt from these limits.
6. Share the scheduler name with your members; they open `Scheduler → Discover`, search the name, and **Request to Join**. Approve them on the **Members** tab. Use the badge icon to set **Student** / **Instructor** / **Dispatcher** roles and assign students to instructors.
7. On **Dispatch → Fleet**, tap an aircraft and **Update meters / MX** to set hobbs, tach, and inspection due dates for the shared fleet.
8. (Optional) On **Dispatch → Lessons**, create a **lesson pack** of prepaid hours for a student.
9. To book, a member taps a **green** slot on a resource row, picks a **start date/time** and **end date/time** (bookings can span multiple days, up to 14), optionally picks an instructor / lesson pack, then taps **Book**. The slot turns **blue**. Members can review their bookings on the **Mine** tab.
10. If that time is already taken, the member is added to the **backup** queue. If the main reservation is later cancelled, the first backup is promoted automatically.
11. To cancel, tap the reservation block (or use the **Mine** tab) and choose **Cancel**. Only the member who booked it or the owner can cancel a reservation.
12. For discrepancies, use **Dispatch → Squawks → File squawk**. A **Grounding** squawk blocks booking and shows as GROUNDED on the fleet board. For a hard maintenance hold, turn off **Available for booking** from Schedule or Dispatch (owner/dispatcher).

### UC-27: Keep the same plan on a second phone or tablet

1. Join every device to the same Wi-Fi network. On iOS, allow **Local Network** for AvareX.
2. On the device that will be edited, open `MAP → Menu → Link` and tap **Master**.
3. On each other device, open `Link` and tap **Slave**. They appear under **Devices**.
4. Build or change the plan on the master, and tap the waypoint to fly. Each slave loads that plan and sets the same active waypoint, including the current fix on an airway or procedure.
5. Open **Messages** on either device to see the JSON sent (**TX**) and received (**RX**). Tap a row to read it.
6. Tap **Off** on a device to stop following, or to stop sending.

### UC-28: Use Emergency mode

1. Before the flight, choose your aircraft on `Aircraft & Performance` and, if you want your own checklist, pick it on the `Emergency` tile (`Profiles` heading, three-dot menu).
2. If the engine quits, catches fire, or runs out of fuel, fly the airplane first. Then open `MAP → Map Settings → Profiles → Emergency`.
3. Read **A** and fly the best glide speed. The card flashes if you are more than 5 knots away.
4. Read **B**: it shows the runway to glide to, with the red arrow on the map for the landing direction. Tap `LOCK` once you have decided, so it stops changing.
5. Work through **C**, tapping the card for each next step.
6. Use **D** to call on the CTAF or UNICOM shown, or on `121.5`, and set the transponder to `7700`.
7. Tap `EXIT` and confirm to return to the normal map.

### UC-29: Follow an X-Plane session

X-Plane 10.11 and later can drive ownship, the PFD, and traffic without an iPad address stored in the sim. AvareX reads the text X-Plane broadcasts for mapping apps.

1. Join the iPad and the simulator computer to the same Wi-Fi.
2. **iOS**: allow **Local Network** for AvareX (`Settings → Privacy & Security → Local Network → AvareX`). Force-quit AvareX and open it again if you just turned that on.
3. Start a flight in X-Plane. The sim does not transmit until a flight is running.
4. Open `Settings → Network`. Expand **iPhone & iPad** (some X-Plane 12 builds label this **iPhone, iPad, and External Apps**).
5. Turn on **Broadcast to all mapping apps** (older builds say **Broadcast to all copies of ForeFlight**).
6. Open AvareX on `MAP`. Leave the GPS source on `Auto`. Ownship follows the sim.
7. `Traffic` is on by default. Turn it on if it was switched off to see the other aircraft X-Plane is sending.
8. Open `MAP → Menu → PFD` for pitch, roll, and heading.

Quit other EFB apps on the iPad if ownship never moves. They listen on the same UDP port.

If that broadcast checkbox is missing and you can change the sim's settings, add an **Xavion or FlyQ** connection aimed at the iPad's IP and set its port to `4000`. That path sends GDL90 instead.

### UC-30: Draw a holding pattern

`Hold` is on the `Main` tab of a fix, navaid, or GPS point. One hold is drawn at a time.

1. Long-press the place on `MAP` (Measure Distance off), or on `FIND` tap the left icon of that row. The destination popup opens.
2. On `Main`, tap `Hold` beside the name and type.
3. `Inbound` starts as the magnetic course from your position to the fix. When you are already at the fix, it starts as your track. Tap `-10`, `-1`, `+1`, or `+10` to change the course. The number is magnetic.
4. Under `Turns`, choose `Right` (standard) or `Left`.
5. Under `Length (NM)`, choose `1.5`, `2`, `3`, or `4`. The default is `4`. That is the straight leg.
6. Tap `Draw on Map`. The popup closes and `MAP` centers on the fix.
7. The racetrack is purple. The turns are standard rate and use your ground speed, or 90 kt when you are slower than 60. White arrows on the two turns show the direction of flight.
8. An orange dot on the fix is the start of the entry. AvareX picks direct, parallel, or teardrop from your course to the fix. Parallel and teardrop are drawn in orange from the fix, with arrows for the direction of travel. A direct entry draws the racetrack only.
9. To remove it, open `Hold` again and tap `Clear hold`. That button is shown while a hold is on the map.

---

## 16) Resources and Support

- Support: `support@apps4av.com`. Tap that address in the `MAP` menu header to open an email.
- User manual PDF: `https://avarex.apps4av.org/USER_MANUAL.pdf`.
- Store links and platform download details: see `README.md`.
- For in-app issues, always check the MAP warning drawer first (red icon).

---

## 17) Forum-Derived FAQ and Scenarios (Google Groups)

The following FAQs are derived from recent threads in the Apps4Av forum and mapped to the current AvareX workflows.

### FAQ-01: How do I connect an external ADS-B / GPS receiver?

- For Wi-Fi receivers: connect the device to receiver network and AvareX auto-listens on UDP `4000`, `43211`, `49002`.
- **Stratus 3 / 3i**: if traffic/weather never appear, put the unit in Open ADS-B mode from `MAP → ADSB` instrument → antenna icon (top-right) (or via Appareo Stratus Horizon Pro).
- For Bluetooth receivers (Android): `Menu → IO`, pair/connect, then return to map.
- **iOS only**: AvareX must have **Local Network** permission enabled (`Settings → Privacy & Security → Local Network → AvareX`). Without it, iOS silently blocks all ADS-B/GDL90 broadcasts and traffic/weather will never show, even though ownship from the internal phone GPS still works. The first time you launch AvareX after install you should see a prompt — tap **Allow**. See FAQ-16.
- Source threads:
  - GPS source discussion:  
    `https://groups.google.com/g/apps4av-forum/c/e0ujCJQX1s8`
  - In-flight ADS-B issues:  
    `https://groups.google.com/g/apps4av-forum/c/ZP2E9l35Dk8`
  - Android IO functionality:  
    `https://groups.google.com/g/apps4av-forum/c/WI-BcDK7rT0`

### FAQ-02: How do I transfer a plan to or from an external device?

- Connect this device to the **same Wi-Fi network** as your Avidyne IFD.
- Open `PLAN → Transfer` and wait for the IFD to appear.
- To upload: build a route with at least 2 waypoints, then tap **Send**.
- To download the IFD's plan into AvareX: tap **Get** (this replaces the active plan).

**Supported avionics:** Panel-mounted Avidyne IFD440/540/550 units with flight-plan input enabled. On iOS, grant the **Local Network** permission for discovery and upload to work.

If the IFD has an ADS-B receiver, AvareX also picks up its **Capstone** ADS-B traffic and weather automatically over the same Wi-Fi network (Capstone is GDL90 data received on UDP `4000`). See FAQ-16 for the iOS Local Network requirement.

### FAQ-03: Where do I enable new wind/ceiling map features?

- `MAP → Layers → Weather` (opacity > 0)
- In the sub-list that appears under **Weather**, raise **Wind Vectors** or **Ceiling** above 0%
- Use the altitude slider to change the displayed altitude in feet MSL. The label next to the number reads `MSL`. `0 MSL` is zero feet MSL.
- Source threads:
  - New features v83/v84:  
    `https://groups.google.com/g/apps4av-forum/c/qac4-Bb-gVE`  
    `https://groups.google.com/g/apps4av-forum/c/Xvhc9yeE42A`

### FAQ-04: My track logs are empty. How do I save valid KML logs?

- Keep `Tracks` layer ON (opacity > 0) during flight.
- After flight, turn `Tracks` layer OFF (opacity = 0) — this saves KML to Documents/tracks folder and clears active track buffer.
- Open `Documents → tracks` and verify non-empty KML before sharing.
- Tap the KML file to view it in Track Viewer with 2D map, altitude profile, and 3D terrain views.
- Use **Log Flight** button to create a logbook entry directly from the track.
- Source thread:  
  `https://groups.google.com/g/apps4av-forum/c/goPy8KQpfik`

### FAQ-05: Where are FBO/business details?

- In the destination popup, open the **Business** tab (free; sign-in required). The airport's businesses are listed inline; tap one to view and contribute services, fuel, hours, and star reviews per airport (see Section 11.7).
- On the `PLATE` screen, when an airport diagram is active, use the right-side business selector (business icon) to mark a business's location on the diagram. It draws from the same crowd-sourced directory (iOS/Android/Windows/macOS, sign-in required).
- Source thread:  
  `https://groups.google.com/g/apps4av-forum/c/oMOR-gaIqis`

### FAQ-06: What are the colored rings on map?

- In the `Circles` layer:
  - **Dark rings with a white edge**: fixed 2/5/10 NM reference rings; the 10 NM ring is marked with a magnetic compass rose (ticks and labels at the eight major points: `N` / `NE` / `E` / `SE` / `S` / `SW` / `W` / `NW`)
  - **Orange icon**: one minute of travel ahead of the aircraft at the current ground speed, with a white edge, pointing along the track
  - **White ring with an orange halo**: glide circle based on the selected aircraft's best glide speed and sink rate, plus winds aloft, terrain, and altitude. The same ring is drawn on the surface in the 3D view, with a cone from the aircraft down to it
- Source thread:  
  `https://groups.google.com/g/apps4av-forum/c/VJ0S3ejWPC8`

### FAQ-07: My waypoints appear in wrong order. Can I reorder or insert quickly?

- **Reorder**: In `PLAN`, long-press and drag rows to reorder legs.
- **Insert at specific position**: Tap the edit button on a waypoint row, then **Before** or **After** (opens FIND; next selection inserts before or after that waypoint).
- **Set current leg**: Tap a waypoint row.
- Source thread:  
  `https://groups.google.com/g/apps4av-forum/c/T-m4BWZynMg`

### FAQ-08: How do I enter an ATC reroute quickly?

- Open `PLAN → Create`.
- Use **Create As Entered** and paste/type reroute string (space-separated waypoints/airways).
- Then review/reorder in PLAN list if needed.
- Source thread:  
  `https://groups.google.com/g/apps4av-forum/c/ukaXEEhpvS0`

### FAQ-09: Download/cycle issues - what to try first?

- In `Download` screen:
  - Try **This Cycle** vs **Next Cycle**
  - Try **Main Server** vs **Backup Server**
  - Keep download screen open until completion (exiting can abort incomplete downloads)
- Source threads:
  - Cycle download issue:  
    `https://groups.google.com/g/apps4av-forum/c/LS_VaqKEJxw`
  - Background download request:  
    `https://groups.google.com/g/apps4av-forum/c/XcoQzwpCxlw`

### FAQ-10: FAA IFR preferred route tools not working - what now?

- Ensure app is updated to latest release and internet is available.
- Confirm your 1800wxbrief-compatible email is configured.
- Retry via `PLAN → Create` and `Brief & File`.
- Source thread:  
  `https://groups.google.com/g/apps4av-forum/c/0wHqcJT-WiY`

### FAQ-11: Is Flight Intelligence (AI) available on desktop?

- Current Pro AI workflows are targeted for iOS/Android only.
- Access from `MAP → Menu → Internet → Flight Intelligence` or the map account icon (opens Flight Intelligence when signed in, or Account sign-in if not).
- Flight Intelligence reads AvareX data when a question needs it and can search the public web for information AvareX does not store.
- Flight Intelligence can request current app data (plan, aircraft, logbook, GPS, weather, NOTAMs, PIREPs, and related records) when a question needs it, create, load, and save flight plans, create GeoJSON shape files in Documents, open plates on the `PLATE` tab, open Chart Supplement on the `CSUP` tab, turn map layers, weather products, and instruments on or off, read the Help manual as text without pictures, read the user, weather, and main databases, and search the public web only for information AvareX does not store. The first change to saved data or the active plan asks once for permission to modify AvareX internal data. Weather records stay read-only.
- Each signed-in user has a $4 monthly Flight Intelligence limit. Ask stops when that month's use reaches $4. Remaining use is checked before each Flight Intelligence turn.
- Source threads:
  - AI feature thread:  
    `https://groups.google.com/g/apps4av-forum/c/wWZUn6TNG1w`
  - Desktop/pro services request:  
    `https://groups.google.com/g/apps4av-forum/c/XcoQzwpCxlw`

### FAQ-12: Can I use AvareX with X-Plane/simulator feeds?

- Yes. On the same Wi-Fi, turn on X-Plane's **Broadcast to all mapping apps**. AvareX reads that feed on UDP `49002` (position, attitude, and traffic). No iPad IP is entered in the sim. Steps are in UC-29.
- AvareX also accepts NMEA and GDL90 on UDP `4000`, `43211`, and `49002`. An **Xavion or FlyQ** connection aimed at the iPad, port `4000`, is the GDL90 path.
- **iOS**: allow **Local Network** for AvareX, or the broadcast never arrives. See FAQ-16.
- Source thread:  
  `https://groups.google.com/g/apps4av-forum/c/QOfnQ-pkT0w`

### FAQ-13: What is the CAP Grid layer?

- Civil Air Patrol grid overlay for search and rescue operations.
- Shows grid identifiers (e.g., BOS42, SEA123) at zoom level 9+.
- Enable via `MAP → Layers → Nav` opacity > 0, then **CAP Grid** opacity > 0 in the sub-list under **Nav**.
- Covers all US sectional chart areas.

### FAQ-14: How do I view my flight in 3D?

- Record your flight with `Tracks` layer enabled.
- Turn `Tracks` off to save the KML file.
- Open `Documents → tracks` and tap the KML file.
- Use the 3D View icon (AR) to see interactive 3D visualization with terrain and topo map texture.

### FAQ-15: How do I check if I'm current to fly?

- Open `MAP → Menu → Log Book → Details`.
- The Currency Status Card shows your currency for:
  - Day VFR (3 landings in 90 days)
  - Night (3 night landings in 90 days)
  - IFR (6 approaches in 6 months)
- Status is automatically calculated from your logbook entries.

### FAQ-16: On iOS, my ownship moves but I never see traffic from Stratux/Stratus/Echo, even though FltPlanGo and ForeFlight see it on the same phone

This is a Local Network permission issue, not a bug in your receiver or in AvareX's traffic engine.

Since iOS 14, Apple silently blocks all incoming UDP broadcasts (including GDL90 traffic on UDP `4000`, ForeFlight on `43211`, X-Plane on `49002`, and AvareX Link on `49090`) until the user grants the **Local Network** permission. The internal phone GPS keeps working, so ownship still moves and the map looks correct — that's the trap. ADS-B traffic, ADS-B weather (NEXRAD/METAR/TAF/AIRMET/SIGMET via FIS-B), and external GPS lock from your receiver will all be missing.

Fix:

1. On the iPhone/iPad, open `Settings → Privacy & Security → Local Network`.
2. Find **AvareX** in the list and turn the toggle **ON**.
3. Force-quit AvareX (swipe up from app switcher) and relaunch it.
4. Make sure the device's Wi-Fi is joined to the receiver's network (e.g. `stratux`, `Stratus-XXXX`, `EchoUAT-XXXX`).
5. Open `MAP`. `Traffic` is on by default; turn it on if it was switched off. Traffic should appear within a few seconds.

If **AvareX** is not listed at all under `Local Network`, you are running an older build that predates the Local Network entitlement — update to the latest AvareX from the App Store.

Notes:

- This setting is per-app and per-device; each iPhone and iPad must be configured separately.
- A factory reset of network settings or "Reset Location & Privacy" will clear this — you'll need to re-enable it.
- This does not affect Android. Android handles Wi-Fi UDP without an extra runtime permission, which is why the same Stratux works fine with AVARE on Android.
- AvareX always listens on UDP `4000` (Stratux/Stratus/Echo GDL90, and Avidyne IFD Capstone), `43211` (ForeFlight), and `49002` (X-Plane's mapping-app broadcast, plus NMEA and GDL90). There is no port to configure inside the app — if data is reaching the phone over Wi-Fi and Local Network is allowed, AvareX will pick it up.

---

## AvareX Releases

**1.0.167**

- Restyle the waypoint edit dialog with **Change altitude**, a red **Delete** button, and **Before** and **After** buttons with a plus icon.
- Clear the altitude field when it is tapped, leave the current altitude unchanged if Done is used on an empty field, and keep the dialog open after setting altitude.
- Gray out delete and insert on the edit dialog for a fix inside an airway or procedure.
- Change the altitude on an airway or procedure and set that altitude on every nested fix. A nested fix can still be changed on its own.
- Change the altitude of a nested fix when a procedure or airway is the first waypoint.
- Tap an airway or procedure row on `PLAN` to show or hide its nested waypoints.
- Turn the airway or procedure name red on `PLAN` when it does not fit the neighboring waypoints.
- Show passed and current `PLAN` rows with the same background as the other rows. The current waypoint name stays purple with an **ACTIVE** badge.
- Measure the active `PLAN` waypoint, including the first one, from GPS position, and add the remaining legs in the totals.
- Use the last airport's field elevation for that waypoint's Alt.
- Show the Navigation Log from the first plan waypoint to the last, with totals and winds and terrain for the whole plan.
- Use the same empty-message layout as `No plates available` for `No saved plans`, the Navigation Log with no waypoints, the altitude profile with no route, IFR ATC routes when none are found, `PLAN → Manage` with no filed plans, Log Book with no entries, Support Messages with no saved notices, Scheduler Discover and My Schedulers, Community screens with no content, the long-press `Business` tab with no listings, `Check Lists` with no checklists, and `My Aircraft` with no saved profiles.
- Delete a `My Aircraft` profile with the same slide **Delete** used in `Documents`, placed left of the edit icon.
- Make the `Check Lists` **Delete** control larger and easier to slide.

**1.0.166**

- Show Dist, Crs, Time, and Alt on `PLAN`. Ground speed and fuel stay on the Navigation Log.
- Change altitude, delete a waypoint, and insert a waypoint before or after a row from the waypoint edit dialog.
- Insert the next `FIND` selection before or after the edited waypoint.
- Remove the insert button from `PLAN`.
- Open the Navigation Log from a floating button at the bottom right of `PLAN`.
- Move `Wind Forecast` and the altitude icon to the Navigation Log, under the table.
- Tighten the destination popup action row.
- Keep the waypoint edit dialog usable when the keyboard opens on `PLAN` in landscape.

**1.0.165**

- Align the `PLAN` totals Dist, GSpd, Crs, Time, Fuel, and Alt with the waypoint rows.
- Move the altitude icon to the right center of `PLAN`.
- Match the empty-tab messages on `PLAN`, `FIND`, `PLATE`, and `CSUP`.
- Show the `FIND` type on the left and distance with bearing on the right of each row.

**1.0.164**

- Download the user manual from the AvareX website when `Help` is opened.
- Show a spinner while `Help` downloads the user manual.
- If `Help` cannot download the user manual, open this version's saved copy when one is in `Documents`.

**1.0.163**

- Add a `DTL` instrument that shows the distance between two fingers on `MAP`.
- Keep a rubber-banded waypoint above the finger while you drag it.
- Enlarge the ruler distance and bearing labels.
- Make `FIND`, `PLAN`, and destination popup action buttons taller.
- Move the altitude icon to the top right of the `PLAN` header.
- Enlarge the `PLATE` airport selector text.
- Show `No plates available` when the selected airport has no downloaded plates. A downloaded `APS-AERIAL VIEW` counts as a plate.
- Download the user manual from the AvareX website when `Help` is opened.
- Bug fixes.

