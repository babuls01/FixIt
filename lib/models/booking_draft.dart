import 'package:image_picker/image_picker.dart';

class BookingDraft {
  Map<String, dynamic>? category;
  String? issueType;
  String issueNotes = '';
  XFile? damagePhoto;
  Map<String, dynamic>? technician;
  DateTime scheduledDate = DateTime.now().add(const Duration(days: 1));
  String timeSlot = '09.00 – 11.00';
  String serviceAddress = '';
}
