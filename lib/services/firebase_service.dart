import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/observer_data.dart';

class FirebaseService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Simpan data penilaian ke Firestore
  static Future<void> saveAssessmentData({
    required ObserverData observerData,
    required String instrumentType,
    required String classLevel,
    required String programKeahlian,
    required List<String> students,
    required Map<String, Map<String, String>> answers,
    required Map<String, Map<String, double>> studentScores,
  }) async {
    try {
      // Ambil email user yang sedang login
      final currentUser = FirebaseAuth.instance.currentUser;
      final userEmail = currentUser?.email ?? 'unknown@example.com';
      final userUid = currentUser?.uid ?? 'unknown_uid';

      // Buat document ID dengan timestamp
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final docId = 'assessment_${timestamp}';

      // Data yang akan disimpan
      final assessmentData = {
        'id': docId,
        'timestamp': FieldValue.serverTimestamp(),
        'user': {
          'uid': userUid,
          'email': userEmail,
        },
        'observer': {
          'name': observerData.observerName,
          'school': observerData.schoolName,
          'mitra': observerData.mitraName,
          'role': observerData.role,
        },
        'assessment': {
          'instrumentType': instrumentType,
          'classLevel': classLevel,
          'programKeahlian': programKeahlian,
          'students': students,
        },
        'answers': answers,
        'scores': studentScores,
        'summary': _calculateSummary(studentScores),
      };

      // Simpan ke collection 'assessments'
      await _firestore
          .collection('assessments')
          .doc(docId)
          .set(assessmentData);

      print('✅ Data berhasil disimpan ke Firebase dengan ID: $docId');
    } catch (e) {
      print('❌ Error menyimpan data ke Firebase: $e');
      rethrow;
    }
  }

  // Ambil semua data penilaian
  static Future<List<Map<String, dynamic>>> getAllAssessments() async {
    try {
      final querySnapshot = await _firestore
          .collection('assessments')
          .orderBy('timestamp', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('❌ Error mengambil data dari Firebase: $e');
      return [];
    }
  }

  // Ambil data penilaian berdasarkan ID
  static Future<Map<String, dynamic>?> getAssessmentById(String id) async {
    try {
      final doc = await _firestore.collection('assessments').doc(id).get();
      if (doc.exists) {
        final data = doc.data()!;
        data['id'] = doc.id;
        return data;
      }
      return null;
    } catch (e) {
      print('❌ Error mengambil data dari Firebase: $e');
      return null;
    }
  }

  // Hapus data penilaian
  static Future<void> deleteAssessment(String id) async {
    try {
      await _firestore.collection('assessments').doc(id).delete();
      print('✅ Data berhasil dihapus dari Firebase');
    } catch (e) {
      print('❌ Error menghapus data dari Firebase: $e');
      rethrow;
    }
  }

  // Simpan data user Google ke Firestore
  static Future<void> saveGoogleUserData({
    required String uid,
    required String email,
    required String displayName,
    String? photoURL,
  }) async {
    try {
      // Ambil nama dari email (sebelum @)
      final emailName = _extractNameFromEmail(email);
      final finalDisplayName = displayName.isNotEmpty ? displayName : emailName;

      final userData = {
        'uid': uid,
        'email': email,
        'displayName': finalDisplayName,
        'photoURL': photoURL,
        'provider': 'google',
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Simpan ke collection 'users' dengan document ID = uid
      await _firestore
          .collection('users')
          .doc(uid)
          .set(userData, SetOptions(merge: true));

      print('✅ Data user Google berhasil disimpan ke Firestore dengan UID: $uid');
    } catch (e) {
      print('❌ Error menyimpan data user Google ke Firestore: $e');
      rethrow;
    }
  }

  // Fungsi untuk mengambil nama dari email (sebelum @)
  static String _extractNameFromEmail(String email) {
    try {
      final parts = email.split('@');
      if (parts.isNotEmpty) {
        String name = parts[0];
        // Hapus angka dan karakter khusus, ganti dengan spasi
        name = name.replaceAll(RegExp(r'[0-9._-]'), ' ');
        // Hapus spasi berlebih dan kapitalisasi huruf pertama
        name = name.trim().split(' ').map((word) => 
          word.isNotEmpty ? word[0].toUpperCase() + word.substring(1).toLowerCase() : ''
        ).join(' ');
        return name.isNotEmpty ? name : 'User';
      }
      return 'User';
    } catch (e) {
      return 'User';
    }
  }

  // Ambil data user berdasarkan UID
  static Future<Map<String, dynamic>?> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        final data = doc.data()!;
        data['id'] = doc.id;
        return data;
      }
      return null;
    } catch (e) {
      print('❌ Error mengambil data user dari Firestore: $e');
      return null;
    }
  }

  // Simpan data user dari Firebase Auth (untuk email/password dan phone)
  static Future<void> saveUserData({
    required String uid,
    required String email,
    String? displayName,
    String? phoneNumber,
    String provider = 'email',
  }) async {
    try {
      // Ambil nama dari email jika displayName kosong
      final emailName = _extractNameFromEmail(email);
      final finalDisplayName = displayName?.isNotEmpty == true ? displayName : emailName;

      final userData = {
        'uid': uid,
        'email': email,
        'displayName': finalDisplayName,
        'phoneNumber': phoneNumber,
        'provider': provider,
        'createdAt': FieldValue.serverTimestamp(),
      };

      // Simpan ke collection 'users' dengan document ID = uid
      await _firestore
          .collection('users')
          .doc(uid)
          .set(userData, SetOptions(merge: true));

      print('✅ Data user berhasil disimpan ke Firestore dengan UID: $uid');
    } catch (e) {
      print('❌ Error menyimpan data user ke Firestore: $e');
      rethrow;
    }
  }

  // ========== NEW METHODS FOR ASSESSMENT REPORTS ==========
  
  // Ambil semua assessment reports dengan struktur baru
  static Future<List<Map<String, dynamic>>> getAllAssessmentReports() async {
    try {
      final querySnapshot = await _firestore
          .collection('assessment_reports')
          .orderBy('lastUpdated', descending: true)
          .get();

      return querySnapshot.docs.map((doc) {
        final data = doc.data();
        data['documentId'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      print('❌ Error mengambil assessment reports dari Firebase: $e');
      return [];
    }
  }
  
  // Ambil assessment report berdasarkan sekolah, kelas, dan program keahlian
  static Future<Map<String, dynamic>?> getAssessmentReport({
    required String schoolName,
    required String classLevel,
    required String programKeahlian,
  }) async {
    try {
      final documentId = '${schoolName}_${classLevel}_${programKeahlian}'
          .replaceAll(' ', '_')
          .replaceAll(RegExp(r'[^\w\s-]'), '')
          .toLowerCase();
      
      final doc = await _firestore
          .collection('assessment_reports')
          .doc(documentId)
          .get();
      
      if (doc.exists) {
        final data = doc.data()!;
        data['documentId'] = doc.id;
        return data;
      }
      return null;
    } catch (e) {
      print('❌ Error mengambil assessment report: $e');
      return null;
    }
  }
  
  // Ambil semua assessments dari sebuah report
  static Future<List<Map<String, dynamic>>> getAssessmentsFromReport({
    required String schoolName,
    required String classLevel,
    required String programKeahlian,
  }) async {
    try {
      final report = await getAssessmentReport(
        schoolName: schoolName,
        classLevel: classLevel,
        programKeahlian: programKeahlian,
      );
      
      if (report != null && report['assessments'] != null) {
        final assessments = List<Map<String, dynamic>>.from(report['assessments']);
        // Sort by creation date (newest first)
        assessments.sort((a, b) {
          final aDate = DateTime.parse(a['createdAt'] ?? '1970-01-01');
          final bDate = DateTime.parse(b['createdAt'] ?? '1970-01-01');
          return bDate.compareTo(aDate);
        });
        return assessments;
      }
      return [];
    } catch (e) {
      print('❌ Error mengambil assessments dari report: $e');
      return [];
    }
  }
  
  // Hapus assessment tertentu dari report
  static Future<void> deleteAssessmentFromReport({
    required String schoolName,
    required String classLevel,
    required String programKeahlian,
    required String assessmentId,
  }) async {
    try {
      final documentId = '${schoolName}_${classLevel}_${programKeahlian}'
          .replaceAll(' ', '_')
          .replaceAll(RegExp(r'[^\w\s-]'), '')
          .toLowerCase();
      
      final docRef = _firestore
          .collection('assessment_reports')
          .doc(documentId);
      
      // Ambil dokumen saat ini
      final doc = await docRef.get();
      if (!doc.exists) {
        throw Exception('Document tidak ditemukan');
      }
      
      final data = doc.data()!;
      final assessments = List<Map<String, dynamic>>.from(data['assessments'] ?? []);
      
      // Hapus assessment dengan ID yang sesuai
      assessments.removeWhere((assessment) => assessment['assessmentId'] == assessmentId);
      
      if (assessments.isEmpty) {
        // Jika tidak ada assessment lagi, hapus seluruh dokumen
        await docRef.delete();
        print('✅ Dokumen dihapus karena tidak ada assessment tersisa');
      } else {
        // Update dokumen dengan assessment yang tersisa
        await docRef.update({
          'assessments': assessments,
          'totalAssessments': assessments.length,
          'lastUpdated': FieldValue.serverTimestamp(),
        });
        print('✅ Assessment berhasil dihapus dari report');
      }
    } catch (e) {
      print('❌ Error menghapus assessment dari report: $e');
      rethrow;
    }
  }

  // ========== NEW METHODS FOR STUDENT DATA VALIDATION ==========
  
  // Cek apakah kombinasi sekolah, kelas, program keahlian sudah ada
  static Future<bool> checkExistingCombination({
    required String schoolName,
    required String classLevel,
    required String programKeahlian,
    String? mitraIndustri,
  }) async {
    try {
      var query = _firestore
          .collection('assessment_reports')
          .where('schoolName', isEqualTo: schoolName)
          .where('classLevel', isEqualTo: classLevel)
          .where('programKeahlian', isEqualTo: programKeahlian);
      
      // Tambahkan filter mitra industri jika ada
      if (mitraIndustri != null && mitraIndustri.isNotEmpty) {
        query = query.where('mitraIndustri', isEqualTo: mitraIndustri);
      }
      
      final querySnapshot = await query.limit(1).get();
      
      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print('❌ Error checking existing combination: $e');
      return false;
    }
  }
  
  // Ambil data siswa dan rata-rata dari kombinasi yang sudah ada
  static Future<Map<String, dynamic>?> getExistingStudentData({
    required String schoolName,
    required String classLevel,
    required String programKeahlian,
    String? mitraIndustri,
  }) async {
    try {
      var query = _firestore
          .collection('assessment_reports')
          .where('schoolName', isEqualTo: schoolName)
          .where('classLevel', isEqualTo: classLevel)
          .where('programKeahlian', isEqualTo: programKeahlian);
      
      // Tambahkan filter mitra industri jika ada
      if (mitraIndustri != null && mitraIndustri.isNotEmpty) {
        query = query.where('mitraIndustri', isEqualTo: mitraIndustri);
      }
      
      final querySnapshot = await query
          .orderBy('createdAt', descending: true)
          .get();
      
      if (querySnapshot.docs.isEmpty) {
        return null;
      }
      
      // Kumpulkan semua data siswa dari semua assessment
      final allStudents = <String>{};
      final studentScoreHistory = <String, List<Map<String, double>>>{};
      final allAssessments = <Map<String, dynamic>>[];
      
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        allAssessments.add(data);
        
        // Ambil data answers untuk mendapatkan nama siswa
        if (data['answers'] != null) {
          final answers = Map<String, dynamic>.from(data['answers']);
          allStudents.addAll(answers.keys);
        }
        
        // Ambil student scores untuk perhitungan rata-rata
        if (data['studentScores'] != null) {
          final scores = Map<String, dynamic>.from(data['studentScores']);
          scores.forEach((studentName, studentScores) {
            if (!studentScoreHistory.containsKey(studentName)) {
              studentScoreHistory[studentName] = [];
            }
            studentScoreHistory[studentName]!.add(
              Map<String, double>.from(studentScores)
            );
          });
        }
      }
      
      // Hitung rata-rata per siswa dan per aspek
      final studentAverages = <String, Map<String, double>>{};
      final aspectAverages = <String, double>{};
      final aspectCounts = <String, int>{};
      
      studentScoreHistory.forEach((studentName, scoresList) {
        final studentAvg = <String, double>{};
        final studentAspectCounts = <String, int>{};
        
        // Hitung rata-rata per aspek untuk siswa ini
        for (var scores in scoresList) {
          scores.forEach((aspect, score) {
            studentAvg[aspect] = (studentAvg[aspect] ?? 0) + score;
            studentAspectCounts[aspect] = (studentAspectCounts[aspect] ?? 0) + 1;
            
            // Untuk rata-rata keseluruhan
            aspectAverages[aspect] = (aspectAverages[aspect] ?? 0) + score;
            aspectCounts[aspect] = (aspectCounts[aspect] ?? 0) + 1;
          });
        }
        
        // Finalisasi rata-rata siswa
        studentAspectCounts.forEach((aspect, count) {
          studentAvg[aspect] = studentAvg[aspect]! / count;
        });
        
        studentAverages[studentName] = studentAvg;
      });
      
      // Finalisasi rata-rata keseluruhan
      aspectCounts.forEach((aspect, count) {
        aspectAverages[aspect] = aspectAverages[aspect]! / count;
      });
      
      return {
        'students': allStudents.toList()..sort(),
        'studentAverages': studentAverages,
        'aspectAverages': aspectAverages,
        'totalAssessments': querySnapshot.docs.length,
        'latestAssessment': allAssessments.first,
        'allAssessments': allAssessments,
      };
    } catch (e) {
      print('❌ Error getting existing student data: $e');
      return null;
    }
  }
  
  // Ambil daftar sekolah yang sudah ada
  static Future<List<String>> getExistingSchools() async {
    try {
      final querySnapshot = await _firestore
          .collection('assessment_reports')
          .get();
      
      final schools = <String>{};
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        if (data['schoolName'] != null) {
          schools.add(data['schoolName']);
        }
      }
      
      return schools.toList()..sort();
    } catch (e) {
      print('❌ Error getting existing schools: $e');
      return [];
    }
  }
  
  // Ambil daftar kelas untuk sekolah tertentu
  static Future<List<String>> getExistingClassLevels(String schoolName) async {
    try {
      final querySnapshot = await _firestore
          .collection('assessment_reports')
          .where('schoolName', isEqualTo: schoolName)
          .get();
      
      final classLevels = <String>{};
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        if (data['classLevel'] != null) {
          classLevels.add(data['classLevel']);
        }
      }
      
      return classLevels.toList()..sort();
    } catch (e) {
      print('❌ Error getting existing class levels: $e');
      return [];
    }
  }
  
  // Ambil daftar program keahlian untuk sekolah dan kelas tertentu
  static Future<List<String>> getExistingPrograms(String schoolName, String classLevel) async {
    try {
      final querySnapshot = await _firestore
          .collection('assessment_reports')
          .where('schoolName', isEqualTo: schoolName)
          .where('classLevel', isEqualTo: classLevel)
          .get();
      
      final programs = <String>{};
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        if (data['programKeahlian'] != null) {
          programs.add(data['programKeahlian']);
        }
      }
      
      return programs.toList()..sort();
    } catch (e) {
      print('❌ Error getting existing programs: $e');
      return [];
    }
  }
  
  // Ambil daftar mitra industri yang sudah ada
  static Future<List<String>> getExistingMitraIndustri() async {
    try {
      final querySnapshot = await _firestore
          .collection('assessment_reports')
          .get();
      
      final mitraList = <String>{};
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        if (data['mitraIndustri'] != null && data['mitraIndustri'].toString().isNotEmpty) {
          mitraList.add(data['mitraIndustri']);
        }
      }
      
      return mitraList.toList()..sort();
    } catch (e) {
      print('❌ Error getting existing mitra industri: $e');
      return [];
    }
  }
  
  // Ambil daftar mitra industri untuk sekolah tertentu
  static Future<List<String>> getExistingMitraForSchool(String schoolName) async {
    try {
      final querySnapshot = await _firestore
          .collection('assessment_reports')
          .where('schoolName', isEqualTo: schoolName)
          .get();
      
      final mitraList = <String>{};
      for (var doc in querySnapshot.docs) {
        final data = doc.data();
        if (data['mitraIndustri'] != null && data['mitraIndustri'].toString().isNotEmpty) {
          mitraList.add(data['mitraIndustri']);
        }
      }
      
      return mitraList.toList()..sort();
    } catch (e) {
      print('❌ Error getting existing mitra for school: $e');
      return [];
    }
  }

  // Hitung summary statistik
  static Map<String, dynamic> _calculateSummary(Map<String, Map<String, double>> studentScores) {
    final allScores = <double>[];
    final skillAverages = <String, double>{};

    // Kumpulkan semua skor
    studentScores.forEach((student, scores) {
      scores.forEach((skill, score) {
        allScores.add(score);
        skillAverages[skill] = (skillAverages[skill] ?? 0) + score;
      });
    });

    // Hitung rata-rata per skill
    final studentCount = studentScores.length;
    skillAverages.forEach((skill, total) {
      skillAverages[skill] = total / studentCount;
    });

    // Hitung statistik umum
    final averageScore = allScores.isNotEmpty 
        ? allScores.reduce((a, b) => a + b) / allScores.length 
        : 0.0;

    return {
      'totalStudents': studentCount,
      'averageScore': averageScore,
      'skillAverages': skillAverages,
      'totalAssessments': allScores.length,
    };
  }
}
