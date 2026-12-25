import 'package:flutter/material.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/repositories/rooms_repository.dart';

/// Modal bottom sheet for creating/registering a new room in StayLo.
/// Faithful match to the user's "+ add room" screenshot:
/// - Top drag pill handle
/// - Eyebrow: "Create new"
/// - Title "Room" with blue "Close" button on the right
/// - "Room number" input (placeholder: "e.g. 506")
/// - "Building name" input (placeholder: "Building or property")
/// - "Monthly rent" input (placeholder: "0.00")
/// - "Status" dropdown picker (default: "Available")
/// - Cyan primary button: "Save room"
class AddRoomModalSheet extends StatefulWidget {
  final Function(Map<String, dynamic> newRoom) onSave;

  const AddRoomModalSheet({
    super.key,
    required this.onSave,
  });

  @override
  State<AddRoomModalSheet> createState() => _AddRoomModalSheetState();
}

class _AddRoomModalSheetState extends State<AddRoomModalSheet> {
  final TextEditingController _numberController = TextEditingController();
  final TextEditingController _buildingController = TextEditingController();
  final TextEditingController _rentController = TextEditingController();

  final RoomsRepository _roomsRepository = RoomsRepository();

  String _selectedStatus = 'Available';
  bool _isLoading = false;

  final List<String> _statusOptions = const [
    'Available',
    'Occupied',
    'Maintenance',
  ];

  @override
  void dispose() {
    _numberController.dispose();
    _buildingController.dispose();
    _rentController.dispose();
    super.dispose();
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

  Future<void> _onSaveRoom() async {
    final rawNumber = _numberController.text.trim();
    if (rawNumber.isEmpty) {
      _showError('Please enter a room number (e.g. 506)');
      return;
    }

    final rawBuilding = _buildingController.text.trim();
    if (rawBuilding.isEmpty) {
      _showError('Please enter a building or property name');
      return;
    }

    final rawRent = _rentController.text.trim().replaceAll('\$', '');
    final monthlyRent = double.tryParse(rawRent);
    if (monthlyRent == null || monthlyRent <= 0) {
      _showError('Please enter a valid monthly rent amount');
      return;
    }

    final roomNumber = rawNumber.toLowerCase().startsWith('room')
        ? rawNumber
        : 'Room $rawNumber';

    final statusUpper = _selectedStatus.toUpperCase();

    setState(() => _isLoading = true);

    try {
      final roomModel = await _roomsRepository.createRoom(
        roomNumber: roomNumber,
        buildingName: rawBuilding,
        monthlyRent: monthlyRent,
        status: statusUpper,
      );

      if (!mounted) return;
      widget.onSave(roomModel.toMap());
      Navigator.pop(context);
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError('Failed to save room. Please try again.');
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
                  color: const Color(0xFFE2E8F0),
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

            // Title: "Room" with "Close" button on right
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const Text(
                  'Room',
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

            // 1. Room number Field
            _buildFieldLabel('Room number'),
            const SizedBox(height: 7.0),
            _buildTextInput(
              controller: _numberController,
              hintText: 'e.g. 506',
              keyboardType: TextInputType.text,
            ),
            const SizedBox(height: 16.0),

            // 2. Building name Field
            _buildFieldLabel('Building name'),
            const SizedBox(height: 7.0),
            _buildTextInput(
              controller: _buildingController,
              hintText: 'Building or property',
              keyboardType: TextInputType.text,
            ),
            const SizedBox(height: 16.0),

            // 3. Monthly rent Field
            _buildFieldLabel('Monthly rent'),
            const SizedBox(height: 7.0),
            _buildTextInput(
              controller: _rentController,
              hintText: '0.00',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 16.0),

            // 4. Status Picker Field
            _buildFieldLabel('Status'),
            const SizedBox(height: 7.0),
            _buildStatusDropdown(),
            const SizedBox(height: 24.0),

            // Primary Cyan Action Button: [ Save room ]
            SizedBox(
              width: double.infinity,
              height: 52.0,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _onSaveRoom,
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
                        'Save room',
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

  Widget _buildTextInput({
    required TextEditingController controller,
    required String hintText,
    required TextInputType keyboardType,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: Color(0xFF1E293B),
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            fontSize: 14.0,
            fontWeight: FontWeight.w400,
            color: Color(0xFF94A3B8),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16.0,
            vertical: 14.0,
          ),
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.0),
            borderSide: const BorderSide(
              color: Color(0xFFE2E8F0),
              width: 1.2,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16.0),
            borderSide: const BorderSide(
              color: Color(0xFF009FD6),
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusDropdown() {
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
          value: _selectedStatus,
          isExpanded: true,
          icon: const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Color(0xFF1E293B),
            size: 22.0,
          ),
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1E293B),
          ),
          items: _statusOptions.map((status) {
            return DropdownMenuItem<String>(
              value: status,
              child: Text(status),
            );
          }).toList(),
          onChanged: (newVal) {
            if (newVal != null) {
              setState(() {
                _selectedStatus = newVal;
              });
            }
          },
        ),
      ),
    );
  }
}

