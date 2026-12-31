import 'package:flutter/material.dart';
import '../main.dart';
import '../models/booking_draft.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/step_header.dart';
import 'schedule_screen.dart';

class SelectTechnicianScreen extends StatefulWidget {
  final BookingDraft draft;
  const SelectTechnicianScreen({super.key, required this.draft});

  @override
  State<SelectTechnicianScreen> createState() => _SelectTechnicianScreenState();
}

class _SelectTechnicianScreenState extends State<SelectTechnicianScreen> {
  List<Map<String, dynamic>> _technicians = [];
  Map<String, dynamic>? _selected;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchTechnicians();
  }

  Future<void> _fetchTechnicians() async {
    try {
      final res = await supabase
          .from('technicians')
          .select()
          .eq('is_active', true)
          .order('rating', ascending: false);
      if (!mounted) return;
      final list = List<Map<String, dynamic>>.from(res);
      setState(() {
        _technicians = list;
        _selected = widget.draft.technician ?? (list.isNotEmpty ? list.first : null);
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StepHeader(
                label: 'LANGKAH 3 DARI 5',
                title: 'Pilih teknisi',
                subtitle: 'Bandingkan rating dan biaya kunjungan.',
              ),
              const SizedBox(height: 20),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.separated(
                        itemCount: _technicians.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final tech = _technicians[index];
                          final isSelected = _selected?['id'] == tech['id'];
                          return InkWell(
                            onTap: () => setState(() => _selected = tech),
                            borderRadius: BorderRadius.circular(14),
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.primaryLight : Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: isSelected ? AppColors.primary : AppColors.border,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor: isSelected ? Colors.white : AppColors.primaryLight,
                                    child: Text(
                                      tech['initials'] ?? 'TX',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tech['name'] ?? '',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '★ ${tech['rating']} • ${tech['completed_jobs']}+ servis',
                                          style: const TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Mulai ${formatRupiah(tech['base_visit_fee'] ?? 0)}',
                                          style: const TextStyle(
                                            color: AppColors.textSecondary,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isSelected)
                                    const Icon(Icons.check_circle, color: AppColors.primary),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _selected == null
                    ? null
                    : () {
                        widget.draft.technician = _selected;
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => ScheduleScreen(draft: widget.draft)),
                        );
                      },
                child: const Text('Pilih jadwal'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
