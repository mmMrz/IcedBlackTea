import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const IcedBlackTeaApp());
}

class IcedBlackTeaApp extends StatelessWidget {
  const IcedBlackTeaApp({super.key, this.home = const TeaBottlePage()});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Iced Black Tea',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xffd34222)),
        useMaterial3: true,
      ),
      home: home,
    );
  }
}

class TeaBottlePage extends StatefulWidget {
  const TeaBottlePage({
    super.key,
    this.enableMotion = true,
    this.enableAudio = true,
  });

  final bool enableMotion;
  final bool enableAudio;

  @override
  State<TeaBottlePage> createState() => _TeaBottlePageState();
}

class _TeaBottlePageState extends State<TeaBottlePage>
    with WidgetsBindingObserver {
  static const _tiltStartThreshold = 3.2;
  static const _tiltStopThreshold = 1.7;
  static const _maxBottleTilt = 0.32;
  static const _audioAsset = 'audio/pouring.mp3';

  final AudioPlayer _player = AudioPlayer();

  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  bool _isPouring = false;
  bool _isAudioPrepared = false;
  double _bottleRotation = 0;
  double _lastSideTilt = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.enableAudio) {
      unawaited(_prepareAudio());
    }
    if (widget.enableMotion) {
      _accelerometerSubscription = accelerometerEventStream(
        samplingPeriod: SensorInterval.uiInterval,
      ).listen(_handleAccelerometerEvent);
    }
  }

  Future<void> _prepareAudio() async {
    await _player.setReleaseMode(ReleaseMode.loop);
    await _player.setVolume(0.9);
    _isAudioPrepared = true;
    if (_isPouring) {
      await _player.play(AssetSource(_audioAsset));
    }
  }

  void _handleAccelerometerEvent(AccelerometerEvent event) {
    final sideTilt = event.x.abs();
    final shouldPour = _isPouring
        ? sideTilt > _tiltStopThreshold
        : sideTilt > _tiltStartThreshold;
    final rotation = (-event.x / 9.8).clamp(-1.0, 1.0) * _maxBottleTilt;

    if (shouldPour != _isPouring) {
      shouldPour ? unawaited(_startPouring()) : unawaited(_stopPouring());
    }

    if ((rotation - _bottleRotation).abs() > 0.01 ||
        (sideTilt - _lastSideTilt).abs() > 0.1) {
      setState(() {
        _bottleRotation = rotation;
        _lastSideTilt = sideTilt;
      });
    }
  }

  Future<void> _startPouring() async {
    if (_isPouring) {
      return;
    }

    setState(() => _isPouring = true);
    if (widget.enableAudio && _isAudioPrepared) {
      await _player.play(AssetSource(_audioAsset));
    }
  }

  Future<void> _stopPouring() async {
    if (!_isPouring) {
      return;
    }

    setState(() => _isPouring = false);
    if (widget.enableAudio) {
      await _player.pause();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      unawaited(_stopPouring());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _accelerometerSubscription?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xfffff3de),
      body: SafeArea(
        child: Center(
          child: AnimatedRotation(
            turns: _bottleRotation / (2 * math.pi),
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOut,
            child: AnimatedScale(
              scale: _isPouring ? 1.04 : 1,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: Image.asset(
                'assets/images/icedblacktea.png',
                width: MediaQuery.sizeOf(context).width * 0.7,
                height: MediaQuery.sizeOf(context).height * 0.76,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
