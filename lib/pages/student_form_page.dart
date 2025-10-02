import 'package:flutter/material.dart';
import '../models/student.dart';
import 'assessment_page.dart';
import '../models/observer_data.dart';
import '../services/firebase_service.dart';

class StudentFormPage extends StatefulWidget {
  final ObserverData observerData;
  final String instrumentType;

  const StudentFormPage({
    super.key,
    required this.observerData,
    required this.instrumentType,
  });

  @override
  State<StudentFormPage> createState() => _StudentFormPageState();
}

class _StudentFormPageState extends State<StudentFormPage> {
  final _formKey = GlobalKey<FormState>();
  final List<TextEditingController> _studentControllers = [TextEditingController()];
  String selectedKelas = 'X';
  String selectedProgram = 'Teknik Komputer dan Jaringan';
  
  // State untuk validasi dan pre-loading data
  bool isLoadingExistingData = false;
  bool hasExistingData = false;
  Map<String, dynamic>? existingStudentData;
  List<String> existingStudents = [];
  Map<String, Map<String, double>> studentAverages = {};
  Map<String, double> aspectAverages = {};
  int totalPreviousAssessments = 0;

  final List<String> programKeahlianList = [
    'Teknik Kendaraan Ringan Otomotif',
    'Teknik Otomotif',
    'Teknik Mesin',
    'Teknik Pemesinan',
    'Teknik Instalasi Tenaga Listrik',
    'Teknik Ketenagalistrikan',
    'Sistem Informatika Jaringan dan Aplikasi',
    'Teknik Komputer dan Jaringan',
    'Teknik Audio dan Video',
    'Teknik Konstruksi dan Properti',
    'Desain Pemodelan dan Informasi Bangunan',
    'Konstruksi Gedung, Sanitasi dan Perawatan',
    'Teknik Konstruksi',
    'Teknik Geomatika',
    'Teknik Geologi Pertambangan',
    'Teknik Kimia',
    'Rekayasa Perangkat Lunak',
    'Teknik Pengelasan',
    'Teknik Pengelasan dan Fabrikasi Logam',
    'Desain dan Teknik Furnitur',
    'Teknik Elektronika',
    'Teknik Elektronika Industri',
    'Teknik Bisnis dan Sepeda Motor',
    'Bisnis Kontruksi',
    'Teknik Tata Kelola Logistik',
  ];

  // Method untuk validasi dan load data existing
  Future<void> _checkExistingData() async {
    setState(() {
      isLoadingExistingData = true;
    });
    
    try {
      final schoolName = widget.observerData.schoolName;
      
      // Cek apakah kombinasi sudah ada
      final exists = await FirebaseService.checkExistingCombination(
        schoolName: schoolName,
        classLevel: selectedKelas,
        programKeahlian: selectedProgram,
        mitraIndustri: widget.observerData.mitraName,
      );
      
      if (exists) {
        // Ambil data siswa existing
        final data = await FirebaseService.getExistingStudentData(
          schoolName: schoolName,
          classLevel: selectedKelas,
          programKeahlian: selectedProgram,
          mitraIndustri: widget.observerData.mitraName,
        );
        
        if (data != null) {
          setState(() {
            hasExistingData = true;
            existingStudentData = data;
            existingStudents = List<String>.from(data['students'] ?? []);
            studentAverages = Map<String, Map<String, double>>.from(
              data['studentAverages']?.map((key, value) => 
                MapEntry(key, Map<String, double>.from(value))
              ) ?? {}
            );
            aspectAverages = Map<String, double>.from(data['aspectAverages'] ?? {});
            totalPreviousAssessments = data['totalAssessments'] ?? 0;
          });
          
          // Pre-populate student controllers dengan data existing
          _prePopulateStudents();
          
          // Show dialog dengan info existing data
          _showExistingDataDialog();
        }
      } else {
        setState(() {
          hasExistingData = false;
          existingStudentData = null;
          existingStudents.clear();
          studentAverages.clear();
          aspectAverages.clear();
          totalPreviousAssessments = 0;
        });
      }
    } catch (e) {
      print('Error checking existing data: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error memuat data: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() {
        isLoadingExistingData = false;
      });
    }
  }
  
  // Pre-populate student controllers dengan data existing
  void _prePopulateStudents() {
    // Clear existing controllers
    for (var controller in _studentControllers) {
      controller.dispose();
    }
    _studentControllers.clear();
    
    // Add controllers untuk setiap siswa existing
    for (var studentName in existingStudents) {
      final controller = TextEditingController(text: studentName);
      _studentControllers.add(controller);
    }
    
    // Tambah satu controller kosong untuk siswa baru
    _studentControllers.add(TextEditingController());
  }
  
  // Dialog untuk menampilkan info data existing
  void _showExistingDataDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.info, color: Colors.blue),
              SizedBox(width: 8),
              Text('Data Siswa Ditemukan'),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Ditemukan data untuk kombinasi:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text('• Sekolah: ${widget.observerData.schoolName}'),
                Text('• Kelas: $selectedKelas'),
                Text('• Program: $selectedProgram'),
                Text('• Mitra Industri: ${widget.observerData.mitraName}'),
                SizedBox(height: 12),
                Text(
                  'Total Assessment Sebelumnya: $totalPreviousAssessments',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                ),
                SizedBox(height: 8),
                Text(
                  'Siswa yang sudah ada (${existingStudents.length}):',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4),
                ...existingStudents.take(5).map((student) => 
                  Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Text('• $student'),
                  )
                ),
                if (existingStudents.length > 5)
                  Padding(
                    padding: EdgeInsets.only(left: 8),
                    child: Text('... dan ${existingStudents.length - 5} siswa lainnya'),
                  ),
                SizedBox(height: 12),
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Text(
                    'Data siswa telah dimuat ke form. Anda dapat menambah siswa baru atau melanjutkan dengan data yang ada.',
                    style: TextStyle(fontSize: 12, color: Colors.blue.shade700),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('OK'),
            ),
          ],
        );
      },
    );
  }

  // Helper method untuk mendapatkan text rata-rata siswa
  String _getStudentAverageText(String studentName) {
    if (!studentAverages.containsKey(studentName)) return 'N/A';
    
    final averages = studentAverages[studentName]!;
    final totalScore = averages.values.fold(0.0, (sum, score) => sum + score);
    final avgScore = totalScore / averages.length;
    
    return '${avgScore.toStringAsFixed(1)}/4.0';
  }

  void _addStudentField() {
    if (_studentControllers.length < 35) {
      setState(() {
        _studentControllers.add(TextEditingController());
      });
    }
  }

  void _removeStudentField(int index) {
    if (_studentControllers.length > 1) {
      setState(() {
        _studentControllers.removeAt(index);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    // Trigger validasi saat halaman pertama kali dimuat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkExistingData();
    });
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      final students = _studentControllers
          .where((controller) => controller.text.trim().isNotEmpty)
          .map((controller) => Student(name: controller.text.trim()))
          .toList();

      if (students.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Minimal 1 siswa harus diisi')),
        );
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AssessmentPage(
            students: students.map((s) => s.name).toList(),
            instrumentType: widget.instrumentType,
            classLevel: selectedKelas,
            programKeahlian: selectedProgram,
            observerData: widget.observerData,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    for (var controller in _studentControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Deteksi apakah keyboard sedang terbuka
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    final isKeyboardOpen = keyboardHeight > 0;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Input Data Siswa'),
        backgroundColor: Colors.blue.shade700,
      ),
      backgroundColor: const Color(0xFFE3F2FD),
      resizeToAvoidBottomInset: false, // Mencegah scaffold resize saat keyboard muncul
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: ListView(
                children: [
                  const Text('Pilih Kelas:', style: TextStyle(fontWeight: FontWeight.bold)),
                  DropdownButton<String>(
                    value: selectedKelas,
                    onChanged: (value) {
                      setState(() => selectedKelas = value!);
                      _checkExistingData(); // Trigger validasi setelah perubahan
                    },
                    items: ['X', 'XI', 'XII']
                        .map((kelas) => DropdownMenuItem(value: kelas, child: Text(kelas)))
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text('Pilih Program Keahlian:', style: TextStyle(fontWeight: FontWeight.bold)),
                  DropdownButton<String>(
                    value: selectedProgram,
                    onChanged: (value) {
                      setState(() => selectedProgram = value!);
                      _checkExistingData(); // Trigger validasi setelah perubahan
                    },
                    items: programKeahlianList
                        .map((prog) => DropdownMenuItem(value: prog, child: Text(prog)))
                        .toList(),
                  ),
                  
                  // Loading indicator saat validasi
                  if (isLoadingExistingData)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 12),
                            Text('Memeriksa data existing...'),
                          ],
                        ),
                      ),
                    ),
                  
                  // Info card jika ada data existing
                  if (hasExistingData && !isLoadingExistingData)
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.green, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Data Siswa Ditemukan!',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green.shade700,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8),
                          Text(
                            '${existingStudents.length} siswa dari $totalPreviousAssessments assessment sebelumnya',
                            style: TextStyle(color: Colors.green.shade600),
                          ),
                          SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Data siswa telah dimuat. Anda dapat menambah siswa baru atau melanjutkan.',
                                  style: TextStyle(fontSize: 12, color: Colors.green.shade600),
                                ),
                              ),
                              TextButton(
                                onPressed: _showExistingDataDialog,
                                child: Text('Lihat Detail'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 24),
                  const Text('Daftar Siswa (maks. 35):', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ..._studentControllers.asMap().entries.map((entry) {
                    final index = entry.key;
                    final controller = entry.value;
                    final isExistingStudent = existingStudents.contains(controller.text.trim());
                    final hasAverage = studentAverages.containsKey(controller.text.trim());
                    
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          // Indicator untuk siswa existing
                          if (isExistingStudent)
                            Container(
                              width: 4,
                              height: 56,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          if (isExistingStudent) const SizedBox(width: 8),
                          
                          Expanded(
                            child: TextFormField(
                              controller: controller,
                              decoration: InputDecoration(
                                labelText: 'Nama Siswa ${index + 1}',
                                suffixIcon: isExistingStudent 
                                  ? Icon(Icons.history, color: Colors.green, size: 20)
                                  : null,
                                helperText: isExistingStudent && hasAverage
                                  ? 'Rata-rata: ${_getStudentAverageText(controller.text.trim())}'
                                  : null,
                                helperStyle: TextStyle(
                                  color: Colors.green.shade600,
                                  fontSize: 11,
                                ),
                                border: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: isExistingStudent ? Colors.green.shade300 : Colors.grey.shade300,
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderSide: BorderSide(
                                    color: isExistingStudent ? Colors.green.shade300 : Colors.grey.shade300,
                                  ),
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Harus diisi';
                                }
                                return null;
                              },
                              onChanged: (value) {
                                // Trigger rebuild untuk update indicator
                                setState(() {});
                              },
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.remove_circle, color: Colors.red),
                            onPressed: () => _removeStudentField(index),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: _studentControllers.length < 35 ? _addStudentField : null,
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah Siswa'),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: ElevatedButton(
                      onPressed: _submit,
                      child: const Text('Lanjut ke Penilaian'),
                    ),
                  ),
                  const SizedBox(height: 80), // jarak bawah agar gambar tidak menindih konten
                ],
              ),
            ),
          ),

          // Gambar kecil di posisi bottom center - disembunyikan saat keyboard muncul
          if (!isKeyboardOpen)
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Center(
                child: Image.asset(
                  'assets/images/vossa4tefa.png',
                  height: 80,
                  fit: BoxFit.contain,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
