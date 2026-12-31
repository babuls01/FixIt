import 'package:flutter/material.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/step_header.dart';
import 'payment_screen.dart';

class InspectionResultScreen extends StatefulWidget {
  final String bookingId;
  const InspectionResultScreen({super.key, required this.bookingId});

  @override
  State<InspectionResultScreen> createState() => _InspectionResultScreenState();
}

class _InspectionResultScreenState extends State<InspectionResultScreen> {
  Map<String, dynamic>? _booking;
  bool _isLoading = true;
  bool _isApproving = false;

  @override
  void initState() {
    super.initState();
    _loadBooking();
  }

  Future<void> _loadBooking() async {
    try {
      final data = await supabase
          .from('bookings')
          .select('*, technicians(id, name)')
          .eq('id', widget.bookingId)
          .single();
      if (!mounted) return;
      setState(() {
        _booking = data;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _approveEstimate() async {
    setState(() => _isApproving = true);
    try {
      final int serviceFee = ((_booking?['service_fee'] as num?)?.toInt() ?? 0) > 0 ? (_booking!['service_fee'] as num).toInt() : 100000;
      final int materialFee = ((_booking?['material_fee'] as num?)?.toInt() ?? 0) > 0 ? (_booking!['material_fee'] as num).toInt() : 150000;
      final findings = (_booking?['inspection_findings'] ?? '').toString().isNotEmpty
          ? _booking!['inspection_findings']
          : 'Filter AC kotor dan freon perlu diperiksa.';

      await supabase.from('bookings').update({
        'inspection_findings': findings,
        'service_fee': serviceFee,
        'material_fee': materialFee,
        'estimate_approved': true,
        'status': 'completed',
      }).eq('id', widget.bookingId);

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => PaymentScreen(
            bookingId: widget.bookingId,
            totalAmount: serviceFee + materialFee,
            paymentMethod: _booking?['payment_method'] ?? 'Tunai setelah servis',
            technicianId: _booking?['technician_id'] ?? '',
            technicianName: _booking?['technicians']?['name'] ?? 'Teknisi',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal menyetujui estimasi: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isApproving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final int serviceFee = ((_booking?['service_fee'] as num?)?.toInt() ?? 0) > 0 ? (_booking!['service_fee'] as num).toInt() : 100000;
    final int materialFee = ((_booking?['material_fee'] as num?)?.toInt() ?? 0) > 0 ? (_booking!['material_fee'] as num).toInt() : 150000;
    final total = serviceFee + materialFee;
    final findings = (_booking?['inspection_findings'] ?? '').toString().isNotEmpty
        ? _booking!['inspection_findings']
        : 'Filter AC kotor dan freon perlu diperiksa.';

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StepHeader(
                      label: 'TINDAKAN DIBUTUHKAN',
                      title: 'Hasil pemeriksaan',
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pemeriksaan selesai',
                            style: TextStyle(
                              color: AppColors.success,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Teknisi mengirimkan estimasi biaya.',
                            style: TextStyle(fontSize: 13, color: AppColors.textPrimary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Temuan teknisi',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(findings, style: const TextStyle(fontSize: 14)),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Rincian estimasi',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        children: [
                          _feeRow('Jasa pemeriksaan & servis', formatRupiah(serviceFee)),
                          const SizedBox(height: 10),
                          _feeRow('Material / komponen', formatRupiah(materialFee)),
                          const Divider(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total estimasi',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              Text(
                                formatRupiah(total),
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: _isApproving ? null : _approveEstimate,
                      child: _isApproving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Setujui estimasi'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Menghubungi ${_booking?['technicians']?['name'] ?? 'teknisi'}...',
                            ),
                          ),
                        );
                      },
                      child: const Text('Tanyakan teknisi'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _feeRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    );
  }
}
