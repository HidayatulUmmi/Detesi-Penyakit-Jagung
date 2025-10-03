import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../api/api_service.dart';
import '../../models/prediction_history.dart';
// import '../../models/user.dart'; // User model tidak lagi diperlukan di sini
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../dashboard_screen.dart'; // Pastikan ini Dashboard umum (bukan admin)
import '../home/home_screen.dart';
import '../admin/admin_dashboard_screen.dart'; // Import AdminDashboardScreen

class AppColors {
  static const Color background = Color(0xFFF5F7FA);
  static const Color cardColor = Colors.white;
  static const Color primaryText = Color(0xFF333333);
  static const Color secondaryText = Color(0xFF757575);
  static const Color accent = Color(0xFF4A90E2);
  static const Color error = Color(0xFFD32F2F);
  static const Color primary = Color(0xFF1A535C);
}

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  Future<List<PredictionHistory>?>? _historyFuture;
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() {
          _historyFuture = _fetchHistory();
        });
      }
    });
  }

  Future<List<PredictionHistory>> _fetchHistory() async {
    if (!mounted) return [];

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    if (authProvider.token == null) {
      throw Exception('Sesi Anda telah berakhir. Silakan login kembali.');
    }

    try {
      List<dynamic> historyData;
      if (authProvider.isAdmin) {
        // Jika admin, ambil semua riwayat
        historyData = await _apiService.getAllHistory(authProvider.token!);
      } else {
        // Jika pengguna biasa, ambil riwayat pribadinya
        historyData = await _apiService.getUserHistory(authProvider.token!);
      }

      return historyData
          .map((item) => PredictionHistory.fromJson(item))
          .toList();
    } catch (error) {
      debugPrint('Error saat mengambil riwayat: $error');
      throw Exception('Gagal memuat riwayat. Periksa koneksi internet Anda.');
    }
  }

  String _formatWaktu(String waktu) {
    try {
      final dateTime = DateTime.parse(waktu).toLocal();
      return DateFormat('d MMMM yyyy, HH:mm', 'id_ID').format(dateTime);
    } catch (e) {
      debugPrint("Gagal mem-parsing tanggal: '$waktu'. Error: $e");
      return waktu;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(
      context,
    ); // Ambil authProvider di build method

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          authProvider.isAdmin
              ? 'Riwayat Prediksi Sistem'
              : 'Riwayat Prediksi Saya', // Ubah judul AppBar
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            color: AppColors.primaryText,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.primaryText),
      ),
      drawer: _buildDrawer(authProvider), // Tambahkan drawer
      body: FutureBuilder<List<PredictionHistory>?>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting ||
              _historyFuture == null) {
            return _buildShimmerEffect();
          }

          if (snapshot.hasError) {
            return _buildErrorWidget(snapshot.error.toString());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          final histories = snapshot.data!;
          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _historyFuture = _fetchHistory();
              });
            },
            color: AppColors.accent,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 20.0,
              ),
              itemCount: histories.length,
              itemBuilder: (context, index) {
                final history = histories[index];
                return _buildHistoryCard(
                  history,
                  authProvider.isAdmin,
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildHistoryCard(PredictionHistory history, bool isAdmin) {
    final formattedDate = _formatWaktu(history.waktu);
    final confidenceColor =
        history.confidence > 75
            ? Colors.green.shade700
            : (history.confidence > 50
                ? Colors.orange.shade700
                : Colors.red.shade700);

    final String normalizedImagePath = history.imageUrl.replaceAll('\\', '/');

    final String imageUrl =
        normalizedImagePath.startsWith('http')
            ? normalizedImagePath
            : '${AppConstants.baseUrl}/${normalizedImagePath.startsWith('/') ? normalizedImagePath.substring(1) : normalizedImagePath}';

    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      decoration: BoxDecoration(
        color: AppColors.cardColor,
        borderRadius: BorderRadius.circular(15.0),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(15.0),
          onTap: () {

          },
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10.0),
                  child: Container(
                    width: 70,
                    height: 70,
                    color: Colors.grey[200],
                    child: FadeInImage.assetNetwork(
                      placeholder:
                          'assets/placeholder.png',
                      image: imageUrl,
                      fit: BoxFit.cover,
                      imageErrorBuilder: (context, error, stackTrace) {
                        debugPrint(
                          'Image loading error: $error for URL: $imageUrl',
                        );
                        return Center(
                          child: Icon(
                            Icons.broken_image,
                            color: AppColors.secondaryText,
                            size: 40,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        history.namaPenyakit,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: AppColors.primaryText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.verified,
                            color: confidenceColor,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${history.confidence.toStringAsFixed(1)}% Yakin',
                            style: GoogleFonts.poppins(
                              color: confidenceColor,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      if (isAdmin &&
                          history.username !=
                              null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(
                                  Icons.person_outline,
                                  color: AppColors.secondaryText,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Oleh: ${history.username}',
                                  style: GoogleFonts.poppins(
                                    color: AppColors.secondaryText,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.calendar_today,
                            color: AppColors.secondaryText,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            formattedDate,
                            style: GoogleFonts.poppins(
                              color: AppColors.secondaryText,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShimmerEffect() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
        itemCount: 6,
        itemBuilder: (context, index) {
          return Container(
            margin: const EdgeInsets.only(bottom: 16.0),
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(15.0),
            ),
            child: Row(
              children: [
                Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 20,
                        width: double.infinity,
                        color: Colors.white,
                      ),
                      const SizedBox(height: 8),
                      Container(height: 16, width: 100, color: Colors.white),
                      const SizedBox(height: 8),
                      Container(height: 14, width: 150, color: Colors.white),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history_toggle_off_outlined,
            size: 80,
            color: AppColors.secondaryText.withOpacity(0.5),
          ),
          const SizedBox(height: 20),
          Text(
            'Belum Ada Riwayat',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Riwayat prediksi akan muncul di sini.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: AppColors.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 80,
              color: AppColors.error.withOpacity(0.7),
            ),
            const SizedBox(height: 20),
            Text(
              'Oops! Terjadi Kesalahan',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: AppColors.secondaryText,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: Text(
                'Coba Lagi',
                style: GoogleFonts.poppins(color: Colors.white),
              ),
              onPressed: () {
                setState(() {
                  _historyFuture = _fetchHistory();
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Drawer _buildDrawer(AuthProvider authProvider) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          UserAccountsDrawerHeader(
            accountName: Text(
              authProvider.user?.name ?? '',
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            accountEmail: Text(
              authProvider.user?.email ?? '',
              style: GoogleFonts.manrope(color: Colors.white70),
            ),
            currentAccountPicture: CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                authProvider.user?.name.substring(0, 1).toUpperCase() ?? 'P',
                style: GoogleFonts.manrope(
                  fontSize: 40.0,
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            decoration: const BoxDecoration(color: AppColors.primary),
          ),
          ListTile(
            leading: const Icon(Icons.home_filled, color: AppColors.primary),
            title: Text('Beranda', style: GoogleFonts.manrope()),
            onTap: () {
              Navigator.pop(context);
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
              );
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.dashboard_rounded,
              color: AppColors.primary,
            ),
            title: Text('Dasbor', style: GoogleFonts.manrope()),
            onTap: () {
              Navigator.pop(context);
              if (authProvider.isAdmin) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AdminDashboardScreen(),
                  ),
                );
              } else {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DashboardScreen(),
                  ),
                );
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.history, color: AppColors.primary),
            title: Text('Riwayat Saya', style: GoogleFonts.manrope()),
            onTap: () {
              Navigator.pop(context);
              setState(() {
                _historyFuture = _fetchHistory();
              });
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.error),
            title: Text('Logout', style: GoogleFonts.manrope()),
            onTap: () {
              Navigator.pop(context);
              Provider.of<AuthProvider>(context, listen: false).logout();
            },
          ),
        ],
      ),
    );
  }
}
