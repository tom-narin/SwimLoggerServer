import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:audioplayers/audioplayers.dart';

class AudioService {
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _player = AudioPlayer();
  final _random = Random();
  
  // LOUD 800Hz 500ms Square Wave (LOUD)
  static const String _beepBase64 = "UklGRpQOAABXQVZFZm10IBAAAAABAAEAQB8AAEAfAAABAAgAZGF0YYAOAAD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AP8A/wD/AAAAAAAAAAAAAAB/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/f39/";

  bool isMuted = false;
  String startCommand = "Take your marks";
  double minStartDelay = 0.8;
  double maxStartDelay = 1.5;
  double beepPitch = 1.0; // NEW: Tone Adjustment

  AudioService() {
    _initTTS();
  }

  Future<void> _initTTS() async {
    await _tts.setLanguage("en-US");
    await _tts.setSpeechRate(0.5);
    await _tts.setVolume(0.8);
  }

  String formatDurationForSpeech(Duration d) {
    final int minutes = d.inMinutes;
    final int seconds = d.inSeconds.remainder(60);
    final int tenths = (d.inMilliseconds.remainder(1000) / 100).floor();
    String speech = "";
    if (minutes > 0) speech += "$minutes minutes ";
    speech += "$seconds point $tenths seconds";
    return speech;
  }

  Future<void> say(String text) async {
    if (isMuted) return;
    await _tts.stop();
    await _tts.setPitch(1.0); 
    await _tts.setSpeechRate(0.5);
    await _tts.speak(text);
  }

  Future<void> playBuzzer() async {
    if (isMuted) return;
    HapticFeedback.heavyImpact(); 
    
    try {
      // SET PITCH VIA PLAYBACK RATE
      await _player.setPlaybackRate(beepPitch);
      await _player.play(UrlSource('data:audio/wav;base64,$_beepBase64'), volume: 1.0);
    } catch (e) {
      await _tts.stop();
      await _tts.setPitch(beepPitch * 2.0); // Mimic pitch in TTS fallback
      await _tts.setSpeechRate(1.0); 
      await _tts.speak("T"); 
    }
  }

  Future<void> playStartSequence() async {
    if (isMuted) return;
    await say(startCommand);
    final double delaySeconds = minStartDelay + _random.nextDouble() * (maxStartDelay - minStartDelay);
    await Future.delayed(Duration(milliseconds: (delaySeconds * 1000).toInt()));
    await playBuzzer();
    
    // Timer sync adjustment for duration shifts
    int durationMs = (500 / beepPitch).round();
    await Future.delayed(Duration(milliseconds: durationMs));
  }
}
