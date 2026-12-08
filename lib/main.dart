import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: PostPage()));

class Post {
  final int id;
  final int userId;
  final String title;
  final String body;
  const Post({required this.id, required this.userId, required this.title, required this.body});

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: (json['id'] as num).toInt(),
      userId: (json['userId'] as num).toInt(),
      title: json['title'] as String,
      body: json['body'] as String,
    );
  }
}

// TAHAP 8: Gunakan aplikasi ini untuk menjalankan matriks uji manual.
class PostPage extends StatefulWidget {
  const PostPage({super.key});
  @override State<PostPage> createState() => _PostPageState();
}
class _PostPageState extends State<PostPage> {
  List<Post> posts = [];
  bool sedangMemuat = false;
  String? pesanError;
  String kataKunci = '';
  int? filterUser;
  final TextEditingController pencarian = TextEditingController();
  // Ubah ke '/posts-invalid' untuk menguji HTTP 404.
  static const url = 'https://jsonplaceholder.typicode.com/posts';

  @override void initState() {
    super.initState();
    ambilData();
  }

  Future<void> ambilData() async {
    setState(() { sedangMemuat = true; pesanError = null; });
    try {
      final response = await http.get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw Exception('Status HTTP ${response.statusCode}');
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! List) throw const FormatException('Respons bukan array JSON');
      final baru = decoded.map((item) => Post.fromJson(item as Map<String, dynamic>)).toList();
      if (!mounted) return;
      setState(() { posts = baru; sedangMemuat = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { pesanError = e.toString(); sedangMemuat = false; });
    }
  }

  List<Post> get hasilFilter {
    final q = kataKunci.trim().toLowerCase();
    return posts.where((p) {
      final cocokTeks = p.title.toLowerCase().contains(q) || p.body.toLowerCase().contains(q);
      final cocokUser = filterUser == null || p.userId == filterUser;
      return cocokTeks && cocokUser;
    }).toList();
  }

  void bukaDetail(Post p) {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text('Post #${p.id}'),
      content: SingleChildScrollView(child: Text('User ${p.userId}\n\n${p.title}\n\n${p.body}')),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup'))],
    ));
  }

  @override void dispose() { pencarian.dispose(); super.dispose(); }

  @override Widget build(BuildContext context) {
    final terlihat = hasilFilter;
    return Scaffold(
      appBar: AppBar(title: const Text('Praktikum 11: REST API')),
      body: Column(children: [
        Padding(padding: const EdgeInsets.all(12), child: TextField(
          controller: pencarian,
          decoration: const InputDecoration(labelText: 'Cari judul/isi', border: OutlineInputBorder(), prefixIcon: Icon(Icons.search)),
          onChanged: (v) => setState(() => kataKunci = v),
        )),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Row(children: [
          const Text('User ID: '),
          DropdownButton<int?>(value: filterUser, items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Semua')),
            for (var i = 1; i <= 10; i++) DropdownMenuItem<int?>(value: i, child: Text('$i')),
          ], onChanged: (v) => setState(() => filterUser = v)),
          const Spacer(), Text('${terlihat.length} / ${posts.length} data'),
        ])),
        Expanded(child: sedangMemuat
          ? const Center(child: CircularProgressIndicator())
          : pesanError != null
            ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.error_outline),
                const Text('Gagal mengambil data'),
                Padding(padding: const EdgeInsets.all(12), child: Text(pesanError!, textAlign: TextAlign.center)),
                ElevatedButton(onPressed: ambilData, child: const Text('Coba Lagi')),
              ]))
            : terlihat.isEmpty
              ? const Center(child: Text('Tidak ada data yang cocok'))
              : ListView.builder(itemCount: terlihat.length, itemBuilder: (context, index) {
                  final p = terlihat[index];
                  return Card(child: ListTile(
                    title: Text(p.title),
                    subtitle: Text('Post ${p.id} • User ${p.userId}'),
                    onTap: () => bukaDetail(p),
                  ));
                })),
      ]),
      floatingActionButton: FloatingActionButton(onPressed: ambilData, tooltip: 'Muat ulang', child: const Icon(Icons.refresh)),
    );
  }
}
