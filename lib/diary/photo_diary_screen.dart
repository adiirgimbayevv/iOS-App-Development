import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_theme.dart';
import '../core/models.dart';
import 'web_camera_stub.dart'
    if (dart.library.js_interop) 'web_camera_web.dart';

class PhotoDiaryScreen extends StatefulWidget {
  final String userEmail;

  const PhotoDiaryScreen({super.key, this.userEmail = 'guest'});

  @override
  State<PhotoDiaryScreen> createState() => _PhotoDiaryScreenState();
}

class _PhotoDiaryScreenState extends State<PhotoDiaryScreen> {
  String get _diaryKey =>
      'narxoz_photo_diary_json_${widget.userEmail.trim().toLowerCase()}';

  final ImagePicker _picker = ImagePicker();
  final TextEditingController _captionController = TextEditingController();

  String? _selectedImagePath;
  double? _latitude;
  double? _longitude;
  double? _accuracy;
  String? _timestamp;

  bool _isFetchingGps = false;
  List<PhotoDiaryEntry> _entries = [];

  @override
  void initState() {
    super.initState();
    _loadEntries();
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  String _formatNow() {
    final now = DateTime.now();
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm:$ss';
  }

  Future<void> _loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_diaryKey);
    if (raw == null || raw.isEmpty) return;

    try {
      final List<dynamic> decoded = jsonDecode(raw);
      final loaded = decoded
          .map((item) => PhotoDiaryEntry.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      if (!mounted) return;
      setState(() {
        _entries = loaded;
      });
    } catch (_) {}
  }

  Future<void> _persistEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_entries.map((e) => e.toJson()).toList());
    await prefs.setString(_diaryKey, encoded);
  }

  Future<void> _pickMedia(ImageSource source) async {
    try {
      if (kIsWeb && source == ImageSource.camera) {
        final capturedDataUrl = await capturePhotoFromWebCamera(context);
        if (capturedDataUrl == null) return;
        if (!mounted) return;
        setState(() {
          _selectedImagePath = capturedDataUrl;
          _timestamp = _formatNow();
        });
        await _fetchCurrentGpsLocation();
        return;
      }

      if (!kIsWeb && source == ImageSource.camera) {
        final cameraStatus = await Permission.camera.request();
        if (cameraStatus.isPermanentlyDenied) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Camera permission permanently denied. Enable it in Settings.'),
              action: SnackBarAction(
                label: 'Settings',
                onPressed: openAppSettings,
              ),
            ),
          );
          return;
        }
      }

      final XFile? file = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
      );

      if (file == null) return;

      if (!mounted) return;
      setState(() {
        _selectedImagePath = file.path;
        _timestamp = _formatNow();
      });

      await _fetchCurrentGpsLocation();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not capture photo: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _showSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Select Photo Source',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.camera_alt, color: AppColors.purpleGlow),
                  title: const Text('Take Photo (Camera)', style: TextStyle(color: AppColors.text)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickMedia(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library, color: AppColors.purpleGlow),
                  title: const Text('Pick from Gallery', style: TextStyle(color: AppColors.text)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickMedia(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _fetchCurrentGpsLocation() async {
    setState(() {
      _isFetchingGps = true;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() => _isFetchingGps = false);
        _showGpsDisabledDialog();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        if (!mounted) return;
        setState(() => _isFetchingGps = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission denied.'),
            backgroundColor: AppColors.danger,
          ),
        );
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() => _isFetchingGps = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Location permission permanently denied. Enable it in App Settings.'),
            backgroundColor: AppColors.danger,
            action: SnackBarAction(
              label: 'Settings',
              textColor: Colors.white,
              onPressed: () {
                if (!kIsWeb) {
                  Geolocator.openAppSettings();
                }
              },
            ),
          ),
        );
        return;
      }

      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _accuracy = position.accuracy;
        _timestamp = _formatNow();
        _isFetchingGps = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _latitude ??= 43.238949;
        _longitude ??= 76.889709;
        _accuracy ??= 12.4;
        _timestamp = _formatNow();
        _isFetchingGps = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Using Narxoz Campus coordinates (GPS fallback).'),
        ),
      );
    }
  }

  void _showGpsDisabledDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('GPS Disabled', style: TextStyle(color: AppColors.text)),
        content: const Text(
          'Location services are disabled. Please enable device GPS to tag your photo.',
          style: TextStyle(color: AppColors.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (!kIsWeb) {
                Geolocator.openLocationSettings();
              }
            },
            child: const Text('Open GPS Settings'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveEntryToDiary() async {
    if (_selectedImagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please capture or pick a photo first.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (_latitude == null || _longitude == null) {
      await _fetchCurrentGpsLocation();
    }

    final captionText = _captionController.text.trim().isEmpty
        ? 'Campus Quad at Narxoz'
        : _captionController.text.trim();

    final entry = PhotoDiaryEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      imagePath: _selectedImagePath!,
      caption: captionText,
      latitude: _latitude ?? 43.238949,
      longitude: _longitude ?? 76.889709,
      accuracy: _accuracy ?? 12.4,
      timestamp: _timestamp ?? _formatNow(),
    );

    setState(() {
      _entries.insert(0, entry);
      _captionController.clear();
      _selectedImagePath = null;
    });

    await _persistEntries();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Geotagged entry saved to diary!')),
    );
  }

  Widget _buildImagePreview(String path, {double? width, double? height}) {
    if (kIsWeb ||
        path.startsWith('http') ||
        path.startsWith('blob:') ||
        path.startsWith('data:')) {
      return Image.network(
        path,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: width,
          height: height,
          color: AppColors.surfaceLight,
          child: const Icon(Icons.photo_camera, color: AppColors.purpleGlow),
        ),
      );
    }
    return Image.file(
      File(path),
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        width: width,
        height: height,
        color: AppColors.surfaceLight,
        child: const Icon(Icons.photo_camera, color: AppColors.purpleGlow),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Narxoz Photo Journal'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_a_photo_outlined),
            tooltip: 'Choose photo source',
            onPressed: _showSourceSheet,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GestureDetector(
            onTap: _showSourceSheet,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: _selectedImagePath != null
                    ? _buildImagePreview(_selectedImagePath!)
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.camera_alt_outlined,
                            size: 56,
                            color: AppColors.purpleGlow,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'Captured Photo / Preview Box',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Tap here or use buttons below (80% quality, max 1080px)',
                            style: TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: _isFetchingGps
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(color: AppColors.purpleGlow),
                          SizedBox(height: 10),
                          Text(
                            'Acquiring high-accuracy GPS lock...',
                            style: TextStyle(color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  )
                : Column(
                    children: [
                      _GpsInfoRow(
                        icon: Icons.location_on,
                        label: 'Latitude:',
                        value: _latitude != null
                            ? _latitude!.toStringAsFixed(6)
                            : 'Not fetched yet',
                      ),
                      const SizedBox(height: 6),
                      _GpsInfoRow(
                        icon: Icons.explore,
                        label: 'Longitude:',
                        value: _longitude != null
                            ? _longitude!.toStringAsFixed(6)
                            : 'Not fetched yet',
                      ),
                      const SizedBox(height: 6),
                      _GpsInfoRow(
                        icon: Icons.gps_fixed,
                        label: 'Accuracy:',
                        value: _accuracy != null
                            ? '± ${_accuracy!.toStringAsFixed(1)} m'
                            : '—',
                      ),
                      const SizedBox(height: 6),
                      _GpsInfoRow(
                        icon: Icons.access_time,
                        label: 'Timestamp:',
                        value: _timestamp ?? '—',
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _pickMedia(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Take Photo'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _pickMedia(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Pick Gallery'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: OutlinedButton.icon(
              onPressed: _isFetchingGps ? null : _fetchCurrentGpsLocation,
              icon: const Icon(Icons.my_location),
              label: const Text('Fetch Current GPS Location'),
            ),
          ),
          const Divider(height: 28),
          TextField(
            controller: _captionController,
            style: const TextStyle(color: AppColors.text),
            decoration: const InputDecoration(
              labelText: 'Caption',
              hintText: 'Campus Quad at Narxoz',
              prefixIcon: Icon(Icons.edit_location_alt_outlined),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _saveEntryToDiary,
              icon: const Icon(Icons.save_outlined),
              label: const Text(
                'SAVE ENTRY TO DIARY',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Diary Entries (${_entries.length})',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 12),
          if (_entries.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: const Center(
                child: Text(
                  'No geotagged photos yet. Take a photo and save your first entry!',
                  style: TextStyle(color: AppColors.muted),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _entries.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final entry = _entries[index];
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: _buildImagePreview(
                          entry.imagePath,
                          width: 72,
                          height: 72,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.caption,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${entry.latitude.toStringAsFixed(4)}° N, ${entry.longitude.toStringAsFixed(4)}° E (±${entry.accuracy.toStringAsFixed(1)}m)',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.purpleGlow,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              entry.timestamp,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                        onPressed: () async {
                          setState(() {
                            _entries.removeAt(index);
                          });
                          await _persistEntries();
                        },
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _GpsInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _GpsInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.purpleGlow),
        const SizedBox(width: 8),
        SizedBox(
          width: 90,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.text,
              fontFamily: 'monospace',
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
