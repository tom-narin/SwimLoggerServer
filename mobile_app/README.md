# SwimLogger Elite - Technical Documentation

SwimLogger Elite is a high-performance timing and periodization platform for competitive swimming. It integrates real-time hardware data from ESP32 timing units and Bluetooth wearable devices into a unified coaching dashboard.

## 1. UI/UX Design

The application uses a **Responsive Hybrid Layout** that adapts based on the device's form factor and orientation.

### Key Layout Features:
*   **Dynamic View Switching:** 
    *   **Portrait (Phone):** Uses a `ReorderableListView` for single-handed operation. Long-press to drag and drop timers.
    *   **Landscape/Tablet:** Switches to a `GridView` (2 or 3 columns) to maximize visibility of multiple lanes simultaneously.
*   **SwimmerCard Compact Mode:** 
    *   When in grid view, cards automatically enter "Compact Mode." 
    *   Font sizes and padding are reduced.
    *   Lap history is moved into a 2-column scrollable grid limited to 2 rows (4 laps) to save vertical space.
*   **Performance Optimizations:**
    *   **Selective Rebuilds:** Uses `Selector` widgets to ensure that high-frequency timer updates (10Hz) only rebuild the specific text elements of active timers, rather than the whole screen.
    *   **Repaint Boundaries:** The main clock display is wrapped in a `RepaintBoundary` to isolate canvas painting from the rest of the UI tree.

---

## 2. UML Architecture Diagram

```mermaid
graph TD
    subgraph UI_Layer
        DP[DashboardPage] --> SC[SwimmerCard]
        HV[HistoryView]
    end

    subgraph State_Management
        TP[TimerProvider] -- notifyListeners --> DP
        TP -- select --> SC
    end

    subgraph Services
        WS[WearableService] -- HR/Strokes --> TP
        MS[MobileServer] -- WebSocket Data --> TP
        DB[DatabaseService] -- Persistence --> TP
        AS[AudioService] -- Voice Coaching --> TP
    end

    subgraph External_Hardware
        E32[ESP32 Timing Unit] -- WiFi/WS --> MS
        GW[Garmin Watch] -- Bluetooth --> WS
        PS[Polar/COROS HR] -- Standard BLE --> WS
    end
```

---

## 3. Database Relationship Diagram (ERD)

The system uses a relational SQLite schema optimized for performance and cascade deletions.

```mermaid
erDiagram
    SWIMMERS ||--o{ RESULTS : "achieves"
    SWIMMERS ||--o{ LAPS : "swims"
    GROUPS ||--o{ GROUP_MEMBERS : "contains"
    SWIMMERS ||--o{ GROUP_MEMBERS : "belongs to"
    
    COMPETITIONS ||--o{ COMPETITION_EVENTS : "hosts"
    COMPETITION_EVENTS ||--o{ RESULTS : "has"
    
    SESSIONS ||--o{ TRAINING_SETS : "defines"
    SESSIONS ||--o{ LAPS : "records"
    
    RESULTS ||--o{ LAPS : "contains"
    
    LAPS ||--o| STROKE_ANALYSES : "analyzed by"
    LAPS ||--o| RACE_ANALYSES : "analyzed by"
    LAPS ||--o| VIDEO_METADATA : "linked to"
```

### Table Schema Updates (v2):
*   **Results:** Added `timestamp` (TEXT) for historical tracking.
*   **Laps:** Added `timestamp` (TEXT) and `session_id` (FK) for periodization links.
*   **Swimmers:** Added `dob`, `height`, `weight` for bio-metric normalization.

---

## 4. Technical Integration Details

### Garmin Wearable Bridge
The Garmin integration requires a companion app on the watch.
1.  **Communication:** Uses `watch_connectivity_garmin` via the Garmin Connect Mobile bridge.
2.  **Data Stream:** Streams `heartRate`, `strokeCount`, and `lapEvents` in real-time.
3.  **Remote Control:** The phone can trigger `START/STOP` on the watch to ensure synchronized timing.

### Universal BLE (Heart Rate)
*   **Service:** Heart Rate Service (`0x180D`).
*   **Characteristic:** Heart Rate Measurement (`0x2A37`).
*   **Compatible Devices:** Polar H10, OH1, Verity Sense, COROS (Broadcast Mode), Garmin Straps, Wahoo TICKR.

### Windows Support (FFI)
*   Uses `sqflite_common_ffi` for desktop SQLite support.
*   Requires `nuget.exe` for `flutter_tts` dependency management during build.
