import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class IntroAudioService {
  static final IntroAudioService _instance = IntroAudioService._internal();
  factory IntroAudioService() => _instance;
  IntroAudioService._internal();

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  bool _isFading = false;

  AudioPlayer get player => _audioPlayer;
  bool get isPlaying => _isPlaying;

  Future<void> play() async {
    if (_isPlaying || _isFading) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final path = prefs.getString('duebits-intro-audio-path') ?? '';
      if (path.isEmpty) return;
      final volume = prefs.getDouble('duebits-intro-audio-volume') ?? 0.2;

      await _audioPlayer.setVolume(volume);
      await _audioPlayer.play(DeviceFileSource(path));
      _isPlaying = true;
      debugPrint('IntroAudioService: Playing $path at volume $volume');
    } catch (e) {
      debugPrint('IntroAudioService error playing: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _audioPlayer.stop();
      _isPlaying = false;
      debugPrint('IntroAudioService: Stopped playback');
    } catch (e) {
      debugPrint('IntroAudioService error stopping: $e');
    }
  }

  Future<void> fadeOut() async {
    if (!_isPlaying || _isFading) return;
    _isFading = true;
    debugPrint('IntroAudioService: Starting fade-out');
    try {
      final prefs = await SharedPreferences.getInstance();
      final currentVol = prefs.getDouble('duebits-intro-audio-volume') ?? 0.2;
      
      // Gradually step down volume
      const steps = 10;
      final stepVal = currentVol / steps;
      for (int i = steps; i >= 0; i--) {
        await _audioPlayer.setVolume((i * stepVal).clamp(0.0, 1.0));
        await Future.delayed(const Duration(milliseconds: 40));
      }
    } catch (e) {
      debugPrint('IntroAudioService error in fade-out loop: $e');
    }
    
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    
    _isPlaying = false;
    _isFading = false;
    debugPrint('IntroAudioService: Stopped and fade-out completed');
  }

  void dispose() {
    _audioPlayer.dispose();
  }
}
