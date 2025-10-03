import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'dart:math';

import '../../api/api_service.dart';
import '../../models/prediction_history.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';

class AppColors {
  static const Color background = Color(0xFFF7F8FA);
  static const Color primary = Color(0xFF1A535C);
  static const Color accent = Color(0xFF4ECDC4);
  static const Color primaryText = Color(0xFF1B2028);
  static const Color secondaryText = Color(0xFF6A717D);
  static const Color cardBackground = Colors.white;

  static const List<Color> chartColors = [
    Color(0xFF4ECDC4),
    Color(0xFFFF6B6B),
    Color(0xFF45B7D1),
    Color(0xFFF7B801),
    Color(0xFF5F6368),
  ];
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<List<PredictionHistory>> _historyFuture;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _historyFuture = _fetchHistory();
  }

  Future<List<PredictionHistory>> _fetchHistory() async {
    if (!mounted) return [];

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final token = authProvider.token;

    if (token == null || token.isEmpty) {
      throw Exception('Sesi tidak valid. Silakan login kembali.');
    }
    // Dashboard Pengguna akan selalu mengambil riwayat pengguna, bukan semua riwayat
    final historyData = await _apiService.getUserHistory(token);
    return historyData.map((item) => PredictionHistory.fromJson(item)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isUserAdmin =
        authProvider.isAdmin; // Ini tetap digunakan untuk AppBar

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          isUserAdmin
              ? 'Dasbor Admin'
              : 'Dasbor Pengguna', // Judul AppBar berdasarkan peran
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.bold,
            color: AppColors.primaryText,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.primary),
      ),
      body: FutureBuilder<List<PredictionHistory>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }
          if (snapshot.hasError) {
            return _buildErrorWidget(snapshot.error.toString());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          final histories = snapshot.data!;
          return _buildDashboardContent(
            histories,
            isUserAdmin,
            authProvider,
          ); // Lewatkan authProvider
        },
      ),
    );
  }

  Widget _buildDashboardContent(
    List<PredictionHistory> histories,
    bool isAdmin,
    AuthProvider authProvider, // Menerima authProvider
  ) {
    final totalPredictions = histories.length;
    final diseaseCounts = _calculateDiseaseCounts(histories);
    final mostCommonDisease =
        diseaseCounts.entries.isEmpty
            ? 'N/A'
            : diseaseCounts.entries
                .reduce((a, b) => a.value > b.value ? a : b)
                .key;

    final recentHistories = histories.take(5).toList();

    final List<Map<String, String>> diseaseExamples = [
      {
        'title': 'Hawar Daun',
        'description':
            'Ciri-ciri umum hawar daun meliputi lesi besar, tidak beraturan, seringkali dengan zona air atau kuning.',
        'imageUrl': 'assets/images/hawar.jpeg',
      },
      {
        'title': 'Karat Daun',
        'description':
            'Terlihat sebagai bintik-bintik oranye atau coklat seperti karat pada permukaan daun.',
        'imageUrl': 'assets/images/karat.jpg',
      },
      {
        'title': 'Bercak Daun',
        'description':
            'Menampilkan bercak melingkar atau tidak beraturan berwarna coklat atau hitam pada daun.',
        'imageUrl': 'assets/images/bercak.jpg',
      },
      {
        'title': 'Daun Sehat',
        'description':
            'Daun berwarna hijau cerah, tanpa bintik, lesi, atau perubahan warna yang tidak biasa.',
        'imageUrl': 'assets/images/sehat.jpg',
      },
    ];

    return RefreshIndicator(
      onRefresh: () async {
        setState(() {
          _historyFuture = _fetchHistory();
        });
      },
      color: AppColors.primary,
      child: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // --- PERBAIKAN DI SINI ---
          Text(
            isAdmin
                ? 'Halo, Admin ${authProvider.user?.name ?? ''}!' // Teks untuk Admin
                : 'Selamat Datang, ${authProvider.user?.name ?? 'Pengguna'}!', // Teks untuk Pengguna Biasa
            style: GoogleFonts.manrope(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryText,
            ),
          ),

          // --- AKHIR PERBAIKAN ---
          Text(
            isAdmin
                ? 'Berikut ringkasan semua prediksi.'
                : 'Berikut ringkasan prediksi Anda.',
            style: GoogleFonts.manrope(
              fontSize: 16,
              color: AppColors.secondaryText,
            ),
          ),
          const SizedBox(height: 24),

          _buildSummaryCards(totalPredictions, mostCommonDisease),
          const SizedBox(height: 24),

          _buildChartSection(diseaseCounts, context),
          const SizedBox(height: 24),

          Text(
            'Contoh Penyakit pada Daun',
            style: GoogleFonts.manrope(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 220,
            child: GridView.builder(
              scrollDirection: Axis.horizontal,
              shrinkWrap: true,
              physics: const AlwaysScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 1,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.4,
              ),
              itemCount: diseaseExamples.length,
              itemBuilder: (context, index) {
                final disease = diseaseExamples[index];
                return _DiseaseExampleCard(
                  title: disease['title']!,
                  description: disease['description']!,
                  imageUrl: disease['imageUrl']!,
                );
              },
            ),
          ),
          const SizedBox(height: 24),
          _buildRecentHistorySection(recentHistories),
        ],
      ),
    );
  }

  Map<String, int> _calculateDiseaseCounts(List<PredictionHistory> histories) {
    var counts = <String, int>{};
    for (var history in histories) {
      counts[history.namaPenyakit] = (counts[history.namaPenyakit] ?? 0) + 1;
    }
    return counts;
  }

  Widget _buildSummaryCards(int totalPredictions, String mostCommonDisease) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _SummaryCard(
          icon: Icons.analytics,
          title: 'Total Prediksi',
          value: totalPredictions.toString(),
          color: AppColors.primary,
        ),
        _SummaryCard(
          icon: Icons.bug_report,
          title: 'Penyakit Umum',
          value: mostCommonDisease,
          color: AppColors.accent,
        ),
      ],
    );
  }

  Widget _buildChartSection(
    Map<String, int> diseaseCounts,
    BuildContext context,
  ) {
    if (diseaseCounts.isEmpty) return const SizedBox.shrink();

    final isLargeScreen = MediaQuery.of(context).size.width > 768;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Distribusi Penyakit',
            style: GoogleFonts.manrope(
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 20),
          Flex(
            direction: isLargeScreen ? Axis.horizontal : Axis.vertical,
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                flex: isLargeScreen ? 1 : 0,
                child: Column(
                  children: [
                    SizedBox(
                      height: 200,
                      width:
                          isLargeScreen
                              ? 200
                              : double
                                  .infinity, // Constrain width on large screens
                      child: PieChart(
                        PieChartData(
                          sections: _generateChartSections(diseaseCounts),
                          borderData: FlBorderData(show: false),
                          sectionsSpace: 2,
                          centerSpaceRadius: 40,
                          pieTouchData: PieTouchData(
                            touchCallback:
                                (FlTouchEvent event, pieTouchResponse) {},
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ..._generateChartLegend(diseaseCounts),
                  ],
                ),
              ),
              if (isLargeScreen) const SizedBox(width: 24),
              if (!isLargeScreen) const SizedBox(height: 24),
              Flexible(
                flex: isLargeScreen ? 2 : 0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jumlah Prediksi per Penyakit',
                      style: GoogleFonts.manrope(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 250, // Tinggi untuk diagram batang
                      width: isLargeScreen ? double.infinity : double.infinity,
                      child: BarChart(
                        BarChartData(
                          barGroups: _generateBarGroups(diseaseCounts),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            show: true,
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                                getTitlesWidget: (value, meta) {
                                  final titles = diseaseCounts.keys.toList();
                                  if (value.toInt() < titles.length) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: RotatedBox(
                                        quarterTurns: -1,
                                        child: Text(
                                          titles[value.toInt()],
                                          style: GoogleFonts.manrope(
                                            color: AppColors.secondaryText,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                  return const Text('');
                                },
                              ),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 40,
                                interval: 1,
                                getTitlesWidget: (value, meta) {
                                  if (value % 1 == 0 &&
                                      value >= 0 &&
                                      value <= meta.max) {
                                    return Text(
                                      value.toInt().toString(),
                                      style: GoogleFonts.manrope(
                                        color: AppColors.secondaryText,
                                        fontSize: 12,
                                      ),
                                    );
                                  }
                                  return const Text('');
                                },
                              ),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                          ),
                          gridData: FlGridData(
                            show: true,
                            drawHorizontalLine: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine:
                                (value) => FlLine(
                                  color: AppColors.secondaryText.withOpacity(
                                    0.3,
                                  ),
                                  strokeWidth: 1,
                                  dashArray: [5, 5],
                                ),
                          ),
                          alignment: BarChartAlignment.spaceAround,
                          maxY:
                              (diseaseCounts.values.isEmpty
                                  ? 0
                                  : diseaseCounts.values
                                      .reduce(max)
                                      .toDouble()) *
                              1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  List<PieChartSectionData> _generateChartSections(
    Map<String, int> diseaseCounts,
  ) {
    int colorIndex = 0;
    final total = diseaseCounts.values.fold(0, (sum, item) => sum + item);

    return diseaseCounts.entries.map((entry) {
      final color =
          AppColors.chartColors[colorIndex % AppColors.chartColors.length];
      colorIndex++;
      final percentage = (entry.value / total) * 100;

      return PieChartSectionData(
        color: color,
        value: entry.value.toDouble(),
        title: '${percentage.toStringAsFixed(0)}%',
        radius: 60,
        titleStyle: GoogleFonts.manrope(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    }).toList();
  }

  List<Widget> _generateChartLegend(Map<String, int> diseaseCounts) {
    int colorIndex = 0;
    return diseaseCounts.entries.map((entry) {
      final color =
          AppColors.chartColors[colorIndex % AppColors.chartColors.length];
      colorIndex++;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: Row(
          children: [
            Container(width: 16, height: 16, color: color),
            const SizedBox(width: 8),
            Text(entry.key, style: GoogleFonts.manrope()),
          ],
        ),
      );
    }).toList();
  }

  List<BarChartGroupData> _generateBarGroups(Map<String, int> diseaseCounts) {
    int index = 0;
    return diseaseCounts.entries.map((entry) {
      final color = AppColors.chartColors[index % AppColors.chartColors.length];
      index++;
      return BarChartGroupData(
        x: index - 1,
        barRods: [
          BarChartRodData(
            toY: entry.value.toDouble(),
            color: color,
            width: 16,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    }).toList();
  }

  Widget _buildRecentHistorySection(List<PredictionHistory> recentHistories) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Riwayat Terbaru',
          style: GoogleFonts.manrope(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 16),
        if (recentHistories.isEmpty)
          const Text('Tidak ada riwayat terbaru.')
        else
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: recentHistories.length,
            itemBuilder: (context, index) {
              return _HistoryListItem(history: recentHistories[index]);
            },
          ),
      ],
    );
  }

  Widget _buildErrorWidget(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off,
              size: 80,
              color: AppColors.secondaryText,
            ),
            const SizedBox(height: 20),
            Text(
              'Gagal Memuat Data',
              style: GoogleFonts.manrope(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error.replaceAll("Exception: ", ""),
              textAlign: TextAlign.center,
              style: GoogleFonts.manrope(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: Text(
                'Coba Lagi',
                style: GoogleFonts.manrope(color: Colors.white),
              ),
              onPressed: () {
                setState(() {
                  _historyFuture = _fetchHistory();
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.hourglass_empty,
            size: 80,
            color: AppColors.secondaryText,
          ),
          const SizedBox(height: 20),
          Text(
            'Tidak Ada Data',
            style: GoogleFonts.manrope(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            'Belum ada riwayat prediksi yang tercatat.',
            style: GoogleFonts.manrope(color: AppColors.secondaryText),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _SummaryCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 32, color: color),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.manrope(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                title,
                style: GoogleFonts.manrope(color: color.withOpacity(0.8)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryListItem extends StatelessWidget {
  final PredictionHistory history;

  const _HistoryListItem({required this.history});

  String _formatWaktu(String waktu) {
    try {
      final dateTime = DateTime.parse(waktu).toLocal();
      return DateFormat('d MMM', 'id_ID').add_jm().format(dateTime);
    } catch (e) {
      return waktu;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Normalisasi imageUrl: mengganti backslash dengan slash, dan menghapus leading slash jika ada
    String normalizedImagePath = history.imageUrl.replaceAll('\\', '/');
    if (normalizedImagePath.startsWith('/')) {
      normalizedImagePath = normalizedImagePath.substring(1);
    }

    final imageUrl =
        history.imageUrl.startsWith(
              'http',
            ) // Jika sudah full URL, gunakan langsung
            ? history.imageUrl
            : '${AppConstants.baseUrl}/$normalizedImagePath'; // Gabungkan dengan base URL

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8.0),
            child: Image.network(
              imageUrl,
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder:
                  (context, error, stackTrace) => Container(
                    width: 50,
                    height: 50,
                    color: AppColors.background,
                    child: const Center(
                      child: Icon(Icons.image_not_supported, size: 50),
                    ),
                  ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  history.namaPenyakit,
                  style: GoogleFonts.manrope(fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _formatWaktu(history.waktu),
                  style: GoogleFonts.manrope(
                    color: AppColors.secondaryText,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${history.confidence.toStringAsFixed(1)}%',
            style: GoogleFonts.manrope(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _DiseaseExampleCard extends StatelessWidget {
  final String title;
  final String description;
  final String imageUrl;

  const _DiseaseExampleCard({
    required this.title,
    required this.description,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: Image.asset(
              imageUrl,
              height: 100,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder:
                  (context, error, stackTrace) => Container(
                    height: 100,
                    color: AppColors.background,
                    child: const Center(
                      child: Icon(
                        Icons.broken_image,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.manrope(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  description,
                  style: GoogleFonts.manrope(
                    fontSize: 9,
                    color: AppColors.secondaryText,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
