import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({Key? key}) : super(key: key);

  @override
  _RiwayatPageState createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  List<dynamic> _riwayat = [];
  List<dynamic> _filteredRiwayat = [];
  TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchRiwayat();
    _searchController.addListener(_filterRiwayat);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchRiwayat() async {
    final response = await http.get(Uri.parse('http://192.168.137.1:5000/riwayat')); // Ganti dengan IP backend Anda
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      print("Status code: ${response.statusCode}");
      print("Body: ${response.body}");

      setState(() {
        _riwayat = data;
        _filteredRiwayat = data;
      });
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal memuat riwayat.")),
      );
    }
  }

  void _filterRiwayat() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredRiwayat = _riwayat.where((item) {
        final namaPenyakit = (item['nama_penyakit'] ?? '').toLowerCase();
        return namaPenyakit.contains(query);
      }).toList();
    });
  }

  Future<void> _deleteAllRiwayat() async {
    final response = await http.delete(Uri.parse('http://192.168.1.100:5000/history')); // Ganti dengan IP backend Anda
    if (response.statusCode == 200) {
      setState(() {
        _riwayat.clear();
        _filteredRiwayat.clear();
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Riwayat berhasil dihapus.")),
      );
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Gagal menghapus riwayat.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Prediksi'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Konfirmasi'),
                  content: const Text('Hapus semua riwayat?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Batal'),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                        _deleteAllRiwayat();
                      },
                      child: const Text('Hapus'),
                    ),
                  ],
                ),
              );
            },
          )
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF81C784),
              Color(0xFF66BB6A),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  labelText: 'Cari penyakit',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
            ),
            Expanded(
              child: _filteredRiwayat.isEmpty
                  ? const Center(child: Text('Tidak ada riwayat ditemukan'))
                  : ListView.builder(
                      itemCount: _filteredRiwayat.length,
                      itemBuilder: (context, index) {
                        final item = _filteredRiwayat[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: ListTile(
                            title: Text(item['nama_penyakit'] ?? 'Tidak diketahui'),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Confidence: ${item['confidence']}%"),
                                Text("Waktu: ${item['waktu']}"),
                                if (item.containsKey('deskripsi') && item['deskripsi'] != null)
                                  Text(
                                    "Deskripsi: ${item['deskripsi']}",
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
