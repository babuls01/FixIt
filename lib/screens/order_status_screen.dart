import 'package:flutter/material.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/step_header.dart';
import 'inspection_result_screen.dart';

class OrderStatusScreen extends StatefulWidget {
  final String bookingId;
  const OrderStatusScreen({super.key, required this.bookingId});

  @override
  State<OrderStatusScreen> createState() => _OrderStatusScreenState();
}

class _OrderStatusScreenState extends State<OrderStatusScreen> {
  Map<String, dynamic>? _booking;
  List<Map<String, dynamic>> _logs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    setState(() => _isLoading = true);
    try {
      final booking = await supabase
          .from('bookings')
          .select('*, technicians(name), device_categories(name)')
          .eq('id', widget.bookingId)
          .single();

      final logs = await supabase
          .from('booking_status_logs')
          .select()
          .eq('booking_id', widget.bookingId)
          .order('created_at', ascending: true);

      if (!mounted) return;
      setState(() {
        _booking = booking;
        _logs = List<Map<String, dynamic>>.from(logs);
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int _statusOrder(String status) {
    const order = {
      'confirmed': 1,
      'accepted': 2,
      'inspecting': 3,
      'awaiting_approval': 4,
      'repairing': 5,
      'completed': 6,
      'paid': 7,
    };
    return order[status] ?? 1;
  }

  String _bannerTitle(String status) {
    switch (status) {
      case 'confirmed':
      case 'accepted':
      case 'inspecting':
        return 'MENUNGGU PEMERIKSAAN';
      case 'awaiting_approval':
        return 'MENUNGGU PERSETUJUAN BIAYA';
      case 'repairing':
        return 'SEDANG DIPERBAIKI';
      case 'completed':
      case 'paid':
        return 'SERVIS SELESAI';
      default:
        return 'STATUS PESANAN';
    }
  }

  String _bannerSubtitle(String status) {
    switch (status) {
      case 'confirmed':
      case 'accepted':
      case 'inspecting':
        return 'Teknisi sedang menuju lokasi';
      case 'awaiting_approval':
        return 'Silakan tinjau estimasi biaya dari teknisi';
      case 'repairing':
        return 'Perangkat sedang dalam proses perbaikan';
      default:
        return 'Perbaikan perangkat telah selesai';
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = (_booking?['status'] ?? 'confirmed').toString();
    final currentStep = _statusOrder(status);

    final steps = [
      ('confirmed', 'Pesanan dikonfirmasi', 1),
      ('accepted', 'Teknisi menerima pesanan', 2),
      ('inspecting', 'Pemeriksaan perangkat', 3),
      ('awaiting_approval', 'Persetujuan biaya', 4),
      ('repairing', 'Proses perbaikan', 5),
    ];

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
                    StepHeader(
                      label: 'PESANAN ${_booking?['order_code'] ?? ''}',
                      title: 'Status pesanan',
                    ),
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _bannerTitle(status),
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _bannerSubtitle(status),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Perjalanan servis',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _loadStatus,
                        child: ListView.builder(
                          itemCount: steps.length,
                          itemBuilder: (context, index) {
                            final step = steps[index];
                            final isDone = currentStep > step.$3 ||
                                (step.$3 == 1 && currentStep >= 1);
                            final isCurrent = currentStep == step.$3 && !isDone;
                            final matchedLog = _logs.where((l) => l['step_key'] == step.$1).toList();
                            String subtext = 'Belum dimulai';
                            if (matchedLog.isNotEmpty) {
                              final dt = DateTime.tryParse(matchedLog.first['created_at'] ?? '');
                              subtext = dt != null ? formatDateTimeShort(dt.toLocal()) : 'Selesai';
                            } else if (isCurrent) {
                              subtext = 'Sedang berlangsung';
                            } else if (isDone) {
                              subtext = 'Selesai';
                            }

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 18),
                              child: Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: isDone
                                          ? AppColors.successLight
                                          : AppColors.primaryLight,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      isDone ? Icons.check : Icons.circle,
                                      size: isDone ? 16 : 10,
                                      color: isDone ? AppColors.success : AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        step.$2,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        subtext,
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => InspectionResultScreen(bookingId: widget.bookingId),
                          ),
                        );
                      },
                      child: const Text('Lihat hasil pemeriksaan'),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
