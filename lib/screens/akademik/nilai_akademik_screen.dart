import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import '../../models/grade_model.dart';
import '../../services/grade_service.dart';
import '../../services/realtime_service.dart';
import 'detail_mata_kuliah_screen.dart';

class NilaiScreen extends StatefulWidget {
  // Dipanggil saat "Kembali ke dashboard" ditekan (diatur oleh MainShell)
  final VoidCallback? onKembaliKeDashboard;

  const NilaiScreen({super.key, this.onKembaliKeDashboard});

  @override
  State<NilaiScreen> createState() => _NilaiScreenState();
}

class _NilaiScreenState extends State<NilaiScreen> {
  static const _primary = Color(0xFF4F46E5);
  static const _dark = Color(0xFF0F172A);
  static const _grey = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);

  Map<String, List<MataKuliah>> _dataNilai = {
    'Semester Ganjil 2024/2025': [],
    'Semester Genap 2024/2025': [],
  };

  String _selectedSemester = 'Semester Ganjil 2024/2025';
  bool _isLoading = true;
  bool _koneksiTerputus = false;
  StreamSubscription<RealtimeEvent>? _realtimeSub;

  @override
  void initState() {
    super.initState();
    _loadGrades();
    _realtimeSub = RealtimeService.events.listen((event) {
      if (event.event == 'grades_updated' || event.event == 'grade_review_updated') {
        _loadGrades();
      }
    });
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    super.dispose();
  }

  String _formatSemesterLabel(String academicYear) {
    final trimmed = academicYear.trim();
    final match = RegExp(r'^(\d{4}/\d{4})\s+(Ganjil|Genap)$', caseSensitive: false)
        .firstMatch(trimmed);
    if (match != null) {
      final year = match.group(1)!;
      final termRaw = match.group(2)!.toLowerCase();
      final term = termRaw == 'ganjil' ? 'Ganjil' : 'Genap';
      return 'Semester $term $year';
    }
    if (trimmed.toLowerCase().startsWith('semester ')) {
      return trimmed;
    }
    return 'Semester $trimmed';
  }

  Future<void> _loadGrades() async {
    try {
      final grades = await GradeService.getGrades();
      if (!mounted) return;

      final Map<String, List<MataKuliah>> grouped = {};

      for (final g in grades) {
        final semLabel = _formatSemesterLabel(g.academicYear);
        grouped.putIfAbsent(semLabel, () => []);
        grouped[semLabel]!.add(MataKuliah.fromGradeCourse(g));
      }

      // Pastikan semester aktif teratas
      if (!grouped.containsKey('Semester Ganjil 2024/2025') &&
          grouped.isNotEmpty) {
        _selectedSemester = grouped.keys.first;
      } else if (grouped.containsKey('Semester Ganjil 2024/2025')) {
        _selectedSemester = 'Semester Ganjil 2024/2025';
      }

      // Sediakan opsi semester genap kosong untuk tampilan empty state
      grouped.putIfAbsent('Semester Genap 2024/2025', () => []);

      setState(() {
        _dataNilai = grouped;
        _isLoading = false;
        _koneksiTerputus = false;
      });
    } on SocketException catch (_) {
      if (mounted) {
        setState(() {
          _koneksiTerputus = true;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _cobaLagi() async {
    setState(() => _isLoading = true);
    await _loadGrades();
  }

  List<MataKuliah> get _courses => _dataNilai[_selectedSemester] ?? const [];

  int get _totalSks => _courses.fold(0, (sum, c) => sum + c.sks);

  // Pilih semester lewat bottom sheet
  void _pilihSemester() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              for (final semester in _dataNilai.keys)
                ListTile(
                  title: Text(
                    semester,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: semester == _selectedSemester ? _primary : _dark,
                    ),
                  ),
                  trailing: semester == _selectedSemester
                      ? const Icon(Icons.check, color: _primary)
                      : null,
                  onTap: () {
                    setState(() => _selectedSemester = semester);
                    Navigator.pop(context);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final courses = _courses;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nilai akademik',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: _dark,
                ),
              ),

              const SizedBox(height: 16),

              // Pilihan semester (disembunyikan saat koneksi terputus)
              if (!_koneksiTerputus && !_isLoading)
                InkWell(
                  onTap: _pilihSemester,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _selectedSemester,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: _dark,
                            ),
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down, color: _grey),
                      ],
                    ),
                  ),
                ),

              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: _primary),
                      )
                    : _koneksiTerputus
                        ? _KoneksiTerputus(
                            onCobaLagi: _cobaLagi,
                            onBack: () =>
                                widget.onKembaliKeDashboard?.call(),
                          )
                        : courses.isEmpty
                            ? _NilaiKosong(
                                onAktifkan: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content:
                                          Text('Notifikasi nilai diaktifkan'),
                                    ),
                                  );
                                },
                                onLihatSemesterLain: _pilihSemester,
                              )
                            : RefreshIndicator(
                                onRefresh: _loadGrades,
                                color: _primary,
                                child: _buildDaftarNilai(courses),
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDaftarNilai(List<MataKuliah> courses) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 24, bottom: 16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${courses.length} mata kuliah',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _dark,
              ),
            ),
            Text(
              '$_totalSks SKS',
              style: const TextStyle(fontSize: 13, color: _grey),
            ),
          ],
        ),
        const SizedBox(height: 12),
        for (final course in courses) _CourseCard(course: course),
      ],
    );
  }
}

class MataKuliah {
  final int classId;
  final String nama;
  final String namaPendek;
  final int sks;
  final int persen;
  final String huruf;
  final double? tugas;
  final double? uts;
  final double? uas;
  final String? lecturerName;
  final String? schedule;
  final String? room;
  final String? semester;
  final String? academicYear;
  final String? aiFeedback;
  final int weightTugas;
  final int weightUts;
  final int weightUas;
  final List<QuestionGradeItem> tugasItems;
  final List<QuestionGradeItem> utsItems;
  final List<QuestionGradeItem> uasItems;

  const MataKuliah(
    this.nama,
    this.namaPendek,
    this.sks,
    this.persen,
    this.huruf, {
    this.classId = 0,
    this.tugas,
    this.uts,
    this.uas,
    this.lecturerName,
    this.schedule,
    this.room,
    this.semester,
    this.academicYear,
    this.aiFeedback,
    this.weightTugas = 25,
    this.weightUts = 35,
    this.weightUas = 40,
    this.tugasItems = const [],
    this.utsItems = const [],
    this.uasItems = const [],
  });

  factory MataKuliah.fromGradeCourse(GradeCourseModel g) {
    return MataKuliah(
      g.title,
      g.shortName,
      g.sks,
      g.persen,
      g.letterGrade,
      classId: g.classId,
      tugas: g.tugas,
      uts: g.uts,
      uas: g.uas,
      lecturerName: g.lecturerName,
      schedule: g.schedule,
      room: g.room,
      semester: 'Semester ${g.semester}',
      academicYear: g.academicYear,
      aiFeedback: g.aiFeedback,
      weightTugas: g.weightTugas,
      weightUts: g.weightUts,
      weightUas: g.weightUas,
      tugasItems: g.tugasItems,
      utsItems: g.utsItems,
      uasItems: g.uasItems,
    );
  }
}

class _CourseCard extends StatelessWidget {
  final MataKuliah course;

  const _CourseCard({required this.course});

  // Warna chip nilai: [latar, teks]
  List<Color> get _gradeColors {
    switch (course.huruf) {
      case 'A':
        return const [Color(0xFFE8F8EF), Color(0xFF059669)];
      case 'A-':
        return const [Color(0xFFE6FAF5), Color(0xFF0D9488)];
      case 'B+':
        return const [Color(0xFFEEF2FF), Color(0xFF4F46E5)];
      case 'B':
        return const [Color(0xFFE8F4FD), Color(0xFF0369A1)];
      default:
        return const [Color(0xFFF1F5F9), Color(0xFF64748B)];
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = _gradeColors;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        child: InkWell(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => DetailMataKuliahScreen(mk: course),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Column(
              children: [
                Text(
                  course.nama,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                if (course.lecturerName != null &&
                    course.lecturerName!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 14,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          course.lecturerName!.trim(),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  '${course.sks} SKS · ${course.persen}%',
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors[0],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    course.huruf,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: colors[1],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// Tampilan "Nilai semester ini belum tersedia"
// ---------------------------------------------------------------
class _NilaiKosong extends StatelessWidget {
  final VoidCallback onAktifkan;
  final VoidCallback onLihatSemesterLain;

  const _NilaiKosong({
    required this.onAktifkan,
    required this.onLihatSemesterLain,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: const BoxDecoration(
                color: Color(0xFFEEF2FF),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.sticky_note_2_outlined,
                size: 48,
                color: Color(0xFF4F46E5),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Nilai semester ini belum tersedia',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Dosen belum mengunggah nilai untuk semester ini. '
                'Aktifkan notifikasi agar kamu tahu begitu nilai masuk.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: onAktifkan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Aktifkan notifikasi nilai',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: onLihatSemesterLain,
              child: const Text(
                'Lihat semester lain',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------
// Tampilan "Koneksi terputus"
// ---------------------------------------------------------------
class _KoneksiTerputus extends StatelessWidget {
  final VoidCallback onCobaLagi;
  final VoidCallback onBack;

  const _KoneksiTerputus({
    required this.onCobaLagi,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: const BoxDecoration(
                color: Color(0xFFFEF2F2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 48,
                color: Color(0xFFDC2626),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Koneksi terputus',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Periksa Wi-Fi atau data seluler kamu, lalu coba lagi. '
                'Data yang sudah tersimpan tetap aman.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: onCobaLagi,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Coba lagi',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: onBack,
              child: const Text(
                'Kembali ke dashboard',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}