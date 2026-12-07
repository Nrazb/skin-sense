import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:skinsense/core/theme/app_theme.dart';
import 'package:skinsense/features/scan/presentation/bloc/scan_bloc.dart';
import 'package:skinsense/features/scan/presentation/pages/result_page.dart';

enum _ScanReadinessStatus { noFace, lowLight, tooFar, tooClose, ideal }

class ScanPage extends StatefulWidget {
  const ScanPage({super.key, this.onBackTap});

  final VoidCallback? onBackTap;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> with WidgetsBindingObserver {
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];
  int _selectedCameraIndex = 0;
  bool _isCameraInitialized = false;
  String? _cameraError;

  late final FaceDetector _faceDetector;
  bool _isDetectingFrame = false;
  DateTime _lastProcessed = DateTime.fromMillisecondsSinceEpoch(0);

  _ScanReadinessStatus _readinessStatus = _ScanReadinessStatus.noFace;
  Rect? _detectedFaceRect;
  Size? _cameraImageSize;
  double _brightnessScore = 100.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.fast,
        enableTracking: true,
      ),
    );
    _initCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopCameraSafely();
    _faceDetector.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      _stopCameraSafely();
    } else if (state == AppLifecycleState.resumed && _cameras.isNotEmpty) {
      _startCamera(_cameras[_selectedCameraIndex]);
    }
  }

  Future<void> _stopCameraSafely() async {
    final controller = _cameraController;
    _cameraController = null;
    if (controller != null) {
      try {
        if (controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
        await controller.dispose();
      } catch (_) {}
    }
    if (mounted) {
      setState(() => _isCameraInitialized = false);
    }
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() => _cameraError = 'Kamera tidak ditemukan pada perangkat.');
        return;
      }

      final frontIndex = _cameras.indexWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
      );
      _selectedCameraIndex = frontIndex != -1 ? frontIndex : 0;

      await _startCamera(_cameras[_selectedCameraIndex]);
    } catch (e) {
      if (mounted) {
        setState(() => _cameraError = 'Gagal mengakses kamera: $e');
      }
    }
  }

  Future<void> _startCamera(CameraDescription camera) async {
    await _stopCameraSafely();

    // Gunakan ResolutionPreset.high agar pori-pori & tekstur kulit tertangkap tajam
    final controller = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    _cameraController = controller;

    try {
      await controller.initialize();
      if (!mounted) return;

      setState(() {
        _isCameraInitialized = true;
        _cameraError = null;
      });

      await controller.startImageStream(_processCameraImage);
    } catch (e) {
      if (mounted) {
        setState(
          () => _cameraError =
              'Izin kamera ditolak atau sedang dipakai aplikasi lain.',
        );
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    _selectedCameraIndex = (_selectedCameraIndex + 1) % _cameras.length;
    setState(() {
      _detectedFaceRect = null;
      _readinessStatus = _ScanReadinessStatus.noFace;
    });
    await _startCamera(_cameras[_selectedCameraIndex]);
  }

  double _estimateBrightness(CameraImage image) {
    final bytes = image.planes.first.bytes;
    if (bytes.isEmpty) return 100.0;

    int sum = 0;
    int count = 0;

    if (Platform.isAndroid) {
      const step = 32;
      for (int i = 0; i < bytes.length; i += step) {
        sum += bytes[i];
        count++;
      }
    } else {
      const step = 64;
      for (int i = 0; i + 2 < bytes.length; i += step) {
        final b = bytes[i];
        final g = bytes[i + 1];
        final r = bytes[i + 2];
        sum += ((0.299 * r) + (0.587 * g) + (0.114 * b)).round();
        count++;
      }
    }

    return count == 0 ? 100.0 : sum / count;
  }

  Future<void> _processCameraImage(CameraImage image) async {
    final now = DateTime.now();
    if (_isDetectingFrame ||
        now.difference(_lastProcessed).inMilliseconds < 180) {
      return;
    }

    _isDetectingFrame = true;
    _lastProcessed = now;

    try {
      final brightness = _estimateBrightness(image);
      final isLowLight = brightness < 68.0;

      final inputImage = _buildInputImage(image);
      if (inputImage == null) {
        _isDetectingFrame = false;
        return;
      }

      final faces = await _faceDetector.processImage(inputImage);
      if (!mounted) return;

      if (faces.isEmpty) {
        setState(() {
          _brightnessScore = brightness;
          _detectedFaceRect = null;
          _readinessStatus = isLowLight
              ? _ScanReadinessStatus.lowLight
              : _ScanReadinessStatus.noFace;
        });
      } else {
        faces.sort(
          (a, b) => (b.boundingBox.width * b.boundingBox.height).compareTo(
            a.boundingBox.width * a.boundingBox.height,
          ),
        );
        final face = faces.first;
        final box = face.boundingBox;

        final sensorOrientation =
            _cameras[_selectedCameraIndex].sensorOrientation;
        final isRotated = sensorOrientation == 90 || sensorOrientation == 270;
        final effectiveFrameWidth = isRotated
            ? image.height.toDouble()
            : image.width.toDouble();
        final effectiveFrameHeight = isRotated
            ? image.width.toDouble()
            : image.height.toDouble();

        final widthRatio = box.width / effectiveFrameWidth;
        final centerX = box.center.dx / effectiveFrameWidth;
        final centerY = box.center.dy / effectiveFrameHeight;
        final isCentered =
            centerX > 0.22 &&
            centerX < 0.78 &&
            centerY > 0.18 &&
            centerY < 0.82;

        // Ekstra close-up: wajah harus mengisi 58% - 82% lebar frame
        _ScanReadinessStatus status;
        if (isLowLight) {
          status = _ScanReadinessStatus.lowLight;
        } else if (!isCentered) {
          status = _ScanReadinessStatus.noFace;
        } else if (widthRatio < 0.58) {
          status = _ScanReadinessStatus.tooFar;
        } else if (widthRatio > 0.82) {
          status = _ScanReadinessStatus.tooClose;
        } else {
          status = _ScanReadinessStatus.ideal;
        }

        setState(() {
          _brightnessScore = brightness;
          _detectedFaceRect = box;
          _cameraImageSize = Size(effectiveFrameWidth, effectiveFrameHeight);
          _readinessStatus = status;
        });
      }
    } catch (_) {
      // Abaikan frame yang gagal didekode
    } finally {
      _isDetectingFrame = false;
    }
  }

  InputImage? _buildInputImage(CameraImage image) {
    final camera = _cameras[_selectedCameraIndex];
    final rotation = InputImageRotationValue.fromRawValue(
      camera.sensorOrientation,
    );
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  /// Memotong foto sesuai kotak wajah terdeteksi (dengan margin 15%)
  /// agar model CNN fokus menganalisis kulit wajah tanpa background yang terlalu luas.
  Future<String> _cropToDetectedFace(String originalPath) async {
    final faceRect = _detectedFaceRect;
    final frameSize = _cameraImageSize;
    if (faceRect == null || frameSize == null) return originalPath;

    try {
      final bytes = await File(originalPath).readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return originalPath;

      final baked = img.bakeOrientation(decoded);
      final isFrontCamera =
          _cameras[_selectedCameraIndex].lensDirection ==
          CameraLensDirection.front;

      final scaleX = baked.width / frameSize.width;
      final scaleY = baked.height / frameSize.height;

      // Tambah margin 15% di sekeliling wajah agar dahi & dagu ikut utuh
      final padX = faceRect.width * 0.15;
      final padY = faceRect.height * 0.18;

      double normLeft = (faceRect.left - padX) * scaleX;
      double normRight = (faceRect.right + padX) * scaleX;
      final double normTop = (faceRect.top - padY) * scaleY;
      final double normBottom = (faceRect.bottom + padY) * scaleY;

      // Jika kamera depan menyimpan gambar non-mirror sedangkan preview di-mirror
      if (isFrontCamera && Platform.isAndroid) {
        final mirroredLeft = baked.width - normRight;
        final mirroredRight = baked.width - normLeft;
        normLeft = mirroredLeft;
        normRight = mirroredRight;
      }

      final x = normLeft.clamp(0, baked.width - 1).toInt();
      final y = normTop.clamp(0, baked.height - 1).toInt();
      final w = (normRight - normLeft).clamp(1, baked.width - x).toInt();
      final h = (normBottom - normTop).clamp(1, baked.height - y).toInt();

      final cropped = img.copyCrop(baked, x: x, y: y, width: w, height: h);
      final tempDir = await getTemporaryDirectory();
      final croppedPath =
          '${tempDir.path}/face_crop_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(croppedPath).writeAsBytes(img.encodeJpg(cropped, quality: 92));

      return croppedPath;
    } catch (_) {
      return originalPath;
    }
  }

  Future<void> _capturePhoto() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    // Peringatkan jika wajah terlalu jauh agar hasil CNN tidak buram
    if (_readinessStatus == _ScanReadinessStatus.tooFar) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: Color(0xFFFF5A67),
          content: Text(
            'Wajah masih terlalu jauh. Dekatkan wajah hingga bingkai oval berwarna hijau.',
          ),
        ),
      );
      return;
    }

    try {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
      final XFile file = await controller.takePicture();
      final processedPath = await _cropToDetectedFace(file.path);
      if (!mounted) return;

      context.read<ScanBloc>().add(ScanImageCaptured(processedPath));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mengambil foto: $e')));
      if (_cameras.isNotEmpty) {
        _startCamera(_cameras[_selectedCameraIndex]);
      }
    }
  }

  void _pickFromGallery() {
    context.read<ScanBloc>().add(const ScanImageRequested(ImageSource.gallery));
  }

  void _showGuideSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Panduan Pemindaian Wajah',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 12),
            const _GuideRow(
              icon: Icons.straighten_rounded,
              text:
                  'Dekatkan wajah (sekitar 20–25 cm) hingga memenuhi bingkai oval dan berubah menjadi hijau.',
            ),
            const SizedBox(height: 10),
            const _GuideRow(
              icon: Icons.wb_sunny_outlined,
              text:
                  'Pastikan ruangan cukup terang agar pori-pori dan tekstur kulit terlihat jelas.',
            ),
            const SizedBox(height: 10),
            const _GuideRow(
              icon: Icons.face_retouching_natural_rounded,
              text: 'Lepas kacamata dan masker, lalu hadap lurus ke kamera.',
            ),
          ],
        ),
      ),
    );
  }

  bool get _isIdeal => _readinessStatus == _ScanReadinessStatus.ideal;
  bool get _isLowLight => _readinessStatus == _ScanReadinessStatus.lowLight;

  Color get _indicatorColor {
    return _isIdeal ? const Color(0xFF10B981) : const Color(0xFFFF5A67);
  }

  String get _topLightingText {
    if (_isLowLight) {
      return 'Cahaya kurang (${_brightnessScore.round()}), cari tempat lebih terang';
    }
    return 'Penuhi bingkai oval dengan wajahmu, pastikan cahaya cukup';
  }

  String get _bottomWarningText {
    switch (_readinessStatus) {
      case _ScanReadinessStatus.ideal:
        return 'Jarak dekat ideal terdeteksi • Tekstur kulit jelas & siap dipindai';
      case _ScanReadinessStatus.lowLight:
        return 'Pencahayaan terlalu redup, hadapkan wajah ke sumber cahaya';
      case _ScanReadinessStatus.tooFar:
        return 'Wajah masih terlalu jauh, dekatkan lagi hingga memenuhi bingkai oval';
      case _ScanReadinessStatus.tooClose:
        return 'Jarak terlalu dekat, mundurkan wajah sedikit dari kamera';
      case _ScanReadinessStatus.noFace:
        return 'Wajah tidak terdeteksi, coba hadap lurus ke kamera';
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ScanBloc, ScanState>(
      listener: (context, state) async {
        if (state.status == ScanStatus.success && state.analysis != null) {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ResultPage(analysis: state.analysis!),
            ),
          );
          if (mounted) {
            context.read<ScanBloc>().add(const ScanReset());
            if (_cameras.isNotEmpty) {
              _startCamera(_cameras[_selectedCameraIndex]);
            }
          }
        } else if (state.status == ScanStatus.failure &&
            state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFFFF5A67),
              behavior: SnackBarBehavior.floating,
              content: Text(state.message!),
            ),
          );
          context.read<ScanBloc>().add(const ScanReset());
          if (_cameras.isNotEmpty) {
            _startCamera(_cameras[_selectedCameraIndex]);
          }
        }
      },
      builder: (context, state) {
        final isProcessing =
            state.status == ScanStatus.validating ||
            state.status == ScanStatus.analyzing;

        return Scaffold(
          backgroundColor: const Color(0xFFEAF2FC),
          body: SafeArea(
            bottom: false,
            child: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 115),
                  children: [
                    // 1. Top Header Bar (Judul Tengah Simetris + Tombol Bantuan ? di Kanan)
                    SizedBox(
                      height: 44,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Pindai Wajah',
                                style: TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.navy,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'ANALISIS DERMATOLOGI',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                  color: AppTheme.slate,
                                ),
                              ),
                            ],
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: _CircleHeaderButton(
                              icon: Icons.help_outline_rounded,
                              onTap: _showGuideSheet,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 2. Kartu Kamera Utama
                    ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: AspectRatio(
                        aspectRatio: 3 / 3.9,
                        child: Container(
                          color: const Color(0xFF1A2942),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              // Live Camera Feed
                              if (_isCameraInitialized &&
                                  _cameraController != null)
                                FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width:
                                        _cameraController!
                                            .value
                                            .previewSize
                                            ?.height ??
                                        300,
                                    height:
                                        _cameraController!
                                            .value
                                            .previewSize
                                            ?.width ??
                                        400,
                                    child: CameraPreview(_cameraController!),
                                  ),
                                )
                              else
                                Center(
                                  child: _cameraError != null
                                      ? Padding(
                                          padding: const EdgeInsets.all(20),
                                          child: Text(
                                            _cameraError!,
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                        )
                                      : const CircularProgressIndicator(
                                          color: AppTheme.coral,
                                        ),
                                ),

                              // Live Face Bounding Box
                              if (_isCameraInitialized &&
                                  _detectedFaceRect != null &&
                                  _cameraImageSize != null)
                                CustomPaint(
                                  painter: _CardFaceBoxPainter(
                                    faceRect: _detectedFaceRect!,
                                    imageSize: _cameraImageSize!,
                                    color: _indicatorColor,
                                    isFrontCamera:
                                        _cameras[_selectedCameraIndex]
                                            .lensDirection ==
                                        CameraLensDirection.front,
                                  ),
                                ),

                              // Bingkai Panduan Oval Lebih Besar agar Wajah Dekat
                              IgnorePointer(
                                child: Center(
                                  child: SizedBox(
                                    width: 245,
                                    height: 300,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        CustomPaint(
                                          size: const Size(212, 272),
                                          painter: _DashedOvalPainter(
                                            color: _indicatorColor,
                                          ),
                                        ),
                                        _CornerBracket(
                                          alignment: Alignment.topLeft,
                                          color: _isIdeal
                                              ? _indicatorColor
                                              : Colors.white,
                                        ),
                                        _CornerBracket(
                                          alignment: Alignment.topRight,
                                          color: _isIdeal
                                              ? _indicatorColor
                                              : Colors.white,
                                        ),
                                        _CornerBracket(
                                          alignment: Alignment.bottomLeft,
                                          color: _isIdeal
                                              ? _indicatorColor
                                              : Colors.white,
                                        ),
                                        _CornerBracket(
                                          alignment: Alignment.bottomRight,
                                          color: _isIdeal
                                              ? _indicatorColor
                                              : Colors.white,
                                        ),
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: Colors.white.withOpacity(
                                              0.9,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              // Pil Atas di Dalam Kamera (Status Pencahayaan)
                              Positioned(
                                top: 14,
                                left: 16,
                                right: 16,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isLowLight
                                        ? const Color(
                                            0xFFFF5A67,
                                          ).withOpacity(0.92)
                                        : Colors.white.withOpacity(0.84),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.wb_sunny_outlined,
                                        size: 16,
                                        color: _isLowLight
                                            ? Colors.white
                                            : AppTheme.navy,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _topLightingText,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: _isLowLight
                                                ? Colors.white
                                                : AppTheme.navy,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // Banner Bawah di Dalam Kamera
                              Positioned(
                                bottom: 14,
                                left: 16,
                                right: 16,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _isIdeal
                                        ? const Color(
                                            0xFF10B981,
                                          ).withOpacity(0.92)
                                        : Colors.white.withOpacity(0.86),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: _indicatorColor.withOpacity(0.65),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        _isIdeal
                                            ? Icons.check_circle_outline_rounded
                                            : Icons.warning_amber_rounded,
                                        size: 20,
                                        color: _isIdeal
                                            ? Colors.white
                                            : const Color(0xFFFF5A67),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          _bottomWarningText,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            height: 1.32,
                                            fontWeight: FontWeight.w700,
                                            color: _isIdeal
                                                ? Colors.white
                                                : AppTheme.navy,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 3. Tiga Tombol Kontrol (Galeri - Pindai - Putar)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _ActionCircleButton(
                          icon: Icons.photo_library_outlined,
                          label: 'Galeri',
                          onTap: isProcessing ? null : _pickFromGallery,
                        ),

                        Column(
                          children: [
                            GestureDetector(
                              onTap: isProcessing ? null : _capturePhoto,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _isIdeal
                                        ? const Color(0xFF10B981)
                                        : const Color(0xFFFF6B7A),
                                    width: 3.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          (_isIdeal
                                                  ? const Color(0xFF10B981)
                                                  : const Color(0xFFFF6B7A))
                                              .withOpacity(0.28),
                                      blurRadius: 14,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Pindai',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy,
                              ),
                            ),
                          ],
                        ),

                        _ActionCircleButton(
                          icon: Icons.cameraswitch_outlined,
                          label: 'Putar',
                          onTap: isProcessing ? null : _switchCamera,
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // 4. Banner Tips Bawah
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCE7F7),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.visibility_outlined,
                            size: 18,
                            color: AppTheme.slate,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Pastikan seluruh wajah terlihat tanpa kacamata atau masker',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                height: 1.35,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.slate,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // 5. Loading Overlay
                if (isProcessing)
                  Container(
                    color: const Color(0xFF0A1633).withOpacity(0.82),
                    child: Center(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 32),
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: AppTheme.coral,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              state.status == ScanStatus.validating
                                  ? 'Memvalidasi Wajah...'
                                  : 'Menganalisis Tipe Kulit (CNN)...',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.navy,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Mohon tunggu sebentar, AI sedang menganalisis kondisi kulit wajahmu.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.slate,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CircleHeaderButton extends StatelessWidget {
  const _CircleHeaderButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppTheme.navy.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(icon, size: 20, color: AppTheme.navy),
      ),
    );
  }
}

class _ActionCircleButton extends StatelessWidget {
  const _ActionCircleButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(26),
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.navy.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, size: 22, color: AppTheme.navy),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.slate,
          ),
        ),
      ],
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(
            color: Color(0xFFEAF2FC),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: AppTheme.navy),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: AppTheme.slate,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashedOvalPainter extends CustomPainter {
  _DashedOvalPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    final path = Path()..addOval(Rect.fromLTWH(0, 0, size.width, size.height));

    const dashWidth = 7.0;
    const dashSpace = 5.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = math.min(distance + dashWidth, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedOvalPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CornerBracket extends StatelessWidget {
  const _CornerBracket({required this.alignment, required this.color});

  final Alignment alignment;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final isTop = alignment.y < 0;
    final isLeft = alignment.x < 0;

    return Align(
      alignment: alignment,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.only(
            topLeft: isTop && isLeft ? const Radius.circular(14) : Radius.zero,
            topRight: isTop && !isLeft
                ? const Radius.circular(14)
                : Radius.zero,
            bottomLeft: !isTop && isLeft
                ? const Radius.circular(14)
                : Radius.zero,
            bottomRight: !isTop && !isLeft
                ? const Radius.circular(14)
                : Radius.zero,
          ),
          border: Border(
            top: isTop ? BorderSide(color: color, width: 3.5) : BorderSide.none,
            bottom: !isTop
                ? BorderSide(color: color, width: 3.5)
                : BorderSide.none,
            left: isLeft
                ? BorderSide(color: color, width: 3.5)
                : BorderSide.none,
            right: !isLeft
                ? BorderSide(color: color, width: 3.5)
                : BorderSide.none,
          ),
        ),
      ),
    );
  }
}

class _CardFaceBoxPainter extends CustomPainter {
  _CardFaceBoxPainter({
    required this.faceRect,
    required this.imageSize,
    required this.color,
    required this.isFrontCamera,
  });

  final Rect faceRect;
  final Size imageSize;
  final Color color;
  final bool isFrontCamera;

  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / imageSize.width;
    final scaleY = size.height / imageSize.height;

    double left = faceRect.left * scaleX;
    double right = faceRect.right * scaleX;
    final double top = faceRect.top * scaleY;
    final double bottom = faceRect.bottom * scaleY;

    if (isFrontCamera) {
      final mirroredLeft = size.width - right;
      final mirroredRight = size.width - left;
      left = mirroredLeft;
      right = mirroredRight;
    }

    final paint = Paint()
      ..color = color.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(left, top, right, bottom),
        const Radius.circular(14),
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CardFaceBoxPainter oldDelegate) {
    return oldDelegate.faceRect != faceRect || oldDelegate.color != color;
  }
}
