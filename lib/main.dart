// ignore_for_file: avoid_print

import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';

void main() {
  runApp(const MyRecordApp());
}

class MyRecordApp extends StatelessWidget {
  const MyRecordApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: RecordHome(),
    );
  }
}

class RecordHome extends StatefulWidget {
  const RecordHome({super.key});

  @override
  State<RecordHome> createState() => _RecordHomeState();
}

class _RecordHomeState extends State<RecordHome> {
  final AudioRecorder _recorder = AudioRecorder();
  String? _recordedFilePath;

  /// طلب صلاحيات المايك والتخزين
  Future<bool> _requestPermissions() async {
    final micStatus = await Permission.microphone.request();
    final storageStatus = await Permission.manageExternalStorage.request();

    if (micStatus.isDenied || storageStatus.isDenied) {
      print('❌ Permissions denied');
      return false;
    }

    return micStatus.isGranted && storageStatus.isGranted;
  }

  /// تحديد مسار الحفظ داخل /storage/emulated/0/Recordings
  Future<String> _getExternalFilePath() async {
    final directory = Directory('/storage/emulated/0/Recordings');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final filePath =
        '${directory.path}/my_record_${DateTime.now().millisecondsSinceEpoch}.m4a';
    return filePath;
  }

  Future<void> _startRecording() async {
    if (await _requestPermissions() && await _recorder.hasPermission()) {
      final path = await _getExternalFilePath();

      setState(() {
        _recordedFilePath = null;
      });

      await _recorder.start(
        RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: path,
      );

      print('🎙️ Recording started to: $path');
    } else {
      print('❌ Permission not granted');
    }
  }

  Future<void> _stopRecording() async {
    final path = await _recorder.stop();
    if (path != null) {
      setState(() {
        _recordedFilePath = path;
      });

      print('✅ Recording saved to: $path');

      final file = File(path);
      if (await file.exists()) {
        print('📂 File exists: ${await file.length()} bytes');
      } else {
        print('❌ File not found!');
      }
    } else {
      print('❌ No path returned from stop()');
    }
  }

  Future<void> _pauseRecording() async {
    await _recorder.pause();
    print('⏸️ Recording paused');
  }

  Future<void> _resumeRecording() async {
    await _recorder.resume();
    print('▶️ Recording resumed');
  }

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Audio Recorder')),
      body: Center(
        child: _recordedFilePath != null
            ? Text("✅ تم الحفظ:\n$_recordedFilePath")
            : const Text("🎤 جاهز للتسجيل"),
      ),
      bottomNavigationBar: BottomAppBar(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              ElevatedButton.icon(
                onPressed: _startRecording,
                icon: const Icon(Icons.fiber_manual_record),
                label: const Text("Record"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              ),
              ElevatedButton.icon(
                onPressed: _pauseRecording,
                icon: const Icon(Icons.pause),
                label: const Text("Pause"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              ),
              ElevatedButton.icon(
                onPressed: _resumeRecording,
                icon: const Icon(Icons.play_arrow),
                label: const Text("Resume"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
              ),
              ElevatedButton.icon(
                onPressed: _stopRecording,
                label: const Text("Stop"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.black),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
