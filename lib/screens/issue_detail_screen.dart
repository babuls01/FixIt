import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/booking_draft.dart';
import '../theme/app_theme.dart';
import '../widgets/step_header.dart';
import 'select_technician_screen.dart';

class IssueDetailScreen extends StatefulWidget {
  final BookingDraft draft;
  const IssueDetailScreen({super.key, required this.draft});

  @override
  State<IssueDetailScreen> createState() => _IssueDetailScreenState();
}

class _IssueDetailScreenState extends State<IssueDetailScreen> {
  final _notesController = TextEditingController();
  late List<String> _issues;
  String? _selectedIssue;
  XFile? _pickedImage;

  @override
  void initState() {
    super.initState();
    final rawIssues = widget.draft.category?['common_issues'];
    if (rawIssues is List && rawIssues.isNotEmpty) {
      _issues = rawIssues.map((e) => e.toString()).toList();
    } else {
      _issues = ['Tidak menyala', 'Berbunyi tidak normal', 'Komponen rusak', 'Perawatan rutin'];
    }
    _selectedIssue = widget.draft.issueType ?? _issues.first;
    _notesController.text = widget.draft.issueNotes;
    _pickedImage = widget.draft.damagePhoto;
  }

  Future<void> _pickPhoto() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (file != null) {
      setState(() => _pickedImage = file);
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catName = widget.draft.category?['name'] ?? 'Perangkat';
    final catSub = widget.draft.category?['subtitle'] ?? '';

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
                        label: 'LANGKAH 2 DARI 5',
                        title: 'Detail kerusakan',
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$catName • $catSub',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Apa kendala yang terjadi?',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      const SizedBox(height: 12),
                      ..._issues.map((issue) {
                        final selected = _selectedIssue == issue;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: InkWell(
                            onTap: () => setState(() => _selectedIssue = issue),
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
                                issue,
                                style: TextStyle(
                                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                                  color: selected ? AppColors.primary : AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 14),
                      const Text(
                        'Detail tambahan',
                        style: TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText: 'Jelaskan gejala kerusakan...',
                        ),
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: _pickPhoto,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _pickedImage != null ? Icons.check_circle : Icons.add_a_photo_outlined,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _pickedImage != null
                                      ? 'Foto dipilih: ${_pickedImage!.name}'
                                      : '+ Tambahkan foto (opsional)',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  widget.draft.issueType = _selectedIssue ?? _issues.first;
                  widget.draft.issueNotes = _notesController.text.trim();
                  widget.draft.damagePhoto = _pickedImage;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SelectTechnicianScreen(draft: widget.draft),
                    ),
                  );
                },
                child: const Text('Pilih teknisi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
