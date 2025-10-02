// lib/pages/finish_page.dart
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

// Model sederhana untuk siswa dan nilai
class StudentScore {
  final String name;
  final Map<String, String> scores; // aspek -> nilai ('Sangat Kurang' sampai 'Sangat Baik')

  StudentScore({required this.name, required this.scores});
}

class FinishPage extends StatelessWidget {
  final List<StudentScore> studentScores;
  final Map<String, Map<String, String>> answers;
  final List<String> aspects; // misal ['Fleksibilitas', 'Tanggung Jawab', 'Problem Solving', 'Komunikasi', 'Kerja Sama', 'Kepemimpinan']
  final String? schoolName;
  final String? className;
  final String? programName;
  final String? observerName;

  const FinishPage({
    Key? key, 
    required this.studentScores,
    required this.answers,
    required this.aspects,
    this.schoolName,
    this.className,
    this.programName,
    this.observerName,
  }) : super(key: key);



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ringkasan Penilaian'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: Colors.green,
              size: 100,
            ),
            const SizedBox(height: 12),
            const Text(
              'Penilaian selesai!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Berikut ringkasan nilai semua siswa:',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),
            // Tabel ringkasan nilai
            SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: [
                    const DataColumn(label: Text('Nama Siswa')),
                    ...aspects.map((a) => DataColumn(label: Text(a))).toList(),
                  ],
                  rows: studentScores.map((student) {
                    return DataRow(
                      cells: [
                        DataCell(Text(student.name)),
                        ...aspects.map((aspect) => DataCell(Text(student.scores[aspect] ?? '-'))).toList(),
                      ],
                    );
                  }).toList(),
                ),
              ),
            const SizedBox(height: 32),
            
            // Modern Dashboard Button
            Container(
              width: double.infinity,
              height: 60,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final String urlString = 'https://client-panel-react.vercel.app/';
                  final Uri url = Uri.parse(urlString);
                  
                  try {
                    print('🔗 Mencoba membuka URL: $urlString');
                    
                    // Coba berbagai mode launch sebagai fallback
                    bool launched = false;
                    
                    // Mode 1: External Application (browser default)
                    try {
                      launched = await launchUrl(url, mode: LaunchMode.externalApplication);
                      print('✅ Berhasil launch dengan mode externalApplication: $launched');
                    } catch (e) {
                      print('❌ Mode externalApplication gagal: $e');
                    }
                    
                    // Mode 2: Platform Default jika mode 1 gagal
                    if (!launched) {
                      try {
                        launched = await launchUrl(url, mode: LaunchMode.platformDefault);
                        print('✅ Berhasil launch dengan mode platformDefault: $launched');
                      } catch (e) {
                        print('❌ Mode platformDefault gagal: $e');
                      }
                    }
                    
                    // Mode 3: In App Web View jika mode 1 & 2 gagal
                    if (!launched) {
                      try {
                        launched = await launchUrl(url, mode: LaunchMode.inAppWebView);
                        print('✅ Berhasil launch dengan mode inAppWebView: $launched');
                      } catch (e) {
                        print('❌ Mode inAppWebView gagal: $e');
                      }
                    }
                    
                    // Jika semua mode gagal
                    if (!launched) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Tidak dapat membuka dashboard: $urlString\nSilakan buka link secara manual di browser'),
                          backgroundColor: Colors.orange.shade600,
                          duration: const Duration(seconds: 5),
                        ),
                      );
                    } else {
                      print('✅ Dashboard berhasil dibuka di browser');
                    }
                    
                  } catch (e) {
                    print('❌ Error membuka URL: $e');
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error membuka dashboard: $e'),
                        backgroundColor: Colors.red.shade600,
                      ),
                    );
                  }
                },
                icon: Icon(Icons.dashboard, size: 24),
                label: Text(
                  'Lihat Hasil Input',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  foregroundColor: Colors.white,
                  elevation: 8,
                  shadowColor: Colors.blue.shade200,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Tombol Riwayat Assessment
            Container(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(
                    context,
                    '/assessment-history',
                    arguments: {
                      'schoolName': schoolName ?? 'Unknown School',
                      'classLevel': className ?? 'Unknown Class',
                      'programKeahlian': programName ?? 'Unknown Program',
                    },
                  );
                },
                icon: Icon(Icons.history, size: 20),
                label: Text(
                  'Lihat Riwayat Assessment',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.blue.shade700,
                  side: BorderSide(color: Colors.blue.shade300, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Tombol Navigasi
            TextButton(
              onPressed: () {
                Navigator.of(context).pushNamedAndRemoveUntil('/login', (route) => false);
              },
              child: Text(
                'Keluar / Login Ulang',
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
