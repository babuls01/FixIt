import 'package:flutter/material.dart';
import '../main.dart';
import '../models/booking_draft.dart';
import '../theme/app_theme.dart';
import '../widgets/step_header.dart';
import 'booking_success_screen.dart';

class ScheduleScreen extends StatefulWidget {
  final BookingDraft draft;
  const ScheduleScreen({super.key, required this.draft});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  final _addressController = TextEditingController();
  final List<String> _timeSlots = [
    '09.00 – 11.00',
    '13.00 – 15.00',
    '15.00 – 17.00',
  ];

  late DateTime _selectedDate;
  late String _selectedSlot;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.draft.scheduledDate;
    _selectedSlot = widget.draft.timeSlot;
    _addressController.text = widget.draft.serviceAddress;
    _loadDefaultAddress();
  }

  Future<void> _loadDefaultAddress() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;
    final profile = await supabase
        .from('profiles')
        .select('default_address')
        .eq('id', userId)
        .maybeSingle();
    if (mounted &&
        _addressController.text.isEmpty &&
        profile != null &&
        (profile['default_address'] ?? '').toString().isNotEmpty) {
      _addressController.text = profile['default_address'];
    }
  }

  Future<void> _submitBooking() async {
    final address = _addressController.text.trim();
    if (address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alamat servis wajib diisi.')),
      );
      return;
    }

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return;

    setState(() => _isSubmitting = true);
    try {
      String? photoUrl;
      if (widget.draft.damagePhoto != null) {
        final bytes = await widget.draft.damagePhoto!.readAsBytes();
        final ext = widget.draft.damagePhoto!.name.split('.').last;
        final path = '$userId/${DateTime.now().millisecondsSinceEpoch}.$ext';
        await supabase.storage.from('damage-photos').uploadBinary(path, bytes);
        photoUrl = supabase.storage.from('damage-photos').getPublicUrl(path);
      }

      // Simpan alamat default user
      await supabase
          .from('profiles')
          .update({'default_address': address})
          .eq('id', userId);

      final dateStr =
          '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}';

      final inserted = await supabase
          .from('bookings')
          .insert({
            'user_id': userId,
            'category_id': widget.draft.category!['id'],
            'technician_id': widget.draft.technician!['id'],
            'issue_type': widget.draft.issueType ?? 'Kerusakan umum',
            'issue_notes': widget.draft.issueNotes,
            'photo_url': photoUrl,
            'scheduled_date': dateStr,
            'time_slot': _selectedSlot,
            'service_address': address,
          })
          .select()
          .single();

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => BookingSuccessScreen(
            bookingId: inserted['id'],
            orderCode: inserted['order_code'] ?? '-',
            deviceName: widget.draft.category!['name'] ?? '-',
            technicianName: widget.draft.technician!['name'] ?? '-',
            scheduledDate: _selectedDate,
            timeSlot: _selectedSlot,
          ),
        ),
        (route) => route.isFirst,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim pesanan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StepHeader(
                        label: 'LANGKAH 4 DARI 5',
                        title: 'Atur jadwal servis',
                      ),
                      const SizedBox(height: 18),
                      const Text('Pilih tanggal', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: CalendarDatePicker(
                          initialDate: selectedDay.isBefore(today) ? today : selectedDay,
                          firstDate: today,
                          lastDate: today.add(const Duration(days: 60)),
                          onDateChanged: (date) => setState(() => _selectedDate = date),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Pilih waktu kedatangan',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      ..._timeSlots.map((slot) {
                        final selected = _selectedSlot == slot;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            onTap: () => setState(() => _selectedSlot = slot),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: selected ? AppColors.primaryLight : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected ? AppColors.primary : AppColors.border,
                                ),
                              ),
                              child: Text(
                                slot,
                                style: TextStyle(
                                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                                  color: selected ? AppColors.primary : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 12),
                      const Text('Alamat servis', style: TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _addressController,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: Rumah - Jl. Melati No. 12',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _isSubmitting ? null : _submitBooking,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text('Kirim pesanan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
