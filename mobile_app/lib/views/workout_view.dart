import 'package:flutter/material.dart';
import '../models/workout_session.dart';
import '../models/energy_zone.dart';

class WorkoutView extends StatelessWidget {
  final WorkoutSession session;

  const WorkoutView({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(session.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
            Text('${session.totalDistance}m • ${session.poolLength}m Pool', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: session.sets.length,
        itemBuilder: (context, index) {
          final set = session.sets[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey[200]!),
            ),
            child: Row(
              children: [
                // ENERGY ZONE SIDEBAR
                Container(
                  width: 12,
                  height: 100,
                  decoration: BoxDecoration(
                    color: set.energyZone.color,
                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
                  ),
                ),
                // SET DETAILS
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${set.reps} x ${set.distance}m ${set.stroke}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                            Text(set.formattedInterval, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: set.energyZone.color.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(set.energyZone.label, style: TextStyle(color: set.energyZone.color, fontSize: 10, fontWeight: FontWeight.w900)),
                            ),
                            if (set.description != null) ...[
                              const SizedBox(width: 12),
                              Expanded(child: Text(set.description!, style: const TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic), overflow: TextOverflow.ellipsis)),
                            ]
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // CONTROL BUTTON (START SET)
                IconButton(onPressed: () {}, icon: const Icon(Icons.play_circle_fill, color: Colors.blue, size: 32)),
                const SizedBox(width: 8),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {},
        label: const Text('START SESSION', style: TextStyle(fontWeight: FontWeight.w900)),
        icon: const Icon(Icons.timer),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
    );
  }
}
