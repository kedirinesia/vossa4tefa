import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/firebase_service.dart';
import 'result_page.dart';
import '../models/student.dart';
import '../models/observer_data.dart';

class AssessmentHistoryPage extends StatefulWidget {
  final String schoolName;
  final String classLevel;
  final String programKeahlian;

  const AssessmentHistoryPage({
    Key? key,
    required this.schoolName,
    required this.classLevel,
    required this.programKeahlian,
  }) : super(key: key);

  @override
  State<AssessmentHistoryPage> createState() => _AssessmentHistoryPageState();
}

class _AssessmentHistoryPageState extends State<AssessmentHistoryPage> {
  List<Map<String, dynamic>> assessments = [];
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    _loadAssessments();
  }

  Future<void> _loadAssessments() async {
    try {
      setState(() {
        isLoading = true;
        error = null;
      });

      final loadedAssessments = await FirebaseService.getAssessmentsFromReport(
        schoolName: widget.schoolName,
        classLevel: widget.classLevel,
        programKeahlian: widget.programKeahlian,
      );

      setState(() {
        assessments = loadedAssessments;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        error = 'Error memuat data: $e';
        isLoading = false;
      });
    }
  }

  Future<void> _deleteAssessment(String assessmentId) async {
    try {
      // Show confirmation dialog
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Konfirmasi Hapus'),
          content: const Text('Apakah Anda yakin ingin menghapus assessment ini?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Hapus'),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        await FirebaseService.deleteAssessmentFromReport(
          schoolName: widget.schoolName,
          classLevel: widget.classLevel,
          programKeahlian: widget.programKeahlian,
          assessmentId: assessmentId,
        );

        // Reload assessments
        _loadAssessments();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Assessment berhasil dihapus'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error menghapus assessment: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _viewAssessment(Map<String, dynamic> assessment) {
    // Convert assessment data to format expected by ResultPage
    final studentScores = <String, Map<String, double>>{};
    final answers = <String, Map<String, String>>{};
    
    // Extract student data from assessment
    final assessmentStudentScores = Map<String, Map<String, double>>.from(
      assessment['studentScores'] ?? {}
    );
    final assessmentAnswers = Map<String, Map<String, String>>.from(
      assessment['answers'] ?? {}
    );
    
    studentScores.addAll(assessmentStudentScores);
    answers.addAll(assessmentAnswers);
    
    // Create student list
    final students = studentScores.keys.map((name) => Student(name: name)).toList();
    
    // Create observer data
    final observerData = ObserverData(
      observerName: assessment['observerName'] ?? 'Unknown',
      schoolName: widget.schoolName,
      mitraName: assessment['mitraIndustri'] ?? '',
      role: assessment['observerRole'] ?? 'Observer',
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ResultPage(
          students: students,
          observerData: observerData,
          studentScores: studentScores,
          answers: answers,
          classLevel: widget.classLevel,
          programKeahlian: widget.programKeahlian,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Assessment'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Header info
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              border: Border(
                bottom: BorderSide(color: Colors.blue.shade200),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sekolah: ${widget.schoolName}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Kelas: ${widget.classLevel} • Program: ${widget.programKeahlian}',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Total Assessment: ${assessments.length}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.blue.shade700,
                  ),
                ),
              ],
            ),
          ),
          
          // Content
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : error != null
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 64,
                              color: Colors.red.shade300,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              error!,
                              style: const TextStyle(fontSize: 16),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadAssessments,
                              child: const Text('Coba Lagi'),
                            ),
                          ],
                        ),
                      )
                    : assessments.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.assessment_outlined,
                                  size: 64,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Belum ada assessment untuk kelas ini',
                                  style: TextStyle(fontSize: 16),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Assessment baru akan muncul di sini',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadAssessments,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: assessments.length,
                              itemBuilder: (context, index) {
                                final assessment = assessments[index];
                                return _buildAssessmentCard(assessment, index + 1);
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssessmentCard(Map<String, dynamic> assessment, int number) {
    final createdAt = DateTime.tryParse(assessment['createdAt'] ?? '') ?? DateTime.now();
    final formattedDate = DateFormat('dd MMM yyyy, HH:mm').format(createdAt);
    final studentCount = assessment['studentCount'] ?? 0;
    final observerName = assessment['observerName'] ?? 'Unknown';
    final observerRole = assessment['observerRole'] ?? 'Observer';
    final mitraIndustri = assessment['mitraIndustri'] ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: InkWell(
        onTap: () => _viewAssessment(assessment),
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        '$number',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Assessment #${assessment['assessmentId']?.split('_').last ?? number}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          formattedDate,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'delete') {
                        _deleteAssessment(assessment['assessmentId']);
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Hapus'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.people,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$studentCount siswa',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade700,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(
                    Icons.person,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '$observerName ($observerRole)',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              if (mitraIndustri.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(
                      Icons.business,
                      size: 16,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Mitra: $mitraIndustri',
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Text(
                  'Tap untuk lihat detail',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
