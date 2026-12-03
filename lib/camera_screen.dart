import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import 'theme.dart';

/// Full-screen camera that returns JPEG bytes, or null when closed.
class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  static Future<Uint8List?> takePhoto(BuildContext context) =>
      Navigator.of(context).push<Uint8List>(
        MaterialPageRoute(builder: (_) => const CameraScreen()),
      );

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  CameraController? _controller;
  int _index = 0;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start(0);
  }

  Future<void> _start(int index) async {
    try {
      if (_cameras.isEmpty) {
        _cameras = await availableCameras();
        if (!mounted) return;
        if (_cameras.isEmpty) {
          setState(() => _error = 'No camera found on this device.');
          return;
        }
        final back = _cameras.indexWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back,
        );
        if (back >= 0) index = back;
      }

      final old = _controller;
      if (mounted) setState(() => _controller = null);
      await old?.dispose();

      final controller = CameraController(
        _cameras[index],
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _index = index;
        _error = null;
        _busy = false;
      });
    } on CameraException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.code == 'CameraAccessDenied'
            ? 'Camera permission was denied. Allow it in Settings > Apps.'
            : 'Camera error: ${error.description ?? error.code}';
        _busy = false;
      });
    }
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _busy) return;
    setState(() => _busy = true);
    try {
      final XFile file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (mounted) Navigator.pop(context, bytes);
    } on CameraException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Could not take photo: ${error.description ?? error.code}';
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (state == AppLifecycleState.inactive && controller != null) {
      _controller = null;
      controller.dispose();
    } else if (state == AppLifecycleState.resumed && _controller == null) {
      _start(_index);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 14, bottom: 12),
              child: Eyebrow('Frame your whole fit', color: Colors.white70),
            ),
            Expanded(
              child: Center(
                child: _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                      )
                    : (controller == null || !controller.value.isInitialized)
                    ? const CircularProgressIndicator()
                    : Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: CameraPreview(controller),
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    tooltip: 'Close',
                    iconSize: 32,
                    color: Colors.white,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                  GestureDetector(
                    onTap: _capture,
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 4),
                      ),
                      padding: const EdgeInsets.all(5),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _busy ? Colors.white38 : Colors.white,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Switch camera',
                    iconSize: 32,
                    color: Colors.white,
                    icon: const Icon(Icons.cameraswitch),
                    onPressed: _cameras.length < 2
                        ? null
                        : () => _start((_index + 1) % _cameras.length),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
