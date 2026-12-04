import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../cubit/skin_detection_cubit.dart';
import '../cubit/skin_detection_state.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  final ImagePicker _picker = ImagePicker();

  String? _imagePath;

  Future<void> _pickImage(ImageSource source) async {
    final XFile? image = await _picker.pickImage(
      source: source,
      imageQuality: 90,
    );

    if (image == null || !mounted) return;

    setState(() {
      _imagePath = image.path;
    });

    context.read<SkinDetectionCubit>().reset();
  }

  void _detectSkin() {
    if (_imagePath == null) return;

    context.read<SkinDetectionCubit>().detectSkin(_imagePath!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('SkinSense - Skin Detection')),
      body: BlocBuilder<SkinDetectionCubit, SkinDetectionState>(
        builder: (context, state) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Scan Jenis Kulit Wajah',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),

                const SizedBox(height: 8),

                const Text('Pilih foto wajah untuk mengetahui jenis kulitmu.'),

                const SizedBox(height: 24),

                Container(
                  height: 280,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _imagePath != null
                      ? Image.file(File(_imagePath!), fit: BoxFit.cover)
                      : const Center(
                          child: Icon(
                            Icons.face,
                            size: 100,
                            color: Colors.grey,
                          ),
                        ),
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _pickImage(ImageSource.gallery),
                        icon: const Icon(Icons.photo),
                        label: const Text('Galeri'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Kamera'),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                ElevatedButton(
                  onPressed:
                      _imagePath == null ||
                          state.status == SkinDetectionStatus.loading
                      ? null
                      : _detectSkin,
                  child: const Text('Deteksi Jenis Kulit'),
                ),

                const SizedBox(height: 24),

                if (state.status == SkinDetectionStatus.loading)
                  const Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Sedang menganalisis jenis kulit...'),
                    ],
                  ),

                if (state.status == SkinDetectionStatus.error)
                  _buildError(state.errorMessage),

                if (state.status == SkinDetectionStatus.success &&
                    state.prediction != null)
                  _buildResult(state),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildError(String? message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Deteksi gagal: ${message ?? "Terjadi kesalahan."}',
        style: const TextStyle(color: Colors.red),
      ),
    );
  }

  Widget _buildResult(SkinDetectionState state) {
    final prediction = state.prediction!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Hasil Deteksi',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 16),

            Text(
              'Jenis Kulit: ${prediction.skinType.toUpperCase()}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            Text('Confidence: ${prediction.confidence.toStringAsFixed(2)}%'),

            const SizedBox(height: 20),

            const Text(
              'Probabilitas setiap kelas:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            ...prediction.probabilities.entries.map((entry) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(entry.key.toUpperCase()),
                        Text('${entry.value.toStringAsFixed(2)}%'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: entry.value / 100,
                      minHeight: 8,
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
