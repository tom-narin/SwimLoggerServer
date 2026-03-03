import 'dart:convert';
import 'dart:io';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:network_info_plus/network_info_plus.dart';

class MobileServer {
  HttpServer? _server;
  final Function(Map<String, dynamic>) onMessageReceived;
  final List<WebSocketChannel> _clients = [];

  MobileServer({required this.onMessageReceived});

  Future<String?> start() async {
    final handler = webSocketHandler((WebSocketChannel webSocket) {
      _clients.add(webSocket);
      
      webSocket.stream.listen((message) {
        final Map<String, dynamic> data = jsonDecode(message);
        onMessageReceived(data); // Handle start/lap/stop from ESP32s
      }, onDone: () => _clients.remove(webSocket));
    });

    _server = await shelf_io.serve(handler, '0.0.0.0', 3000);
    print('Server running on port ${_server!.port}');

    final info = NetworkInfo();
    return await info.getWifiIP(); // Returns the phone's IP for ESP32s
  }

  // Send commands (Start, Lap, Stop) to all connected ESP32s
  void broadcast(Map<String, dynamic> data) {
    final message = jsonEncode(data);
    for (var client in _clients) {
      client.sink.add(message);
    }
  }

  void stop() {
    _server?.close();
  }
}
