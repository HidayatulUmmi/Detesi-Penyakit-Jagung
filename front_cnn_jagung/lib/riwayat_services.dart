import 'dart:convert';
import 'package:http/http.dart' as http;

Future<Map<String, int>> fetchRiwayatData() async {
  final response = await http.get(
    Uri.parse('http://192.168.137.1:5000/riwayat'),
  );

  if (response.statusCode == 200) {
    final List<dynamic> data = jsonDecode(response.body);

    Map<String, int> countMap = {
      'Hawar daun': 0,
      'Karat daun': 0,
      'Bercak daun': 0,
      'Daun sehat': 0,
    };

    for (var item in data) {
      final nama = item['nama_penyakit'];
      if (countMap.containsKey(nama)) {
        countMap[nama] = countMap[nama]! + 1;
      }
    }

    print("Count map (dashboard): $countMap");
    return countMap;
  } else {
    throw Exception('Gagal mengambil data dari server');
  }
}
