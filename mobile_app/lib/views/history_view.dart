import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/timer_provider.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({super.key});

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  String formatTime(int ms) {
    Duration d = Duration(milliseconds: ms);
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String hundredths = (ms % 1000 / 10).floor().toString().padLeft(2, "0");
    return "${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}.$hundredths";
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TimerProvider>(context);

    return Scaffold(
      appBar: AppBar(title: const Text('GLOBAL HISTORY', style: TextStyle(fontWeight: FontWeight.w900))),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: provider.fetchHistory(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          if (snapshot.data!.isEmpty) return const Center(child: Text('No records found.'));

          // GROUP SESSIONS BY SWIMMER
          final Map<String, List<Map<String, dynamic>>> grouped = {};
          for (var res in snapshot.data!) {
            final name = res['swimmer_name'] ?? 'Unknown';
            if (!grouped.containsKey(name)) grouped[name] = [];
            grouped[name]!.add(res);
          }

          final swimmerNames = grouped.keys.toList();

          return ListView.builder(
            itemCount: swimmerNames.length,
            itemBuilder: (context, sIdx) {
              final name = swimmerNames[sIdx];
              final sessions = grouped[name]!;

              return ExpansionTile(
                initiallyExpanded: true,
                title: Text(name.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.blue)),
                children: sessions.map((res) => Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ExpansionTile(
                    leading: const Icon(Icons.timer_outlined, size: 18),
                    title: Text('Session on ${res['timestamp']?.split('T')[0] ?? "Unknown"}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                    subtitle: Text('Total: ${formatTime(res['total_time_ms'])}', style: const TextStyle(fontSize: 11)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: const Text('Delete Record?'),
                            content: const Text('This will permanently remove this session.'),
                            actions: [
                              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
                            ],
                          )
                        );
                        if (confirm == true) {
                          await provider.deleteResult(res['id']);
                          setState(() {}); // Refresh list
                        }
                      },
                    ),
                    children: [
                      FutureBuilder<List<Map<String, dynamic>>>(
                        future: provider.fetchLapsForResult(res['id']),
                        builder: (context, lapSnapshot) {
                          if (!lapSnapshot.hasData) return const LinearProgressIndicator();
                          return Column(
                            children: lapSnapshot.data!.map((lap) => ListTile(
                              dense: true,
                              title: Text('Lap ${lap['lap_number']}', style: const TextStyle(fontSize: 11)),
                              trailing: Text(formatTime(lap['split_time_ms']), style: const TextStyle(fontFamily: 'monospace', fontSize: 11, fontWeight: FontWeight.bold)),
                            )).toList(),
                          );
                        },
                      )
                    ],
                  ),
                )).toList(),
              );
            },
          );
        },
      ),
    );
  }
}
