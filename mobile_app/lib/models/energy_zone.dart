import 'package:flutter/material.dart';

/// Swimming Training Zones based on Bill Sweetenham (Championship Swim Training)
/// and Jan Olbrecht (The Science of Winning).
enum EnergyZone {
  a1,  // Aerobic Low (Recovery)
  a2,  // Aerobic Base (Engine Building)
  a3,  // Aerobic High (Endurance)
  at,  // Anaerobic Threshold (Critical Speed)
  vo2, // Aerobic Overload (MVO2)
  lac, // Lactate Production (Race Pace)
}

extension EnergyZoneExtension on EnergyZone {
  String get code {
    return toString().split('.').last.toUpperCase();
  }

  String get name {
    switch (this) {
      case EnergyZone.a1: return 'Aerobic Low';
      case EnergyZone.a2: return 'Aerobic Base';
      case EnergyZone.a3: return 'Aerobic High';
      case EnergyZone.at: return 'Threshold';
      case EnergyZone.vo2: return 'VO2 Max';
      case EnergyZone.lac: return 'Lactate Prod';
    }
  }

  Color get color {
    switch (this) {
      case EnergyZone.a1: return Colors.blue;
      case EnergyZone.a2: return Colors.green;
      case EnergyZone.a3: return Colors.yellow[700]!;
      case EnergyZone.at: return Colors.orange;
      case EnergyZone.vo2: return Colors.red;
      case EnergyZone.lac: return Colors.purple;
    }
  }

  /// BBM (Beats Below Maximum) offsets from Sweetenham's model.
  int get minBBM {
    switch (this) {
      case EnergyZone.a1: return 50;
      case EnergyZone.a2: return 40;
      case EnergyZone.a3: return 30;
      case EnergyZone.at: return 20;
      case EnergyZone.vo2: return 10;
      case EnergyZone.lac: return 0;
    }
  }

  int get maxBBM {
    switch (this) {
      case EnergyZone.a1: return 60;
      case EnergyZone.a2: return 50;
      case EnergyZone.a3: return 40;
      case EnergyZone.at: return 30;
      case EnergyZone.vo2: return 20;
      case EnergyZone.lac: return 10;
    }
  }

  /// Calculates the predicted Max HR based on Age and Gender.
  static int calculateMaxHR(int age, String? gender) {
    if (gender?.toLowerCase() == 'female') {
      // Gulati Formula for women
      return (206 - (0.88 * age)).round();
    } else {
      // Tanaka Formula for men/general
      return (208 - (0.7 * age)).round();
    }
  }

  /// Determines the zone based on current HR and athlete's Max HR.
  static EnergyZone fromHeartRate(int currentHR, int maxHR) {
    int bbm = maxHR - currentHR;

    if (bbm >= 50) return EnergyZone.a1;
    if (bbm >= 40) return EnergyZone.a2;
    if (bbm >= 30) return EnergyZone.a3;
    if (bbm >= 20) return EnergyZone.at;
    if (bbm >= 10) return EnergyZone.vo2;
    return EnergyZone.lac;
  }

  /// Returns the target HR range for a specific zone given a Max HR.
  RangeValues getTargetRange(int maxHR) {
    return RangeValues(
      (maxHR - maxBBM).toDouble(),
      (maxHR - minBBM).toDouble(),
    );
  }
}
