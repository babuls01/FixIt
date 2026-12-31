import 'package:flutter/material.dart';
import '../main.dart';
import '../models/booking_draft.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'welcome_screen.dart';
import 'select_device_screen.dart';
import 'issue_detail_screen.dart';
import 'order_status_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _userName = 'pengguna';
  String _bannerTag = 'LAYANAN SERVIS ELEKTRONIK';
  String _bannerTitle = 'Perbaiki lebih mudah.\nTeknisi datang ke rumah.';
  List<dynamic> _categories = [];
  Map<String, dynamic>? _recommendedTech;
  Map<String, dynamic>? _latestBooking;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHomeData();
  }

  Future<void> _loadHomeData() async {
    setState(() => _isLoading = true);
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId != null) {
        final profile = await supabase
            .from('profiles')
            .select('full_name')
            .eq('id', userId)
            .maybeSingle();
        if (profile != null && profile['full_name'] != null) {
          _userName = profile['full_name'].toString();
        }

        final activeBooking = await supabase
            .from('bookings')
            .select('id, order_code, status')
            .eq('user_id', userId)
            .neq('status', 'paid')
            .neq('status', 'cancelled')
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
        _latestBooking = activeBooking;
      }

      try {
        final banner = await supabase
            .from('app_settings')
            .select('banner_tag, banner_title')
            .eq('id', 'home_banner')
            .maybeSingle();
        if (banner != null) {
          _bannerTag = (banner['banner_tag'] ?? _bannerTag).toString();
          _bannerTitle = (banner['banner_title'] ?? _bannerTitle).toString();
        }
      } catch (_) {}

      final cats = await supabase
          .from('device_categories')
          .select()
          .order('sort_order', ascending: true)
          .limit(4);

      final tech = await supabase
          .from('technicians')
          .select()
          .eq('is_recommended', true)
          .eq('is_active', true)
          .limit(1)
          .maybeSingle();

      if (!mounted) return;
      setState(() {
        _categories = List<dynamic>.from(cats);
        _recommendedTech = tech;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    await supabase.auth.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _loadHomeData,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Halo, $_userName 👋',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.logout, size: 20, color: AppColors.textSecondary),
                            onPressed: _logout,
                            tooltip: 'Keluar',
                          ),
                        ],
                      ),
                      const Text(
                        'Beranda',
                        style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
                      ),
                      const Text(
                        'Butuh bantuan servis?',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 18),

                      // Hero banner dinamis (diatur dari Dashboard Admin)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.dark,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _bannerTag.toUpperCase(),
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _bannerTitle,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),

                      if (_latestBooking != null) ...[
                        const SizedBox(height: 16),
                        InkWell(
                          onTap: () async {
                            await Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => OrderStatusScreen(bookingId: _latestBooking!['id']),
                              ),
                            );
                            _loadHomeData();
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.primary.withAlpha(76)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.receipt_long, color: AppColors.primary),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Pesanan aktif berlangsung',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                      ),
                                      Text(
                                        'ID: ${_latestBooking!['order_code'] ?? '-'} • Ketuk untuk lihat status',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right, color: AppColors.primary),
                              ],
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 24),
                      const Text(
                        'Pilih kategori',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: _categories.map((raw) {
                          final cat = Map<String, dynamic>.from(raw);
                          return Expanded(
                            child: GestureDetector(
                              onTap: () {
                                final draft = BookingDraft()..category = cat;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => IssueDetailScreen(draft: draft),
                                  ),
                                );
                              },
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                decoration: BoxDecoration(
                                  border: Border.all(color: AppColors.border),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryLight,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        categoryIconFromKey(cat['icon_key']),
                                        color: AppColors.primary,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      cat['name'] ?? '',
                                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Teknisi rekomendasi',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      if (_recommendedTech != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.border),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _recommendedTech!['name'] ?? '',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '★ ${_recommendedTech!['rating']} • ${_recommendedTech!['completed_jobs']}+ servis',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 36),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const SelectDeviceScreen()),
                          );
                        },
                        child: const Text('Mulai booking'),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
