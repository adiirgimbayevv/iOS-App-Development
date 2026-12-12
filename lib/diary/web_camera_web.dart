import 'dart:async';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../core/app_theme.dart';

int _viewCounter = 0;

Future<String?> capturePhotoFromWebCamera(BuildContext context) async {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => const _WebCameraDialog(),
  );
}

class _WebCameraDialog extends StatefulWidget {
  const _WebCameraDialog();

  @override
  State<_WebCameraDialog> createState() => _WebCameraDialogState();
}

class _WebCameraDialogState extends State<_WebCameraDialog> {
  late final String _viewType;
  late final web.HTMLVideoElement _videoElement;
  web.MediaStream? _stream;
  bool _isReady = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _viewCounter++;
    _viewType = 'narxoz-webcam-view-$_viewCounter';
    _videoElement = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover'
      ..style.borderRadius = '16px';

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _videoElement,
    );

    _startCamera();
  }

  Future<void> _startCamera() async {
    try {
      final mediaDevices = web.window.navigator.mediaDevices;
      final constraints = web.MediaStreamConstraints(
        video: true.toJS,
        audio: false.toJS,
      );
      final stream = await mediaDevices.getUserMedia(constraints).toDart;
      _stream = stream;
      _videoElement.srcObject = stream;
      await _videoElement.play().toDart;
      if (!mounted) return;
      setState(() {
        _isReady = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Camera access denied or webcam not found: $e';
      });
    }
  }

  void _stopCamera() {
    final stream = _stream;
    if (stream != null) {
      final tracks = stream.getTracks().toDart;
      for (final track in tracks) {
        track.stop();
      }
      _stream = null;
    }
  }

  void _takeSnapshot() {
    final videoWidth = _videoElement.videoWidth > 0 ? _videoElement.videoWidth : 1080;
    final videoHeight = _videoElement.videoHeight > 0 ? _videoElement.videoHeight : 720;

    int targetWidth = videoWidth;
    int targetHeight = videoHeight;
    if (targetWidth > 1080) {
      targetHeight = (targetHeight * 1080 / targetWidth).round();
      targetWidth = 1080;
    }

    final canvas = web.HTMLCanvasElement()
      ..width = targetWidth
      ..height = targetHeight;

    final ctx2d = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
    ctx2d?.drawImage(_videoElement, 0, 0, targetWidth, targetHeight);

    final dataUrl = canvas.toDataURL('image/jpeg', 0.8.toJS);
    _stopCamera();
    Navigator.of(context).pop(dataUrl);
  }

  @override
  void dispose() {
    _stopCamera();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Live Camera Viewfinder',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.muted),
                    onPressed: () {
                      _stopCamera();
                      Navigator.of(context).pop(null);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  height: 320,
                  width: double.infinity,
                  color: Colors.black,
                  child: _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(
                              _error!,
                              style: const TextStyle(color: AppColors.danger),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        )
                      : Stack(
                          alignment: Alignment.center,
                          children: [
                            HtmlElementView(viewType: _viewType),
                            if (!_isReady)
                              const CircularProgressIndicator(
                                color: AppColors.purpleGlow,
                              ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        _stopCamera();
                        Navigator.of(context).pop(null);
                      },
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isReady ? _takeSnapshot : null,
                      icon: const Icon(Icons.camera),
                      label: const Text('Capture Photo'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
