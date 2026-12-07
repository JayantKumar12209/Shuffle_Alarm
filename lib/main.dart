import 'dart:async';
import 'dart:math';
import 'package:alarm/alarm.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Alarm.init();
  runApp(const ShuffleAlarmApp());
}

class ShuffleAlarmApp extends StatelessWidget {
  const ShuffleAlarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shuffle Alarm',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const AlarmHomePage(),
    );
  }
}

class AlarmHomePage extends StatefulWidget {
  const AlarmHomePage({super.key});

  @override
  State<AlarmHomePage> createState() => _AlarmHomePageState();
}

class _AlarmHomePageState extends State<AlarmHomePage> {
  final AudioPlayer _player = AudioPlayer();
  final Random _random = Random();
  final List<String> _audioPaths = [];
  TimeOfDay _selectedTime = const TimeOfDay(hour: 7, minute: 0);
  AlarmSettings? _activeAlarm;
  StreamSubscription<AlarmSettings>? _ringSub;

  @override
  void initState() {
    super.initState();
    _ringSub = Alarm.ringStream.stream.listen((_) => _playRandomTrack());
  }

  Future<void> _pickAudioFiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
    );
    if (result == null) return;
    setState(() {
      for (final file in result.files) {
        if (file.path != null && !_audioPaths.contains(file.path!)) {
          _audioPaths.add(file.path!);
        }
      }
    });
  }

  Future<void> _playRandomTrack() async {
    if (_audioPaths.isEmpty) return;
    final path = _audioPaths[_random.nextInt(_audioPaths.length)];
    await _player.stop();
    await _player.play(DeviceFileSource(path));
  }

  Future<void> _scheduleAlarm() async {
    if (_audioPaths.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick at least one audio file first.')),
      );
      return;
    }

    final now = DateTime.now();
    var scheduled = DateTime(
      now.year,
      now.month,
      now.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final chosenSound = _audioPaths[_random.nextInt(_audioPaths.length)];
    final settings = AlarmSettings(
      id: 42,
      dateTime: scheduled,
      assetAudioPath: chosenSound,
      loopAudio: true,
      vibrate: true,
      warningNotificationOnKill: true,
      androidFullScreenIntent: true,
      volumeSettings: VolumeSettings.fade(
        volume: 0.8,
        fadeDuration: const Duration(seconds: 3),
        volumeEnforced: true,
      ),
      notificationSettings: const NotificationSettings(
        title: 'Shuffle Alarm',
        body: 'Playing shuffled alarm track',
        stopButton: 'Stop',
        icon: 'notification_icon',
      ),
    );

    await Alarm.set(alarmSettings: settings);
    setState(() => _activeAlarm = settings);
  }

  Future<void> _cancelAlarm() async {
    await _player.stop();
    await Alarm.stop(42);
    setState(() => _activeAlarm = null);
  }

  void _removeTrack(int index) {
    setState(() {
      _audioPaths.removeAt(index);
    });
  }

  @override
  void dispose() {
    _ringSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shuffle Alarm')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: ListTile(
                title: const Text('Alarm Time'),
                subtitle: Text(
                  _selectedTime.format(context),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                trailing: const Icon(Icons.access_time),
                onTap: () async {
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: _selectedTime,
                  );
                  if (picked != null) setState(() => _selectedTime = picked);
                },
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _pickAudioFiles,
              icon: const Icon(Icons.library_music),
              label: Text('Select Audio Files (${_audioPaths.length})'),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _scheduleAlarm,
              icon: const Icon(Icons.alarm_add),
              label: const Text('Set Shuffle Alarm'),
            ),
            if (_activeAlarm != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _cancelAlarm,
                icon: const Icon(Icons.alarm_off),
                label: const Text('Stop / Cancel Alarm'),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Playlist (${_audioPaths.length} tracks)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _audioPaths.isEmpty
                  ? const Center(child: Text('No audio files selected yet.'))
                  : ListView.builder(
                      itemCount: _audioPaths.length,
                      itemBuilder: (_, i) => ListTile(
                        leading: const Icon(Icons.music_note),
                        title: Text(
                          _audioPaths[i].split(RegExp(r'[/\\]')).last,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _removeTrack(i),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
