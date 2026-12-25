import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../onboarding/presentation/widgets/staylo_logo.dart';
import '../../data/repositories/maintenance_repository.dart';

/// Screen: Landlord Maintenance Tickets
/// - Top bar: StayLo brand logo, notification bell, profile avatar
/// - Header: "Maintenance management", "Maintenance tickets"
/// - 3 Stat cards: Open, In progress, Resolved (from PostgreSQL)
/// - Filter chips: "All tickets", "Open", "Resolved"
/// - Interactive status updates: Tapping "Start work" / "Mark resolved" updates backend state & counters
/// - Bottom navigation bar matching StayLo navigation
class LandlordMaintenanceScreen extends StatefulWidget {
  const LandlordMaintenanceScreen({super.key});

  @override
  State<LandlordMaintenanceScreen> createState() => _LandlordMaintenanceScreenState();
}

class _LandlordMaintenanceScreenState extends State<LandlordMaintenanceScreen> {
  int _selectedFilterIndex = 0; // 0: All tickets, 1: Open, 2: Resolved
  final List<String> _filters = const ['All tickets', 'Open', 'Resolved'];

  List<Map<String, dynamic>> _ticketsList = [];
  int _serverOpenCount = 0;
  int _serverInProgressCount = 0;
  int _serverResolvedCount = 0;
  bool _isLoading = false;
  String _initials = 'L';

  @override
  void initState() {
    super.initState();
    _fetchCurrentUser();
    _fetchTickets();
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

  Future<void> _fetchTickets() async {
    setState(() => _isLoading = true);
    try {
      final res = await MaintenanceRepository().getTickets();
      if (mounted) {
        setState(() {
          _ticketsList = res.tickets.map((t) => t.toMap()).toList();
          _serverOpenCount = res.summary.openCount;
          _serverInProgressCount = res.summary.inProgressCount;
          _serverResolvedCount = res.summary.resolvedCount;
        });
      }
    } catch (_) {
      // Leave current state untouched if network fails
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  int get _openCount => _serverOpenCount;
  int get _inProgressCount => _serverInProgressCount;
  int get _resolvedCount => _serverResolvedCount;

  List<Map<String, dynamic>> get _filteredTickets {
    if (_selectedFilterIndex == 1) {
      return _ticketsList.where((t) => t['status'] == 'OPEN' || t['status'] == 'IN PROGRESS').toList();
    } else if (_selectedFilterIndex == 2) {
      return _ticketsList.where((t) => t['status'] == 'RESOLVED').toList();
    }
    return _ticketsList;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA),
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _fetchTickets,
          color: const Color(0xFF009FD6),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 32.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Top Bar (Logo + Bell + Avatar)
                _buildTopBar(),
                const SizedBox(height: 20.0),

                // 2. Header: Eyebrow + Title
                _buildHeader(),
                const SizedBox(height: 20.0),

                // 3. Three Stat Cards (Open, In progress, Resolved)
                _buildStatCardsRow(),
                const SizedBox(height: 20.0),

                // 4. Filter Chips Row (All tickets, Open, Resolved)
                _buildFilterChipsRow(),
                const SizedBox(height: 18.0),

                // 5. Maintenance Tickets List
                if (_isLoading && _ticketsList.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40.0),
                    child: Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF009FD6)),
                      ),
                    ),
                  )
                else if (_filteredTickets.isEmpty)
                  _buildEmptyState()
                else
                  ..._filteredTickets.map((ticket) => _buildTicketCard(ticket)),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  /// Top App Bar Header with StayLo Logo, Bell notification, and AM Avatar
  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // StayLo Logo
        const SizedBox(
          height: 44,
          child: StayLoLogo(size: 42),
        ),

        // Action controls (Bell + AM Avatar)
        Row(
          children: [
            InkWell(
              onTap: () => _showNotificationSheet(),
              borderRadius: BorderRadius.circular(14),
              child: Container(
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
            ),
            const SizedBox(width: 10),

            // Profile Avatar
            InkWell(
              onTap: () {
                Navigator.pushReplacementNamed(context, AppRoutes.landlordHome);
              },
              borderRadius: BorderRadius.circular(22),
              child: Container(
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
            ),
          ],
        ),
      ],
    );
  }

  /// Header with "Maintenance management" eyebrow and "Maintenance tickets" title
  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const [
        Text(
          'Maintenance management',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
        SizedBox(height: 4.0),
        Text(
          'Maintenance tickets',
          style: TextStyle(
            fontSize: 27.0,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
            letterSpacing: -0.6,
          ),
        ),
      ],
    );
  }

  /// 3 Stat Cards (Open, In progress, Resolved) matching the screenshot
  Widget _buildStatCardsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard('$_openCount', 'Open'),
        ),
        const SizedBox(width: 12.0),
        Expanded(
          child: _buildStatCard('$_inProgressCount', 'In progress'),
        ),
        const SizedBox(width: 12.0),
        Expanded(
          child: _buildStatCard('$_resolvedCount', 'Resolved'),
        ),
      ],
    );
  }

  Widget _buildStatCard(String count, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            count,
            style: const TextStyle(
              fontSize: 28.0,
              fontWeight: FontWeight.w800,
              color: Color(0xFF009FD6),
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.0,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  /// Filter Chips (All tickets, Open, Resolved)
  Widget _buildFilterChipsRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: List.generate(_filters.length, (index) {
          final isSelected = _selectedFilterIndex == index;
          final filter = _filters[index];
          return Padding(
            padding: const EdgeInsets.only(right: 10.0),
            child: InkWell(
              onTap: () => setState(() => _selectedFilterIndex = index),
              borderRadius: BorderRadius.circular(20.0),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 7.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20.0),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF009FD6) : const Color(0xFFE2E8F0),
                    width: isSelected ? 1.5 : 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.015),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Text(
                  filter,
                  style: TextStyle(
                    fontSize: 13.0,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? const Color(0xFF009FD6) : const Color(0xFF64748B),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  /// Ticket Card matching the user's uploaded screenshot
  Widget _buildTicketCard(Map<String, dynamic> ticket) {
    final status = (ticket['status']?.toString() ?? 'OPEN').toUpperCase();
    final priority = (ticket['priority']?.toString() ?? 'MEDIUM').toUpperCase();

    // Status badge colors
    Color statusBgColor;
    Color statusTextColor;
    switch (status) {
      case 'OPEN':
        statusBgColor = const Color(0xFFFFE4E6);
        statusTextColor = const Color(0xFFBE123C);
        break;
      case 'IN PROGRESS':
        statusBgColor = const Color(0xFFFEF3C7);
        statusTextColor = const Color(0xFFB45309);
        break;
      case 'RESOLVED':
      default:
        statusBgColor = const Color(0xFFDCFCE7);
        statusTextColor = const Color(0xFF15803D);
        break;
    }

    // Priority badge colors
    Color priorityBgColor;
    Color priorityTextColor;
    switch (priority) {
      case 'HIGH':
        priorityBgColor = const Color(0xFFFFE4E6);
        priorityTextColor = const Color(0xFFBE123C);
        break;
      case 'MEDIUM':
        priorityBgColor = const Color(0xFFFEF3C7);
        priorityTextColor = const Color(0xFFB45309);
        break;
      case 'LOW':
      default:
        priorityBgColor = const Color(0xFFDCFCE7);
        priorityTextColor = const Color(0xFF15803D);
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      padding: const EdgeInsets.all(22.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24.0),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: ID & Room, Title, and Horizontal Pill Status Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${ticket['id']} · ${ticket['room']}',
                      style: const TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF94A3B8),
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 5.0),
                    Text(
                      ticket['title']?.toString() ?? 'Maintenance issue',
                      style: const TextStyle(
                        fontSize: 19.0,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(20.0),
                ),
                alignment: Alignment.center,
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: statusTextColor,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16.0),

          // Subtle horizontal divider line
          const Divider(
            height: 1.0,
            thickness: 1.0,
            color: Color(0xFFF1F5F9),
          ),
          const SizedBox(height: 18.0),

          // Bottom Row: Priority Capsule Badge + Action Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Priority capsule badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 5.5),
                decoration: BoxDecoration(
                  color: priorityBgColor,
                  borderRadius: BorderRadius.circular(20.0),
                ),
                child: Text(
                  priority,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: priorityTextColor,
                    letterSpacing: 0.6,
                  ),
                ),
              ),

              // Action button (if applicable)
              if (status == 'OPEN')
                InkWell(
                  onTap: () async {
                    final rawId = (ticket['rawId'] ?? ticket['id']).toString();
                    setState(() {
                      ticket['status'] = 'IN PROGRESS';
                    });
                    try {
                      await MaintenanceRepository().updateTicketStatus(
                        ticketId: rawId,
                        status: 'IN_PROGRESS',
                      );
                      _fetchTickets();
                    } catch (_) {}
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Work started on ${ticket['id']} (${ticket['room']})!'),
                          backgroundColor: const Color(0xFF009FD6),
                        ),
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(14.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(14.0),
                    ),
                    child: const Text(
                      'Start work',
                      style: TextStyle(
                        color: Color(0xFF009FD6),
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              else if (status == 'IN PROGRESS')
                InkWell(
                  onTap: () async {
                    final rawId = (ticket['rawId'] ?? ticket['id']).toString();
                    setState(() {
                      ticket['status'] = 'RESOLVED';
                    });
                    try {
                      await MaintenanceRepository().updateTicketStatus(
                        ticketId: rawId,
                        status: 'RESOLVED',
                      );
                      _fetchTickets();
                    } catch (_) {}
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${ticket['id']} marked as RESOLVED!'),
                          backgroundColor: const Color(0xFF15803D),
                        ),
                      );
                    }
                  },
                  borderRadius: BorderRadius.circular(14.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F9FF),
                      borderRadius: BorderRadius.circular(14.0),
                    ),
                    child: const Text(
                      'Mark resolved',
                      style: TextStyle(
                        color: Color(0xFF009FD6),
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final isAllEmpty = _selectedFilterIndex == 0 && _ticketsList.isEmpty;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          const Icon(Icons.check_circle_outline_rounded, size: 48, color: Color(0xFF94A3B8)),
          const SizedBox(height: 12),
          Text(
            isAllEmpty ? 'No maintenance tickets yet' : 'No tickets found',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 4),
          Text(
            isAllEmpty
                ? 'Maintenance requests submitted by your renters will appear here.'
                : 'There are no maintenance requests matching this filter.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  void _showNotificationSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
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
              const SizedBox(height: 20),
              const Text(
                'Notifications',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 12),
              Text(
                (_openCount + _inProgressCount) > 0
                    ? '• $_openCount open maintenance request(s)\n• $_inProgressCount ticket(s) currently in progress\n• $_resolvedCount resolved ticket(s)'
                    : 'No open maintenance requests.',
                style: const TextStyle(fontSize: 14, color: Color(0xFF64748B), height: 1.5),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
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
        );
      },
    );
  }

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
                Navigator.pushReplacementNamed(context, AppRoutes.landlordHome);
              }),
              _buildNavItem(Icons.apartment_outlined, 'Rooms', onTap: () {
                Navigator.pushReplacementNamed(context, AppRoutes.landlordRooms);
              }),
              _buildNavItem(Icons.credit_card_outlined, 'Payments', onTap: () {
                Navigator.pushReplacementNamed(context, AppRoutes.landlordPayments);
              }),
              _buildNavItem(Icons.more_horiz_rounded, 'More', isSelected: true, onTap: () {
                Navigator.pushReplacementNamed(context, AppRoutes.home);
              }),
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

