enum SwimmerStatus { connected, running, resting, stopped }

class LiveSwimmer {
  final String id;
  String name;
  String? dob;
  String? gender;
  double? height;
  double? weight;
  SwimmerStatus status;
  Duration totalTime;
  Duration lapTime;
  Duration restTime; // New: Tracks time spent at the wall between reps

  // Event Configuration
  String stroke;
  int targetDistance;
  List<Duration> laps;
  List<int?> lapStrokes;

  // Garmin / Bio-metrics
  int? heartRate;
  int? strokeCount;
  bool hasWatchConnected;

  // Training / Energy System
  String? currentSetId;
  String? targetEnergyZone;
  int? maxHR;
  int? restHR;

  LiveSwimmer({
    required this.id,
    required this.name,
    this.dob,
    this.gender,
    this.height,
    this.weight,
    this.status = SwimmerStatus.connected,
    this.totalTime = Duration.zero,
    this.lapTime = Duration.zero,
    this.restTime = Duration.zero,
    this.stroke = "FREE",
    this.targetDistance = 100,
    this.heartRate,
    this.strokeCount,
    this.hasWatchConnected = false,
    this.currentSetId,
    this.targetEnergyZone,
    this.maxHR,
    this.restHR,
    List<Duration>? laps,
    List<int?>? lapStrokes,
  })  : laps = laps ?? [],
        lapStrokes = lapStrokes ?? [];

  bool get isRunning => status == SwimmerStatus.running;
  bool get isResting => status == SwimmerStatus.resting;
}
