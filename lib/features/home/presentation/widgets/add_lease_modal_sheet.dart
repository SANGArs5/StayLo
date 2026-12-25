import 'package:flutter/material.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/staylo_date_picker.dart';
import '../../data/models/lease_model.dart';
import '../../data/models/renter_lookup_model.dart';
import '../../data/models/room_model.dart';
import '../../data/repositories/leases_repository.dart';
import '../../data/repositories/rooms_repository.dart';

/// Modal bottom sheet for creating/assigning a new lease in StayLo.
/// Faithful match to the user's "+ New lease" screenshot:
/// - Top drag pill handle
/// - Eyebrow: "Create new"
/// - Title "Lease" with blue "Close" text button on the right
/// - "Room" dropdown selector (defaults to available rooms from DB)
/// - "Renter" dropdown selector (shows registered renters)
/// - Side-by-side row: "Start date" and "End date" date input pickers
/// - Cyan primary button: "Save lease"
class AddLeaseModalSheet extends StatefulWidget {
  final Function(Map<String, dynamic> newLease) onSave;

  const AddLeaseModalSheet({
    super.key,
    required this.onSave,
  });

  @override
  State<AddLeaseModalSheet> createState() => _AddLeaseModalSheetState();
}

class _AddLeaseModalSheetState extends State<AddLeaseModalSheet> {
  final RoomsRepository _roomsRepository = RoomsRepository();
  final LeasesRepository _leasesRepository = LeasesRepository();

  List<RoomModel> _availableRooms = [];
  List<RenterLookupModel> _renters = [];

  String? _selectedRoomId;
  String? _selectedRenterId;

  bool _isLoadingData = true;
  bool _isLoading = false;

  DateTime? _startDate;
  DateTime? _endDate;

  late final TextEditingController _startDateController;
  late final TextEditingController _endDateController;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = now;
    _endDate = null;
    _startDateController = TextEditingController(text: _formatDate(now));
    _endDateController = TextEditingController();
    _endDateController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadFormData();
  }

  @override
  void dispose() {
    _startDateController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  Future<void> _loadFormData() async {
    try {
      final roomsRes = await _roomsRepository.getRooms();
      final rentersRes = await _leasesRepository.lookupRenters();

      if (!mounted) return;
      setState(() {
        _availableRooms = roomsRes.rooms.where((r) => r.status == 'AVAILABLE').toList();
        _renters = rentersRes;

        if (_availableRooms.isNotEmpty) {
          _selectedRoomId = _availableRooms.first.id;
        }
        if (_renters.isNotEmpty) {
          _selectedRenterId = _renters.first.id;
        }
        _isLoadingData = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  DateTime? _parseFlexibleDate(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    // 1. Try ISO-8601 or YYYY/MM/DD or YYYY-MM-DD
    final iso = DateTime.tryParse(trimmed.replaceAll('/', '-'));
    if (iso != null) return iso;

    // 2. Month name mapping
    const months = {
      'jan': 1, 'january': 1,
      'feb': 2, 'february': 2,
      'mar': 3, 'march': 3,
      'apr': 4, 'april': 4,
      'may': 5,
      'jun': 6, 'june': 6,
      'jul': 7, 'july': 7,
      'aug': 8, 'august': 8,
      'sep': 9, 'september': 9,
      'oct': 10, 'october': 10,
      'nov': 11, 'november': 11,
      'dec': 12, 'december': 12,
    };

    // Format: "Oct 1, 2025" or "October 1 2025"
    final mdyRegex = RegExp(r'^([a-zA-Z]+)\s+(\d{1,2}),?\s+(\d{4})$');
    final mdyMatch = mdyRegex.firstMatch(trimmed);
    if (mdyMatch != null) {
      final mKey = mdyMatch.group(1)!.toLowerCase();
      final d = int.tryParse(mdyMatch.group(2)!);
      final y = int.tryParse(mdyMatch.group(3)!);
      if (months.containsKey(mKey) && d != null && y != null && d >= 1 && d <= 31) {
        return DateTime(y, months[mKey]!, d);
      }
    }

    // Format: "DD/MM/YYYY" or "DD-MM-YYYY"
    final dmyRegex = RegExp(r'^(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})$');
    final dmyMatch = dmyRegex.firstMatch(trimmed);
    if (dmyMatch != null) {
      final d = int.tryParse(dmyMatch.group(1)!);
      final m = int.tryParse(dmyMatch.group(2)!);
      final y = int.tryParse(dmyMatch.group(3)!);
      if (d != null && m != null && y != null && m >= 1 && m <= 12 && d >= 1 && d <= 31) {
        return DateTime(y, m, d);
      }
    }

    return null;
  }

  void _showError(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white)),
        backgroundColor: const Color(0xFFE11D48),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _pickDate(bool isStartDate) async {
    final parsedStart = _parseFlexibleDate(_startDateController.text);
    final parsedEnd = _parseFlexibleDate(_endDateController.text);

    final initialDate = isStartDate
        ? (parsedStart ?? _startDate ?? DateTime.now())
        : (parsedEnd ?? _endDate ?? (parsedStart ?? _startDate ?? DateTime.now()).add(const Duration(days: 365)));

    final picked = await showStayLoDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      confirmText: 'Save',
      cancelText: 'Cancel',
    );

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          _startDateController.text = _formatDate(picked);
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = _startDate!.add(const Duration(days: 365));
            _endDateController.text = _formatDate(_endDate!);
          }
        } else {
          _endDate = picked;
          _endDateController.text = _formatDate(picked);
        }
      });
    }
  }

  Future<void> _onSaveLease() async {
    if (_selectedRoomId == null || _selectedRoomId!.isEmpty) {
      _showError('Please select an available room');
      return;
    }
    if (_selectedRenterId == null || _selectedRenterId!.isEmpty) {
      _showError('Please select a registered renter');
      return;
    }

    final parsedStart = _parseFlexibleDate(_startDateController.text);
    if (parsedStart == null) {
      _showError('Please enter a valid start date (e.g. 2025-01-01 or Oct 1, 2025)');
      return;
    }
    _startDate = parsedStart;

    if (_endDateController.text.trim().isNotEmpty) {
      final parsedEnd = _parseFlexibleDate(_endDateController.text);
      if (parsedEnd == null) {
        _showError('Invalid end date format. Leave blank for ongoing lease.');
        return;
      }
      if (!parsedEnd.isAfter(_startDate!)) {
        _showError('End date must be after start date');
        return;
      }
      _endDate = parsedEnd;
    } else {
      _endDate = null;
    }

    setState(() => _isLoading = true);

    try {
      final lease = await _leasesRepository.createLease(
        roomId: _selectedRoomId!,
        renterId: _selectedRenterId!,
        startDate: _startDate!,
        endDate: _endDate,
      );

      if (!mounted) return;
      widget.onSave(lease.toMap());
      Navigator.pop(context);
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Failed to create lease. Please try again.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28.0),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        22.0,
        12.0,
        22.0,
        MediaQuery.of(context).viewInsets.bottom + 28.0,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Center Drag Handle
            Center(
              child: Container(
                width: 44.0,
                height: 4.5,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
            ),
            const SizedBox(height: 18.0),

            // Eyebrow: "Create new"
            const Text(
              'Create new',
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 4.0),

            // Title: "Lease" with "Close" button on right
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Lease',
                  style: TextStyle(
                    fontSize: 27.0,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.6,
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(8.0),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
                    child: Text(
                      'Close',
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF009FD6),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20.0),

            // 1. Room Selector Field
            _buildFieldLabel('Room'),
            const SizedBox(height: 7.0),
            Container(
              height: 50.0,
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedRoomId,
                  isExpanded: true,
                  hint: const Text(
                    'Select available room',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFF1E293B),
                    size: 22.0,
                  ),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1E293B),
                  ),
                  items: _availableRooms.map((room) {
                    return DropdownMenuItem<String>(
                      value: room.id,
                      child: Text('${room.roomNumber} · \$${room.price}/mo (${room.buildingName})'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedRoomId = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 16.0),

            // 2. Renter Selector Field
            _buildFieldLabel('Renter'),
            const SizedBox(height: 7.0),
            Container(
              height: 50.0,
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedRenterId,
                  isExpanded: true,
                  hint: const Text(
                    'Select registered renter',
                    style: TextStyle(
                      fontSize: 14.0,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  icon: const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: Color(0xFF1E293B),
                    size: 22.0,
                  ),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1E293B),
                  ),
                  items: _renters.map((r) {
                    return DropdownMenuItem<String>(
                      value: r.id,
                      child: Text('${r.fullName} (@${r.username})'),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedRenterId = val);
                  },
                ),
              ),
            ),
            const SizedBox(height: 16.0),

            // 3. Side-by-side Start date & End date
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('Start date'),
                      const SizedBox(height: 7.0),
                      _buildDateField(
                        controller: _startDateController,
                        hintText: 'e.g. 2025-01-01',
                        onTapCalendar: () => _pickDate(true),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildFieldLabel('End date'),
                      const SizedBox(height: 7.0),
                      _buildDateField(
                        controller: _endDateController,
                        hintText: 'Optional (ongoing)',
                        isOptional: true,
                        onClear: () {
                          setState(() {
                            _endDate = null;
                            _endDateController.clear();
                          });
                        },
                        onTapCalendar: () => _pickDate(false),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24.0),

            // Primary Cyan Action Button: [ Save lease ]
            SizedBox(
              width: double.infinity,
              height: 52.0,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _onSaveLease,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF009FD6),
                  disabledBackgroundColor: const Color(0xFF009FD6).withOpacity(0.6),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Save lease',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 12.0,
        fontWeight: FontWeight.w600,
        color: Color(0xFF475569),
      ),
    );
  }

  Widget _buildDropdownContainer({
    required String? value,
    required String hint,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 50.0,
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.2,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: const TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w400,
              color: Color(0xFF94A3B8),
            ),
          ),
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xFF1E293B),
            size: 22.0,
          ),
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF1E293B),
          ),
          items: items.map((opt) {
            return DropdownMenuItem<String>(
              value: opt,
              child: Text(opt),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildDateField({
    required TextEditingController controller,
    required String hintText,
    required VoidCallback onTapCalendar,
    bool isOptional = false,
    VoidCallback? onClear,
  }) {
    return Container(
      height: 50.0,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: const TextStyle(
                fontSize: 13.0,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1E293B),
              ),
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(
                  fontSize: 12.0,
                  color: Color(0xFF94A3B8),
                  fontWeight: FontWeight.w400,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 14.0),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          if (isOptional && controller.text.isNotEmpty && onClear != null)
            GestureDetector(
              onTap: onClear,
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4.0),
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
          GestureDetector(
            onTap: onTapCalendar,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.only(left: 4.0, right: 12.0),
              child: Icon(
                Icons.calendar_today_rounded,
                size: 18,
                color: Color(0xFF009FD6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

