import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/timer_provider.dart';

class SensorSetupView extends StatelessWidget {
  const SensorSetupView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TimerProvider>(context);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('WEARABLES & SENSORS', 
          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('HEART RATE SENSORS',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Colors.blue)),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () {
                provider.scanForHR();
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Scanning for Polar/COROS sensors...'),
                        behavior: SnackBarBehavior.floating));
              },
              icon: const Icon(Icons.favorite_outline, size: 18),
              label: const Text('Scan for HR Sensors'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.red,
                side: const BorderSide(color: Colors.red),
                minimumSize: const Size(double.maxFinite, 45),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 24),
            const Text('SMART WATCHES',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Colors.blue)),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: () {
                provider.scanForWatches();
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Scanning for Garmin/Xiaomi/Amazfit...'),
                        behavior: SnackBarBehavior.floating));
              },
              icon: const Icon(Icons.watch, size: 18),
              label: const Text('Scan for Smart Watches'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.blue,
                side: const BorderSide(color: Colors.blue),
                minimumSize: const Size(double.maxFinite, 45),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const Divider(height: 48),
            const Text('HUB NETWORK INFO',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Colors.blue)),
            const SizedBox(height: 8),
            Container(
              width: double.maxFinite,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue[100]!)),
              child: Column(
                children: [
                  const Text('POINT YOUR ESP32 TO:',
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue)),
                  const SizedBox(height: 8),
                  if (provider.phoneIP != null)
                    SelectableText(
                      'ws://${provider.phoneIP}:3000',
                      style: const TextStyle(
                          fontSize: 20,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold),
                    )
                  else
                    const Text('Not connected to Wi-Fi', 
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Center(
              child: Text(
                'Make sure your sensors are in pairing mode\nand Bluetooth is enabled on your phone.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Colors.grey, height: 1.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
