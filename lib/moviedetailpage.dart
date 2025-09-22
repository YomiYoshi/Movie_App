import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'main.dart';

// หน้าแสดงรายละเอียดหนัง - รับข้อมูล Movie object และ API key
class MovieDetailPage extends StatefulWidget {
  final Movie movie; // ข้อมูลหนังที่ส่งมาจากหน้าแรก
  final String apiKey; // API key สำหรับเรียก TMDb API

  const MovieDetailPage({super.key, required this.movie, required this.apiKey});

  @override
  State<MovieDetailPage> createState() => _MovieDetailPageState();
}

class _MovieDetailPageState extends State<MovieDetailPage> {
  // Future variables สำหรับเก็บข้อมูลที่ดึงมาจาก API
  late Future<List<String>> providers; // รายชื่อแพลตฟอร์มที่สามารถดูหนังได้
  late Future<List<Movie>> recommendations; // รายชื่อหนังที่แนะนำ

  @override
  void initState() {
    super.initState();
    // เรียก API ทันทีเมื่อหน้านี้ถูกสร้าง
    providers = fetchProviders(widget.movie.id);
    recommendations = fetchRecommendations(widget.movie.id);
  }

  // ฟังก์ชันดึงข้อมูลแพลตฟอร์มที่สามารถดูหนังได้ (เช่น Netflix, Disney+)
  Future<List<String>> fetchProviders(int movieId) async {
    final url =
        "https://api.themoviedb.org/3/movie/$movieId/watch/providers?api_key=${widget.apiKey}";
    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final results = data['results'];
      // ดึงข้อมูลแพลตฟอร์มของประเทศ US เฉพาะประเภท flatrate (subscription)
      final usProviders = results['US']?['flatrate'] ?? [];
      return List<String>.from(usProviders.map((p) => p['provider_name']));
    } else {
      throw Exception("Failed to load providers");
    }
  }

  // ฟังก์ชันดึงข้อมูลหนังที่แนะนำ (หนังที่คล้ายกัน)
  Future<List<Movie>> fetchRecommendations(int movieId) async {
    final url =
        "https://api.themoviedb.org/3/movie/$movieId/recommendations?api_key=${widget.apiKey}&language=en-US&page=1";
    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List results = data['results'];
      // แปลงข้อมูล JSON เป็น Movie objects
      return results.map((json) => Movie.fromJson(json)).toList();
    } else {
      throw Exception("Failed to load recommendations");
    }
  }

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;

    return Scaffold(
      appBar: AppBar(title: Text(movie.title)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ===== ส่วนแสดงรูปโปสเตอร์หนัง =====
            if (movie.posterPath.isNotEmpty)
              Center(
                child: Image.network(
                  "https://image.tmdb.org/t/p/w500${movie.posterPath}",
                  height: 400,
                ),
              ),
            const SizedBox(height: 16),
            
            
            // ===== ส่วนแสดงชื่อหนังและข้อมูลพื้นฐาน =====
            Text(
              movie.title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text("Release Date: ${movie.releaseDate}"),
            const SizedBox(height: 16),
            Text(movie.overview, style: const TextStyle(fontSize: 16)),

            
            // ===== ส่วนแสดงแพลตฟอร์มที่สามารถดูได้ =====
            const SizedBox(height: 24),
            const Text(
              "Available On:",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            // FutureBuilder สำหรับแสดงแพลตฟอร์ม - รอข้อมูลจาก API
            FutureBuilder<List<String>>(
              future: providers,
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  if (snapshot.data!.isNotEmpty) {
                    // แสดงแพลตฟอร์มในรูปแบบ Chip
                    return Wrap(
                      spacing: 8,
                      children: snapshot.data!
                          .map((p) => Chip(label: Text(p)))
                          .toList(),
                    );
                  } else {
                    // กรณีไม่มีแพลตฟอร์มให้ดู
                    return const Text(
                      "No platform available now (only in theater)",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                        fontStyle: FontStyle.italic,
                      ),
                    );
                  }
                } else if (snapshot.hasError) {
                  return Text("Error: ${snapshot.error}");
                }
                // แสดง loading ขณะรอข้อมูล
                return const CircularProgressIndicator();
              },
            ),

            
            // ===== ส่วนแสดงหนังแนะนำ =====
            const SizedBox(height: 24),
            const Text(
              "Recommended Movies / Series:",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            // กำหนดความสูงคงที่สำหรับ ListView แนวนอน
            SizedBox(
              height: 220,
              // FutureBuilder สำหรับแสดงหนังแนะนำ - รอข้อมูลจาก API
              child: FutureBuilder<List<Movie>>(
                future: recommendations,
                builder: (context, snapshot) {
                  if (snapshot.hasData) {
                    final recs = snapshot.data!;
                    if (recs.isEmpty) {
                      return const Text("No recommendations available.");
                    }
                    // ListView แนวนอนสำหรับแสดงหนังแนะนำ
                    return ListView.builder(
                      scrollDirection: Axis.horizontal, // เลื่อนซ้าย-ขวา
                      physics: const AlwaysScrollableScrollPhysics(), // แก้ปัญหา scroll conflict
                      itemCount: recs.length,
                      itemBuilder: (context, index) {
                        final rec = recs[index];
                        // สร้าง Container สำหรับแต่ละหนังแนะนำ
                        return Container(
                          width: 120, // กำหนดความกว้างคงที่
                          margin: const EdgeInsets.only(right: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // แสดงรูปโปสเตอร์หรือไอคอนหากไม่มีรูป
                              rec.posterPath.isNotEmpty
                                  ? Image.network(
                                      "https://image.tmdb.org/t/p/w200${rec.posterPath}",
                                      height: 160,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      height: 160,
                                      color: Colors.grey,
                                      child: const Icon(Icons.movie),
                                    ),
                              const SizedBox(height: 4),
                              // แสดงชื่อหนัง จำกัด 2 บรรทัด
                              Text(
                                rec.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  } else if (snapshot.hasError) {
                    return Text("Error: ${snapshot.error}");
                  }
                  return const Center(child: CircularProgressIndicator());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}