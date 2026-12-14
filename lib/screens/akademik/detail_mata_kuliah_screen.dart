import 'dart:async';
import 'package:flutter/material.dart';
import '../../app_colors.dart';
import '../../models/grade_model.dart';
import '../../services/grade_service.dart';
import '../../services/realtime_service.dart';
import 'detail_penilaian_screen.dart';
import 'nilai_akademik_screen.dart';

class DetailMataKuliahScreen extends StatefulWidget {
  final MataKuliah mk;
  const DetailMataKuliahScreen({super.key, required this.mk});

  @override
  State<DetailMataKuliahScreen> createState() => _DetailMataKuliahScreenState();
}

class _DetailMataKuliahScreenState extends State<DetailMataKuliahScreen> {
  late MataKuliah _mk;
  StreamSubscription<RealtimeEvent>? _realtimeSub;

  @override
  void initState() {
    super.initState();
    _mk = widget.mk;
    _realtimeSub = RealtimeService.events.listen((event) {
      if (event.event == 'grades_updated' ||
          event.event == 'grade_review_updated') {
        _refreshCourse();
      }
    });
  }

  @override
  void dispose() {
    _realtimeSub?.cancel();
    super.dispose();
  }

  Future<void> _refreshCourse() async {
    if (_mk.classId <= 0) return;
    try {
      final grades = await GradeService.getGrades();
      final matched = grades.cast<GradeCourseModel?>().firstWhere(
            (c) => c?.classId == _mk.classId,
            orElse: () => null,
          );
      if (matched != null && mounted) {
        setState(() {
          _mk = MataKuliah.fromGradeCourse(matched);
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new,
                        size: 18, color: AppColors.ink),
                  ),
                  Expanded(
                    child: Text(_mk.namaPendek,
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _hero(),
              const SizedBox(height: 24),
              const Text('Penilaian',
                  style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink)),
              const SizedBox(height: 12),
              _penilaianList(context),
              if (_mk.aiFeedback != null && _mk.aiFeedback!.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Text(
                  'Evaluasi AI (OBE)',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                _aiFeedbackCard(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _hero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Nilai saat ini',
              style: TextStyle(color: Color(0xFFC7D2FE), fontSize: 12)),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text('${_mk.persen}%',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 40,
                      fontWeight: FontWeight.w700)),
              const SizedBox(width: 6),
              Text(_mk.huruf,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (_mk.persen / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: const Color(0x40FFFFFF),
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _penilaianList(BuildContext context) {
    final tugasScore = _mk.tugas != null ? '${_mk.tugas!.toStringAsFixed(0)} / 100' : 'Belum dinilai';
    final utsScore = _mk.uts != null ? '${_mk.uts!.toStringAsFixed(0)} / 100' : 'Belum dinilai';
    final uasScore = _mk.uas != null ? '${_mk.uas!.toStringAsFixed(0)} / 100' : 'Belum dinilai';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          _PenilaianRow(
            'Tugas Terstruktur',
            'Tugas · $tugasScore (Bobot ${_mk.weightTugas}%)',
            onTap: () => _openDetailPenilaian(
              context,
              'Tugas Terstruktur',
              _mk.tugas,
              _mk.tugasItems,
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          _PenilaianRow(
            'Ujian Tengah Semester (UTS)',
            'Ujian · $utsScore (Bobot ${_mk.weightUts}%)',
            onTap: () => _openDetailPenilaian(
              context,
              'UTS',
              _mk.uts,
              _mk.utsItems,
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          _PenilaianRow(
            'Ujian Akhir Semester (UAS)',
            'Ujian · $uasScore (Bobot ${_mk.weightUas}%)',
            onTap: () => _openDetailPenilaian(
              context,
              'UAS',
              _mk.uas,
              _mk.uasItems,
            ),
          ),
        ],
      ),
    );
  }

  void _openDetailPenilaian(
    BuildContext context,
    String component,
    double? score,
    List<QuestionGradeItem> items,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailPenilaianScreen(
          classId: _mk.classId,
          judul: '$component · ${_mk.namaPendek}',
          nilaiAwal: score,
          komentarAwal: _mk.aiFeedback,
          questionItems: items,
        ),
      ),
    );
  }

  Widget _aiFeedbackCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome_rounded,
                  size: 18, color: Color(0xFF16A34A)),
              SizedBox(width: 8),
              Text(
                'Capaian Pembelajaran (OBE)',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF16A34A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _mk.aiFeedback!,
            style: const TextStyle(
              fontSize: 13,
              height: 1.5,
              color: Color(0xFF166534),
            ),
          ),
        ],
      ),
    );
  }
}

class _PenilaianRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _PenilaianRow(
    this.title,
    this.subtitle, {
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.ink, size: 22),
          ],
        ),
      ),
    );
  }
}
