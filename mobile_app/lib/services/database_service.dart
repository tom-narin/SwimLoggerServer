import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();
  static Database? _database;

  DatabaseService._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    _database = await _initDB('swim_logger_elite.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    String dbPath;
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      final appSupportDir = await getApplicationSupportDirectory();
      dbPath = appSupportDir.path;
    } else {
      dbPath = await getDatabasesPath();
    }
    
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE results ADD COLUMN timestamp TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE swimmers ADD COLUMN max_hr INTEGER');
    }
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const boolType = 'INTEGER NOT NULL';
    const integerType = 'INTEGER NOT NULL';
    const floatType = 'REAL NOT NULL';
    const nullableText = 'TEXT';
    const nullableInt = 'INTEGER';
    const nullableFloat = 'REAL';

    // 1. SWIMMERS
    await db.execute('''
      CREATE TABLE swimmers (
        id $idType,
        name $textType,
        dob $nullableText,
        gender $nullableText,
        height $nullableFloat,
        weight $nullableFloat,
        max_hr $nullableInt,
        notes $nullableText
      )
    ''');

    // NEW: GROUPS
    await db.execute('''
      CREATE TABLE groups (
        id $idType,
        name $textType,
        description $nullableText
      )
    ''');

    await db.execute('''
      CREATE TABLE group_members (
        group_id $textType,
        swimmer_id $textType,
        PRIMARY KEY (group_id, swimmer_id),
        FOREIGN KEY (group_id) REFERENCES groups (id) ON DELETE CASCADE,
        FOREIGN KEY (swimmer_id) REFERENCES swimmers (id) ON DELETE CASCADE
      )
    ''');

    // 2. COMPETITIONS & EVENTS
    await db.execute('''
      CREATE TABLE competitions (
        id $idType,
        name $textType,
        location $nullableText,
        date $textType,
        type $textType, -- Pool or Open Water
        course_length $floatType, -- Supports 25, 33.3, 50, etc.
        unit $textType -- Meters or Yards
      )
    ''');

    await db.execute('''
      CREATE TABLE competition_events (
        id $idType,
        competition_id $textType,
        stroke $textType, -- FLY, BACK, BREAST, FREE, IM
        distance $integerType,
        is_relay $boolType,
        FOREIGN KEY (competition_id) REFERENCES competitions (id) ON DELETE CASCADE
      )
    ''');

    // 3. RELAYS
    await db.execute('''
      CREATE TABLE relay_teams (
        id $idType,
        event_id $textType,
        team_name $textType,
        FOREIGN KEY (event_id) REFERENCES competition_events (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE relay_members (
        id $idType,
        relay_id $textType,
        swimmer_id $textType,
        leg_order $integerType,
        FOREIGN KEY (relay_id) REFERENCES relay_teams (id) ON DELETE CASCADE,
        FOREIGN KEY (swimmer_id) REFERENCES swimmers (id) ON DELETE CASCADE
      )
    ''');

    // 4. TRAINING PERIODIZATION
    await db.execute('''
      CREATE TABLE macro_cycles (
        id $idType,
        name $textType,
        start_date $textType,
        end_date $textType,
        goal $nullableText
      )
    ''');

    await db.execute('''
      CREATE TABLE meso_cycles (
        id $idType,
        macro_id $textType,
        name $textType,
        focus $textType,
        duration_weeks $integerType,
        FOREIGN KEY (macro_id) REFERENCES macro_cycles (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE sessions (
        id $idType,
        meso_id $nullableText, -- Optional for unscheduled sessions
        date $textType,
        pool_length $floatType,
        is_completed $boolType,
        FOREIGN KEY (meso_id) REFERENCES meso_cycles (id) ON DELETE CASCADE
      )
    ''');

    // 5. PERFORMANCE RESULTS & LAPS
    await db.execute('''
      CREATE TABLE training_sets (
        id $idType,
        session_id TEXT,
        order_index $integerType,
        reps $integerType,
        distance $integerType,
        stroke $textType,
        interval_seconds $integerType,
        energy_zone $textType,
        description $nullableText,
        FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE results (
        id $idType,
        event_id $textType,
        swimmer_id $nullableText,
        relay_team_id $nullableText,
        total_time_ms $integerType,
        rank $nullableInt,
        timestamp $nullableText,
        FOREIGN KEY (event_id) REFERENCES competition_events (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE laps (
        id $idType,
        session_id $nullableText,
        result_id $nullableText,
        swimmer_id $textType,
        lap_number $integerType,
        split_time_ms $integerType,
        timestamp $textType,
        FOREIGN KEY (session_id) REFERENCES sessions (id) ON DELETE CASCADE,
        FOREIGN KEY (result_id) REFERENCES results (id) ON DELETE CASCADE,
        FOREIGN KEY (swimmer_id) REFERENCES swimmers (id) ON DELETE CASCADE
      )
    ''');

    // 6. ELITE RACE ANALYSIS (15/25/35m, Underwater)
    await db.execute('''
      CREATE TABLE race_analyses (
        id $idType,
        lap_id $textType,
        underwater_time_ms $nullableInt,
        time_15m_ms $nullableInt,
        time_25m_ms $nullableInt,
        time_35m_ms $nullableInt,
        FOREIGN KEY (lap_id) REFERENCES laps (id) ON DELETE CASCADE
      )
    ''');

    // 7. BIOMECHANICAL ANALYSIS (Stroke Rate, DPS)
    await db.execute('''
      CREATE TABLE stroke_analyses (
        id $idType,
        lap_id $textType,
        stroke_count $integerType,
        stroke_rate $floatType, -- Cycles per minute
        dps $floatType, -- Meters per stroke
        FOREIGN KEY (lap_id) REFERENCES laps (id) ON DELETE CASCADE
      )
    ''');

    // 8. VIDEO METADATA & REACTION TIME
    await db.execute('''
      CREATE TABLE video_metadata (
        id $idType,
        lap_id $textType,
        local_path $textType,
        cloud_url $nullableText,
        start_sound_frame $nullableInt,
        feet_off_frame $nullableInt,
        reaction_time $nullableFloat,
        FOREIGN KEY (lap_id) REFERENCES laps (id) ON DELETE CASCADE
      )
    ''');
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}
