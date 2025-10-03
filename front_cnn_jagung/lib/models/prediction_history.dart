class PredictionHistory {
  final int id;
  final String namaPenyakit;
  final double confidence;
  final String waktu;
  final String imageUrl;
  final String deskripsi;
  final String? username;

  PredictionHistory({
    required this.id,
    required this.namaPenyakit,
    required this.confidence,
    required this.waktu,
    required this.imageUrl,
    required this.deskripsi,
    this.username,
  });

  factory PredictionHistory.fromJson(Map<String, dynamic> json) {
    return PredictionHistory(
      id: json['id'],
      namaPenyakit: json['nama_penyakit'],
      confidence: (json['confidence'] as num).toDouble(),
      waktu: json['waktu'],
      imageUrl: json['imageUrl'],
      deskripsi: json['deskripsi'],
      username: json['username'],
    );
  }
}
