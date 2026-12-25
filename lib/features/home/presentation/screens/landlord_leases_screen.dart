import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../onboarding/presentation/widgets/staylo_logo.dart';
import '../../data/repositories/leases_repository.dart';
import '../widgets/add_lease_modal_sheet.dart';

/// Screen: Lease Assignments
/// - Top bar: StayLo brand logo, notification bell, profile avatar
/// - Header: "Lease management", "Lease assignments", and "+ New lease" button
/// - Filter chips: "All", "Active", "Terminated"
/// - Lease cards: live leases from PostgreSQL
/// - Bottom navigation bar matching StayLo navigation
class LandlordLeasesScreen extends StatefulWidget {
  const LandlordLeasesScreen({super.key});

  @override
  State<LandlordLeasesScreen> createState() => _LandlordLeasesScreenState();
}

class _LandlordLeasesScreenState extends State<LandlordLeasesScreen> {
  int _selectedFilterIndex = 0; // 0: All, 1: Active, 2: Terminated

  final List<String> _filters = const ['All', 'Active', 'Terminated'];
  final LeasesRepository _leasesRepository = LeasesRepository();

  bool _isLoading = false;
  String? _errorMessage;
  List<Map<String, dynamic>> _leasesList = [];
  String _initials = 'L';

  @override
  void initState() {
    super.initState();
    _fetchCurrentUser();
    _fetchLeases();
  }

  Future<void> _fetchCurrentUser() async {
    try {
      final user = await AuthRepository().getCachedUser();
      if (user != null && mounted) {
        final parts = user.fullName.trim().split(RegExp(r'\s+'));
        String computed = 'L';
        if (parts.isNotEmpty && parts[0].isNotEmpty) {
          computed = parts.length == 1
              ? parts[0][0].toUpperCase()
              : '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
        }
        setState(() => _initials = computed);
      }
    } catch (_) {}
  }

  Future<void> _fetchLeases() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final statusFilter = _selectedFilterIndex == 1
        ? 'ACTIVE'
        : (_selectedFilterIndex == 2 ? 'TERMINATED' : 'ALL');

    try {
      final leases = await _leasesRepository.getLandlordLeases(status: statusFilter);
      if (!mounted) return;
      setState(() {
        _leasesList = leases.map((l) => l.toMap()).toList();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _errorMessage = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Failed to load leases. Check your connection.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredLeases {
    if (_selectedFilterIndex == 1) {
      return _leasesList.where((l) => l['status'] == 'ACTIVE').toList();
    } else if (_selectedFilterIndex == 2) {
      return _leasesList.where((l) => l['status'] == 'TERMINATED').toList();
    }
    return _leasesList;
  }

  void _showAddLeaseModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return AddLeaseModalSheet(
          onSave: (newLease) {
            _fetchLeases();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Lease for ${newLease['room']} created successfully!'),
                backgroundColor: const Color(0xFF009FD6),
              ),
            );
          },
        );
      },
    );
  }

  void _confirmTerminateLease(Map<String, dynamic> lease) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Terminate ${lease['room']} Lease?'),
        content: Text('Are you sure you want to terminate the lease for ${lease['renter']} (${lease['room']})? The room will be returned to AVAILABLE status.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final leaseId = lease['id'] as String?;
              if (leaseId == null) return;
              try {
                await _leasesRepository.terminateLease(leaseId);
                _fetchLeases();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${lease['room']} lease terminated successfully.'),
                      backgroundColor: const Color(0xFF10B981),
                    ),
                  );
                }
              } on ApiException catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.message), backgroundColor: const Color(0xFFE11D48)),
                  );
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to terminate lease.'), backgroundColor: Color(0xFFE11D48)),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Terminate', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showLeaseDetailSheet(Map<String, dynamic> lease) {
    final isActive = (lease['status'] as String? ?? '').toUpperCase() == 'ACTIVE';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                '${lease['room']} Lease Agreement',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tenant: ${lease['renter']}\nPeriod: ${(lease['period'] == null || lease['period'] == 'Active Lease') ? 'Ongoing' : lease['period']}\nStatus: ${lease['status']}',
                style: const TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.6),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  if (isActive && lease['id'] != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(context);
                          _confirmTerminateLease(lease);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFE11D48),
                          side: const BorderSide(color: Color(0xFFE11D48)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text('Terminate', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF009FD6),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: const Text('Close', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _fetchLeases,
          color: const Color(0xFF009FD6),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 32.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Top App Bar Header (StayLo logo + Bell + AM Avatar)
                _buildTopBar(),
                const SizedBox(height: 20.0),

                // 2. Title & Action Row ("Lease management", "Lease assignments", [+ New lease])
                _buildTitleAndActionRow(),
                const SizedBox(height: 20.0),

                // 3. Filter Pills (All | Active | Terminated)
                _buildFilterPills(),
                const SizedBox(height: 20.0),

                // 4. Loading / Error / Empty / Lease Cards List
                if (_isLoading && _leasesList.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40.0),
                    child: Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF009FD6)),
                      ),
                    ),
                  )
                else if (_errorMessage != null && _leasesList.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1F2),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFFECDD3)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.error_outline_rounded, color: Color(0xFFE11D48), size: 36),
                        const SizedBox(height: 8),
                        Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFF9F1239), fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _fetchLeases,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE11D48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('Try Again', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  )
                else if (_filteredLeases.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF0F9FF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.assignment_outlined, color: Color(0xFF009FD6), size: 28),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _selectedFilterIndex == 0
                              ? 'No leases registered yet'
                              : 'No ${_filters[_selectedFilterIndex].toLowerCase()} leases found',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Tap "+ New lease" above to assign an available room to a tenant.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  )
                else
                  ..._filteredLeases.map((lease) => _buildLeaseCard(lease)),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  /// Top Bar with StayLo Logo on left, Notification & Profile Avatar on right
  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(
          height: 44,
          child: StayLoLogo(size: 42),
        ),
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(
                    Icons.notifications_none_rounded,
                    color: Color(0xFF64748B),
                    size: 22,
                  ),
                  Positioned(
                    top: 10,
                    right: 12,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: Color(0xFF009FD6),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                _initials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Title: "Lease management", "Lease assignments", and [+ New lease] button
  Widget _buildTitleAndActionRow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lease management',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 4.0),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Lease\nassignments',
              style: TextStyle(
                fontSize: 28.0,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
                letterSpacing: -0.6,
                height: 1.15,
              ),
            ),
            InkWell(
              onTap: _showAddLeaseModal,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 9.0),
                decoration: BoxDecoration(
                  color: const Color(0xFF009FD6),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF009FD6).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.add_rounded, color: Colors.white, size: 18),
                    SizedBox(width: 4),
                    Text(
                      'New lease',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Filter Pills (All | Active | Terminated)
  Widget _buildFilterPills() {
    return Row(
      children: List.generate(_filters.length, (index) {
        final isSelected = _selectedFilterIndex == index;
        return Padding(
          padding: const EdgeInsets.only(right: 10.0),
          child: InkWell(
            onTap: () {
              if (_selectedFilterIndex != index) {
                setState(() => _selectedFilterIndex = index);
                _fetchLeases();
              }
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 7.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? const Color(0xFF009FD6) : const Color(0xFFE2E8F0),
                  width: 1.2,
                ),
              ),
              child: Text(
                _filters[index],
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? const Color(0xFF009FD6) : const Color(0xFF64748B),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  /// Individual Lease Card matching the screenshot
  Widget _buildLeaseCard(Map<String, dynamic> lease) {
    final status = (lease['status'] as String? ?? 'ACTIVE').toUpperCase();
    final isActive = status == 'ACTIVE';

    final statusBgColor = isActive ? const Color(0xFFDCFCE7) : const Color(0xFFFFE4E6);
    final statusTextColor = isActive ? const Color(0xFF16A34A) : const Color(0xFFE11D48);

    return InkWell(
      onTap: () => _showLeaseDetailSheet(lease),
      borderRadius: BorderRadius.circular(20.0),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 16.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.0),
          border: Border.all(
            color: const Color(0xFFE2E8F0).withOpacity(0.85),
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.025),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left Document Icon Squircle Badge
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: const Icon(
                Icons.description_outlined,
                color: Color(0xFF0284C7),
                size: 22,
              ),
            ),
            const SizedBox(width: 14.0),

            // Middle Column: Room, Tenant, Period
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lease['room']?.toString() ?? 'Room',
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 3.0),
                  Text(
                    lease['renter']?.toString() ?? 'No renter',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 3.0),
                  Text(
                    (lease['period'] == null || lease['period'] == 'Active Lease')
                        ? 'Ongoing'
                        : lease['period'].toString(),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ],
              ),
            ),

            // Right Status Badge & Chevron
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: statusTextColor,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF94A3B8),
                  size: 20,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ===========================================================================
  // BOTTOM NAVIGATION BAR
  // ===========================================================================
  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: const Color(0xFFE2E8F0).withOpacity(0.9),
            width: 1.0,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(Icons.home_outlined, 'Overview', onTap: () {
                Navigator.pushReplacementNamed(context, AppRoutes.home);
              }),
              _buildNavItem(Icons.apartment_outlined, 'Rooms', onTap: () {
                Navigator.pushReplacementNamed(context, AppRoutes.landlordRooms);
              }),
              _buildNavItem(Icons.credit_card_outlined, 'Payments', onTap: () {
                Navigator.pushReplacementNamed(context, AppRoutes.landlordPayments);
              }),
              _buildNavItem(Icons.more_horiz_rounded, 'More', isSelected: true, onTap: () {}),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, {bool isSelected = false, required VoidCallback onTap}) {
    const activeColor = Color(0xFF009FD6);
    const inactiveColor = Color(0xFF94A3B8);

    return InkWell(
      onTap: onTap,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: isSelected ? activeColor : inactiveColor,
            size: 24,
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.0,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? activeColor : inactiveColor,
            ),
          ),
        ],
      ),
    );
  }
}

