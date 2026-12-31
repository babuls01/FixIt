import 'package:flutter/material.dart';
import '../main.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'welcome_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _FixItAdminState();
}

class _FixItAdminState extends State<AdminDashboardScreen> {
  int _tabIndex = 0;
  bool _loading = true;

  List<dynamic> _orders = [];
  List<dynamic> _technicians = [];
  List<dynamic> _categories = [];

  final _bannerTagCtrl = TextEditingController();
  final _bannerTitleCtrl = TextEditingController();
  bool _savingBanner = false;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _bannerTagCtrl.dispose();
    _bannerTitleCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final orders = await supabase
          .from('bookings')
          .select('*, profiles(full_name), device_categories(name), technicians(name)')
          .order('created_at', ascending: false);

      final techs = await supabase
          .from('technicians')
          .select()
          .order('created_at', ascending: false);

      final cats = await supabase
          .from('device_categories')
          .select()
          .order('sort_order', ascending: true);

      try {
        final banner = await supabase
            .from('app_settings')
            .select()
            .eq('id', 'home_banner')
            .maybeSingle();
        _bannerTagCtrl.text = (banner?['banner_tag'] ?? 'LAYANAN SERVIS ELEKTRONIK').toString();
        _bannerTitleCtrl.text =
            (banner?['banner_title'] ?? 'Perbaiki lebih mudah.\nTeknisi datang ke rumah.').toString();
      } catch (_) {}

      if (mounted) {
        setState(() {
          _orders = List<dynamic>.from(orders);
          _technicians = List<dynamic>.from(techs);
          _categories = List<dynamic>.from(cats);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _snack('Gagal memuat data admin: $e');
      }
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _signOut() async {
    await supabase.auth.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  // ==========================================
  // 1. KELOLA PESANAN
  // ==========================================
  Future<void> _openOrderDialog(dynamic order) async {
    String selectedStatus = (order['status'] ?? 'confirmed').toString();
    final findingsCtrl = TextEditingController(text: (order['inspection_findings'] ?? '').toString());
    final serviceCtrl = TextEditingController(text: (order['service_fee'] ?? 100000).toString());
    final materialCtrl = TextEditingController(text: (order['material_fee'] ?? 150000).toString());

    const statuses = [
      'confirmed',
      'accepted',
      'inspecting',
      'awaiting_approval',
      'repairing',
      'completed',
      'paid',
      'cancelled',
    ];

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Pesanan ${order['order_code'] ?? ''}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: statuses.contains(selectedStatus) ? selectedStatus : 'confirmed',
                  items: statuses.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                  onChanged: (v) => setModalState(() => selectedStatus = v ?? 'confirmed'),
                  decoration: const InputDecoration(labelText: 'Status'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: findingsCtrl,
                  decoration: const InputDecoration(labelText: 'Temuan Teknisi'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: serviceCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Biaya Jasa (Rp)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: materialCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Biaya Material (Rp)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );

    if (saved == true) {
      try {
        await supabase.from('bookings').update({
          'status': selectedStatus,
          'inspection_findings': findingsCtrl.text.trim(),
          'service_fee': int.tryParse(serviceCtrl.text.trim()) ?? 0,
          'material_fee': int.tryParse(materialCtrl.text.trim()) ?? 0,
        }).eq('id', order['id']);

        await supabase.from('booking_status_logs').insert({
          'booking_id': order['id'],
          'step_key': selectedStatus,
          'title': 'Status diperbarui ke $selectedStatus',
        });

        _snack('Pesanan berhasil diperbarui.');
        _loadAll();
      } catch (e) {
        _snack('Gagal update pesanan: $e');
      }
    }
  }

  // ==========================================
  // 2. KELOLA TEKNISI / TUKANG
  // ==========================================
  Future<void> _openTechnicianDialog({dynamic existing}) async {
    final nameCtrl = TextEditingController(text: (existing?['name'] ?? '').toString());
    final initialsCtrl = TextEditingController(text: (existing?['initials'] ?? '').toString());
    final feeCtrl = TextEditingController(text: (existing?['base_visit_fee'] ?? 75000).toString());
    final ratingCtrl = TextEditingController(text: (existing?['rating'] ?? 4.9).toString());
    final jobsCtrl = TextEditingController(text: (existing?['completed_jobs'] ?? 10).toString());
    bool isRecommended = existing?['is_recommended'] == true;
    bool isActive = existing?['is_active'] ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Teknisi' : 'Edit Teknisi'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Teknisi (mis. Dedi Teknik)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: initialsCtrl,
                  maxLength: 2,
                  decoration: const InputDecoration(labelText: 'Inisial 2 huruf (mis. DT)'),
                ),
                TextField(
                  controller: feeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Biaya Kunjungan (Rp)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ratingCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(labelText: 'Rating (1-5)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: jobsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Total Servis'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tampilkan di Rekomendasi Beranda', style: TextStyle(fontSize: 13)),
                  value: isRecommended,
                  onChanged: (v) => setModalState(() => isRecommended = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aktif menerima pesanan', style: TextStyle(fontSize: 13)),
                  value: isActive,
                  onChanged: (v) => setModalState(() => isActive = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );

    if (saved == true) {
      final name = nameCtrl.text.trim();
      if (name.isEmpty) return;
      final initials = initialsCtrl.text.trim().isNotEmpty
          ? initialsCtrl.text.trim().toUpperCase()
          : name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();

      final payload = {
        'name': name,
        'initials': initials,
        'base_visit_fee': int.tryParse(feeCtrl.text.trim()) ?? 75000,
        'rating': double.tryParse(ratingCtrl.text.trim()) ?? 5.0,
        'completed_jobs': int.tryParse(jobsCtrl.text.trim()) ?? 0,
        'is_recommended': isRecommended,
        'is_active': isActive,
      };

      try {
        if (isRecommended) {
          await supabase.from('technicians').update({'is_recommended': false}).neq('name', '');
        }
        if (existing == null) {
          await supabase.from('technicians').insert(payload);
          _snack('Teknisi "$name" ditambahkan.');
        } else {
          await supabase.from('technicians').update(payload).eq('id', existing['id']);
          _snack('Teknisi "$name" diperbarui.');
        }
        _loadAll();
      } catch (e) {
        _snack('Gagal menyimpan teknisi: $e');
      }
    }
  }

  Future<void> _deleteTechnician(dynamic tech) async {
    try {
      await supabase.from('technicians').delete().eq('id', tech['id']);
      _snack('Teknisi dihapus.');
      _loadAll();
    } catch (e) {
      _snack('Tidak bisa hapus (mungkin dipakai di pesanan): $e');
    }
  }

  // ==========================================
  // 3. KELOLA KATEGORI PERANGKAT
  // ==========================================
  Future<void> _openCategoryDialog({dynamic existing}) async {
    final nameCtrl = TextEditingController(text: (existing?['name'] ?? '').toString());
    final subCtrl = TextEditingController(text: (existing?['subtitle'] ?? '').toString());
    final orderCtrl = TextEditingController(text: (existing?['sort_order'] ?? (_categories.length + 1)).toString());
    final existingIssues = existing?['common_issues'] is List
        ? (existing['common_issues'] as List).join(', ')
        : 'Tidak menyala, Berbunyi aneh, Perawatan rutin';
    final issuesCtrl = TextEditingController(text: existingIssues);
    String iconKey = (existing?['icon_key'] ?? 'other').toString();

    const iconOptions = [
      ('ac', 'AC / Pendingin'),
      ('fridge', 'Kulkas'),
      ('washer', 'Mesin Cuci'),
      ('tv', 'Televisi'),
      ('other', 'Elektronik Lainnya'),
    ];

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Tambah Kategori' : 'Edit Kategori'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Nama Kategori (mis. Dispenser)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: subCtrl,
                  decoration: const InputDecoration(labelText: 'Subjudul (mis. Air panas & dingin)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: iconOptions.any((e) => e.$1 == iconKey) ? iconKey : 'other',
                  items: iconOptions
                      .map((e) => DropdownMenuItem(value: e.$1, child: Text(e.$2)))
                      .toList(),
                  onChanged: (v) => setModalState(() => iconKey = v ?? 'other'),
                  decoration: const InputDecoration(labelText: 'Ikon'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: issuesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Kendala Umum (pisahkan dengan koma)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: orderCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Urutan Tampil'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );

    if (saved == true) {
      final name = nameCtrl.text.trim();
      if (name.isEmpty) return;
      final issuesList = issuesCtrl.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      final payload = {
        'name': name,
        'subtitle': subCtrl.text.trim().isEmpty ? 'Servis elektronik' : subCtrl.text.trim(),
        'icon_key': iconKey,
        'common_issues': issuesList,
        'sort_order': int.tryParse(orderCtrl.text.trim()) ?? 99,
      };

      try {
        if (existing == null) {
          await supabase.from('device_categories').insert(payload);
          _snack('Kategori "$name" ditambahkan.');
        } else {
          await supabase.from('device_categories').update(payload).eq('id', existing['id']);
          _snack('Kategori "$name" diperbarui.');
        }
        _loadAll();
      } catch (e) {
        _snack('Gagal menyimpan kategori: $e');
      }
    }
  }

  Future<void> _deleteCategory(dynamic cat) async {
    try {
      await supabase.from('device_categories').delete().eq('id', cat['id']);
      _snack('Kategori dihapus.');
      _loadAll();
    } catch (e) {
      _snack('Tidak bisa hapus (mungkin dipakai di pesanan): $e');
    }
  }

  // ==========================================
  // 4. SIMPAN BANNER BERANDA PENGGUNA
  // ==========================================
  Future<void> _saveBanner() async {
    setState(() => _savingBanner = true);
    try {
      await supabase.from('app_settings').upsert({
        'id': 'home_banner',
        'banner_tag': _bannerTagCtrl.text.trim(),
        'banner_title': _bannerTitleCtrl.text.trim(),
        'updated_at': DateTime.now().toIso8601String(),
      });
      _snack('Banner Beranda pengguna berhasil diperbarui!');
    } catch (e) {
      _snack('Gagal menyimpan banner: $e');
    } finally {
      if (mounted) setState(() => _savingBanner = false);
    }
  }

  // ==========================================
  // UI BUILDER PER TAB
  // ==========================================
  Widget _buildOrdersTab() {
    if (_orders.isEmpty) {
      return const Center(child: Text('Belum ada pesanan masuk.'));
    }
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _orders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final item = _orders[i];
          final total = ((item['service_fee'] as num?)?.toInt() ?? 0) +
              ((item['material_fee'] as num?)?.toInt() ?? 0);
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      item['order_code'] ?? '-',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                    Chip(
                      label: Text((item['status'] ?? '-').toString(), style: const TextStyle(fontSize: 12)),
                      backgroundColor: AppColors.primaryLight,
                    ),
                  ],
                ),
                Text('Pelanggan: ${item['profiles']?['full_name'] ?? '-'}'),
                Text('Perangkat: ${item['device_categories']?['name'] ?? '-'} (${item['issue_type'] ?? '-'})'),
                Text('Teknisi: ${item['technicians']?['name'] ?? '-'}'),
                Text('Estimasi: ${formatRupiah(total)}'),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () => _openOrderDialog(item),
                  child: const Text('Update Status & Estimasi'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildTechniciansTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
        itemCount: _technicians.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final tech = _technicians[i];
          final isRec = tech['is_recommended'] == true;
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isRec ? AppColors.primaryLight : Colors.white,
              border: Border.all(color: isRec ? AppColors.primary : AppColors.border),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.white,
                  child: Text(
                    tech['initials'] ?? 'TX',
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(tech['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                          if (isRec) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.star, size: 16, color: AppColors.primary),
                          ],
                        ],
                      ),
                      Text(
                        '★ ${tech['rating']} • ${tech['completed_jobs']}+ servis • ${formatRupiah(tech['base_visit_fee'] ?? 0)}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => _openTechnicianDialog(existing: tech),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                  onPressed: () => _deleteTechnician(tech),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCategoriesTab() {
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 104),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final cat = _categories[i];
          return Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(categoryIconFromKey(cat['icon_key']), color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cat['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        cat['subtitle'] ?? '',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => _openCategoryDialog(existing: cat),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20, color: Colors.red),
                  onPressed: () => _deleteCategory(cat),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBannerTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Atur Banner Beranda Pengguna',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Teks ini tampil di kotak hitam utama pada halaman Beranda pelanggan.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 20),
          const Text('Label Kecil (Oranye)', style: TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          TextField(
            controller: _bannerTagCtrl,
            decoration: const InputDecoration(hintText: 'LAYANAN SERVIS ELEKTRONIK'),
          ),
          const SizedBox(height: 16),
          const Text('Judul Banner Utama', style: TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          TextField(
            controller: _bannerTitleCtrl,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Perbaiki lebih mudah...'),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _savingBanner ? null : _saveBanner,
            child: _savingBanner
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Text('Simpan Perubahan Banner'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['Kelola Pesanan', 'Kelola Teknisi', 'Kelola Kategori', 'Banner Beranda'];
    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_tabIndex], style: const TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadAll),
          IconButton(icon: const Icon(Icons.logout), onPressed: _signOut),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _tabIndex,
              children: [
                _buildOrdersTab(),
                _buildTechniciansTab(),
                _buildCategoriesTab(),
                _buildBannerTab(),
              ],
            ),
      floatingActionButton: (_tabIndex == 1 || _tabIndex == 2)
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () {
                if (_tabIndex == 1) {
                  _openTechnicianDialog();
                } else {
                  _openCategoryDialog();
                }
              },
              icon: const Icon(Icons.add),
              label: Text(_tabIndex == 1 ? 'Tambah Teknisi' : 'Tambah Kategori'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Pesanan'),
          NavigationDestination(icon: Icon(Icons.engineering_outlined), label: 'Teknisi'),
          NavigationDestination(icon: Icon(Icons.category_outlined), label: 'Kategori'),
          NavigationDestination(icon: Icon(Icons.campaign_outlined), label: 'Banner'),
        ],
      ),
    );
  }
}
