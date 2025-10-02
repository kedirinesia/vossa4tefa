import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:url_launcher/url_launcher.dart';
import 'firebase_options.dart';
import 'pages/auth_wrapper.dart';
import 'pages/cover_page.dart';
import 'pages/login_page.dart';
import 'pages/signup_page.dart';
import 'pages/otp_verification_page.dart';
import 'pages/observer_form_page.dart';
import 'pages/Instrument_selection_page.dart';
import 'pages/student_form_page.dart';
import 'pages/assessment_page.dart';
import 'pages/result_page.dart';
import 'pages/student_detail_page.dart';
import 'pages/assessment_history_page.dart';
import 'services/version_service.dart';
 
import 'models/observer_data.dart';
import 'models/student.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SoftSkillsApp());
}

class SoftSkillsApp extends StatelessWidget {
  const SoftSkillsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aplikasi Penilaian Soft Skills TeFa',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const VersionValidationWrapper(),
      routes: {
        '/login': (context) => const LoginPage(),
        '/signup': (context) => const SignupPage(),
        '/observerForm': (context) => const ObserverFormPage(),
      },
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/otp-verification':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (context) => OtpVerificationPage(
                verificationId: args['verificationId'] as String,
                phoneNumber: args['phoneNumber'] as String,
              ),
            );
          case '/instrumentSelection':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (context) => InstrumentSelectionPage(
                observerData: args['observerData'] as ObserverData,
              ),
            );
          case '/studentForm':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (context) => StudentFormPage(
                observerData: args['observerData'] as ObserverData,
                instrumentType: args['instrumentType'] as String,
              ),
            );
          case '/assessment':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (context) => AssessmentPage(
                students: args['students'] as List<String>,
                instrumentType: args['instrumentType'] as String,
                classLevel: args['classLevel'] as String,
                programKeahlian: args['programKeahlian'] as String,
                observerData: args['observerData'] as ObserverData,
              ),
            );
          case '/result':
            final args = settings.arguments as Map<String, dynamic>;
            final studentNames = args['students'] as List<String>;
            final students = studentNames.map((name) => Student(name: name)).toList();
            return MaterialPageRoute(
              builder: (context) => ResultPage(
                students: students,
                observerData: args['observerData'] as ObserverData?,
                studentScores: args['studentScores'] as Map<String, Map<String, double>>,
                answers: args['answers'] as Map<String, Map<String, String>>,
                classLevel: args['classLevel'] as String?,
                programKeahlian: args['programKeahlian'] as String?,
              ),
            );
          case '/student-detail':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (context) => StudentDetailPage(
                studentName: args['studentName'] as String,
                studentScores: args['studentScores'] as Map<String, double>,
              ),
            );
          case '/assessment-history':
            final args = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (context) => AssessmentHistoryPage(
                schoolName: args['schoolName'] as String,
                classLevel: args['classLevel'] as String,
                programKeahlian: args['programKeahlian'] as String,
              ),
            );
          default:
            return MaterialPageRoute(
              builder: (context) => const CoverPage(),
            );
        }
      },
    );
  }
}

// Widget wrapper untuk validasi versi
class VersionValidationWrapper extends StatefulWidget {
  const VersionValidationWrapper({super.key});

  @override
  State<VersionValidationWrapper> createState() => _VersionValidationWrapperState();
}

class _VersionValidationWrapperState extends State<VersionValidationWrapper> {
  bool _isValidating = true;
  bool _isVersionValid = false;
  String _errorMessage = '';
  String? _downloadUrl;

  @override
  void initState() {
    super.initState();
    _validateVersion();
  }

  Future<void> _validateVersion() async {
    try {
      // Ambil data versi dan URL sekaligus untuk efisiensi
      final versionData = await VersionService.getVersionDataFromFirestore();
      final isValid = await VersionService.validateVersion();
      
      final downloadUrl = versionData['download_url'];
      
      setState(() {
        _isValidating = false;
        _isVersionValid = isValid;
        _downloadUrl = downloadUrl;
        if (!isValid) {
          _errorMessage = 'Versi aplikasi Anda terlalu lama. Silakan update aplikasi ke versi terbaru.';
        }
      });
    } catch (e) {
      print('❌ DEBUG - Error in validation: $e');
      setState(() {
        _isValidating = false;
        _isVersionValid = false;
        _errorMessage = 'Terjadi kesalahan saat memvalidasi versi: $e';
      });
    }
  }

  Future<void> _launchDownloadUrl() async {
    if (_downloadUrl != null && _downloadUrl!.isNotEmpty) {
      try {
        final Uri url = Uri.parse(_downloadUrl!);
        print('🔗 Mencoba membuka URL: $_downloadUrl');
        
        // Khusus untuk MediaFire, coba buka dengan browser
        if (_downloadUrl!.contains('mediafire.com')) {
          print('🔗 Detected MediaFire URL, using browser mode');
        }
        
        // Coba berbagai mode launch
        bool launched = false;
        
        // Mode 1: External Application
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
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Tidak dapat membuka link: $_downloadUrl\nSilakan salin link dan buka di browser'),
                backgroundColor: Colors.orange,
                duration: const Duration(seconds: 5),
                action: SnackBarAction(
                  label: 'Salin Link',
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: _downloadUrl!));
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Link disalin ke clipboard'),
                          backgroundColor: Colors.green,
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                ),
              ),
            );
          }
        } else {
          print('✅ URL berhasil dibuka');
        }
        
      } catch (e) {
        print('❌ Error parsing URL: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('URL tidak valid: $_downloadUrl'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Link download tidak tersedia'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isValidating) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text(
                'Memvalidasi versi aplikasi...',
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isVersionValid) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 64,
                  color: Colors.red,
                ),
                const SizedBox(height: 24),
                const Text(
                  'Versi Aplikasi Tidak Didukung',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  _errorMessage,
                  style: const TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                // Tombol Download (jika URL tersedia dari Firebase)
                if (_downloadUrl != null && _downloadUrl!.isNotEmpty)
                  ElevatedButton.icon(
                    onPressed: _launchDownloadUrl,
                    icon: const Icon(Icons.download),
                    label: const Text('Download Versi Terbaru'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                  ),
                if (_downloadUrl != null && _downloadUrl!.isNotEmpty)
                  const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _isValidating = true;
                    });
                    _validateVersion();
                  },
                  child: const Text('Coba Lagi'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    // Keluar dari aplikasi
                    SystemNavigator.pop();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey,
                  ),
                  child: const Text('Keluar'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Jika versi valid, tampilkan aplikasi normal
    return const AuthWrapper();
  }
}
