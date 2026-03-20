# OceanScope

OceanScope is a SwiftUI-first iOS marine intelligence dashboard that combines tuna PFZ context with navigation safety layers. The app now targets the local OceanAgent FastAPI backend by default at `http://127.0.0.1:8000`, while previews still use bundled mock data so the UI remains easy to iterate on inside Xcode.

## Project Overview

- Platform: iOS 17+, Swift 5.10+, SwiftUI, MapKit, Charts, SwiftData
- Architecture: MVVM with provider-based services and a lightweight `AppContainer`
- Core experiences:
  - Overview dashboard with PFZ and navigation posture summaries
  - PFZ tab with oceanographic layers, map inspection, legend, and demo PFZ scoring
  - Navigation tab with weather/sea-state layers, storm tracking, alert list, and demo risk scoring
  - Favorites, Settings, and About/data-source screens

## Architecture

- `App/`
  - App entry, root tab shell, dependency container
- `Core/`
  - `Theme/`: color system and card styling
  - `Networking/`: API configuration and `URLSession` client
  - `Persistence/`: SwiftData container, favorites repository, preferences store
  - `Utilities/`: scoring engines, formatting, JSON loading, preview helpers
- `Models/`
  - Layer enums, snapshots, grid points, alerts, storms, risk summaries, point detail models
- `Services/`
  - `Protocols/`: `PFZDataProviding`, `MarineWeatherProviding`, `AlertsProviding`
  - `Mock/`: bundled JSON-backed providers used for previews and fallback development
  - `API/`: OceanAgent-backed providers hitting `/api/v1/*`
- `Features/`
  - `Overview/`, `PFZ/`, `Navigation/`, `Favorites/`, `Settings/`
- `Components/`
  - Reusable cards, map renderer, legend views, charts, badges
- `Resources/`
  - `MockData/`: runtime JSON datasets
  - `PreviewContent/`: preview notes

## Folder Structure

```text
OceanScope/
├── App/
├── Components/
├── Core/
│   ├── Networking/
│   ├── Persistence/
│   ├── Theme/
│   └── Utilities/
├── Features/
│   ├── Favorites/
│   ├── Navigation/
│   ├── Overview/
│   ├── PFZ/
│   └── Settings/
├── Models/
├── Resources/
│   ├── MockData/
│   └── PreviewContent/
└── Services/
    ├── API/
    ├── Mock/
    └── Protocols/
```

## Mock Data

- `pfz_snapshot.json`
  - Oceanographic grid-point data for SST, chlorophyll, SLA, current, salinity, mixed layer depth, and oxygen
- `marine_snapshot.json`
  - Weather and sea-state grid-point data for wind, gust, wave, current, pressure, and precipitation
- `storms.json`
  - Tropical systems for the Navigation storm tracker
- `alerts.json`
  - Active marine alerts for the warning list and risk model
The app still computes the demo PFZ score and demo navigation risk client-side, but the default runtime now pulls PFZ and navigation snapshots from the backend adapter routes in `~/OceanAgent/backend`.

## How To Run

1. Start the backend from [`~/OceanAgent`](/Users/zhaoyu/OceanAgent):

```bash
cd /Users/zhaoyu/OceanAgent
/usr/local/bin/python3.12 -m venv .venv312
.venv312/bin/pip install --trusted-host pypi.org --trusted-host files.pythonhosted.org -r requirements.txt
.venv312/bin/uvicorn backend.main:app --host 127.0.0.1 --port 8000
```

2. Open [`OceanScope.xcodeproj`](/Users/zhaoyu/Desktop/中星海洋/OceanAgentIOS/OceanScope.xcodeproj) in Xcode.
3. Select the `OceanScope` scheme.
4. Build for an iOS 17+ simulator or device.
5. Launch. The app connects to the local OceanAgent API by default.

## How To Swap From Mock To API Services

1. Open [`AppConfiguration.swift`](/Users/zhaoyu/Desktop/中星海洋/OceanAgentIOS/OceanScope/Core/Networking/AppConfiguration.swift).
2. Change `serviceBackend` between `.api` and `.mock`.
3. Update `baseURL` in the same file if the backend is not on `127.0.0.1:8000`.

The local OceanAgent repo now exposes app-friendly adapter routes that match the Swift `Codable` models:

- `GET /api/v1/pfz/grid?date=YYYY-MM-DD&layer=sst`
- `GET /api/v1/pfz/point?lat=...&lon=...&date=...`
- `GET /api/v1/nav/grid?date=...&layer=windSpeed`
- `GET /api/v1/nav/point?lat=...&lon=...&date=...`
- `GET /api/v1/storms/current`
- `GET /api/v1/alerts/active`

These routes are implemented in [`~/OceanAgent/backend/main.py`](/Users/zhaoyu/OceanAgent/backend/main.py) and [`~/OceanAgent/backend/services/oceanscope_adapter.py`](/Users/zhaoyu/OceanAgent/backend/services/oceanscope_adapter.py).

## Persistence

- Favorites: SwiftData via `FavoriteLocation`
- Recent PFZ layer, recent navigation layer, selected date, unit preference: `UserDefaults` through `AppPreferencesStore`

## Future Extension Ideas

- Replace point-cell rendering with raster tiles, WMS, or vector field overlays
- Add along-track route sampling and ETA-aware hazard scoring
- Support backend-delivered PFZ/risk scores and uncertainty intervals
- Add offline snapshot packs and cache expiration policies
- Expand tests around provider decoding, favorites persistence, and view models
