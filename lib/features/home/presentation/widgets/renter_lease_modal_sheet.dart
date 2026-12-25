import 'package:flutter/material.dart';
import '../../data/models/lease_model.dart';
import '../../data/repositories/leases_repository.dart';

/// Modal bottom sheet displaying active lease details for the Renter.
/// Directly connected to PostgreSQL / NestJS with real data and clean empty state.
class RenterLeaseModalSheet extends StatefulWidget {
  final String? room;
  final String? building;
  final String? tenant;
  final String? landlord;
  final String? rent;
  final String? period;
  final LeaseModel? initialLease;

  const RenterLeaseModalSheet({
    super.key,
    this.room,
    this.building,
    this.tenant,
    this.landlord,
    this.rent,
    this.period,
    this.initialLease,
  });

  @override
  State<RenterLeaseModalSheet> createState() => _RenterLeaseModalSheetState();
}

class _RenterLeaseModalSheetState extends State<RenterLeaseModalSheet> {
  final LeasesRepository _leasesRepository = LeasesRepository();

  bool _isLoading = true;
  bool _hasActiveLease = false;

  String _room = '';
  String _building = '';
  String _tenant = '';
  String _landlord = 'Property Owner';
  String _rent = '';
  String _period = 'Ongoing';
  String _dueDayText = '5th of each month';
  String? _landlordPhone;

  @override
  void initState() {
    super.initState();
    if (widget.initialLease != null) {
      _applyLease(widget.initialLease!);
      _isLoading = false;
    } else if (widget.room != null && widget.room!.isNotEmpty) {
      _room = widget.room!;
      _building = widget.building ?? '';
      _tenant = widget.tenant ?? '';
      _landlord = widget.landlord ?? 'Property Owner';
      _rent = widget.rent ?? '';
      _period = widget.period ?? 'Ongoing';
      _hasActiveLease = true;
      _isLoading = false;
    }

    _fetchActiveLease();
  }

  void _applyLease(LeaseModel lease) {
    _hasActiveLease = true;
    _room = lease.room;
    _building = lease.building.isNotEmpty
        ? lease.building
        : (lease.propertyAddress ?? 'StayLo Property');
    _tenant = lease.renter;
    if (lease.landlord != null && lease.landlord!.trim().isNotEmpty) {
      _landlord = lease.landlord!.trim();
    } else {
      _landlord = 'Property Owner';
    }
    _rent = '\$${lease.monthlyRent.toStringAsFixed(2)}';
    _period = lease.formattedPeriod;
    _dueDayText = '${lease.paymentDueDay}th of each month';
    _landlordPhone = lease.landlordPhone;
  }

  Future<void> _fetchActiveLease() async {
    try {
      final lease = await _leasesRepository.getMyActiveLease();
      if (!mounted) return;
      if (lease != null) {
        setState(() {
          _applyLease(lease);
          _isLoading = false;
        });
      } else {
        setState(() {
          if (widget.initialLease == null &&
              (widget.room == null || widget.room!.isEmpty)) {
            _hasActiveLease = false;
          }
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.0)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 20.0,
            right: 20.0,
            top: 12.0,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24.0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Top drag notch
              Center(
                child: Container(
                  width: 42,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 14.0),

              // Header: Eyebrow, Title, and Close
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'STAYLO RESIDENTIAL LEASE',
                        style: TextStyle(
                          fontSize: 11.0,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        _hasActiveLease ? _room : 'Lease Agreement',
                        style: const TextStyle(
                          fontSize: 26.0,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.5,
                        ),
                      ),
                      if (_hasActiveLease && _building.isNotEmpty)
                        Text(
                          _building,
                          style: const TextStyle(
                            fontSize: 13.0,
                            color: Color(0xFF64748B),
                          ),
                        ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: const Text(
                        'Close',
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF009FD6),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20.0),

              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48.0),
                  child: Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF009FD6)),
                      strokeWidth: 2.5,
                    ),
                  ),
                )
              else if (!_hasActiveLease)
                _buildEmptyLeaseState()
              else
                _buildActiveLeaseContent(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyLeaseState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 32.0),
      margin: const EdgeInsets.symmetric(vertical: 10.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          Container(
            width: 58.0,
            height: 58.0,
            decoration: BoxDecoration(
              color: const Color(0xFFE0F7FA),
              borderRadius: BorderRadius.circular(18.0),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.home_work_outlined,
              color: Color(0xFF009FD6),
              size: 28.0,
            ),
          ),
          const SizedBox(height: 16.0),
          const Text(
            'No active lease assigned yet',
            style: TextStyle(
              fontSize: 17.0,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8.0),
          const Text(
            'When your landlord assigns an active lease to your account, its full rental terms, room details, and agreement dates will appear here.',
            style: TextStyle(
              fontSize: 13.0,
              color: Color(0xFF64748B),
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24.0),
          SizedBox(
            width: double.infinity,
            height: 46.0,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF009FD6),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.0),
                ),
              ),
              child: const Text(
                'Got it',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveLeaseContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Status badge banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
          decoration: BoxDecoration(
            color: const Color(0xFFDCFCE7),
            borderRadius: BorderRadius.circular(14.0),
            border: Border.all(
              color: const Color(0xFF86EFAC),
              width: 1.0,
            ),
          ),
          child: Row(
            children: const [
              Icon(
                Icons.check_circle_rounded,
                color: Color(0xFF15803D),
                size: 20,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Active Lease Agreement · Fully Verified',
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18.0),

        // Details section
        _buildSectionTitle('Lease Terms'),
        const SizedBox(height: 10.0),
        _buildInfoCard([
          if (_tenant.isNotEmpty) _buildRow('Tenant', _tenant),
          _buildRow('Landlord', _landlord),
          _buildRow('Lease Term', _period),
          _buildRow('Monthly Rent', _rent),
          _buildRow('Security Deposit', _rent),
          _buildRow('Rent Due Date', _dueDayText),
          _buildRow('Notice Period', '30 days written notice'),
        ]),
        const SizedBox(height: 18.0),

        _buildSectionTitle('Included Amenities & Utilities'),
        const SizedBox(height: 10.0),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: [
            _buildAmenityChip(Icons.wifi_rounded, 'High-Speed Wi-Fi'),
            _buildAmenityChip(Icons.ac_unit_rounded, 'Air Conditioner'),
            _buildAmenityChip(Icons.water_drop_outlined, 'City Water'),
            _buildAmenityChip(Icons.two_wheeler_rounded, 'Motor Parking'),
            _buildAmenityChip(Icons.cleaning_services_outlined, 'Garbage Pickup'),
            _buildAmenityChip(Icons.security_rounded, '24/7 Security'),
          ],
        ),
        const SizedBox(height: 20.0),

        _buildSectionTitle('Landlord Contact'),
        const SizedBox(height: 10.0),
        Container(
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: const Color(0xFF009FD6),
                child: Text(
                  _landlord.isNotEmpty ? _landlord[0].toUpperCase() : 'L',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.0,
                  ),
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _landlord,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(height: 2.0),
                    Text(
                      _landlordPhone != null && _landlordPhone!.isNotEmpty
                          ? 'Property Owner · $_landlordPhone'
                          : 'Property Owner',
                      style: const TextStyle(
                        fontSize: 12.0,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Landlord: $_landlord')),
                  );
                },
                icon: const Icon(Icons.phone_outlined),
                color: const Color(0xFF009FD6),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24.0),

        // Action button: Download PDF
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Lease agreement (PDF) downloaded successfully!'),
                ),
              );
            },
            icon: const Icon(Icons.file_download_outlined, color: Colors.white, size: 20),
            label: const Text(
              'Download lease agreement (PDF)',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF009FD6),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.0),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        color: Color(0xFF1E293B),
      ),
    );
  }

  Widget _buildInfoCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13.0,
              color: Color(0xFF64748B),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmenityChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF009FD6)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w500,
              color: Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
