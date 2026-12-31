import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'order_status_screen.dart';

class BookingSuccessScreen extends StatelessWidget {
  final String bookingId;
  final String orderCode;
  final String deviceName;
  final String technicianName;
  final DateTime scheduledDate;
  final String timeSlot;

  const BookingSuccessScreen({
    super.key,
    required this.bookingId,
    required this.orderCode,
    required this.deviceName,
    required this.technicianName,
    required this.scheduledDate,
    required this.timeSlot,
  });

  @override
  Widget build(BuildContext context) {
    final startHour = timeSlot.split('–').first.trim();
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 84,
                height: 84,
                decoration: const BoxDecoration(
                  color: AppColors.successLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: AppColors.success, size: 42),
              ),
              const SizedBox(height: 20),
              const Text(
                'Permintaan terkirim!',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Teknisi akan meninjau pesananmu dan mengirim pembaruan status.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 28),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ringkasan pesanan',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 14),
                    _summaryRow('Perangkat', deviceName),
                    _summaryRow('Teknisi', technicianName),
                    _summaryRow('Jadwal', '${formatShortDate(scheduledDate)} • $startHour'),
                    _summaryRow('ID Pesanan', orderCode, isLast: true),
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => OrderStatusScreen(bookingId: bookingId),
                    ),
                  );
                },
                child: const Text('Lihat status pesanan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        ],
      ),
    );
  }
}
