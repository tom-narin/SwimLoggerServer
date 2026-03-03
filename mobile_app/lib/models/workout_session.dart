import 'energy_zone.dart';

class TrainingSet {
  final String id;
  final int reps;
  final int distance;
  final String stroke;
  final int intervalSeconds;
  final EnergyZone energyZone;
  final String? description;

  TrainingSet({
    required this.id,
    required this.reps,
    required this.distance,
    required this.stroke,
    required this.intervalSeconds,
    required this.energyZone,
    this.description,
  });

  String get formattedInterval {
    final minutes = (intervalSeconds / 60).floor();
    final seconds = intervalSeconds % 60;
    return "@ $minutes:${seconds.toString().padLeft(2, '0')}";
  }
}

class WorkoutSession {
  final String id;
  final String name;
  final DateTime date;
  final double poolLength;
  final List<TrainingSet> sets;

  WorkoutSession({
    required this.id,
    required this.name,
    required this.date,
    required this.poolLength,
    required this.sets,
  });

  int get totalDistance => sets.fold(0, (sum, set) => sum + (set.reps * set.distance));
}
