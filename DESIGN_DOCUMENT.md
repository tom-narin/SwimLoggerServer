# SwimLogger Pro: Mobile & Cloud Migration Design Document

## 1. Executive Summary
This document outlines the transition of the SwimLogger Pro platform from a local Node.js JSON-based server to a robust, mobile-first, cloud-integrated architecture. The evolution focuses on professional training management (Periodization), local-first data integrity, and personal cloud backup integration.

## 2. System Architecture: "Hybrid Sync" Model
To ensure high performance at the pool (where connectivity may be unstable), the system utilizes a **Local-First, Cloud-Synced** architecture.

### 2.1 Component Overview
*   **Edge Gateway (Node.js):** Remains the low-latency bridge between ESP32 hardware and the Mobile App via Socket.IO.
*   **Mobile App (Flutter/React Native):** The primary UI for coaches. It manages a local SQLite database for offline operations.
*   **Cloud Backup Layer:** Utilizes Personal Cloud Storage APIs (Google Drive/OneDrive) to store encrypted database snapshots, ensuring data sovereignty without requiring a custom backend.

## 3. Database Schema (SQL-Compliant)
The schema is designed for relational integrity, allowing for future migration to enterprise databases like PostgreSQL or Supabase.

### 3.1 Athlete & Competition Management
*   **Table: `swimmers`** (id, name, dob, gender)
*   **Table: `competitions`** (id, name, location, date, swimming_type [Pool/OpenWater], course_length [Numeric], unit [Meters/Yards/Custom])
*   **Table: `relay_teams`** (id, competition_id, event_name, total_time_ms)
*   **Table: `relay_members`** (id, relay_id, swimmer_id, leg_order [1-4])

### 3.2 Stroke & Event Logic
*   **Strokes:** Supported types: `FREESTYLE`, `BUTTERFLY`, `BACKSTROKE`, `BREASTSTROKE`, `IM`.
*   **IM Logic:** Automated lap categorization for Individual Medley:
    1. Butterfly -> 2. Backstroke -> 3. Breaststroke -> 4. Freestyle.
*   **Distances:** Standard (50, 100, 200, 400, 800, 1500) and **Custom  / Open Water** distances (e.g., 5km, 10km).

### 3.4 Advanced Race Analysis (Elite Mode)
*   **Table: `race_analyses`**
    *   `id` (UUID, PK), `lap_id` (FK)
    *   **Underwater Phase:** `underwater_time` (Time from start/turn to breakout), `underwater_distance` (m).
    *   **Speed Zones:** `time_15m`, `time_25m`, `time_35m` (Specific split times for breakout efficiency).
    *   **Velocity:** `average_velocity` (m/s) calculated per zone.

### 3.5 Biomechanical Analysis & Video
*   **Table: `stroke_analyses`**
    *   `id` (UUID, PK), `lap_id` (FK)
    *   `stroke_count` (Manual input or Video-derived)
    *   **Calculation:** `Stroke Rate (SR)` = `(Stroke Count / Time) * 60` (Cycles/min)
    *   **Calculation:** `Distance per Stroke (DPS)` = `Pool Length / Stroke Count` (Meters/Stroke)
*   **Table: `video_metadata`**
    *   `id` (UUID, PK), `swimmer_id` (FK), `result_id` (FK)
    *   `local_path` (String), `cloud_url` (String)
    *   `start_sound_frame` (Int), `feet_off_frame` (Int), `breakout_frame` (Int)
    *   **Calculation:** `Reaction Time` = `(feet_off_frame - start_sound_frame) / fps`

### 3.6 Storage & Sync Logic
*   **Video Scrubbing:** High-precision (0.01s) frame navigation for identifying key race events.
*   **Overlay Engine:** Dynamic generation of text overlays (e.g., "RT: 0.65s", "15m: 6.2s") for video export.
*   **Personal Cloud:** Automatic offloading of large video files to Google Drive/OneDrive after metadata extraction.

### 3.2 Training Periodization (Macro/Meso Structure)
*   **Table: `macro_cycles` (Seasons)**
    *   `id` (UUID, PK), `name`, `start_date`, `end_date`, `goal_description`
*   **Table: `meso_cycles` (Training Blocks)**
    *   `id` (UUID, PK), `macro_id` (Foreign Key), `name`, `focus` (Endurance, Speed, Technique, Taper)
*   **Table: `sessions` (Daily Workouts)**
    *   `id` (UUID, PK), `meso_id` (FK), `date`, `pool_length` (25m/50m), `status` (Planned, Completed)

### 3.3 Performance Telemetry
*   **Table: `laps_raw`**
    *   `id` (UUID, PK), `session_id` (FK), `swimmer_id` (FK), `lap_number` (Int), `split_time_ms` (BigInt), `timestamp` (DateTime)

## 4. Advanced Features

### 4.1 Personal Cloud Sync (GDrive/OneDrive)
*   **Mechanism:** The app generates a nightly `.sqlite` backup or a `.zip` containing session JSONs.
*   **Sync Logic:** On app launch, the system compares the "Last Modified" metadata of the cloud file vs. local file. If the cloud is newer (e.g., updated from a different tablet), it offers a "Restore/Merge" option.

### 4.2 Analytics & Graphing Engine
*   **Pace Analysis:** Calculates fatigue curves using linear regression on lap splits.
*   **Volume Tracking:** Aggregates total meters swam across meso-cycles to ensure alignment with the periodization plan.
*   **Visualization:** Employs Bezier curves for smoothing split-time trends and stacked bar charts for volume distribution.

## 5. Security & Privacy
*   **Local Encryption:** The local SQLite database can be encrypted using SQLCipher.
*   **Auth:** Leverages OAuth2 for Google/Microsoft account integration, ensuring the developer never sees the user's private data.

---
*Created on March 2, 2026*
