import 'package:cloud_firestore/cloud_firestore.dart';

class Todo {
  final String id;
  final String judul;
  final bool selesai;
  final DateTime? dibuat;

  Todo({
    required this.id,
    required this.judul,
    required this.selesai,
    this.dibuat,
  });

  // Mengubah dokumen Firestore menjadi objek Todo
  factory Todo.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    final waktu = data['dibuat'];

    return Todo(
      id: doc.id,
      judul: (data['judul'] as String?) ?? '',
      selesai: (data['selesai'] as bool?) ?? false,
      dibuat: waktu is Timestamp ? waktu.toDate() : null,
    );
  }
}