import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../api/api_service.dart';
import '../../models/prediction_history.dart';
import '../../models/user.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../auth/login_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<List<PredictionHistory>> _allHistoryFuture;
  late Future<List<User>> _allUsersFuture;
  final ApiService _apiService = ApiService();

  final Color primaryGreen = const Color(0xFF4CAF50);
  final Color darkGreen = const Color(0xFF1B5E20);
  final Color lightGreenAccent = const Color(0xFF8BC34A);
  final Color blueish = const Color(0xFF2196F3);
  final Color orangeish = const Color(0xFFFF9800);
  final Color redish = const Color(0xFFF44336);

  @override
  void initState() {
    super.initState();
    _allHistoryFuture = _fetchAllHistory();
    _allUsersFuture = _fetchAllUsers();
  }

  Future<List<PredictionHistory>> _fetchAllHistory() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      if (token == null) {
        _redirectToLogin();
        throw Exception('Admin session ended. Please log in again.');
      }

      final historyData = await _apiService.getAllHistory(token);
      return historyData
          .map((item) => PredictionHistory.fromJson(item))
          .toList();
    } catch (e) {
      print('Error fetching all history: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load history: ${e.toString()}'),
          backgroundColor: redish,
        ),
      );
      rethrow;
    }
  }

  Future<List<User>> _fetchAllUsers() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final token = authProvider.token;

      if (token == null) {
        _redirectToLogin();
        throw Exception('Admin session ended. Please log in again.');
      }

      return await _apiService.getAllUsers(token);
    } catch (e) {
      print('Error fetching all users: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load users: ${e.toString()}'),
          backgroundColor: redish,
        ),
      );
      rethrow;
    }
  }

  void _redirectToLogin() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Admin session ended. Please log in again.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    });
  }

  Map<String, int> _getDiseaseDistribution(List<PredictionHistory> histories) {
    Map<String, int> diseaseCounts = {};
    for (var history in histories) {
      diseaseCounts.update(
        history.namaPenyakit,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
    }
    return diseaseCounts;
  }

  List<PieChartSectionData> _getPieChartSections(
    Map<String, int> diseaseCounts,
    double radius,
  ) {
    if (diseaseCounts.isEmpty) {
      return [
        PieChartSectionData(
          color: Colors.grey.withOpacity(0.5),
          value: 1,
          title: 'No Data',
          radius: radius,
          titleStyle: GoogleFonts.manrope(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ];
    }

    final List<Color> chartColors = [
      blueish,
      primaryGreen,
      orangeish,
      redish,
      Colors.purple.shade300,
      Colors.teal.shade300,
      Colors.indigo.shade300,
    ];

    int totalPredictions = diseaseCounts.values.fold(
      0,
      (sum, count) => sum + count,
    );

    return diseaseCounts.entries.map((entry) {
      final colorIndex =
          diseaseCounts.keys.toList().indexOf(entry.key) % chartColors.length;
      return PieChartSectionData(
        color: chartColors[colorIndex],
        value: entry.value.toDouble(),
        title: '${(entry.value / totalPredictions * 100).toStringAsFixed(1)}%',
        radius: radius,
        titleStyle: GoogleFonts.manrope(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
          shadows: const [Shadow(color: Colors.black, blurRadius: 2)],
        ),
      );
    }).toList();
  }

  Map<String, int> _getMonthlyPredictionCounts(
    List<PredictionHistory> histories,
  ) {
    Map<String, int> monthlyCounts = {};
    for (var history in histories) {
      final monthYear = DateFormat(
        'MMM yyyy',
        'id_ID',
      ).format(DateTime.parse(history.waktu + 'Z').toLocal());
      monthlyCounts.update(monthYear, (value) => value + 1, ifAbsent: () => 1);
    }
    return monthlyCounts;
  }

  List<BarChartGroupData> _getBarGroups(Map<String, int> monthlyCounts) {
    List<String> sortedMonths =
        monthlyCounts.keys.toList()..sort((a, b) {
          final DateFormat format = DateFormat('MMM yyyy', 'id_ID');
          return format.parse(a).compareTo(format.parse(b));
        });

    return sortedMonths.asMap().entries.map((entry) {
      int x = entry.key;
      String monthYear = entry.value;
      double y = monthlyCounts[monthYear]!.toDouble();

      return BarChartGroupData(
        x: x,
        barRods: [
          BarChartRodData(
            toY: y,
            color: primaryGreen,
            width: 16,
            borderRadius: BorderRadius.circular(4),
            backDrawRodData: BackgroundBarChartRodData(
              show: true,
              toY:
                  monthlyCounts.values
                      .reduce((a, b) => a > b ? a : b)
                      .toDouble() *
                  1.1,
              color: Colors.grey.withOpacity(0.2),
            ),
          ),
        ],
      );
    }).toList();
  }

  Widget _getBottomTitles(
    double value,
    TitleMeta meta,
    Map<String, int> monthlyCounts,
  ) {
    final sortedMonths =
        monthlyCounts.keys.toList()..sort((a, b) {
          final DateFormat format = DateFormat('MMM yyyy', 'id_ID');
          return format.parse(a).compareTo(format.parse(b));
        });

    if (value.toInt() >= 0 && value.toInt() < sortedMonths.length) {
      final monthYear = sortedMonths[value.toInt()];
      return SideTitleWidget(
        axisSide: meta.axisSide,
        space: 8.0,
        child: Text(
          monthYear.split(' ')[0],
          style: GoogleFonts.manrope(color: Colors.grey.shade700, fontSize: 10),
        ),
      );
    }
    return const SizedBox();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Dasbor Admin',
          style: GoogleFonts.manrope(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await authProvider.logout();
              if (!mounted) return;
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color.fromARGB(255, 144, 204, 76),
              Color.fromARGB(255, 124, 189, 114),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: RefreshIndicator(
            onRefresh: () async {
              setState(() {
                _allHistoryFuture = _fetchAllHistory();
                _allUsersFuture = _fetchAllUsers();
              });
            },
            child: SingleChildScrollView(
              padding: EdgeInsets.all(screenHeight * 0.02),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, Admin ${authProvider.user?.name ?? ''}!',
                    style: GoogleFonts.manrope(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.02),

                  _buildOverviewCards(screenHeight),
                  SizedBox(height: screenHeight * 0.03),

                  Text(
                    'Distribusi Penyakit Terdeteksi:',
                    style: GoogleFonts.manrope(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.01),
                  _buildPieChartCard(),
                  SizedBox(height: screenHeight * 0.03),

                  Text(
                    'Prediksi Bulanan:',
                    style: GoogleFonts.manrope(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.01),
                  _buildBarChartCard(),
                  SizedBox(height: screenHeight * 0.03),

                  Text(
                    'Riwayat Prediksi Sistem:',
                    style: GoogleFonts.manrope(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.01),
                  _buildHistoryTable(),
                  SizedBox(height: screenHeight * 0.03),

                  Text(
                    'Daftar Pengguna:',
                    style: GoogleFonts.manrope(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.01),
                  _buildUserList(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewCards(double screenHeight) {
    return FutureBuilder<List<PredictionHistory>>(
      future: _allHistoryFuture,
      builder: (context, historySnapshot) {
        return FutureBuilder<List<User>>(
          future: _allUsersFuture,
          builder: (context, userSnapshot) {
            final totalPredictions = historySnapshot.data?.length ?? 0;
            final totalUsers = userSnapshot.data?.length ?? 0;

            return Row(
              children: [
                Expanded(
                  child: DashboardMetricCard(
                    title: 'Total Prediksi',
                    value: totalPredictions.toString(),
                    icon: Icons.analytics_outlined,
                    color: blueish,
                  ),
                ),
                SizedBox(width: screenHeight * 0.02),
                Expanded(
                  child: DashboardMetricCard(
                    title: 'Total Pengguna',
                    value: totalUsers.toString(),
                    icon: Icons.group_outlined,
                    color: orangeish,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildPieChartCard() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: FutureBuilder<List<PredictionHistory>>(
          future: _allHistoryFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 200,
                child: Center(
                  child: CircularProgressIndicator(color: Colors.lightGreen),
                ),
              );
            } else if (snapshot.hasError) {
              return SizedBox(
                height: 200,
                child: Center(
                  child: Text(
                    'Error loading chart: ${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.manrope(color: redish),
                  ),
                ),
              );
            } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return SizedBox(
                height: 200,
                child: Center(
                  child: Text(
                    'No prediction data for chart.',
                    style: GoogleFonts.manrope(color: Colors.grey),
                  ),
                ),
              );
            } else {
              final diseaseDistribution = _getDiseaseDistribution(
                snapshot.data!,
              );
              return Column(
                children: [
                  SizedBox(
                    height: 200,
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 4,
                        centerSpaceRadius: 60,
                        sections: _getPieChartSections(diseaseDistribution, 60),
                        borderData: FlBorderData(show: false),
                        pieTouchData: PieTouchData(enabled: false),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 16.0,
                    runSpacing: 8.0,
                    children:
                        diseaseDistribution.keys.map((key) {
                          final colorIndex =
                              diseaseDistribution.keys.toList().indexOf(key) %
                              _getPieChartSections(
                                diseaseDistribution,
                                60,
                              ).length;
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color:
                                      _getPieChartSections(
                                        diseaseDistribution,
                                        60,
                                      )[colorIndex].color,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                key,
                                style: GoogleFonts.manrope(
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                  ),
                ],
              );
            }
          },
        ),
      ),
    );
  }

  Widget _buildBarChartCard() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: FutureBuilder<List<PredictionHistory>>(
          future: _allHistoryFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 250,
                child: Center(
                  child: CircularProgressIndicator(color: Colors.lightGreen),
                ),
              );
            } else if (snapshot.hasError) {
              return SizedBox(
                height: 250,
                child: Center(
                  child: Text(
                    'Error loading monthly chart: ${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.manrope(color: redish),
                  ),
                ),
              );
            } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return SizedBox(
                height: 250,
                child: Center(
                  child: Text(
                    'No monthly prediction data for chart.',
                    style: GoogleFonts.manrope(color: Colors.grey),
                  ),
                ),
              );
            } else {
              final monthlyCounts = _getMonthlyPredictionCounts(snapshot.data!);
              if (monthlyCounts.isEmpty) {
                return SizedBox(
                  height: 250,
                  child: Center(
                    child: Text(
                      'No monthly prediction data for chart.',
                      style: GoogleFonts.manrope(color: Colors.grey),
                    ),
                  ),
                );
              }

              return SizedBox(
                height: 250,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY:
                        monthlyCounts.values
                            .reduce((a, b) => a > b ? a : b)
                            .toDouble() *
                        1.2,
                    barTouchData: BarTouchData(enabled: false),
                    titlesData: FlTitlesData(
                      show: true,
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),

                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget:
                              (value, meta) =>
                                  _getBottomTitles(value, meta, monthlyCounts),
                          reservedSize: 30,
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            if (value == meta.max || value == meta.min) {
                              return const SizedBox.shrink();
                            }
                            if (value % 1 == 0) {
                              return Text(
                                value.toInt().toString(),
                                style: GoogleFonts.manrope(fontSize: 10),
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      drawHorizontalLine: true,
                      horizontalInterval: 1,
                      getDrawingHorizontalLine:
                          (value) => FlLine(
                            color: Colors.grey.withOpacity(0.3),
                            strokeWidth: 0.5,
                            dashArray: [5, 5],
                          ),
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: Border.all(
                        color: Colors.grey.withOpacity(0.3),
                        width: 0.5,
                      ),
                    ),
                    barGroups: _getBarGroups(monthlyCounts),
                  ),
                ),
              );
            }
          },
        ),
      ),
    );
  }

  Widget _buildHistoryTable() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Detail Riwayat Prediksi:',
              style: GoogleFonts.manrope(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<PredictionHistory>>(
              future: _allHistoryFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.lightGreen),
                  );
                } else if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error loading history table: ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(color: redish),
                    ),
                  );
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Text(
                      'No prediction history available.',
                      style: GoogleFonts.manrope(color: Colors.grey),
                    ),
                  );
                } else {
                  final allHistories = snapshot.data!;
                  return SingleChildScrollView(
                    scrollDirection: Axis.vertical,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor:
                            MaterialStateProperty.resolveWith<Color?>(
                              (Set<MaterialState> states) =>
                                  darkGreen.withOpacity(0.1),
                            ),
                        columnSpacing: 12,
                        dataRowHeight: 60,
                        columns: [
                          DataColumn(
                            label: Text(
                              'Gambar',
                              style: GoogleFonts.manrope(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Penyakit',
                              style: GoogleFonts.manrope(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Pengguna',
                              style: GoogleFonts.manrope(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Keyakinan',
                              style: GoogleFonts.manrope(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          DataColumn(
                            label: Text(
                              'Waktu',
                              style: GoogleFonts.manrope(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                        rows:
                            allHistories.map((history) {
                              final formattedDate = DateFormat(
                                'dd MMM yyyy, HH:mm',
                                'id_ID',
                              ).format(
                                DateTime.parse(history.waktu + 'Z').toLocal(),
                              );
                              final imageUrl =
                                  history.imageUrl.startsWith('http')
                                      ? history.imageUrl
                                      : '${AppConstants.baseUrl}/${history.imageUrl}';

                              return DataRow(
                                cells: [
                                  DataCell(
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8.0),
                                      child: Image.network(
                                        imageUrl,
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                const Icon(
                                                  Icons.image_not_supported,
                                                  size: 50,
                                                ),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      history.namaPenyakit,
                                      style: GoogleFonts.manrope(fontSize: 12),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      history.username ?? 'N/A',
                                      style: GoogleFonts.manrope(fontSize: 12),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      '${history.confidence.toStringAsFixed(2)}%',
                                      style: GoogleFonts.manrope(fontSize: 12),
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      formattedDate,
                                      style: GoogleFonts.manrope(fontSize: 12),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                      ),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserList() {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daftar Pengguna Aktif:',
              style: GoogleFonts.manrope(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<User>>(
              future: _allUsersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.lightGreen),
                  );
                } else if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error loading users: ${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.manrope(color: redish),
                    ),
                  );
                } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return Center(
                    child: Text(
                      'No users registered.',
                      style: GoogleFonts.manrope(color: Colors.grey),
                    ),
                  );
                } else {
                  final allUsers = snapshot.data!;
                  return ListView.builder(
                    shrinkWrap:
                        true, // Important for ListView inside SingleChildScrollView
                    physics:
                        const NeverScrollableScrollPhysics(), // Prevent inner scrolling
                    itemCount: allUsers.length,
                    itemBuilder: (context, index) {
                      final user = allUsers[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 4,
                        ),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: lightGreenAccent.withOpacity(0.8),
                            child: Text(
                              user.name.isNotEmpty
                                  ? user.name[0].toUpperCase()
                                  : '?',
                              style: GoogleFonts.manrope(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            user.name,
                            style: GoogleFonts.manrope(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          subtitle: Text(
                            user.email,
                            style: GoogleFonts.manrope(
                              color: Colors.grey.shade700,
                              fontSize: 13,
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  user.role == 'admin'
                                      ? blueish.withOpacity(0.1)
                                      : primaryGreen.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              user.role,
                              style: GoogleFonts.manrope(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color:
                                    user.role == 'admin'
                                        ? blueish
                                        : primaryGreen,
                              ),
                            ),
                          ),
                          onTap: () {
                            // Optional: navigate to a user detail screen
                            // ScaffoldMessenger.of(context).showSnackBar(
                            //   SnackBar(content: Text('User: ${user.name}, Role: ${user.role}')),
                            // );
                          },
                        ),
                      );
                    },
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

// Reusable Widget for Dashboard Metric Cards
class DashboardMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const DashboardMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15.0)),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15.0),
          gradient: LinearGradient(
            colors: [color.withOpacity(0.9), color.withOpacity(0.7)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 36, color: Colors.white),
            const SizedBox(height: 12),
            Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: GoogleFonts.manrope(
                fontSize: 16,
                color: Colors.white.withOpacity(0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
