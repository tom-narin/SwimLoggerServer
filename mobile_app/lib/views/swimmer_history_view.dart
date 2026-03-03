import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/timer_provider.dart';

class SwimmerHistoryView extends StatelessWidget {
  final String swimmerId;
  final String swimmerName;

  const SwimmerHistoryView({super.key, required this.swimmerId, required this.swimmerName});

  String formatTime(int ms) {
    Duration d = Duration(milliseconds: ms);
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMillis(int ms) => (ms % 1000 / 10).floor().toString().padLeft(2, "0");
    return "${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}.${twoDigitMillis(ms)}";
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TimerProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(title: Text('${swimmerName.toUpperCase()} HISTORY', style: const TextStyle(fontWeight: FontWeight.w900))),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: provider.fetchHistory(), // Note: In a larger app, we'd filter this by swimmerId in the query
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final swimmerResults = snapshot.data!.where((res) => res['swimmer_id'] == swimmerId).toList();
          
          if (swimmerResults.isEmpty) return const Center(child: Text('No saved records for this swimmer.'));

          return ListView.builder(
            itemCount: swimmerResults.length,
            itemBuilder: (context, index) {
              final res = swimmerResults[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ExpansionTile(
                  title: Text('Session ${swimmerResults.length - index}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Total Time: ${formatTime(res['total_time_ms'])}'),
                  children: [
                    FutureBuilder<List<Map<String, dynamic>>>(
                      future: provider.fetchLapsForResult(res['id']),
                      builder: (context, lapSnapshot) {
                        if (!lapSnapshot.hasData) return const LinearProgressIndicator();
                        return Column(
                          children: lapSnapshot.data!.map((lap) => ListTile(
                            dense: true,
                            title: Text('Lap ${lap['lap_number']}'),
                            trailing: Text(formatTime(lap['split_time_ms']), style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold)),
                          )).toList(),
                        );
                      },
                    )
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
