import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../models/live_swimmer.dart';
import 'mobile_server.dart';
import 'audio_service.dart';
import 'database_service.dart';
import 'wearable_service.dart';

/// Central state manager for the SwimLogger application.
/// Handles WebSocket data from ESP32 units, Bluetooth data from wearables (Garmin/Polar),
/// and manages the live stopwatch loop for all active swimmers.
class TimerProvider with ChangeNotifier {
  late MobileServer _server;
  late WearableService _wearable;
  final AudioService _audio = AudioService();
  final DatabaseService _db = DatabaseService.instance;
  final _uuid = const Uuid();

  /// Map of active swimmers on the dashboard, keyed by unique ID.
  final Map<String, LiveSwimmer> _swimmers = {};

  /// Ordered list of swimmer IDs to maintain UI positions and support reordering.
  final List<String> _swimmerOrder = [];

  String? _phoneIP;
  final Map<String, List<Map<String, String>>> _groups = {};
  List<Map<String, dynamic>> _allSwimmersFromDB = [];

  double _globalPoolLength = 50.0;
  double get globalPoolLength => _globalPoolLength;
  set globalPoolLength(double val) {
    _globalPoolLength = val;
    notifyListeners();
  }

  List<LiveSwimmer> get orderedSwimmers => _swimmerOrder
      .where((id) => _swimmers.containsKey(id))
      .map((id) => _swimmers[id]!)
      .toList();

  String? get phoneIP => _phoneIP;
  Map<String, List<Map<String, String>>> get groups => _groups;
  List<Map<String, dynamic>> get allSwimmersFromDB => _allSwimmersFromDB;

  bool get isMuted => _audio.isMuted;
  set isMuted(bool val) {
    _audio.isMuted = val;
    notifyListeners();
  }

  String get startCommand => _audio.startCommand;
  set startCommand(String val) {
    _audio.startCommand = val;
    notifyListeners();
  }

  double get beepPitch => _audio.beepPitch;
  set beepPitch(double val) {
    _audio.beepPitch = val;
    notifyListeners();
  }

  double get minStartDelay => _audio.minStartDelay;
  set minStartDelay(double val) {
    _audio.minStartDelay = val;
    notifyListeners();
  }

  double get maxStartDelay => _audio.maxStartDelay;
  set maxStartDelay(double val) {
    _audio.maxStartDelay = val;
    notifyListeners();
  }

  TimerProvider() {
    _server = MobileServer(onMessageReceived: _handleIncomingData);
    _wearable = WearableService(
      onHeartRateReceived: _handleWearableHR,
      onGarminDataReceived: _handleGarminData,
    );
    // Bridge to Garmin Connect IQ app via Bluetooth
    _wearable.initializeGarmin("YOUR-GARMIN-APP-ID-HERE");

    _startInternalServer();
    _startStopwatchLoop();
    _loadData();
    addBlankTimer();
  }

  /// Processes Heart Rate data from standard BLE sensors (Polar, COROS).
  void _handleWearableHR(String deviceId, int bpm) {
    if (_swimmerOrder.isNotEmpty) {
      final s = _swimmers[_swimmerOrder.first];
      if (s != null) {
        s.heartRate = bpm;
        notifyListeners();
      }
    }
  }

  /// Processes complex bio-metrics and events from Garmin Connect IQ watches.
  void _handleGarminData(String deviceId, Map<String, dynamic> data) {
    if (_swimmerOrder.isNotEmpty) {
      final s = _swimmers[_swimmerOrder.first];
      if (s == null) return;

      s.hasWatchConnected = true;
      if (data.containsKey('hr')) s.heartRate = data['hr'];
      if (data.containsKey('strokes')) s.strokeCount = data['strokes'];

      if (data['type'] == 'lap_completed') {
        final dur = Duration(milliseconds: data['duration'] ?? 0);
        s.laps.add(dur);
        s.lapStrokes.add(s.strokeCount);
        s.lapTime = Duration.zero;
        _audio.say("Lap ${s.laps.length}, watch synced");
      }
      notifyListeners();
    }
  }

  /// Triggers a BLE scan for Standard Heart Rate sensors.
  void scanForHR() {
    _wearable.startScanning(isWatchOnly: false);
  }

  /// Triggers a BLE scan for Smart Watches (Xiaomi, Amazfit, etc).
  void scanForWatches() {
    _wearable.startScanning(isWatchOnly: true);
  }

  /// Manually updates the heart rate for a swimmer.
  /// Recalculates Energy Zone automatically.
  void updateManualHR(String id, int hr) {
    if (_swimmers.containsKey(id)) {
      _swimmers[id]!.heartRate = hr;
      notifyListeners();
    }
  }

  /// Manually updates the stroke count/rate for a swimmer.
  void updateManualStrokeCount(String id, int strokes) {
    if (_swimmers.containsKey(id)) {
      _swimmers[id]!.strokeCount = strokes;
      notifyListeners();
    }
  }

  Future<void> _loadData() async {
    final db = await _db.database;
    _allSwimmersFromDB = await db.query('swimmers', orderBy: 'name ASC');
    final groupData = await db.query('groups');
    _groups.clear();
    for (var g in groupData) {
      final members = await db.rawQuery(
          'SELECT swimmers.id, swimmers.name FROM group_members JOIN swimmers ON group_members.swimmer_id = swimmers.id WHERE group_id = ?',
          [g['id']]);
      _groups[g['name'] as String] = members
          .map((m) => {'id': m['id'].toString(), 'name': m['name'].toString()})
          .toList();
    }
    notifyListeners();
  }

  Future<void> _startInternalServer() async {
    _phoneIP = await _server.start();
    notifyListeners();
  }

  void addBlankTimer() {
    final id = 'MANUAL-${DateTime.now().millisecondsSinceEpoch}';
    final laneNum = _swimmerOrder
            .where((sid) => _swimmers[sid]!.name.startsWith('SWIMMER'))
            .length +
        1;
    _swimmers[id] = LiveSwimmer(id: id, name: 'SWIMMER $laneNum');
    _swimmerOrder.add(id);
    notifyListeners();
  }

  void assignSwimmerToTimer(
      String timerId, String swimmerId, String swimmerName) async {
    if (!_swimmers.containsKey(timerId)) return;

    // Fetch full profile from DB to get gender, dob, maxHR
    final db = await _db.database;
    final res =
        await db.query('swimmers', where: 'id = ?', whereArgs: [swimmerId]);
    Map<String, dynamic>? profile;
    if (res.isNotEmpty) profile = res.first;

    if (_swimmers.containsKey(swimmerId) && swimmerId != timerId) {
      _swimmers.remove(swimmerId);
      _swimmerOrder.remove(swimmerId);
    }
    final oldTimer = _swimmers[timerId]!;
    _swimmers.remove(timerId);
    _swimmers[swimmerId] = LiveSwimmer(
      id: swimmerId,
      name: swimmerName,
      status: oldTimer.status,
      totalTime: oldTimer.totalTime,
      lapTime: oldTimer.lapTime,
      laps: List.from(oldTimer.laps),
      lapStrokes: List.from(oldTimer.lapStrokes),
      stroke: oldTimer.stroke,
      targetDistance: oldTimer.targetDistance,
      gender: profile?['gender'],
      dob: profile?['dob'],
      maxHR: profile?['max_hr'],
    );
    int idx = _swimmerOrder.indexOf(timerId);
    if (idx != -1) _swimmerOrder[idx] = swimmerId;
    notifyListeners();
  }

  void updateEventConfig(String id, {String? stroke, int? distance}) {
    if (_swimmers.containsKey(id)) {
      if (stroke != null) _swimmers[id]!.stroke = stroke;
      if (distance != null) _swimmers[id]!.targetDistance = distance;
      notifyListeners();
    }
  }

  // --- SWIMMER PROFILE CRUD ---

  Future<void> createSwimmerInDB(
      {required String name,
      String? dob,
      String? gender,
      double? height,
      double? weight,
      int? maxHR}) async {
    final id = 'SWIM-${_uuid.v4()}';
    final db = await _db.database;
    await db.insert('swimmers', {
      'id': id,
      'name': name,
      'dob': dob,
      'gender': gender,
      'height': height,
      'weight': weight,
      'max_hr': maxHR
    });
    await _loadData();
  }

  Future<void> updateSwimmerInDB(String id,
      {required String name,
      String? dob,
      String? gender,
      double? height,
      double? weight,
      int? maxHR}) async {
    final db = await _db.database;
    await db.update(
        'swimmers',
        {
          'name': name,
          'dob': dob,
          'gender': gender,
          'height': height,
          'weight': weight,
          'max_hr': maxHR
        },
        where: 'id = ?',
        whereArgs: [id]);
    // If active on deck, update name and profile data
    if (_swimmers.containsKey(id)) {
      _swimmers[id]!.name = name;
      _swimmers[id]!.gender = gender;
      _swimmers[id]!.dob = dob;
      _swimmers[id]!.maxHR = maxHR;
    }
    await _loadData();
  }

  Future<void> deleteSwimmerFromDB(String id) async {
    final db = await _db.database;
    await db.delete('swimmers', where: 'id = ?', whereArgs: [id]);
    _swimmers.remove(id);
    _swimmerOrder.remove(id);
    await _loadData();
  }

  // --- GROUPS ---

  Future<void> createGroup(String groupName) async {
    final db = await _db.database;
    final id = _uuid.v4();
    await db.insert('groups', {'id': id, 'name': groupName});
    await _loadData();
  }

  Future<void> deleteGroupFromDB(String groupName) async {
    final db = await _db.database;
    await db.delete('groups', where: 'name = ?', whereArgs: [groupName]);
    await _loadData();
  }

  Future<void> addSwimmerToGroupInDB(String groupName, String swimmerId) async {
    final db = await _db.database;
    final g =
        await db.query('groups', where: 'name = ?', whereArgs: [groupName]);
    if (g.isNotEmpty) {
      await db.delete('group_members',
          where: 'swimmer_id = ?', whereArgs: [swimmerId]);
      await db.insert('group_members',
          {'group_id': g.first['id'], 'swimmer_id': swimmerId});
      await _loadData();
    }
  }

  void addGroupToDashboard(String groupName) {
    final members = _groups[groupName];
    if (members != null) {
      for (var m in members) {
        final id = m['id'] ?? '';
        if (id.isNotEmpty && !_swimmers.containsKey(id)) {
          _swimmers[id] = LiveSwimmer(id: id, name: m['name'] ?? 'Unknown');
          _swimmerOrder.add(id);
        }
      }
      notifyListeners();
    }
  }

  // --- SESSIONS ---

  /// Persists a finished swim session to SQLite.
  /// Generates a result record and individual lap records with timestamps.
  Future<void> saveSession(String swimmerId) async {
    final s = _swimmers[swimmerId];
    if (s == null || s.laps.isEmpty) return;
    if (s.name.startsWith('SWIMMER')) {
      _audio.say("Assign a real swimmer first");
      return;
    }
    final db = await _db.database;
    final resultId = _uuid.v4();

    // Fixed: Added timestamp column support for Session History
    await db.insert('results', {
      'id': resultId,
      'swimmer_id': swimmerId,
      'total_time_ms': s.totalTime.inMilliseconds,
      'event_id': 'SESSION',
      'timestamp': DateTime.now().toIso8601String()
    });

    for (int i = 0; i < s.laps.length; i++) {
      await db.insert('laps', {
        'id': _uuid.v4(),
        'result_id': resultId,
        'swimmer_id': swimmerId,
        'lap_number': i + 1,
        'split_time_ms': s.laps[i].inMilliseconds,
        'timestamp': DateTime.now().toIso8601String()
      });
    }
    _audio.say("Saved");
    notifyListeners();
  }

  Future<List<Map<String, dynamic>>> fetchHistory() async {
    final db = await _db.database;
    return await db.rawQuery(
        'SELECT results.*, swimmers.name as swimmer_name FROM results JOIN swimmers ON results.swimmer_id = swimmers.id ORDER BY results.timestamp DESC');
  }

  Future<List<Map<String, dynamic>>> fetchLapsForResult(String resultId) async {
    final db = await _db.database;
    return await db.query('laps',
        where: 'result_id = ?',
        whereArgs: [resultId],
        orderBy: 'lap_number ASC');
  }

  Future<void> deleteResult(String resultId) async {
    final db = await _db.database;
    await db.delete('results', where: 'id = ?', whereArgs: [resultId]);
    notifyListeners();
  }

  void resetSwimmer(String swimmerId) {
    if (_swimmers.containsKey(swimmerId)) {
      final s = _swimmers[swimmerId]!;
      s.status = SwimmerStatus.connected;
      s.totalTime = Duration.zero;
      s.lapTime = Duration.zero;
      s.laps = [];
      s.lapStrokes = [];
      notifyListeners();
    }
  }

  /// Main timing loop running at 10Hz (100ms) to update UI clocks.
  /// Uses ChangeNotifier sparingly to maintain high performance.
  void _startStopwatchLoop() {
    Stream.periodic(const Duration(milliseconds: 100)).listen((_) {
      bool changed = false;
      _swimmers.forEach((id, s) {
        if (s.status == SwimmerStatus.running) {
          s.totalTime += const Duration(milliseconds: 100);
          s.lapTime += const Duration(milliseconds: 100);
          changed = true;
        } else if (s.status == SwimmerStatus.resting) {
          s.restTime += const Duration(milliseconds: 100);
          changed = true;
        }
      });
      if (changed) notifyListeners();
    });
  }

  void _handleIncomingData(Map<String, dynamic> data) {
    final id = data['id'];
    if (id == null) return;
    if (!_swimmers.containsKey(id)) {
      _swimmers[id] = LiveSwimmer(id: id, name: data['name'] ?? id);
      _swimmerOrder.add(id);
    }
    final s = _swimmers[id]!;
    final type = data['type'];
    if (type == 'time_update') {
      s.totalTime = Duration(milliseconds: data['elapsed'] ?? 0);
      s.lapTime = Duration(milliseconds: data['lap_elapsed'] ?? 0);
    } else if (type == 'session_start') {
      s.totalTime = Duration.zero;
      s.lapTime = Duration.zero;
      s.laps = [];
      s.lapStrokes = [];
      s.restTime = Duration.zero;
      s.status = SwimmerStatus.running;
      _audio.playBuzzer();
    } else if (type == 'lap_completed') {
      final dur = Duration(milliseconds: data['duration'] ?? 0);
      s.laps.add(dur);
      s.lapStrokes.add(s.strokeCount);
      s.lapTime = Duration.zero;
      _audio
          .say("Lap ${s.laps.length}, ${_audio.formatDurationForSpeech(dur)}");
    } else if (type == 'session_stop') {
      if (s.lapTime.inMilliseconds > 0) {
        s.laps.add(s.lapTime);
        s.lapStrokes.add(s.strokeCount);
      }
      s.status =
          SwimmerStatus.resting; // Transition to RESTING instead of STOPPED
      s.restTime = Duration.zero;
      _audio.say("Stop, ${_audio.formatDurationForSpeech(s.totalTime)}");
    }
    notifyListeners();
  }

  void sendCommand(String id, String command) async {
    final s = _swimmers[id];
    if (s == null) return;
    if (command == 'web_start') {
      s.totalTime = Duration.zero;
      s.lapTime = Duration.zero;
      s.laps = [];
      s.lapStrokes = [];
      s.restTime = Duration.zero;
      await _audio.playStartSequence();
      s.status = SwimmerStatus.running;
    } else if (command == 'web_lap') {
      final dur = s.lapTime;
      s.laps.add(dur);
      s.lapStrokes.add(s.strokeCount);
      _audio
          .say("Lap ${s.laps.length}, ${_audio.formatDurationForSpeech(dur)}");
      s.lapTime = Duration.zero;
    } else if (command == 'web_stop') {
      if (s.lapTime.inMilliseconds > 0) {
        s.laps.add(s.lapTime);
        s.lapStrokes.add(s.strokeCount);
      }
      s.status = SwimmerStatus.resting; // Transition to RESTING
      s.restTime = Duration.zero;
      _audio.say("Stop, ${_audio.formatDurationForSpeech(s.totalTime)}");
    }
    if (!id.startsWith('MANUAL-') && !id.startsWith('SWIM-')) {
      _server.broadcast({'id': id, 'cmd': command});
    }
    notifyListeners();
  }

  void removeFromDashboard(String id) {
    if (_swimmers.containsKey(id)) {
      _swimmers.remove(id);
      _swimmerOrder.remove(id);
      notifyListeners();
    }
  }

  void moveSwimmer(String id, int direction) {
    int oldIndex = _swimmerOrder.indexOf(id);
    if (oldIndex == -1) return;
    int newIndex = oldIndex + direction;
    if (newIndex < 0 || newIndex >= _swimmerOrder.length) return;

    final item = _swimmerOrder.removeAt(oldIndex);
    _swimmerOrder.insert(newIndex, item);
    notifyListeners();
  }

  void reorder(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = _swimmerOrder.removeAt(oldIndex);
    _swimmerOrder.insert(newIndex, item);
    notifyListeners();
  }
}
