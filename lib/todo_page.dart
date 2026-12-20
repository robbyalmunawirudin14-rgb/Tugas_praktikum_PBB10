import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:p9_auth/todo_model.dart';

// Isi halaman to-do (tanpa Scaffold, karena Scaffold ada di HomePage)
class TodoBody extends StatefulWidget {
  final String uid; // id pengguna yang sedang login

  const TodoBody({super.key, required this.uid});

  @override
  State<TodoBody> createState() => _TodoBodyState();
}

class _TodoBodyState extends State<TodoBody> {
  final _judulController = TextEditingController();

  // koleksi "todos" di Firestore
  final _koleksi = FirebaseFirestore.instance.collection('todos');

  @override
  void dispose() {
    _judulController.dispose();
    super.dispose();
  }

  void _tampilkanPesan(String pesan) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(pesan)));
  }

  // CREATE: tambah to-do milik pengguna yang login
  Future<void> _tambah() async {
    final judul = _judulController.text.trim();
    if (judul.isEmpty) {
      _tampilkanPesan('Judul to-do tidak boleh kosong');
      return;
    }

    try {
      await _koleksi.add({
        'judul': judul,
        'selesai': false,
        'uid': widget.uid,
        'dibuat': FieldValue.serverTimestamp(),
      });
      _judulController.clear();
    } catch (e) {
      _tampilkanPesan('Gagal menambah: $e');
    }
  }

  // UPDATE: centang / hilangkan centang
  Future<void> _ubahStatus(Todo todo, bool? nilai) async {
    try {
      await _koleksi.doc(todo.id).update({'selesai': nilai ?? false});
    } catch (e) {
      _tampilkanPesan('Gagal mengubah status: $e');
    }
  }

  // DELETE
  Future<void> _hapus(Todo todo) async {
    try {
      await _koleksi.doc(todo.id).delete();
      _tampilkanPesan('"${todo.judul}" dihapus');
    } catch (e) {
      _tampilkanPesan('Gagal menghapus: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;

    return Column(
      children: [
        // ===== FORM TAMBAH =====
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _judulController,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _tambah(),
                  decoration: const InputDecoration(
                    hintText: 'Tulis to-do baru...',
                    prefixIcon: Icon(Icons.edit_note),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: _tambah,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    vertical: 18,
                    horizontal: 18,
                  ),
                ),
                child: const Icon(Icons.add),
              ),
            ],
          ),
        ),

        // ===== DAFTAR TO-DO MILIK USER INI (real-time) =====
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            // hanya ambil to-do milik user yang login
            stream:
                _koleksi.where('uid', isEqualTo: widget.uid).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Terjadi kesalahan:\n${snapshot.error}\n\n'
                      'Cek aturan (rules) Firestore di Firebase Console.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: warna.error),
                    ),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final daftar = snapshot.data!.docs.map(Todo.fromDoc).toList();

              // urutkan di aplikasi (terbaru di atas) supaya tidak butuh index
              daftar.sort((a, b) {
                final wa = a.dibuat ?? DateTime.now();
                final wb = b.dibuat ?? DateTime.now();
                return wb.compareTo(wa);
              });

              if (daftar.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.checklist, size: 70, color: Colors.grey),
                      SizedBox(height: 8),
                      Text('Belum ada to-do. Tambahkan satu!'),
                    ],
                  ),
                );
              }

              final jumlahSelesai = daftar.where((t) => t.selesai).length;

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$jumlahSelesai dari ${daftar.length} selesai',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: jumlahSelesai / daftar.length,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: daftar.length,
                      itemBuilder: (context, index) {
                        final todo = daftar[index];

                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          color: todo.selesai
                              ? warna.surfaceContainerHighest
                              : null,
                          child: CheckboxListTile(
                            // CHECKBOX penanda selesai
                            value: todo.selesai,
                            onChanged: (nilai) => _ubahStatus(todo, nilai),
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(
                              todo.judul,
                              style: TextStyle(
                                decoration: todo.selesai
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: todo.selesai ? Colors.grey : null,
                              ),
                            ),
                            subtitle: Text(
                              todo.selesai ? 'Selesai' : 'Belum selesai',
                              style: TextStyle(
                                fontSize: 12,
                                color: todo.selesai
                                    ? Colors.green
                                    : Colors.orange,
                              ),
                            ),
                            secondary: IconButton(
                              tooltip: 'Hapus',
                              icon: Icon(Icons.delete_outline,
                                  color: warna.error),
                              onPressed: () => _hapus(todo),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}