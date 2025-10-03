import 'dart:io';
import 'package:flutter/material.dart';

class PredictionResultScreen extends StatelessWidget {
  final Map<String, dynamic> result;
  final String imagePath;

  const PredictionResultScreen({
    super.key,
    required this.result,
    required this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    final String predictedClass = result['class'] ?? 'Tidak Dikenali';
    final double confidence = result['confidence'] ?? 0.0;
    final String description = result['description'] ?? 'Tidak ada deskripsi.';

    Color resultColor;
    IconData resultIcon;
    if (predictedClass.toLowerCase().contains('sehat')) {
      resultColor = Colors.green;
      resultIcon = Icons.check_circle;
    } else if (predictedClass.toLowerCase().contains('bukan daun')) {
      resultColor = Colors.grey;
      resultIcon = Icons.help_outline;
    } else {
      resultColor = Colors.orange.shade800;
      resultIcon = Icons.warning_amber_rounded;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hasil Prediksi'),
        backgroundColor: resultColor,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Gambar yang Dianalisis',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12.0),
                  child: Image.file(
                    File(imagePath),
                    height: 250,
                    width: 250,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(resultIcon, color: resultColor, size: 30),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              predictedClass,
                              style: Theme.of(
                                context,
                              ).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: resultColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tingkat Keyakinan: ${confidence.toStringAsFixed(2)}%',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Divider(height: 32),
                      Text(
                        'Deskripsi & Rekomendasi',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          height: 1.5, // Spasi antar baris
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Selesai'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
