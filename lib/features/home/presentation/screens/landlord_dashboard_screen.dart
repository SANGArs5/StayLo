import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../onboarding/presentation/widgets/staylo_logo.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/invoice_model.dart';
import '../../data/models/room_model.dart';
import '../../data/repositories/dashboard_repository.dart';
import '../../data/repositories/invoices_repository.dart';
import '../../data/repositories/rooms_repository.dart';
import '../widgets/add_invoice_modal_sheet.dart';
import '../widgets/add_room_modal_sheet.dart';
import '../widgets/invoice_details_modal_sheet.dart';

/// Screen: Landlord Dashboard
/// - Overview Tab: Header, Financial card, 2x2 property grid, occupancy stats, review banner
/// - Rooms Tab: Top bar, "+ Add room", 3 stat cards (Total, Available, Maintenance), Room cards
/// - Payments Tab: Receipt slips review & actions
/// - More Tab: Landlord profile, statistics, and logout
class LandlordDashboardScreen extends StatefulWidget {
  final int initialTabIndex;

  const LandlordDashboardScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<LandlordDashboardScreen> createState() => _LandlordDashboardScreenState();
}

class _LandlordDashboardScreenState extends State<LandlordDashboardScreen> {
  late int _currentTabIndex;

  final DashboardRepository _dashboardRepository = DashboardRepository();
  LandlordDashboardModel? _dashboardData;
  UserModel? _currentUser;
  bool _isLoadingDashboard = false;

  final RoomsRepository _roomsRepository = RoomsRepository();
  bool _isLoadingRooms = false;
  String? _roomsError;
  RoomSummary _roomSummary = const RoomSummary(total: 0, available: 0, occupied: 0, maintenance: 0);

  // Active rooms dataset matching the landlord rooms design
  late List<Map<String, dynamic>> _roomsList;

  // Active invoices dataset matching the Payments & invoices design
  int _invoiceFilterIndex = 0; // 0: All, 1: Pending, 2: Paid, 3: Rejected
  final List<String> _invoiceFilters = const ['All', 'Pending', 'Paid', 'Rejected'];
  int _collectedAmount = 0;
  int _outstandingAmount = 0;
  late List<Map<String, dynamic>> _invoicesList;

  bool _isLoadingInvoices = false;
  String? _invoicesError;

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts[0].isEmpty) return 'L';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
  }

  @override
  void initState() {
    super.initState();
    _currentTabIndex = widget.initialTabIndex;
    _roomsList = [];
    _invoicesList = [];
    _fetchCurrentUser();
    _fetchDashboardData();
    _fetchRooms();
    _fetchInvoices();
  }

  Future<void> _fetchCurrentUser() async {
    try {
      final user = await AuthRepository().getCachedUser();
      if (user != null && mounted) {
        setState(() => _currentUser = user);
      }
    } catch (_) {}
  }

  Future<void> _fetchDashboardData() async {
    setState(() => _isLoadingDashboard = true);
    try {
      final data = await _dashboardRepository.getLandlordDashboard();
      if (mounted) {
        setState(() {
          _dashboardData = data;
          _currentUser = data.profile;
          _collectedAmount = data.financial.collected.toInt();
          _outstandingAmount = data.financial.outstanding.toInt();
        });
      }
    } catch (_) {
      // Retain fallback offline values
    } finally {
      if (mounted) setState(() => _isLoadingDashboard = false);
    }
  }

  Future<void> _fetchInvoices() async {
    setState(() {
      _isLoadingInvoices = true;
      _invoicesError = null;
    });
    try {
      final res = await InvoicesRepository().getInvoices();
      if (mounted) {
        setState(() {
          _invoicesList = res.invoices.map((inv) => inv.toMap()).toList();
          _collectedAmount = res.summary.collectedTotal.toInt();
          _outstandingAmount = res.summary.outstandingTotal.toInt();
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _invoicesError = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _invoicesError = 'Could not load invoices. Check your network.');
      }
    } finally {
      if (mounted) setState(() => _isLoadingInvoices = false);
    }
  }

  List<Map<String, dynamic>> get _filteredInvoices {
    if (_invoiceFilterIndex == 1) {
      return _invoicesList.where((inv) => (inv['status']?.toString() ?? '').toUpperCase() == 'PENDING').toList();
    } else if (_invoiceFilterIndex == 2) {
      return _invoicesList.where((inv) => (inv['status']?.toString() ?? '').toUpperCase() == 'PAID').toList();
    } else if (_invoiceFilterIndex == 3) {
      return _invoicesList.where((inv) => (inv['status']?.toString() ?? '').toUpperCase() == 'REJECTED').toList();
    }
    return _invoicesList;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FA),
      body: SafeArea(
        bottom: false,
        child: _buildCurrentTab(),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildCurrentTab() {
    switch (_currentTabIndex) {
      case 0:
        return _buildOverviewTab();
      case 1:
        return _buildRoomsTab();
      case 2:
        return _buildPaymentsTab();
      case 3:
        return _buildMoreTab();
      default:
        return _buildOverviewTab();
    }
  }

  // ===========================================================================
  // TAB 1: OVERVIEW (Main Landlord Dashboard)
  // ===========================================================================
  Future<void> _refreshOverview() async {
    await Future.wait([
      _fetchDashboardData(),
      _fetchRooms(),
      _fetchInvoices(),
    ]);
  }

  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: _refreshOverview,
      color: const Color(0xFF009FD6),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 48.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Top App Bar Header
            _buildTopBar(),
            const SizedBox(height: 20.0),

            // 2. Greeting & Title
            _buildGreetingHeader(),
            const SizedBox(height: 20.0),

            // 3. Expected This Month Financial Card
            _buildFinancialCard(),
            const SizedBox(height: 26.0),

            // 4. Section: Manage / Your property
            _buildManageSection(),
            const SizedBox(height: 26.0),

            // 5. Section: Portfolio / Occupancy overview
            _buildOccupancySection(),
            const SizedBox(height: 16.0),

            // 6. Action Banner: payment slips to review
            _buildPaymentReviewBanner(),
          ],
        ),
      ),
    );
  }

  /// Top Bar with StayLo Logo on left, Notification & Profile Avatar on right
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
            // Notification Bell with unread badge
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
              onTap: () => setState(() => _currentTabIndex = 3),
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
                  _getInitials(_currentUser?.fullName ?? ''),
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

  /// Greeting "Good morning, [Name]" and "Your rentals at a glance."
  Widget _buildGreetingHeader() {
    final firstName = _currentUser?.fullName.isNotEmpty == true
        ? _currentUser!.fullName.trim().split(RegExp(r'\s+')).first
        : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          firstName.isNotEmpty ? 'Good morning, $firstName' : 'Good morning',
          style: const TextStyle(
            fontSize: 14.0,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 6.0),
        const Text(
          'Your rentals at a glance.',
          style: TextStyle(
            fontSize: 27.0,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
            letterSpacing: -0.6,
            height: 1.15,
          ),
        ),
      ],
    );
  }

  /// Primary Cyan Financial Card: Expected, Progress bar, 3 stats
  Widget _buildFinancialCard() {
    final expected = (_dashboardData?.financial.expectedMonthly ?? 0.0).toInt();
    final collected = (_dashboardData?.financial.collected ?? _collectedAmount.toDouble()).toInt();
    final outstanding = (_dashboardData?.financial.outstanding ?? _outstandingAmount.toDouble()).toInt();
    final paidPercent = _dashboardData?.financial.paidPercentage ??
        ((collected + outstanding) > 0
            ? ((collected * 100) / (collected + outstanding)).round().clamp(0, 100)
            : 0);

    final now = DateTime.now();
    final months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    final currentMonthLabel = '${months[now.month - 1]} ${now.year}';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.0),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF00A2D9),
            Color(0xFF0083B8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF009FD6).withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24.0),
        child: Stack(
          children: [
            // Decorative background concentric curved arcs in the top right
            Positioned(
              right: -30,
              top: -30,
              child: CustomPaint(
                size: const Size(220, 220),
                painter: _DecorativeCardArcPainter(),
              ),
            ),

            // Card Content
            Padding(
              padding: const EdgeInsets.all(22.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top row: "Expected this month" & Month pill
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Expected this month',
                        style: TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14.0,
                          vertical: 5.0,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.18),
                          borderRadius: BorderRadius.circular(20.0),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.25),
                            width: 1.0,
                          ),
                        ),
                        child: Text(
                          currentMonthLabel,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.95),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10.0),

                  // Big Currency Amount
                  Text(
                    '\$${_formatNumber(expected)}',
                    style: const TextStyle(
                      fontSize: 35.0,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 16.0),

                  // Progress Bar
                  Container(
                    height: 6.5,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.24),
                      borderRadius: BorderRadius.circular(3.5),
                    ),
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: (paidPercent / 100.0).clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(3.5),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16.0),

                  // 3 Stat Columns: Collected | Outstanding | Paid
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildFinancialStatCol('\$${_formatNumber(collected)}', 'Collected'),
                      _buildFinancialStatCol('\$${_formatNumber(outstanding)}', 'Outstanding'),
                      _buildFinancialStatCol('$paidPercent%', 'Paid'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinancialStatCol(String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16.0,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 3.0),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w500,
            color: Colors.white.withOpacity(0.78),
          ),
        ),
      ],
    );
  }

  /// Section: "Manage" / "Your property" (2x2 Grid)
  /// Clicking "Rooms" switches directly to the Rooms screen (Tab 1)!
  Widget _buildManageSection() {
    final totalRooms = _dashboardData?.rooms.total ?? _roomSummary.total;
    final occupiedRooms = _dashboardData?.rooms.occupied ?? _roomSummary.occupied;
    final activeLeases = _dashboardData?.activeLeasesCount ?? 0;
    final awaitingInvoices = _dashboardData?.awaitingInvoicesCount ??
        _invoicesList.where((inv) => (inv['status']?.toString() ?? '').toUpperCase() == 'PENDING').length;
    final openMaintenance = _dashboardData?.openMaintenanceCount ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Manage',
          style: TextStyle(
            fontSize: 13.0,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 4.0),
        const Text(
          'Your property',
          style: TextStyle(
            fontSize: 22.0,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 14.0),

        // 2x2 Grid
        Row(
          children: [
            Expanded(
              child: _buildManageCard(
                icon: Icons.apartment_rounded,
                iconColor: const Color(0xFF0284C7),
                iconBg: const Color(0xFFE0F2FE),
                title: 'Rooms',
                subtitle: '$totalRooms total · $occupiedRooms occupied',
                onTap: () {
                  setState(() => _currentTabIndex = 1);
                },
              ),
            ),
            const SizedBox(width: 14.0),
            Expanded(
              child: _buildManageCard(
                icon: Icons.description_outlined,
                iconColor: const Color(0xFF9333EA),
                iconBg: const Color(0xFFF3E8FF),
                title: 'Leases',
                subtitle: '$activeLeases active agreements',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.landlordLeases);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 14.0),
        Row(
          children: [
            Expanded(
              child: _buildManageCard(
                icon: Icons.receipt_long_outlined,
                iconColor: const Color(0xFFD97706),
                iconBg: const Color(0xFFFEF3C7),
                title: 'Invoices',
                subtitle: '$awaitingInvoices awaiting payment',
                onTap: () => setState(() => _currentTabIndex = 2),
              ),
            ),
            const SizedBox(width: 14.0),
            Expanded(
              child: _buildManageCard(
                icon: Icons.edit_outlined,
                iconColor: const Color(0xFFE11D48),
                iconBg: const Color(0xFFFFE4E6),
                title: 'Maintenance',
                subtitle: '$openMaintenance open requests',
                onTap: () {
                  Navigator.pushNamed(context, AppRoutes.landlordMaintenance);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Individual clean white card for the 2x2 Manage grid
  Widget _buildManageCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20.0),
      child: Container(
        padding: const EdgeInsets.all(16.0),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: squircle icon badge & chevron
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10.0),
                  ),
                  child: Icon(
                    icon,
                    color: iconColor,
                    size: 20,
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF94A3B8),
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 14.0),

            // Card title
            Text(
              title,
              style: const TextStyle(
                fontSize: 16.0,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 4.0),

            // Card subtitle
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w400,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Section: "Portfolio" / "Occupancy overview" (3 stat cards in a row)
  Widget _buildOccupancySection() {
    final totalRooms = _dashboardData?.rooms.total ?? _roomSummary.total;
    final occupiedRooms = _dashboardData?.rooms.occupied ?? _roomSummary.occupied;
    final availableRooms = _dashboardData?.rooms.available ?? _roomSummary.available;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Portfolio',
          style: TextStyle(
            fontSize: 13.0,
            fontWeight: FontWeight.w600,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 4.0),
        const Text(
          'Occupancy overview',
          style: TextStyle(
            fontSize: 22.0,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 14.0),

        // 3 Stat Cards in a row
        Row(
          children: [
            Expanded(
              child: _buildStatCard('$totalRooms', 'Total rooms'),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: _buildStatCard('$occupiedRooms', 'Occupied'),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: _buildStatCard('$availableRooms', 'Available'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(String count, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18.0, horizontal: 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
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
              fontSize: 22.0,
              fontWeight: FontWeight.w700,
              color: Color(0xFF009FD6),
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            label,
            textAlign: TextAlign.center,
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

  /// Action Banner: "N payment slips to review" with [ Review ] button
  Widget _buildPaymentReviewBanner() {
    final pendingSlips = _dashboardData?.pendingPaymentSlipsCount ?? 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 14.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE0F2FE),
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: const Icon(
              Icons.credit_card_outlined,
              color: Color(0xFF0284C7),
              size: 22,
            ),
          ),
          const SizedBox(width: 12.0),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$pendingSlips payment slips to review',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2.0),
                const Text(
                  'Verify receipts before marking invoices paid.',
                  style: TextStyle(
                    fontSize: 11.2,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10.0),
          InkWell(
            onTap: () => setState(() => _currentTabIndex = 2),
            borderRadius: BorderRadius.circular(20.0),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 7.0,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20.0),
                border: Border.all(
                  color: const Color(0xFF009FD6),
                  width: 1.2,
                ),
              ),
              child: const Text(
                'Review',
                style: TextStyle(
                  color: Color(0xFF009FD6),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _fetchRooms() async {
    setState(() {
      _isLoadingRooms = true;
      _roomsError = null;
    });
    try {
      final res = await _roomsRepository.getRooms();
      if (!mounted) return;
      setState(() {
        _roomsList = res.rooms.map((r) => r.toMap()).toList();
        _roomSummary = res.summary;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _roomsError = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _roomsError = 'Could not load rooms. Check your network.');
    } finally {
      if (mounted) setState(() => _isLoadingRooms = false);
    }
  }

  // ===========================================================================
  // TAB 2: ROOM MANAGEMENT SCREEN (Faithful match to User's Room screenshot)
  // ===========================================================================
  Widget _buildRoomsTab() {
    return RefreshIndicator(
      onRefresh: _fetchRooms,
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

            // 2. Room management Title & [+ Add room] button
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Room management',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 4.0),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Your rooms',
                      style: TextStyle(
                        fontSize: 28.0,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                        letterSpacing: -0.6,
                      ),
                    ),
                    InkWell(
                      onTap: () => _showAddRoomDialog(),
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
                              'Add room',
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
            ),
            const SizedBox(height: 18.0),

            // 3. Three Stat Cards (Total | Available | Maintenance)
            Row(
              children: [
                Expanded(child: _buildRoomStatCard('${_roomSummary.total}', 'Total')),
                const SizedBox(width: 12.0),
                Expanded(child: _buildRoomStatCard('${_roomSummary.available}', 'Available')),
                const SizedBox(width: 12.0),
                Expanded(child: _buildRoomStatCard('${_roomSummary.maintenance}', 'Maintenance')),
              ],
            ),
            const SizedBox(height: 22.0),

            // 4. Loading / Error / Empty / Room Cards List
            if (_isLoadingRooms && _roomsList.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40.0),
                child: Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF009FD6)),
                  ),
                ),
              )
            else if (_roomsError != null && _roomsList.isEmpty)
              Container(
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
                      _roomsError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF9F1239), fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _fetchRooms,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE11D48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Try Again', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              )
            else if (_roomsList.isEmpty)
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
                      child: const Icon(Icons.meeting_room_outlined, color: Color(0xFF009FD6), size: 28),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No rooms registered yet',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tap "+ Add room" above to register your first rental unit.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                    ),
                  ],
                ),
              )
            else
              ..._roomsList.map((room) => _buildRoomCard(room)),
          ],
        ),
      ),
    );
  }

  Widget _buildRoomStatCard(String count, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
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
              fontSize: 22.0,
              fontWeight: FontWeight.w700,
              color: Color(0xFF009FD6),
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomImagePlaceholder(String number, bool isOccupied, bool isAvailable) {
    return Container(
      height: 165.0,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE2E8F0), Color(0xFFCBD5E1)],
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isOccupied
                  ? Icons.bed_outlined
                  : isAvailable
                      ? Icons.hotel_outlined
                      : Icons.construction_outlined,
              size: 40,
              color: const Color(0xFF64748B),
            ),
            const SizedBox(height: 6),
            Text(
              number,
              style: const TextStyle(
                color: Color(0xFF64748B),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Individual Room Card matching the provided screenshot
  Widget _buildRoomCard(Map<String, dynamic> room) {
    final status = (room['status']?.toString() ?? 'AVAILABLE').toUpperCase();
    final isOccupied = status == 'OCCUPIED';
    final isAvailable = status == 'AVAILABLE';

    Color statusBgColor;
    Color statusTextColor;

    if (isOccupied) {
      statusBgColor = const Color(0xFFFEF3C7);
      statusTextColor = const Color(0xFFD97706);
    } else if (isAvailable) {
      statusBgColor = const Color(0xFFDCFCE7);
      statusTextColor = const Color(0xFF16A34A);
    } else {
      statusBgColor = const Color(0xFFFFE4E6);
      statusTextColor = const Color(0xFFE11D48);
    }

    final roomNumber = room['number']?.toString() ??
        room['room_number']?.toString() ??
        room['roomNumber']?.toString() ??
        'Room';
    final buildingName = room['building']?.toString() ??
        room['building_name']?.toString() ??
        room['buildingName']?.toString() ??
        '';
    final renterName = room['renter']?.toString() ??
        room['renterName']?.toString() ??
        'No renter';
    final price = room['price']?.toString() ??
        room['monthly_rent']?.toString() ??
        room['monthlyRent']?.toString() ??
        '0';
    final rawImageUrl = room['imageUrl']?.toString() ??
        room['image_url']?.toString();

    final hasImage = rawImageUrl != null && rawImageUrl.trim().isNotEmpty;
    final resolvedImageUrl = hasImage
        ? (rawImageUrl.startsWith('http://') || rawImageUrl.startsWith('https://')
            ? rawImageUrl
            : '${ApiConstants.baseUrl.replaceAll('/api/v1', '')}$rawImageUrl')
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 22.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.0),
        border: Border.all(
          color: const Color(0xFFE2E8F0).withOpacity(0.85),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Room Photo
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(21.0)),
            child: SizedBox(
              height: 165.0,
              width: double.infinity,
              child: hasImage
                  ? Image.network(
                      resolvedImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return _buildRoomImagePlaceholder(roomNumber, isOccupied, isAvailable);
                      },
                    )
                  : _buildRoomImagePlaceholder(roomNumber, isOccupied, isAvailable),
            ),
          ),

          // Card Details
          Padding(
            padding: const EdgeInsets.fromLTRB(18.0, 16.0, 18.0, 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Room Title & Status Tag
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      roomNumber,
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10.0,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: statusTextColor,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3.0),

                // Building Name
                Text(
                  buildingName,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 14.0),

                // Price and Tenant Name
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '\$$price',
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF009FD6),
                            ),
                          ),
                          const TextSpan(
                            text: ' / month',
                            style: TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      renterName,
                      style: const TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14.0),

                // Two Outlined Action Buttons: [ Edit ] and [ Manage ]
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 38.0,
                        child: OutlinedButton(
                          onPressed: () => _showEditRoomSheet(room),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: Color(0xFFE2E8F0),
                              width: 1.0,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            foregroundColor: const Color(0xFF1E293B),
                          ),
                          child: const Text(
                            'Edit',
                            style: TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: SizedBox(
                        height: 38.0,
                        child: OutlinedButton(
                          onPressed: () => _showManageRoomSheet(room),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(
                              color: Color(0xFFE2E8F0),
                              width: 1.0,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0),
                            ),
                            foregroundColor: const Color(0xFF1E293B),
                          ),
                          child: const Text(
                            'Manage',
                            style: TextStyle(
                              fontSize: 13.0,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // BOTTOM NAVIGATION BAR (Overview, Rooms, Payments, More)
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
              _buildNavItem(0, Icons.home_outlined, Icons.home_rounded, 'Overview'),
              _buildNavItem(1, Icons.apartment_outlined, Icons.apartment_rounded, 'Rooms'),
              _buildNavItem(2, Icons.credit_card_outlined, Icons.credit_card_outlined, 'Payments'),
              _buildNavItem(3, Icons.more_horiz_rounded, Icons.more_horiz_rounded, 'More'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData unselectedIcon, IconData selectedIcon, String label) {
    final isSelected = _currentTabIndex == index;
    const activeColor = Color(0xFF009FD6);
    const inactiveColor = Color(0xFF94A3B8);

    return InkWell(
      onTap: () => setState(() => _currentTabIndex = index),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            isSelected ? selectedIcon : unselectedIcon,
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

  // ===========================================================================
  // TAB 3: PAYMENTS VIEW (Payments & Invoices management)
  // Faithful match to the Landlord "Payments & invoices" screenshot
  // ===========================================================================
  Widget _buildPaymentsTab() {
    return RefreshIndicator(
      onRefresh: _fetchInvoices,
      color: const Color(0xFF009FD6),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 32.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // 1. Top App Bar Header (StayLo logo + Bell + AM Avatar)
          _buildTopBar(),
          const SizedBox(height: 20.0),

          // 2. Invoice management Title & [+ Invoice] button
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Invoice management',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 4.0),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Payments & invoices',
                    style: TextStyle(
                      fontSize: 27.0,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                      letterSpacing: -0.6,
                    ),
                  ),
                  InkWell(
                    onTap: () => _showAddInvoiceModal(),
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
                            'Invoice',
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
          ),
          const SizedBox(height: 20.0),

          // 3. Collected & Outstanding Summary Stat Cards
          Row(
            children: [
              Expanded(
                child: _buildSummaryStatCard('Collected', '\$${_formatNumber(_collectedAmount)}'),
              ),
              const SizedBox(width: 14.0),
              Expanded(
                child: _buildSummaryStatCard('Outstanding', '\$${_formatNumber(_outstandingAmount)}'),
              ),
            ],
          ),
          const SizedBox(height: 20.0),

          // 4. Filter Chips (All, Pending, Paid, Rejected)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: List.generate(_invoiceFilters.length, (index) {
                final isSelected = _invoiceFilterIndex == index;
                final filter = _invoiceFilters[index];
                return Padding(
                  padding: const EdgeInsets.only(right: 10.0),
                  child: InkWell(
                    onTap: () => setState(() => _invoiceFilterIndex = index),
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
                            color: Colors.black.withOpacity(0.02),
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
          ),
          const SizedBox(height: 18.0),

          // 5. Invoices List Cards
          if (_isLoadingInvoices && _invoicesList.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40.0),
              child: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF009FD6)),
                ),
              ),
            )
          else if (_invoicesError != null && _invoicesList.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20.0),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F2),
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: const Color(0xFFFECDD3)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFE11D48), size: 36),
                  const SizedBox(height: 8),
                  Text(
                    _invoicesError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Color(0xFF9F1239), fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _fetchInvoices,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE11D48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Try Again', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            )
          else if (_filteredInvoices.isEmpty)
            _buildEmptyInvoicesView()
          else
            ..._filteredInvoices.map((inv) => _buildInvoiceCard(inv)),
        ],
        ),
      ),
    );
  }

  Widget _buildSummaryStatCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.0),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24.0,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceCard(Map<String, dynamic> inv) {
    final status = (inv['status'] as String? ?? 'PENDING').toUpperCase();
    final isPending = status == 'PENDING';

    Color statusBgColor;
    Color statusTextColor;

    switch (status) {
      case 'PENDING':
        statusBgColor = const Color(0xFFFEF3C7);
        statusTextColor = const Color(0xFFB45309);
        break;
      case 'PAID':
        statusBgColor = const Color(0xFFDCFCE7);
        statusTextColor = const Color(0xFF15803D);
        break;
      case 'REJECTED':
      default:
        statusBgColor = const Color(0xFFFFE4E6);
        statusTextColor = const Color(0xFFBE123C);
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
          // Top Row: INV-ID, Renter & Status Badge Capsule
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    inv['id'] as String? ?? '',
                    style: const TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF94A3B8),
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 5.0),
                  Text(
                    inv['renter'] as String? ?? 'Tenant',
                    style: const TextStyle(
                      fontSize: 20.0,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                      letterSpacing: -0.4,
                    ),
                  ),
                ],
              ),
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

          // Horizontal subtle separator line
          const Divider(
            height: 1.0,
            thickness: 1.0,
            color: Color(0xFFF1F5F9),
          ),
          const SizedBox(height: 16.0),

          // Middle Row: Room, Due Date, and Amount
          Row(
            children: [
              Text(
                inv['room'] as String? ?? 'Room',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(width: 40.0),
              Text(
                inv['due'] as String? ?? 'Due date',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
              const Spacer(),
              Text(
                inv['amount'] as String? ?? '\$0',
                style: const TextStyle(
                  fontSize: 21.0,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20.0),

          // Bottom Action Row
          if (isPending)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showInvoiceDetailsSheet(inv),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF7DD3FC), width: 1.2),
                      backgroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.0),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13.0),
                      elevation: 0,
                    ),
                    child: const Text(
                      'View invoice',
                      style: TextStyle(
                        color: Color(0xFF009FD6),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12.0),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showVerifyPaymentSheet(inv),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF009FD6),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.0),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13.0),
                    ),
                    child: const Text(
                      'Verify payment',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _showInvoiceDetailsSheet(inv),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFBAE6FD), width: 1.2),
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.0),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 13.0),
                  elevation: 0,
                ),
                child: const Text(
                  'View invoice',
                  style: TextStyle(
                    color: Color(0xFF009FD6),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyInvoicesView() {
    final isAllEmpty = _invoiceFilterIndex == 0 && _invoicesList.isEmpty;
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
          const Icon(Icons.receipt_long_outlined, size: 48, color: Color(0xFF94A3B8)),
          const SizedBox(height: 12),
          Text(
            isAllEmpty ? 'No invoices yet' : 'No invoices found',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
          ),
          const SizedBox(height: 4),
          Text(
            isAllEmpty
                ? 'Tap "+ Invoice" above to issue your first monthly invoice.'
                : 'There are no invoices matching this filter.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int number) {
    return number.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );
  }

  void _showAddInvoiceModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddInvoiceModalSheet(
        onSave: (newInvoice) {
          _fetchInvoices();
          _fetchDashboardData();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Issued ${newInvoice['id']} for ${newInvoice['renter']} (${newInvoice['amount']})'),
              backgroundColor: const Color(0xFF009FD6),
            ),
          );
        },
      ),
    );
  }

  void _showVerifyPaymentSheet(Map<String, dynamic> inv) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 24.0),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Payment verification',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: Color(0xFF64748B)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Review receipt · ${inv['id']}',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
                      ),
                    ],
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(ctx),
                    child: const Text('Close', style: TextStyle(color: Color(0xFF009FD6), fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Tenant', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                        Text(inv['renter']?.toString() ?? 'Tenant', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Assigned Room', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                        Text(inv['room']?.toString() ?? 'Room', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Amount Paid', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                        Text(inv['amount']?.toString() ?? '\$0', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF009FD6))),
                      ],
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text('Method', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                        Text('KHQR / Bakong Transfer', style: TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1E293B))),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Receipt Status', style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                        Text(
                          (inv['paymentSlips'] is List && (inv['paymentSlips'] as List).isNotEmpty)
                              ? ((inv['paymentSlips'] as List).first['status']?.toString() ?? 'Submitted')
                              : 'Manual verification',
                          style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final rawId = (inv['rawId'] ?? inv['id']).toString();
                        setState(() {
                          inv['status'] = 'REJECTED';
                        });
                        Navigator.pop(ctx);
                        try {
                          await InvoicesRepository().verifyPayment(
                            invoiceId: rawId,
                            status: 'REJECTED',
                          );
                          await Future.wait([
                            _fetchInvoices(),
                            _fetchDashboardData(),
                          ]);
                        } catch (_) {}
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Payment rejected for ${inv['id']} (${inv['renter']})'),
                              backgroundColor: const Color(0xFFE11D48),
                            ),
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFE11D48)),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Reject slip', style: TextStyle(color: Color(0xFFE11D48), fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        final rawId = (inv['rawId'] ?? inv['id']).toString();
                        final amt = int.tryParse((inv['amount']?.toString() ?? '').replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                        setState(() {
                          inv['status'] = 'PAID';
                          _collectedAmount += amt;
                          _outstandingAmount = (_outstandingAmount - amt).clamp(0, 999999);
                        });
                        Navigator.pop(ctx);
                        try {
                          await InvoicesRepository().verifyPayment(
                            invoiceId: rawId,
                            status: 'PAID',
                          );
                          await Future.wait([
                            _fetchInvoices(),
                            _fetchDashboardData(),
                          ]);
                        } catch (_) {}
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Payment approved! ${inv['id']} marked as PAID.'),
                              backgroundColor: const Color(0xFF16A34A),
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF009FD6),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Approve & Mark Paid', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showInvoiceDetailsSheet(Map<String, dynamic> inv) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => InvoiceDetailsModalSheet(
        invoice: inv,
        onPaymentUploaded: () {
          setState(() {
            // Can reflect payment slip upload
          });
        },
      ),
    );
  }

  // ===========================================================================
  // TAB 4: MORE / ACCOUNT & TOOLS (Faithful match to User's More screenshot)
  // ===========================================================================
  Widget _buildMoreTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Top App Bar Header (StayLo logo + Bell + AM Avatar)
          _buildTopBar(),
          const SizedBox(height: 20.0),

          // 2. Header: "Account & tools" eyebrow + "More" title
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text(
                'Account & tools',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
              SizedBox(height: 4.0),
              Text(
                'More',
                style: TextStyle(
                  fontSize: 28.0,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                  letterSpacing: -0.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20.0),

          // 3. User Profile Card (Landlord profile)
          Container(
            padding: const EdgeInsets.all(20.0),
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
            child: Row(
              children: [
                Container(
                  width: 56.0,
                  height: 56.0,
                  decoration: const BoxDecoration(
                    color: Color(0xFF009FD6),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _getInitials(_currentUser?.fullName ?? ''),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18.0,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 16.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentUser?.fullName.isNotEmpty == true
                            ? _currentUser!.fullName
                            : 'Landlord',
                        style: const TextStyle(
                          fontSize: 18.0,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 3.0),
                      Text(
                        _currentUser?.email.isNotEmpty == true
                            ? 'Landlord · ${_currentUser!.email}'
                            : 'Landlord',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20.0),

          // 4. Grouped Navigation Menu Card (5 items matching screenshot)
          Container(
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
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24.0),
              child: Column(
                children: [
                  // Item 1: Lease assignments
                  _buildGroupedMenuItem(
                    icon: Icons.description_outlined,
                    iconBg: const Color(0xFFE0F2FE),
                    iconColor: const Color(0xFF0284C7),
                    title: 'Lease assignments',
                    onTap: () {
                      Navigator.pushNamed(context, AppRoutes.landlordLeases);
                    },
                  ),
                  _buildMenuDivider(),

                  // Item 2: Invoice management
                  _buildGroupedMenuItem(
                    icon: Icons.receipt_long_outlined,
                    iconBg: const Color(0xFFE0F2FE),
                    iconColor: const Color(0xFF0284C7),
                    title: 'Invoice management',
                    onTap: () {
                      setState(() => _currentTabIndex = 2);
                    },
                  ),
                  _buildMenuDivider(),

                  // Item 3: Maintenance tickets
                  _buildGroupedMenuItem(
                    icon: Icons.edit_outlined,
                    iconBg: const Color(0xFFE0F2FE),
                    iconColor: const Color(0xFF0284C7),
                    title: 'Maintenance tickets',
                    onTap: () {
                      Navigator.pushNamed(context, AppRoutes.landlordMaintenance);
                    },
                  ),
                  _buildMenuDivider(),

                  // Item 4: Rental statistics
                  _buildGroupedMenuItem(
                    icon: Icons.bar_chart_rounded,
                    iconBg: const Color(0xFFE0F2FE),
                    iconColor: const Color(0xFF0284C7),
                    title: 'Rental statistics',
                    onTap: () {
                      _showRentalStatisticsSheet();
                    },
                  ),
                  _buildMenuDivider(),

                  // Item 5: Secure logout
                  _buildGroupedMenuItem(
                    icon: Icons.more_horiz_rounded,
                    iconBg: const Color(0xFFFFE4E6),
                    iconColor: const Color(0xFFE11D48),
                    title: 'Secure logout',
                    isDestructive: true,
                    onTap: () {
                      _showLogoutDialog();
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupedMenuItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    bool isDestructive = false,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
        child: Row(
          children: [
            Container(
              width: 44.0,
              height: 44.0,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 22.0,
              ),
            ),
            const SizedBox(width: 16.0),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15.0,
                  fontWeight: FontWeight.w700,
                  color: isDestructive ? const Color(0xFFE11D48) : const Color(0xFF1E293B),
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFF94A3B8),
              size: 22.0,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuDivider() {
    return const Divider(
      height: 1.0,
      thickness: 1.0,
      color: Color(0xFFF1F5F9),
      indent: 18.0,
      endIndent: 18.0,
    );
  }

  void _showRentalStatisticsSheet() {
    final totalRooms = _dashboardData?.rooms.total ?? _roomSummary.total;
    final occupiedRooms = _dashboardData?.rooms.occupied ?? _roomSummary.occupied;
    final occRate = totalRooms > 0 ? ((occupiedRooms * 100) / totalRooms).round() : 0;
    final expectedMonthly = _dashboardData?.financial.expectedMonthly ?? 0.0;
    final paidPct = _dashboardData?.financial.paidPercentage ?? 0;
    final activeLeases = _dashboardData?.activeLeasesCount ?? 0;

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
                'Rental statistics',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  children: [
                    _buildStatRow('Occupancy Rate', '$occRate% ($occupiedRooms of $totalRooms)'),
                    const Divider(height: 20),
                    _buildStatRow('Expected Monthly Rent', '\$${expectedMonthly.toStringAsFixed(2)}'),
                    const Divider(height: 20),
                    _buildStatRow('Collection Progress', '$paidPct%'),
                    const Divider(height: 20),
                    _buildStatRow('Active Leases', '$activeLeases'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF009FD6),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Close', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
        Text(value, style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B), fontWeight: FontWeight.w700)),
      ],
    );
  }

  void _showLogoutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Secure logout', style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text('Are you sure you want to sign out of your StayLo landlord account?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await AuthRepository().logout();
              if (mounted) {
                Navigator.pushNamedAndRemoveUntil(context, AppRoutes.signIn, (route) => false);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Log out', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // INTERACTIVE BOTTOM SHEETS & MODALS
  // ===========================================================================
  void _showAddRoomDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return AddRoomModalSheet(
          onSave: (newRoom) {
            _fetchRooms();
            final name = newRoom['number']?.toString() ??
                newRoom['room_number']?.toString() ??
                'Room';
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('$name saved successfully!'),
                backgroundColor: const Color(0xFF009FD6),
              ),
            );
          },
        );
      },
    );
  }

  void _showEditRoomSheet(Map<String, dynamic> room) {
    final number = room['number']?.toString() ?? room['room_number']?.toString() ?? 'Room';
    final building = room['building']?.toString() ?? room['building_name']?.toString() ?? '';
    final price = room['price']?.toString() ?? room['monthly_rent']?.toString() ?? '0';
    _showDetailSheet(
      'Edit $number',
      'Update pricing, description, amenities, and photos for $number ($building). Current rent: \$$price/month.',
    );
  }

  void _confirmDeleteRoom(Map<String, dynamic> room) {
    final number = room['number']?.toString() ?? room['room_number']?.toString() ?? 'Room';
    final building = room['building']?.toString() ?? room['building_name']?.toString() ?? '';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Delete $number?', style: const TextStyle(fontWeight: FontWeight.w700)),
        content: Text('Are you sure you want to delete $number ($building)? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final roomId = room['id']?.toString();
              if (roomId == null) return;
              try {
                await _roomsRepository.deleteRoom(roomId);
                _fetchRooms();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('$number deleted successfully!'),
                      backgroundColor: const Color(0xFF10B981),
                    ),
                  );
                }
              } on ApiException catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(e.message),
                      backgroundColor: const Color(0xFFE11D48),
                    ),
                  );
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Failed to delete room. Please try again.'),
                      backgroundColor: Color(0xFFE11D48),
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showManageRoomSheet(Map<String, dynamic> room) {
    final number = room['number']?.toString() ?? room['room_number']?.toString() ?? 'Room';
    final building = room['building']?.toString() ?? room['building_name']?.toString() ?? '';
    final status = room['status']?.toString() ?? 'AVAILABLE';
    final renter = room['renter']?.toString() ?? 'No renter';
    final price = room['price']?.toString() ?? room['monthly_rent']?.toString() ?? '0';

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
                'Manage $number',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 4),
              Text(
                '$building · $status',
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 18),
              ListTile(
                leading: const Icon(Icons.description_outlined, color: Color(0xFF009FD6)),
                title: const Text('View Lease Contract', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('Tenant: $renter'),
                onTap: () {
                  Navigator.pop(context);
                  _showDetailSheet('Lease Agreement', 'Viewing digital agreement for $number.');
                },
              ),
              ListTile(
                leading: const Icon(Icons.receipt_long_outlined, color: Color(0xFF009FD6)),
                title: const Text('Generate Rent Invoice', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('Amount: \$$price due monthly'),
                onTap: () {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Invoice issued for $number!'),
                      backgroundColor: const Color(0xFF009FD6),
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.build_outlined, color: Color(0xFF009FD6)),
                title: const Text('Log Maintenance Request', style: TextStyle(fontWeight: FontWeight.w600)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.pushNamed(context, AppRoutes.landlordMaintenance);
                },
              ),
              if (room['id'] != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE11D48)),
                  title: const Text('Delete Room', style: TextStyle(color: Color(0xFFE11D48), fontWeight: FontWeight.w600)),
                  subtitle: const Text('Permanently remove listing from database'),
                  onTap: () {
                    Navigator.pop(context);
                    _confirmDeleteRoom(room);
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _showNotificationSheet() {
    final pendingSlips = _dashboardData?.pendingPaymentSlipsCount ?? 0;
    final awaitingInv = _dashboardData?.awaitingInvoicesCount ?? 0;
    final openMaint = _dashboardData?.openMaintenanceCount ?? 0;
    final items = <String>[
      if (pendingSlips > 0) '• $pendingSlips payment slip(s) awaiting review',
      if (awaitingInv > 0) '• $awaitingInv pending invoice(s) awaiting payment',
      if (openMaint > 0) '• $openMaint open maintenance request(s)',
    ];
    _showDetailSheet(
      'Notifications',
      items.isEmpty ? 'No new notifications.' : items.join('\n'),
    );
  }

  void _showDetailSheet(String title, String content) {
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
              const SizedBox(height: 20),
              Text(
                title,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Color(0xFF1E293B)),
              ),
              const SizedBox(height: 12),
              Text(
                content,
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
}

/// Custom painter for the subtle concentric decorative arcs on the financial card
class _DecorativeCardArcPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final arcPaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final center = Offset(size.width * 0.95, size.height * 0.15);
    canvas.drawCircle(center, 90, arcPaint);
    canvas.drawCircle(center, 140, arcPaint);
    canvas.drawCircle(center, 195, arcPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
