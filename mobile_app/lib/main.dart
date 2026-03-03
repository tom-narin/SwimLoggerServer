import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/timer_provider.dart';
import 'models/live_swimmer.dart';
import 'models/energy_zone.dart';
import 'views/history_view.dart';
import 'views/swimmer_history_view.dart';
import 'views/sensor_setup_view.dart';
import 'package:intl/intl.dart';

void main() {
  runApp(
    ChangeNotifierProvider(
      create: (context) => TimerProvider(),
      child: const SwimLoggerApp(),
    ),
  );
}

class SwimLoggerApp extends StatelessWidget {
  const SwimLoggerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      home: const DashboardPage(),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  void _showAddSwimmerDialog(TimerProvider provider,
      {Map<String, dynamic>? existingSwimmer}) {
    final nameController =
        TextEditingController(text: existingSwimmer?['name']);
    final dobController = TextEditingController(text: existingSwimmer?['dob']);
    final heightController =
        TextEditingController(text: existingSwimmer?['height']?.toString());
    final weightController =
        TextEditingController(text: existingSwimmer?['weight']?.toString());
    final maxHrController =
        TextEditingController(text: existingSwimmer?['max_hr']?.toString());
    String? selectedGender = existingSwimmer?['gender'];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(
              existingSwimmer == null ? 'New Swimmer Profile' : 'Edit Swimmer'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                    controller: nameController,
                    decoration:
                        const InputDecoration(labelText: 'Name (Required)')),
                TextField(
                  controller: dobController,
                  decoration: const InputDecoration(
                      labelText: 'Birthdate (YYYY-MM-DD)'),
                  readOnly: true,
                  onTap: () async {
                    DateTime? pickedDate = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(1900),
                      lastDate: DateTime.now(),
                    );
                    if (pickedDate != null) {
                      setState(() => dobController.text =
                          DateFormat('yyyy-MM-dd').format(pickedDate));
                    }
                  },
                ),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(labelText: 'Gender'),
                  value: selectedGender,
                  items: ['Male', 'Female', 'Other']
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (val) => setState(() => selectedGender = val),
                ),
                TextField(
                    controller: maxHrController,
                    decoration: const InputDecoration(
                        labelText: 'Custom Max HR (Step Test)',
                        hintText: 'e.g. 198'),
                    keyboardType: TextInputType.number),
                TextField(
                    controller: heightController,
                    decoration: const InputDecoration(labelText: 'Height (cm)'),
                    keyboardType: TextInputType.number),
                TextField(
                    controller: weightController,
                    decoration: const InputDecoration(labelText: 'Weight (kg)'),
                    keyboardType: TextInputType.number),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty) {
                  if (existingSwimmer == null) {
                    provider.createSwimmerInDB(
                      name: nameController.text,
                      dob: dobController.text.isNotEmpty
                          ? dobController.text
                          : null,
                      gender: selectedGender,
                      height: double.tryParse(heightController.text),
                      weight: double.tryParse(weightController.text),
                      maxHR: int.tryParse(maxHrController.text),
                    );
                  } else {
                    provider.updateSwimmerInDB(
                      existingSwimmer['id'],
                      name: nameController.text,
                      dob: dobController.text.isNotEmpty
                          ? dobController.text
                          : null,
                      gender: selectedGender,
                      height: double.tryParse(heightController.text),
                      weight: double.tryParse(weightController.text),
                      maxHR: int.tryParse(maxHrController.text),
                    );
                  }
                  Navigator.pop(context);
                }
              },
              child: Text(existingSwimmer == null ? 'Create' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSwimmerManager(TimerProvider provider) {
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('MANAGE SWIMMERS',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: provider.allSwimmersFromDB.length,
              itemBuilder: (context, index) {
                final s = provider.allSwimmersFromDB[index];
                return ListTile(
                  title: Text(s['name'].toUpperCase(),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.edit,
                              size: 18, color: Colors.blue),
                          onPressed: () => _showAddSwimmerDialog(provider,
                              existingSwimmer: s)),
                      IconButton(
                          icon: const Icon(Icons.delete_outline,
                              size: 18, color: Colors.red),
                          onPressed: () async {
                            await provider.deleteSwimmerFromDB(s['id']);
                            setState(() {});
                          }),
                    ],
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close')),
          ],
        ),
      ),
    );
  }

  void _showEditSwimmerDialog(
      TimerProvider provider, String swimmerId, String currentName) {
    String? selectedGroup;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('Edit ${currentName.toUpperCase()}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Assign to Group:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(border: OutlineInputBorder()),
                hint: const Text('Select Squad'),
                value: selectedGroup,
                items: provider.groups.keys
                    .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                    .toList(),
                onChanged: (val) => setState(() => selectedGroup = val),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (selectedGroup != null) {
                  provider.addSwimmerToGroupInDB(selectedGroup!, swimmerId);
                  Navigator.pop(context);
                }
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAssignDialog(TimerProvider provider, String timerId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Assign Swimmer'),
        content: SizedBox(
          width: double.maxFinite,
          child: provider.allSwimmersFromDB.isEmpty
              ? const Text('No swimmers in database. Create a profile first!')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: provider.allSwimmersFromDB.length,
                  itemBuilder: (context, index) {
                    final s = provider.allSwimmersFromDB[index];
                    return ListTile(
                      title: Text(s['name']),
                      subtitle:
                          Text('${s['gender'] ?? "?"} • ${s['dob'] ?? "?"}'),
                      onTap: () {
                        provider.assignSwimmerToTimer(
                            timerId, s['id'], s['name']);
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close')),
        ],
      ),
    );
  }

  void _showAddGroupDialog(TimerProvider provider) {
    final nameController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Training Group'),
        content: TextField(
            controller: nameController,
            decoration: const InputDecoration(hintText: 'e.g., Senior Elite')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                provider.createGroup(nameController.text);
                Navigator.pop(context);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }

  void _showManualBiometricsDialog(TimerProvider provider, String swimmerId,
      int? currentHR, int? currentStrokes) {
    final hrController = TextEditingController(text: currentHR?.toString());
    final strokeController =
        TextEditingController(text: currentStrokes?.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Manual Biometric Input'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: hrController,
              decoration: const InputDecoration(
                  labelText: 'Heart Rate (BPM)', hintText: 'e.g. 145'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: strokeController,
              decoration: const InputDecoration(
                  labelText: 'Stroke Rate/Count', hintText: 'e.g. 42'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final hr = int.tryParse(hrController.text);
              final st = int.tryParse(strokeController.text);
              if (hr != null) provider.updateManualHR(swimmerId, hr);
              if (st != null) provider.updateManualStrokeCount(swimmerId, st);
              Navigator.pop(context);
            },
            child: const Text('Save Metrics'),
          ),
        ],
      ),
    );
  }

  void _showSettingsDialog(TimerProvider provider) {
    final commandController =
        TextEditingController(text: provider.startCommand);
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Coaching Settings',
              style: TextStyle(fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: commandController,
                  decoration: const InputDecoration(
                      labelText: 'Start Command', hintText: 'Take your marks'),
                  onChanged: (val) => provider.startCommand = val,
                ),
                const SizedBox(height: 16),
                const Text('Global Pool Length (meters)',
                    style:
                        TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                TextFormField(
                  initialValue: provider.globalPoolLength.toString(),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      hintText: 'e.g. 50.0',
                      border: OutlineInputBorder(),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 10, vertical: 0)),
                  onChanged: (val) {
                    final len = double.tryParse(val);
                    if (len != null && len > 0) provider.globalPoolLength = len;
                  },
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  title: const Text('Audio Coaching'),
                  value: !provider.isMuted,
                  onChanged: (val) => setState(() => provider.isMuted = !val),
                ),
                const Divider(),
                const Text('Start Delay Range (sec)',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                RangeSlider(
                  values: RangeValues(
                      provider.minStartDelay, provider.maxStartDelay),
                  min: 0.1,
                  max: 3.0,
                  divisions: 29,
                  labels: RangeLabels('${provider.minStartDelay}s',
                      '${provider.maxStartDelay}s'),
                  onChanged: (values) {
                    setState(() {
                      provider.minStartDelay = values.start;
                      provider.maxStartDelay = values.end;
                    });
                  },
                ),
                const SizedBox(height: 16),
                const Text('Beep Pitch (Tone)',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                Slider(
                  value: provider.beepPitch,
                  min: 0.5,
                  max: 2.0,
                  divisions: 15,
                  label: provider.beepPitch.toStringAsFixed(1),
                  onChanged: (val) => setState(() => provider.beepPitch = val),
                ),
                const SizedBox(height: 16),
                if (provider.phoneIP != null) ...[
                  const Divider(),
                  const Text('HARDWARE & SENSORS',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Colors.blue)),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(context); // Close dialog
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const SensorSetupView()),
                      );
                    },
                    icon: const Icon(Icons.bluetooth_searching, size: 18),
                    label: const Text('Manage Sensors & Hub'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.maxFinite, 45),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ]
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Selector<TimerProvider, List<String>>(
      selector: (_, provider) =>
          List.from(provider.orderedSwimmers.map((s) => s.id)),
      builder: (context, swimmerIds, child) {
        return Scaffold(
          backgroundColor: Colors.grey[100],
          appBar: AppBar(
            titleSpacing: 0,
            title: const Padding(
              padding: EdgeInsets.only(left: 16.0),
              child: Text('SWIMLOGGER',
                  style: TextStyle(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -1,
                      fontSize: 18)),
            ),
            actions: [
              IconButton(
                  icon: const Icon(Icons.history, size: 20, color: Colors.grey),
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const HistoryView()))),
              IconButton(
                  icon:
                      const Icon(Icons.settings, size: 20, color: Colors.grey),
                  onPressed: () =>
                      _showSettingsDialog(context.read<TimerProvider>())),
              IconButton(
                  icon: const Icon(Icons.timer_outlined,
                      size: 20, color: Colors.blue),
                  onPressed: () =>
                      context.read<TimerProvider>().addBlankTimer()),
              PopupMenuButton<String>(
                icon: const Icon(Icons.group_add, size: 20, color: Colors.blue),
                onSelected: (val) {
                  final provider = context.read<TimerProvider>();
                  if (val == 'NEW_GROUP') {
                    _showAddGroupDialog(provider);
                  } else if (val == 'MANAGE_SWIMMERS') {
                    _showSwimmerManager(provider);
                  } else if (val == 'NEW_SWIMMER') {
                    _showAddSwimmerDialog(provider);
                  } else {
                    provider.addGroupToDashboard(val);
                  }
                },
                itemBuilder: (context) {
                  final provider = context.read<TimerProvider>();
                  return [
                    const PopupMenuItem(
                        value: 'NEW_SWIMMER',
                        child: Text('+ Create Swimmer',
                            style: TextStyle(
                                fontSize: 13,
                                color: Colors.blue,
                                fontWeight: FontWeight.bold))),
                    const PopupMenuItem(
                        value: 'NEW_GROUP',
                        child: Text('+ Create Group',
                            style: TextStyle(
                                fontSize: 13,
                                color: Colors.blue,
                                fontWeight: FontWeight.bold))),
                    const PopupMenuItem(
                        value: 'MANAGE_SWIMMERS',
                        child: Text('⚙ Manage Swimmers',
                            style: TextStyle(fontSize: 13))),
                    const PopupMenuDivider(),
                    ...provider.groups.keys.map((name) => PopupMenuItem(
                        value: name,
                        child:
                            Text(name, style: const TextStyle(fontSize: 13)))),
                  ];
                },
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: swimmerIds.isEmpty
              ? Center(
                  child: Text('Add a Timer or Group to start',
                      style: TextStyle(
                          color: Colors.grey[400],
                          fontWeight: FontWeight.bold)))
              : LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth > 600) {
                      return GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: constraints.maxWidth > 900 ? 3 : 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio:
                              constraints.maxWidth > 900 ? 0.75 : 0.8,
                        ),
                        itemCount: swimmerIds.length,
                        itemBuilder: (context, index) {
                          final id = swimmerIds[index];
                          return SwimmerCard(
                            key: ValueKey(id),
                            swimmerId: id,
                            isCompact: true,
                            canMoveLeft: index > 0,
                            canMoveRight: index < swimmerIds.length - 1,
                            onMove: (dir) => context
                                .read<TimerProvider>()
                                .moveSwimmer(id, dir),
                            onEdit: (name) {
                              _showEditSwimmerDialog(
                                  context.read<TimerProvider>(), id, name);
                            },
                            onAssign: () {
                              _showAssignDialog(
                                  context.read<TimerProvider>(), id);
                            },
                            onRemove: () {
                              context
                                  .read<TimerProvider>()
                                  .removeFromDashboard(id);
                            },
                            onManualMetrics: (hr, st) =>
                                _showManualBiometricsDialog(
                                    context.read<TimerProvider>(), id, hr, st),
                          );
                        },
                      );
                    }

                    return ReorderableListView(
                      padding: const EdgeInsets.all(12),
                      onReorder: context.read<TimerProvider>().reorder,
                      children: [
                        for (final id in swimmerIds)
                          SwimmerCard(
                            key: ValueKey(id),
                            swimmerId: id,
                            isCompact: false,
                            onEdit: (name) {
                              _showEditSwimmerDialog(
                                  context.read<TimerProvider>(), id, name);
                            },
                            onAssign: () {
                              _showAssignDialog(
                                  context.read<TimerProvider>(), id);
                            },
                            onRemove: () {
                              context
                                  .read<TimerProvider>()
                                  .removeFromDashboard(id);
                            },
                            onManualMetrics: (hr, st) =>
                                _showManualBiometricsDialog(
                                    context.read<TimerProvider>(), id, hr, st),
                          ),
                      ],
                    );
                  },
                ),
        );
      },
    );
  }
}

class SwimmerCard extends StatelessWidget {
  final String swimmerId;
  final Function(String) onEdit;
  final VoidCallback onAssign;
  final VoidCallback onRemove;
  final bool isCompact;
  final bool canMoveLeft;
  final bool canMoveRight;
  final Function(int)? onMove;
  final Function(int?, int?) onManualMetrics;

  const SwimmerCard({
    super.key,
    required this.swimmerId,
    required this.onEdit,
    required this.onAssign,
    required this.onRemove,
    this.isCompact = false,
    this.canMoveLeft = false,
    this.canMoveRight = false,
    this.onMove,
    required this.onManualMetrics,
  });

  String formatTime(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitHundredths(int ms) =>
        (ms % 1000 / 10).floor().toString().padLeft(2, "0");
    return "${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}:${twoDigitHundredths(d.inMilliseconds)}";
  }

  int calculateAge(String? dob) {
    if (dob == null) return 20;
    try {
      final birthDate = DateTime.parse(dob);
      final today = DateTime.now();
      int age = today.year - birthDate.year;
      if (today.month < birthDate.month ||
          (today.month == birthDate.month && today.day < birthDate.day)) age--;
      return age;
    } catch (_) {
      return 20;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Selector<TimerProvider, SwimmerState>(
      selector: (_, provider) {
        final s =
            provider.orderedSwimmers.firstWhere((sw) => sw.id == swimmerId);
        return SwimmerState(
          name: s.name,
          status: s.status,
          totalTime: s.totalTime,
          lapTime: s.lapTime,
          restTime: s.restTime,
          lapCount: s.laps.length,
          stroke: s.stroke,
          targetDistance: s.targetDistance,
          height: s.height,
          weight: s.weight,
          globalPoolLength: provider.globalPoolLength,
          heartRate: s.heartRate,
          strokeCount: s.strokeCount,
          hasWatch: s.hasWatchConnected,
          dob: s.dob,
          targetEnergyZone: s.targetEnergyZone,
          gender: s.gender,
          maxHR: s.maxHR,
        );
      },
      builder: (context, state, child) {
        final bool isAnonymous = state.name.startsWith('SWIMMER');
        final bool isRunning = state.status == SwimmerStatus.running;
        final bool isResting = state.status == SwimmerStatus.resting;
        final int totalLaps =
            (state.targetDistance / state.globalPoolLength).ceil();
        final provider = context.read<TimerProvider>();

        final age = calculateAge(state.dob);
        final predictedMaxHR =
            EnergyZoneExtension.calculateMaxHR(age, state.gender);
        final effectiveMaxHR = state.maxHR ?? predictedMaxHR;
        final currentZone = state.heartRate != null
            ? EnergyZoneExtension.fromHeartRate(
                state.heartRate!, effectiveMaxHR)
            : null;

        return Card(
          elevation: 0,
          margin:
              isCompact ? EdgeInsets.zero : const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(
                  color: state.hasWatch
                      ? Colors.blue[300]!
                      : (currentZone?.color.withOpacity(0.5) ??
                          Colors.grey[200]!))),
          child: Padding(
            padding: EdgeInsets.all(isCompact ? 10.0 : 16.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                  color: isRunning
                                      ? Colors.red
                                      : (isResting
                                          ? Colors.yellow[700]
                                          : Colors.green),
                                  shape: BoxShape.circle)),
                          const SizedBox(width: 6),
                          if (state.hasWatch)
                            const Padding(
                                padding: EdgeInsets.only(right: 6.0),
                                child: Icon(Icons.watch,
                                    size: 14, color: Colors.blue)),
                          Flexible(
                            child: InkWell(
                              onTap:
                                  isAnonymous ? null : () => onEdit(state.name),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(state.name.toUpperCase(),
                                      style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: isCompact ? 12 : 14),
                                      overflow: TextOverflow.ellipsis),
                                  if (!isCompact)
                                    Text(
                                        isAnonymous
                                            ? 'NOT ASSIGNED'
                                            : '${state.height ?? "?"}cm • ${state.weight ?? "?"}kg',
                                        style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey[600])),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isRunning && !isResting)
                          IconButton(
                              icon: const Icon(Icons.close,
                                  size: 18, color: Colors.redAccent),
                              onPressed: onRemove,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints()),
                        IconButton(
                            icon: Icon(Icons.person_add_outlined,
                                size: isCompact ? 20 : 24,
                                color: Colors.orange),
                            onPressed: onAssign,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            constraints: const BoxConstraints()),
                        if (!isAnonymous)
                          IconButton(
                              icon: const Icon(Icons.bar_chart,
                                  size: 18, color: Colors.grey),
                              onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) => SwimmerHistoryView(
                                          swimmerId: swimmerId,
                                          swimmerName: state.name))),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              constraints: const BoxConstraints()),
                        IconButton(
                            icon: const Icon(Icons.save_alt,
                                size: 18, color: Colors.blue),
                            onPressed: () => provider.saveSession(swimmerId),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            constraints: const BoxConstraints()),
                      ],
                    ),
                  ],
                ),
                Divider(height: isCompact ? 12 : 20),
                GestureDetector(
                  onTap: () =>
                      onManualMetrics(state.heartRate, state.strokeCount),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                    decoration: BoxDecoration(
                      color: currentZone != null
                          ? currentZone.color.withOpacity(0.1)
                          : Colors.grey[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: currentZone != null
                              ? currentZone.color.withOpacity(0.3)
                              : Colors.transparent),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.favorite,
                                size: 12,
                                color: currentZone?.color ?? Colors.red),
                            const SizedBox(width: 4),
                            Text('${state.heartRate ?? "--"} BPM',
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color:
                                        currentZone?.color ?? Colors.red[900])),
                          ],
                        ),
                        if (currentZone != null)
                          Column(
                            children: [
                              Text(currentZone.code,
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                      color: currentZone.color)),
                              Text(currentZone.name.toUpperCase(),
                                  style: TextStyle(
                                      fontSize: 7,
                                      fontWeight: FontWeight.bold,
                                      color:
                                          currentZone.color.withOpacity(0.8))),
                            ],
                          ),
                        Row(
                          children: [
                            const Icon(Icons.waves,
                                size: 12, color: Colors.blue),
                            const SizedBox(width: 4),
                            Text('${state.strokeCount ?? "--"} STR',
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue[900])),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    DropdownButton<String>(
                      value: state.stroke,
                      underline: const SizedBox(),
                      items: ['FREE', 'FLY', 'BACK', 'BREAST', 'IM']
                          .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s,
                                  style: TextStyle(
                                      fontSize: isCompact ? 10 : 12,
                                      fontWeight: FontWeight.bold))))
                          .toList(),
                      onChanged: (val) =>
                          provider.updateEventConfig(swimmerId, stroke: val),
                    ),
                    const SizedBox(width: 4),
                    DropdownButton<int>(
                      value: state.targetDistance,
                      underline: const SizedBox(),
                      items: [50, 100, 200, 400, 800, 1500, 5000, 10000]
                          .map((d) => DropdownMenuItem(
                              value: d,
                              child: Text(
                                  d >= 1000 ? '${d ~/ 1000}km' : '${d}m',
                                  style: TextStyle(
                                      fontSize: isCompact ? 10 : 12,
                                      fontWeight: FontWeight.bold))))
                          .toList(),
                      onChanged: (val) =>
                          provider.updateEventConfig(swimmerId, distance: val),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(6)),
                      child: Text('LAP ${state.lapCount} / $totalLaps',
                          style: TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.w900,
                              fontSize: isCompact ? 9 : 10)),
                    )
                  ],
                ),
                SizedBox(height: isCompact ? 4 : 8),
                if (isResting)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding:
                        const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                    decoration: BoxDecoration(
                        color: Colors.yellow[100],
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.yellow[700]!)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.timer_outlined,
                            size: 14, color: Colors.yellow[900]),
                        const SizedBox(width: 6),
                        Text('REST: ${formatTime(state.restTime)}',
                            style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Colors.yellow[900],
                                fontSize: 14,
                                fontFamily: 'monospace')),
                      ],
                    ),
                  ),
                RepaintBoundary(
                  child: Container(
                    padding: EdgeInsets.symmetric(vertical: isCompact ? 8 : 12),
                    decoration: BoxDecoration(
                        color: isResting ? Colors.grey[800] : Colors.black,
                        borderRadius: BorderRadius.circular(12)),
                    alignment: Alignment.center,
                    child: Text(formatTime(state.totalTime),
                        style: TextStyle(
                            color: isResting ? Colors.grey[400] : Colors.white,
                            fontSize: isCompact ? 28 : 36,
                            fontFamily: 'monospace',
                            fontWeight: FontWeight.bold)),
                  ),
                ),
                SizedBox(height: isCompact ? 8 : 12),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: EdgeInsets.symmetric(
                            vertical: isCompact ? 8 : 12, horizontal: 4),
                        decoration: BoxDecoration(
                            color: Colors.blue[50],
                            borderRadius: BorderRadius.circular(12)),
                        child: Column(
                          children: [
                            const Text('LAP TIME',
                                style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue)),
                            Text(formatTime(state.lapTime),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: Colors.blue,
                                    fontSize: isCompact ? 18 : 24,
                                    fontFamily: 'monospace')),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isRunning) ...[
                      ElevatedButton(
                          onPressed: () =>
                              provider.sendCommand(swimmerId, 'web_lap'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              padding: EdgeInsets.symmetric(
                                  horizontal: isCompact ? 12 : 24,
                                  vertical: isCompact ? 12 : 16)),
                          child: const Icon(Icons.add)),
                      const SizedBox(width: 4),
                      ElevatedButton(
                          onPressed: () =>
                              provider.sendCommand(swimmerId, 'web_stop'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              padding: EdgeInsets.symmetric(
                                  horizontal: isCompact ? 8 : 16,
                                  vertical: isCompact ? 12 : 16)),
                          child: const Icon(Icons.stop)),
                    ] else ...[
                      OutlinedButton(
                          onPressed: () => provider.resetSwimmer(swimmerId),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.grey[600],
                              side: BorderSide(color: Colors.grey[300]!),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              padding: EdgeInsets.symmetric(
                                  horizontal: isCompact ? 8 : 16,
                                  vertical: isCompact ? 12 : 16)),
                          child: Text('CLEAR',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: isCompact ? 9 : 11))),
                      const SizedBox(width: 4),
                      ElevatedButton(
                          onPressed: () =>
                              provider.sendCommand(swimmerId, 'web_start'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                              padding: EdgeInsets.symmetric(
                                  horizontal: isCompact ? 16 : 32,
                                  vertical: isCompact ? 12 : 16)),
                          child: Icon(
                              isResting ? Icons.refresh : Icons.play_arrow)),
                    ],
                  ],
                ),
                if (isCompact && (canMoveLeft || canMoveRight)) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (canMoveLeft)
                        IconButton(
                            icon: const Icon(Icons.arrow_circle_left_outlined,
                                color: Colors.blue, size: 28),
                            onPressed: () => onMove!(-1),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints()),
                      if (canMoveLeft && canMoveRight)
                        const SizedBox(width: 20),
                      if (canMoveRight)
                        IconButton(
                            icon: const Icon(Icons.arrow_circle_right_outlined,
                                color: Colors.blue, size: 28),
                            onPressed: () => onMove!(1),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints()),
                    ],
                  ),
                ],
                if (state.lapCount > 0) ...[
                  Divider(height: isCompact ? 10 : 20),
                  SizedBox(
                    height: isCompact ? 70 : 85,
                    child: Builder(builder: (context) {
                      final s = provider.orderedSwimmers
                          .firstWhere((sw) => sw.id == swimmerId);
                      return GridView.builder(
                        shrinkWrap: true,
                        physics: const AlwaysScrollableScrollPhysics(),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            childAspectRatio: isCompact ? 2.5 : 2.0,
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 8),
                        itemCount: s.laps.length,
                        itemBuilder: (context, idx) {
                          final lapIdx = s.laps.length - 1 - idx;
                          return Container(
                            alignment: Alignment.center,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('L${lapIdx + 1}',
                                    style: TextStyle(
                                        fontSize: isCompact ? 9 : 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey)),
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(formatTime(s.laps[lapIdx]),
                                        style: TextStyle(
                                            fontSize: isCompact ? 9 : 10,
                                            fontFamily: 'monospace',
                                            fontWeight: FontWeight.bold)),
                                    if (s.lapStrokes.length > lapIdx &&
                                        s.lapStrokes[lapIdx] != null)
                                      Text('${s.lapStrokes[lapIdx]} str',
                                          style: TextStyle(
                                              fontSize: isCompact ? 7 : 8,
                                              color: Colors.blue,
                                              fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      );
                    }),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class SwimmerState {
  final String name;
  final SwimmerStatus status;
  final Duration totalTime;
  final Duration lapTime;
  final Duration restTime;
  final int lapCount;
  final String stroke;
  final int targetDistance;
  final double? height;
  final double? weight;
  final double globalPoolLength;
  final String? dob;
  final int? heartRate;
  final int? strokeCount;
  final bool hasWatch;
  final String? targetEnergyZone;
  final String? gender;
  final int? maxHR;

  SwimmerState({
    required this.name,
    required this.status,
    required this.totalTime,
    required this.lapTime,
    required this.restTime,
    required this.lapCount,
    required this.stroke,
    required this.targetDistance,
    this.height,
    this.weight,
    required this.globalPoolLength,
    this.dob,
    this.heartRate,
    this.strokeCount,
    required this.hasWatch,
    this.targetEnergyZone,
    this.gender,
    this.maxHR,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SwimmerState) return false;
    return name == other.name &&
        status == other.status &&
        totalTime == other.totalTime &&
        lapTime == other.lapTime &&
        restTime == other.restTime &&
        lapCount == other.lapCount &&
        stroke == other.stroke &&
        targetDistance == other.targetDistance &&
        height == other.height &&
        weight == other.weight &&
        globalPoolLength == other.globalPoolLength &&
        dob == other.dob &&
        heartRate == other.heartRate &&
        strokeCount == other.strokeCount &&
        hasWatch == other.hasWatch &&
        targetEnergyZone == other.targetEnergyZone &&
        gender == other.gender &&
        maxHR == other.maxHR;
  }

  @override
  int get hashCode =>
      name.hashCode ^
      status.hashCode ^
      totalTime.hashCode ^
      lapTime.hashCode ^
      restTime.hashCode ^
      lapCount.hashCode ^
      stroke.hashCode ^
      targetDistance.hashCode ^
      height.hashCode ^
      weight.hashCode ^
      globalPoolLength.hashCode ^
      dob.hashCode ^
      heartRate.hashCode ^
      strokeCount.hashCode ^
      hasWatch.hashCode ^
      targetEnergyZone.hashCode ^
      gender.hashCode ^
      maxHR.hashCode;
}

class ApiResponseSnackBar extends SnackBar {
  final String message;
  ApiResponseSnackBar({super.key, required this.message})
      : super(
            content: Text(message),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2));
}
