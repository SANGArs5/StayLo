import 'package:flutter/material.dart';
import '../../../../app/routes/app_routes.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../onboarding/presentation/widgets/staylo_logo.dart';
import '../../data/models/dashboard_model.dart';
import '../../data/models/lease_model.dart';
import '../../data/repositories/dashboard_repository.dart';
import '../../data/repositories/invoices_repository.dart';
import '../../data/repositories/leases_repository.dart';
import '../../data/repositories/maintenance_repository.dart';
import '../widgets/invoice_details_modal_sheet.dart';
import '../widgets/renter_lease_modal_sheet.dart';
import '../widgets/renter_report_issue_modal_sheet.dart';

/// Renter Dashboard Screen:
/// - Header: StayLo Logo, Bell notification, and Renter initials avatar
/// - Greeting: "Welcome home, <Name>" / "Everything about your stay."
/// - Hero Room Card: live room number from active lease, "LEASE ACTIVE" badge,
///   real room/building name, and frosted "View lease" pill button.
/// - Next payment card: live invoice status, amount, due date, and "View invoice & pay" button.
/// - Quick access section: 2x2 grid (Invoices, Pay rent, Report issue, My lease).
/// - Latest update section: Latest maintenance ticket card or empty state.
/// - 4-tab bottom navigation bar: Home, Invoices, Maintenance, More.
class RenterDashboardScreen extends StatefulWidget {
  final int initialTabIndex;

  const RenterDashboardScreen({
    super.key,
    this.initialTabIndex = 0,
  });

  @override
  State<RenterDashboardScreen> createState() => _RenterDashboardScreenState();
}

class _RenterDashboardScreenState extends State<RenterDashboardScreen> {
  late int _currentTabIndex;

  final DashboardRepository _dashboardRepository = DashboardRepository();
  RenterDashboardModel? _dashboardData;
  UserModel? _currentUser;
  bool _isLoadingDashboard = false;

  // Active renter state
  String _tenantName = '';
  String _roomNumber = '';
  String _buildingName = '';
  String _propertyAddress = '';
  bool _hasActiveLease = false;
  LeaseModel? _activeLease;

  String _getInitials(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'R';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
  }

  String _formatDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  // Current invoice state (populated from live API)
  Map<String, dynamic> _currentInvoice = {};

  // Filter state for Invoices tab: 'All', 'Pending', 'Paid'
  String _selectedInvoiceFilter = 'All';

  // Invoices list for Invoices tab (populated from live API)
  List<Map<String, dynamic>> _invoicesList = [];

  String get _outstandingBalance {
    if (_dashboardData != null) {
      return '\$${_dashboardData!.outstandingBalance.toStringAsFixed(2)}';
    }
    final pending = _invoicesList.where((inv) => inv['status'] == 'PENDING');
    if (pending.isEmpty) return '\$0.00';
    return pending.first['amount'] as String? ?? '\$0.00';
  }

  // Maintenance tickets list (populated from live API)
  List<Map<String, dynamic>> _maintenanceTickets = [];

  // Maintenance filter state: 'All', 'Open', 'Resolved'
  String _selectedMaintenanceFilter = 'All';

  // More tab sub-view state: true for 'Lease information' screen, false for 'More' menu
  bool _showLeaseInformationSubView = false;

  @override
  void initState() {
    super.initState();
    _currentTabIndex = widget.initialTabIndex;
    _fetchCurrentUser();
    _fetchDashboardData();
    _fetchActiveLease();
    _fetchInvoices();
    _fetchMaintenanceTickets();
  }

  Future<void> _fetchCurrentUser() async {
    try {
      final user = await AuthRepository().getCachedUser();
      if (user != null && mounted) {
        setState(() {
          _currentUser = user;
          if (user.fullName.trim().isNotEmpty) {
            _tenantName = user.fullName.trim();
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchDashboardData() async {
    setState(() => _isLoadingDashboard = true);
    try {
      final data = await _dashboardRepository.getRenterDashboard();
      if (mounted) {
        setState(() {
          _dashboardData = data;
          _currentUser = data.profile;
          if (data.profile.fullName.trim().isNotEmpty) {
            _tenantName = data.profile.fullName.trim();
          }
          _hasActiveLease = data.lease != null || _activeLease != null;
          if (data.lease != null) {
            _roomNumber = data.lease!.roomNumber;
            _buildingName = data.lease!.buildingName;
            if (data.lease!.propertyAddress.isNotEmpty) {
              _propertyAddress = data.lease!.propertyAddress;
            }
          }
          if (data.nextPayment != null) {
            final dueStr = data.nextPayment!.dueDate != null
                ? _formatDate(data.nextPayment!.dueDate!)
                : '';
            _currentInvoice = {
              'id': data.nextPayment!.invoiceCode,
              'renter': _tenantName,
              'room': data.nextPayment!.room,
              'amount': '\$${data.nextPayment!.amount.toStringAsFixed(2)}',
              'due': dueStr,
              'status': data.nextPayment!.status,
              'period': data.nextPayment!.billingMonth != null
                  ? '${_getMonthName(data.nextPayment!.billingMonth!)} ${data.nextPayment!.billingYear ?? DateTime.now().year}'
                  : '',
              'issued': dueStr,
              'rent': '\$${data.nextPayment!.amount.toStringAsFixed(2)}',
              'water': '\$0.00',
              'electricity': '\$0.00',
              'garbage': '\$0.00',
              'motorParking': '\$0.00',
              'bikeParking': '\$0.00',
              'carParking': '\$0.00',
              'landlordName': data.nextPayment!.abaAccountName ?? '',
              'landlordAccount': data.nextPayment!.abaAccountNumber ?? '',
              'aba_account_name': data.nextPayment!.abaAccountName ?? '',
              'aba_account_number': data.nextPayment!.abaAccountNumber ?? '',
            };
          }
          if (data.latestMaintenance != null) {
            final m = data.latestMaintenance!;
            final createdStr = m.createdAt != null
                ? 'Submitted ${_formatDate(m.createdAt!)} · ${m.room}'
                : m.room.isNotEmpty ? 'Submitted · ${m.room}' : 'Submitted recently';
            final shortDate = m.createdAt != null
                ? '${_getMonthName(m.createdAt!.month).substring(0, 3)} ${m.createdAt!.day}'
                : 'Recent';
            _maintenanceTickets = [
              {
                'id': m.ticketCode,
                'title': m.title,
                'status': m.status,
                'urgency': m.urgency,
                'priority': m.urgency == 'HIGH' ? 'High' : (m.urgency == 'MEDIUM' ? 'Medium' : 'Low'),
                'shortDate': shortDate,
                'date': createdStr,
                'room': m.room,
                'description': m.title,
              },
              ..._maintenanceTickets.where((t) => t['id'] != m.ticketCode),
            ];
          }
        });
      }
    } catch (_) {
      // Retain fallback offline data
    } finally {
      if (mounted) setState(() => _isLoadingDashboard = false);
    }
  }

  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    if (month >= 1 && month <= 12) return months[month - 1];
    return 'October';
  }

  Future<void> _refreshHome() async {
    await Future.wait([
      _fetchDashboardData(),
      _fetchActiveLease(),
      _fetchInvoices(),
      _fetchMaintenanceTickets(),
    ]);
  }

  Future<void> _fetchActiveLease() async {
    try {
      final lease = await LeasesRepository().getMyActiveLease();
      if (mounted) {
        setState(() {
          _activeLease = lease;
          _hasActiveLease = lease != null || _dashboardData?.lease != null;
          if (lease != null) {
            _roomNumber = lease.room;
            _buildingName = lease.building;
            _propertyAddress = (lease.propertyAddress != null && lease.propertyAddress!.isNotEmpty)
                ? lease.propertyAddress!
                : lease.building;
          } else if (_dashboardData?.lease == null) {
            _roomNumber = '';
            _buildingName = '';
            _propertyAddress = '';
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchMaintenanceTickets() async {
    try {
      final res = await MaintenanceRepository().getTickets();
      if (mounted) {
        setState(() {
          _maintenanceTickets = res.tickets.map((t) => t.toMap()).toList();
        });
      }
    } catch (_) {
      // Keep current state on network failure
    }
  }

  Future<void> _fetchInvoices() async {
    try {
      final res = await InvoicesRepository().getInvoices();
      if (mounted) {
        setState(() {
          _invoicesList = res.invoices.map((inv) => inv.toMap()).toList();
          if (res.invoices.isEmpty) {
            _currentInvoice = {};
          } else {
            final pending = res.invoices.where((inv) => inv.status == 'PENDING');
            _currentInvoice = pending.isNotEmpty
                ? pending.first.toMap()
                : res.invoices.first.toMap();
          }
        });
      }
    } catch (_) {
      // Keep current state on network failure
    }
  }

  void _showLeaseModalSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RenterLeaseModalSheet(
        initialLease: _activeLease,
        room: _roomNumber,
        building: _buildingName,
        tenant: _tenantName,
      ),
    );
  }

  void _showLeaseDetails() {
    setState(() {
      _currentTabIndex = 3;
      _showLeaseInformationSubView = true;
    });
  }

  void _showInvoiceDetails([Map<String, dynamic>? customInvoice]) {
    final inv = customInvoice ?? _currentInvoice;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => InvoiceDetailsModalSheet(
        invoice: inv,
        onPaymentUploaded: () {
          setState(() {
            inv['status'] = 'PAID';
            _currentInvoice['status'] = 'PAID';
          });
          _fetchInvoices();
        },
      ),
    );
  }

  void _showReportIssueSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RenterReportIssueModalSheet(
        room: _roomNumber,
        onIssueSubmitted: (newTicket) {
          setState(() {
            _maintenanceTickets.insert(0, newTicket);
          });
          _fetchMaintenanceTickets();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE2F0FA),
              Color(0xFFEDF6FB),
              Color(0xFFF4F9FC),
            ],
            stops: [0.0, 0.35, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: _buildCurrentTab(),
        ),
      ),
      bottomNavigationBar: _buildBottomNavigationBar(),
    );
  }

  Widget _buildCurrentTab() {
    switch (_currentTabIndex) {
      case 0:
        return _buildHomeTab();
      case 1:
        return _buildInvoicesTab();
      case 2:
        return _buildMaintenanceTab();
      case 3:
        return _buildMoreTab();
      default:
        return _buildHomeTab();
    }
  }

  // ==========================================
  // TAB 0: HOME SCREEN (MATCHING USER SCREENSHOT)
  // ==========================================
  Widget _buildHomeTab() {
    return RefreshIndicator(
      onRefresh: _refreshHome,
      color: const Color(0xFF0088CC),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 48.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Top Bar: StayLo Logo, Bell Icon, Avatar
            _buildTopBar(),
            const SizedBox(height: 18.0),

            // 2. Greeting Title
            _buildGreetingHeader(),
            const SizedBox(height: 18.0),

            // 3. Hero Room Card
            _buildHeroRoomCard(),
            const SizedBox(height: 18.0),

            // 4. Next Payment Card ($760.00 / DUE SOON)
            _buildNextPaymentCard(),
            const SizedBox(height: 24.0),

            // 5. Quick Access Grid (What do you need?)
            _buildQuickAccessSection(),
            const SizedBox(height: 24.0),

            // 6. Latest Update: Maintenance Ticket Card
            _buildLatestUpdateSection(),
            const SizedBox(height: 20.0),
          ],
        ),
      ),
    );
  }

  /// Top app bar with StayLo Logo, Notification Bell, and "MC" Avatar
  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Left: StayLo Logo
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => setState(() => _currentTabIndex = 0),
            behavior: HitTestBehavior.opaque,
            child: const SizedBox(
              width: 68,
              height: 56,
              child: StayLoLogo(size: 54),
            ),
          ),
        ),

        // Right: Notification Bell + Renter Avatar
        Row(
          children: [
            // Notification Bell with unread dot
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_roomNumber.isNotEmpty
                          ? 'No new notifications for $_roomNumber.'
                          : 'No new notifications.'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.0),
                    border: Border.all(
                      color: const Color(0xFFF1F5F9),
                      width: 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.035),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(
                        Icons.notifications_none_rounded,
                        color: Color(0xFF64748B),
                        size: 23,
                      ),
                      Positioned(
                        top: 11,
                        right: 12,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.2),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12.0),

            // Renter Avatar (Rounded Squircle)
            MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: () => setState(() => _currentTabIndex = 3),
                behavior: HitTestBehavior.opaque,
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0088CC),
                    borderRadius: BorderRadius.circular(16.0),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0088CC).withOpacity(0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      _getInitials(_currentUser?.fullName ?? _tenantName),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.0,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Welcome home, <FirstName> / Everything about your stay.
  Widget _buildGreetingHeader() {
    final fullName = _currentUser?.fullName.isNotEmpty == true
        ? _currentUser!.fullName
        : _tenantName;
    final firstName = fullName.trim().isNotEmpty
        ? fullName.trim().split(RegExp(r'\s+')).first
        : '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          firstName.isNotEmpty ? 'Welcome home, $firstName' : 'Welcome home',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 4.0),
        const Text(
          'Everything about your stay.',
          style: TextStyle(
            fontSize: 28.0,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
            letterSpacing: -0.6,
            height: 1.2,
          ),
        ),
      ],
    );
  }

  /// Hero Room Card with photographic background and "View lease" pill button
  Widget _buildHeroRoomCard() {
    return Container(
      height: 215.0,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24.0),
        child: Stack(
          children: [
            // 1. Background Image with explicit size
            SizedBox(
              height: 215.0,
              width: double.infinity,
              child: Image.network(
                'https://images.unsplash.com/photo-1522708323590-d24dbb6b0267?auto=format&fit=crop&w=800&q=80',
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  // Vector interior illustration fallback
                  return Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF475569), Color(0xFF1E293B)],
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.bedroom_parent_outlined,
                        size: 64,
                        color: Colors.white.withOpacity(0.2),
                      ),
                    ),
                  );
                },
              ),
            ),

            // 2. Subtle dark gradient overlay with explicit size
            SizedBox(
              height: 215.0,
              width: double.infinity,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.15),
                      Colors.black.withOpacity(0.25),
                      Colors.black.withOpacity(0.78),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),

            // 3. Card Content with explicit size
            SizedBox(
              height: 215.0,
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(18.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top Row: LEASE ACTIVE / NO LEASE pill badge
                    Align(
                      alignment: Alignment.topLeft,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11.0,
                          vertical: 5.0,
                        ),
                        decoration: BoxDecoration(
                          color: _hasActiveLease
                              ? const Color(0xFF0F3E2C).withOpacity(0.65)
                              : Colors.black.withOpacity(0.45),
                          borderRadius: BorderRadius.circular(14.0),
                          border: Border.all(
                            color: _hasActiveLease
                                ? const Color(0xFF34D399).withOpacity(0.4)
                                : Colors.white.withOpacity(0.3),
                            width: 1.0,
                          ),
                        ),
                        child: Text(
                          _hasActiveLease ? 'LEASE ACTIVE' : 'NO ACTIVE LEASE',
                          style: TextStyle(
                            color: _hasActiveLease
                                ? const Color(0xFF6EE7B7)
                                : const Color(0xFFE2E8F0),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ),

                    // Bottom Row: Room Name & Subtitle + View lease pill button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Room title & subtitle
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _hasActiveLease && _roomNumber.isNotEmpty
                                    ? _roomNumber
                                    : 'No room assigned',
                                style: const TextStyle(
                                  fontSize: 26.0,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                _hasActiveLease && _buildingName.isNotEmpty
                                    ? _buildingName
                                    : (_hasActiveLease
                                        ? 'Active StayLo lease'
                                        : 'No active lease assigned yet'),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.white.withOpacity(0.85),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // "View lease" frosted button
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            onTap: _showLeaseModalSheet,
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14.0,
                                vertical: 8.0,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.42),
                                borderRadius: BorderRadius.circular(20.0),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.35),
                                  width: 1.0,
                                ),
                              ),
                              child: const Text(
                                'View lease',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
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
            ),
          ],
        ),
      ),
    );
  }

  /// Next payment card
  Widget _buildNextPaymentCard() {
    final hasInvoice = _currentInvoice.isNotEmpty;
    final status = (_currentInvoice['status']?.toString() ?? 'PAID').toUpperCase();
    final isPaid = !hasInvoice || status == 'PAID';
    final rawDue = _currentInvoice['due']?.toString() ?? '';
    final dueText = !hasInvoice
        ? 'No pending invoices'
        : (rawDue.isEmpty
            ? 'Due date pending'
            : (rawDue.startsWith('Due ') ? rawDue : 'Due $rawDue'));

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.0),
        border: Border.all(
          color: const Color(0xFFE2E8F0).withOpacity(0.85),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.025),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: "Next payment" and Status Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Next payment',
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11.0,
                  vertical: 4.5,
                ),
                decoration: BoxDecoration(
                  color: isPaid
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(16.0),
                ),
                child: Text(
                  !hasInvoice ? 'ALL SET' : (isPaid ? 'PAID' : 'DUE SOON'),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: isPaid
                        ? const Color(0xFF15803D)
                        : const Color(0xFFD97706),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),

          // Total amount
          Text(
            _currentInvoice['amount']?.toString() ?? '\$0.00',
            style: const TextStyle(
              fontSize: 32.0,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1E293B),
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 10.0),

          // Due date with calendar icon
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 15,
                color: Color(0xFF64748B),
              ),
              const SizedBox(width: 8.0),
              Text(
                dueText,
                style: const TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16.0),

          // Action button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: hasInvoice
                  ? _showInvoiceDetails
                  : () => setState(() => _currentTabIndex = 1),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF009FD6),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16.0),
                ),
              ),
              child: Text(
                !hasInvoice
                    ? 'View billing history'
                    : (isPaid ? 'View invoice & receipt' : 'View invoice & pay'),
                style: const TextStyle(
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

  /// Quick access section: What do you need? (2x2 grid)
  Widget _buildQuickAccessSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick access',
          style: TextStyle(
            fontSize: 13.0,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 4.0),
        const Text(
          'What do you need?',
          style: TextStyle(
            fontSize: 22.0,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 14.0),

        // 2x2 Grid of Actions
        Row(
          children: [
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.receipt_long_outlined,
                iconColor: const Color(0xFF009FD6),
                iconBg: const Color(0xFFE0F2FE),
                title: 'Invoices',
                subtitle: 'View billing history',
                onTap: () => setState(() => _currentTabIndex = 1),
              ),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.file_upload_outlined,
                iconColor: const Color(0xFF16A34A),
                iconBg: const Color(0xFFDCFCE7),
                title: 'Pay rent',
                subtitle: 'Upload your receipt',
                onTap: _showInvoiceDetails,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12.0),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.edit_outlined,
                iconColor: const Color(0xFFEF4444),
                iconBg: const Color(0xFFFEE2E2),
                title: 'Report issue',
                subtitle: 'Request maintenance',
                onTap: _showReportIssueSheet,
              ),
            ),
            const SizedBox(width: 12.0),
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.assignment_outlined,
                iconColor: const Color(0xFF8B5CF6),
                iconBg: const Color(0xFFEDE9FE),
                title: 'My lease',
                subtitle: 'Dates and details',
                onTap: _showLeaseDetails,
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Individual clean white card for the 2x2 Quick access grid
  Widget _buildQuickActionCard({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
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
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 20,
                ),
              ),
              const SizedBox(height: 14.0),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15.0,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 3.0),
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
      ),
    );
  }

  /// Latest update: Maintenance ticket preview card
  Widget _buildLatestUpdateSection() {
    final ticket = _maintenanceTickets.isNotEmpty ? _maintenanceTickets.first : null;
    final isOpen = ticket != null && ticket['status'] == 'OPEN';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Latest update',
          style: TextStyle(
            fontSize: 13.0,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 4.0),
        const Text(
          'Maintenance',
          style: TextStyle(
            fontSize: 22.0,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 14.0),

        if (ticket == null)
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () => setState(() => _currentTabIndex = 2),
              behavior: HitTestBehavior.opaque,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 14.0,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20.0),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0).withOpacity(0.85),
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
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F7FA),
                        borderRadius: BorderRadius.circular(14.0),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.check_circle_outline_rounded,
                          color: Color(0xFF009FD6),
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14.0),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'No maintenance requests',
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                          SizedBox(height: 3.0),
                          Text(
                            'Everything looks good. Tap to report an issue.',
                            style: TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          // Ticket card
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: () => setState(() => _currentTabIndex = 2),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 14.0,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.0),
                border: Border.all(
                  color: const Color(0xFFE2E8F0).withOpacity(0.85),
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
                // Left Icon squircle
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEE2E2),
                    borderRadius: BorderRadius.circular(14.0),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.edit_outlined,
                      color: Color(0xFFEF4444),
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 14.0),

                // Center: Title & Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket['title']?.toString() ?? 'Issue',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 3.0),
                      Text(
                        ticket['date']?.toString() ?? 'Today',
                        style: const TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),

                // Right Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11.0,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: isOpen
                        ? const Color(0xFFFEE2E2)
                        : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                  child: Text(
                    ticket['status']?.toString() ?? 'OPEN',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: isOpen
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF15803D),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

  // ==========================================
  // TAB 1: INVOICES TAB (Faithful match to User's Mockup)
  // ==========================================
  Widget _buildInvoicesTab() {
    final filteredInvoices = _invoicesList.where((inv) {
      if (_selectedInvoiceFilter == 'Pending') return inv['status'] == 'PENDING';
      if (_selectedInvoiceFilter == 'Paid') return inv['status'] == 'PAID';
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: _fetchInvoices,
      color: const Color(0xFF0088CC),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 48.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          // 1. Top Bar Header (StayLo + Bell + MC Squircle Avatar)
          _buildTopBar(),
          const SizedBox(height: 22.0),

          // 2. Payments & Title
          const Text(
            'Payments',
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              color: Color(0xFF8E9BAA),
            ),
          ),
          const SizedBox(height: 6.0),
          const Text(
            'Invoices & receipts',
            style: TextStyle(
              fontSize: 30.0,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 20.0),

          // 3. Outstanding balance banner card (Cyan-blue)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 24.0),
            decoration: BoxDecoration(
              color: const Color(0xFF0088CC),
              borderRadius: BorderRadius.circular(24.0),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0088CC).withOpacity(0.30),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Outstanding balance',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        color: Colors.white.withOpacity(0.85),
                      ),
                    ),
                    const SizedBox(height: 6.0),
                    Text(
                      _outstandingBalance,
                      style: const TextStyle(
                        fontSize: 32.0,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () {
                    if (_invoicesList.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('No invoices available yet.')),
                      );
                      return;
                    }
                    final target = _invoicesList.firstWhere(
                      (inv) => inv['status'] == 'PENDING',
                      orElse: () => _invoicesList.first,
                    );
                    _showInvoiceDetails(target);
                  },
                  borderRadius: BorderRadius.circular(14.0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.20),
                      borderRadius: BorderRadius.circular(14.0),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.35),
                        width: 1.0,
                      ),
                    ),
                    child: const Text(
                      'Pay now',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20.0),

          // 4. Filter chips: All, Pending, Paid
          Row(
            children: [
              _buildFilterPill('All'),
              const SizedBox(width: 10.0),
              _buildFilterPill('Pending'),
              const SizedBox(width: 10.0),
              _buildFilterPill('Paid'),
            ],
          ),
          const SizedBox(height: 20.0),

          // 5. Invoice Cards List
          if (filteredInvoices.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 32.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Column(
                children: [
                  Icon(Icons.receipt_long_outlined, size: 36, color: Color(0xFF94A3B8)),
                  SizedBox(height: 12.0),
                  Text(
                    'No invoices yet',
                    style: TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  SizedBox(height: 4.0),
                  Text(
                    'Invoices issued by your landlord will appear here.',
                    style: TextStyle(fontSize: 13.0, color: Color(0xFF64748B)),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...filteredInvoices.map((inv) => Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: _buildInvoiceCard(
                  id: inv['id']?.toString() ?? '',
                  period: inv['period']?.toString() ?? '',
                  amount: inv['amount']?.toString() ?? '',
                  due: inv['due']?.toString() ?? '',
                  status: inv['status']?.toString() ?? 'PENDING',
                  onTap: () => _showInvoiceDetails(inv),
                ),
              )),
        ],
      ),
    ),
  );
}

  Widget _buildFilterPill(String label) {
    final isSelected = _selectedInvoiceFilter == label;
    return InkWell(
      onTap: () => setState(() => _selectedInvoiceFilter = label),
      borderRadius: BorderRadius.circular(22.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 8.5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22.0),
          border: isSelected
              ? Border.all(color: const Color(0xFF0088CC), width: 1.5)
              : Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.0,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? const Color(0xFF0088CC) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildInvoiceCard({
    required String id,
    required String period,
    required String amount,
    required String due,
    required String status,
    required VoidCallback onTap,
  }) {
    final isPaid = status == 'PAID';
    final dueFormatted = due.startsWith('Due ') ? due : 'Due $due';

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: ID + Period & Status Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    id,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(height: 5.0),
                  Text(
                    period,
                    style: const TextStyle(
                      fontSize: 17.0,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
                decoration: BoxDecoration(
                  color: isPaid
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20.0),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w700,
                    color: isPaid
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB45309),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22.0),

          // Middle Row: Due Date & Amount
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                dueFormatted,
                style: const TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF8E9BAA),
                ),
              ),
              Text(
                amount,
                style: const TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18.0),

          // Full-width Outlined "View invoice" Button
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14.0),
            child: Container(
              width: double.infinity,
              height: 46.0,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.0),
                border: Border.all(
                  color: const Color(0xFFBAE6FD),
                  width: 1.2,
                ),
              ),
              alignment: Alignment.center,
              child: const Text(
                'View invoice',
                style: TextStyle(
                  color: Color(0xFF0088CC),
                  fontSize: 13.8,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 2: MAINTENANCE TAB (Faithful match to User's Mockup)
  // ==========================================
  Widget _buildMaintenanceTab() {
    final filteredTickets = _maintenanceTickets.where((t) {
      if (_selectedMaintenanceFilter == 'Open') return (t['status'] as String? ?? '').toUpperCase() == 'OPEN';
      if (_selectedMaintenanceFilter == 'Resolved') return (t['status'] as String? ?? '').toUpperCase() == 'RESOLVED';
      return true;
    }).toList();

    return RefreshIndicator(
      onRefresh: _fetchMaintenanceTickets,
      color: const Color(0xFF0088CC),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 48.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Top Bar Header
          _buildTopBar(),
          const SizedBox(height: 22.0),

          // 2. Support & Maintenance requests Header
          const Text(
            'Support',
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              color: Color(0xFF8E9BAA),
            ),
          ),
          const SizedBox(height: 6.0),
          const Text(
            'Maintenance requests',
            style: TextStyle(
              fontSize: 30.0,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 20.0),

          // 3. Full-width "+ New request" button (Solid Cyan-blue)
          InkWell(
            onTap: _showReportIssueSheet,
            borderRadius: BorderRadius.circular(16.0),
            child: Container(
              width: double.infinity,
              height: 52.0,
              decoration: BoxDecoration(
                color: const Color(0xFF0088CC),
                borderRadius: BorderRadius.circular(16.0),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0088CC).withOpacity(0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: const [
                  Icon(
                    Icons.add,
                    color: Colors.white,
                    size: 22.0,
                  ),
                  SizedBox(width: 8.0),
                  Text(
                    'New request',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20.0),

          // 4. Filter chips: All, Open, Resolved
          Row(
            children: [
              _buildMaintenanceFilterPill('All'),
              const SizedBox(width: 10.0),
              _buildMaintenanceFilterPill('Open'),
              const SizedBox(width: 10.0),
              _buildMaintenanceFilterPill('Resolved'),
            ],
          ),
          const SizedBox(height: 20.0),

          // 5. Maintenance Tickets List
          if (filteredTickets.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 32.0),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Column(
                children: [
                  Icon(Icons.build_outlined, size: 36, color: Color(0xFF94A3B8)),
                  SizedBox(height: 12.0),
                  Text(
                    'No maintenance requests',
                    style: TextStyle(
                      fontSize: 16.0,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  SizedBox(height: 4.0),
                  Text(
                    'Tap + New request above if you need assistance.',
                    style: TextStyle(fontSize: 13.0, color: Color(0xFF64748B)),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...filteredTickets.map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: _buildMaintenanceCard(t),
              )),
        ],
      ),
    ),
  );
}

  Widget _buildMaintenanceFilterPill(String label) {
    final isSelected = _selectedMaintenanceFilter == label;
    return InkWell(
      onTap: () => setState(() => _selectedMaintenanceFilter = label),
      borderRadius: BorderRadius.circular(22.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 8.5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22.0),
          border: isSelected
              ? Border.all(color: const Color(0xFF0088CC), width: 1.5)
              : Border.all(color: Colors.white, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.02),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.0,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? const Color(0xFF0088CC) : const Color(0xFF64748B),
          ),
        ),
      ),
    );
  }

  Widget _buildMaintenanceCard(Map<String, dynamic> ticket) {
    final isOpen = (ticket['status'] as String? ?? 'OPEN').toUpperCase() == 'OPEN';
    final urgency = (ticket['urgency'] as String? ?? ticket['priority'] as String? ?? 'MEDIUM').toUpperCase();
    final isLow = urgency == 'LOW';

    final id = ticket['id'] as String? ?? '';
    final shortDate = ticket['shortDate'] as String? ??
        (ticket['date'] as String? ?? '').replaceAll('Submitted ', '').split(' · ').first;
    final title = ticket['title'] as String? ?? 'Maintenance issue';

    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Soft pink icon container + Title & ID + Status Badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Soft pink icon container
              Container(
                width: 46.0,
                height: 46.0,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F2),
                  borderRadius: BorderRadius.circular(14.0),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.mode_edit_outline_rounded,
                  color: Color(0xFFE11D48),
                  size: 22.0,
                ),
              ),
              const SizedBox(width: 14.0),

              // Title and Date/ID
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$id · $shortDate',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 3.0),
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8.0),

              // Status Badge (OPEN in pink-red or RESOLVED in mint-green)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 5.5),
                decoration: BoxDecoration(
                  color: isOpen
                      ? const Color(0xFFFFE4E6)
                      : const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(20.0),
                ),
                child: Text(
                  isOpen ? 'OPEN' : 'RESOLVED',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isOpen
                        ? const Color(0xFFBE123C)
                        : const Color(0xFF15803D),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14.0),

          // Divider
          const Divider(
            height: 1.0,
            thickness: 0.8,
            color: Color(0xFFF1F5F9),
          ),
          const SizedBox(height: 14.0),

          // Bottom Row: "Urgency" + Urgency Badge (MEDIUM or LOW)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text(
                'Urgency',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF8E9BAA),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 5.5),
                decoration: BoxDecoration(
                  color: isLow
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20.0),
                ),
                child: Text(
                  urgency,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isLow
                        ? const Color(0xFF15803D)
                        : const Color(0xFFB45309),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 3: MORE TAB (ACCOUNT & LEASE INFORMATION)
  // Matches User Mockups:
  // - Main More Menu: Screenshot 2
  // - Lease Information Subview: Screenshot 1
  // ==========================================
  Widget _buildMoreTab() {
    if (_showLeaseInformationSubView) {
      return _buildLeaseInformationView();
    }
    return _buildMoreMenuTab();
  }

  /// Main More Screen:
  /// - Eyebrow: "Account", Title: "More"
  /// - Renter profile card with initials avatar
  /// - 4 grouped options: Lease information, Payment history, Maintenance requests, Secure logout
  Widget _buildMoreMenuTab() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 48.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Top Bar Header
          _buildTopBar(),
          const SizedBox(height: 22.0),

          // 2. Eyebrow & Title
          const Text(
            'Account',
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w500,
              color: Color(0xFF8E9BAA),
            ),
          ),
          const SizedBox(height: 6.0),
          const Text(
            'More',
            style: TextStyle(
              fontSize: 30.0,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 20.0),

          // 3. Renter Profile Card
          Container(
            padding: const EdgeInsets.all(18.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.035),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 52.0,
                  height: 52.0,
                  decoration: BoxDecoration(
                    color: const Color(0xFF009FD6),
                    borderRadius: BorderRadius.circular(16.0),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _getInitials(_currentUser?.fullName ?? _tenantName),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18.0,
                      fontWeight: FontWeight.w700,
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
                            : _tenantName,
                        style: const TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      Text(
                        _roomNumber.isNotEmpty
                            ? 'Renter · $_roomNumber'
                            : 'Renter · No room assigned',
                        style: const TextStyle(
                          fontSize: 13.0,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF8E9BAA),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20.0),

          // 4. Grouped Navigation Options Card (4 Items matching Screenshot 2)
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.035),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                // Option 1: Lease information
                _buildMoreRowItem(
                  icon: Icons.description_outlined,
                  iconBg: const Color(0xFFE0F7FA),
                  iconColor: const Color(0xFF009FD6),
                  title: 'Lease information',
                  onTap: () => setState(() => _showLeaseInformationSubView = true),
                ),
                const Divider(height: 1.0, color: Color(0xFFF1F5F9)),

                // Option 2: Payment history
                _buildMoreRowItem(
                  icon: Icons.receipt_long_outlined,
                  iconBg: const Color(0xFFE0F7FA),
                  iconColor: const Color(0xFF009FD6),
                  title: 'Payment history',
                  onTap: () => setState(() => _currentTabIndex = 1),
                ),
                const Divider(height: 1.0, color: Color(0xFFF1F5F9)),

                // Option 3: Maintenance requests
                _buildMoreRowItem(
                  icon: Icons.mode_edit_outline_rounded,
                  iconBg: const Color(0xFFE0F7FA),
                  iconColor: const Color(0xFF009FD6),
                  title: 'Maintenance requests',
                  onTap: () => setState(() => _currentTabIndex = 2),
                ),
                const Divider(height: 1.0, color: Color(0xFFF1F5F9)),

                // Option 4: Secure logout
                _buildMoreRowItem(
                  icon: Icons.more_horiz_rounded,
                  iconBg: const Color(0xFFFFF1F2),
                  iconColor: const Color(0xFFE11D48),
                  title: 'Secure logout',
                  isDestructive: true,
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20.0),
                        ),
                        title: const Text('Log out of StayLo?'),
                        content: Text(_roomNumber.isNotEmpty
                            ? 'You will need to sign in again to access $_roomNumber.'
                            : 'You will need to sign in again.'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B))),
                          ),
                          ElevatedButton(
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await AuthRepository().logout();
                              if (context.mounted) {
                                Navigator.pushNamedAndRemoveUntil(
                                  context,
                                  AppRoutes.signIn,
                                  (route) => false,
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE11D48),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                            ),
                            child: const Text('Log out', style: TextStyle(color: Colors.white)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMoreRowItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
        child: Row(
          children: [
            Container(
              width: 42.0,
              height: 42.0,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(13.0),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: iconColor, size: 21.0),
            ),
            const SizedBox(width: 14.0),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 15.0,
                  fontWeight: FontWeight.w600,
                  color: isDestructive
                      ? const Color(0xFFE11D48)
                      : const Color(0xFF1E293B),
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: Color(0xFFCBD5E1),
              size: 22.0,
            ),
          ],
        ),
      ),
    );
  }

  String _formatOrdinalDay(int day) {
    if (day >= 11 && day <= 13) return '${day}th';
    switch (day % 10) {
      case 1:
        return '${day}st';
      case 2:
        return '${day}nd';
      case 3:
        return '${day}rd';
      default:
        return '${day}th';
    }
  }

  /// Lease Information Screen:
  /// - Eyebrow: "Your stay", Title: "Lease information"
  /// - Card 1: live lease data (room, start/end dates, monthly rent, landlord, payment due day)
  /// - Card 2: Property address from API (falls back to building name)
  Widget _buildLeaseInformationView() {
    final lease = _activeLease;
    final dashLease = _dashboardData?.lease;
    final hasLease = _hasActiveLease && (lease != null || dashLease != null);

    final roomDisplay = lease?.room.isNotEmpty == true
        ? lease!.room
        : (dashLease?.roomNumber.isNotEmpty == true ? dashLease!.roomNumber : _roomNumber);
    final buildingDisplay = lease?.building.isNotEmpty == true
        ? lease!.building
        : (dashLease?.buildingName.isNotEmpty == true ? dashLease!.buildingName : _buildingName);
    final statusDisplay = (lease?.status.isNotEmpty == true ? lease!.status : 'ACTIVE').toUpperCase();
    final startDate = lease?.startDate ?? dashLease?.startDate;
    final endDate = lease != null ? lease.endDate : dashLease?.endDate;
    final startDateStr = startDate != null ? _formatDate(startDate) : 'N/A';
    final endDateStr = endDate != null ? _formatDate(endDate) : 'Ongoing';
    final monthlyRentVal = lease?.monthlyRent ?? dashLease?.monthlyRent ?? 0.0;
    final monthlyRentStr = '\$${monthlyRentVal.toStringAsFixed(2)}';
    final landlordNameStr = (lease?.landlord != null && lease!.landlord!.trim().isNotEmpty)
        ? lease.landlord!.trim()
        : (dashLease?.landlordName.trim().isNotEmpty == true
            ? dashLease!.landlordName.trim()
            : 'Property Owner');
    final paymentDueDay = lease?.paymentDueDay ?? dashLease?.paymentDueDay ?? 5;
    final paymentDueStr = '${_formatOrdinalDay(paymentDueDay)} of each month';
    final rawAddr = (lease?.propertyAddress != null && lease!.propertyAddress!.trim().isNotEmpty)
        ? lease.propertyAddress!.trim()
        : (dashLease?.propertyAddress.trim().isNotEmpty == true
            ? dashLease!.propertyAddress.trim()
            : _propertyAddress.trim());
    final addressStr = rawAddr.isNotEmpty
        ? rawAddr
        : (buildingDisplay.isNotEmpty ? buildingDisplay : 'Not specified');

    return RefreshIndicator(
      onRefresh: _refreshHome,
      color: const Color(0xFF0088CC),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20.0, 14.0, 20.0, 48.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Top Bar Header
            _buildTopBar(),
            const SizedBox(height: 22.0),

            // 2. Eyebrow & Title
            InkWell(
              onTap: () => setState(() => _showLeaseInformationSubView = false),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 12.0,
                    color: Color(0xFF8E9BAA),
                  ),
                  SizedBox(width: 4.0),
                  Text(
                    'Your stay',
                    style: TextStyle(
                      fontSize: 13.0,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF8E9BAA),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6.0),
            const Text(
              'Lease information',
              style: TextStyle(
                fontSize: 30.0,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1E293B),
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 20.0),

            if (!hasLease)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 34.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.035),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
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
                        fontSize: 17.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8.0),
                    const Text(
                      'When your landlord assigns an active lease to your account, your room details, rent, and agreement dates will appear here.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Color(0xFF64748B),
                        height: 1.45,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 22.0),
                    SizedBox(
                      width: double.infinity,
                      height: 46.0,
                      child: ElevatedButton(
                        onPressed: () =>
                            setState(() => _showLeaseInformationSubView = false),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF009FD6),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.0),
                          ),
                        ),
                        child: const Text(
                          'Back to More',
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
              )
            else ...[
              // 3. Card 1: Current Lease Details Card
              Container(
                padding: const EdgeInsets.all(22.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.035),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top Row: Icon + "Current lease" / Room / Building + ACTIVE badge
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 46.0,
                          height: 46.0,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE0F7FA),
                            borderRadius: BorderRadius.circular(14.0),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.description_outlined,
                            color: Color(0xFF009FD6),
                            size: 22.0,
                          ),
                        ),
                        const SizedBox(width: 14.0),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Current lease',
                                style: TextStyle(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF8E9BAA),
                                ),
                              ),
                              const SizedBox(height: 3.0),
                              Text(
                                roomDisplay,
                                style: const TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              if (buildingDisplay.isNotEmpty) ...[
                                const SizedBox(height: 2.0),
                                Text(
                                  buildingDisplay,
                                  style: const TextStyle(
                                    fontSize: 13.0,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF8E9BAA),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14.0,
                            vertical: 5.5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(16.0),
                          ),
                          child: Text(
                            statusDisplay,
                            style: const TextStyle(
                              fontSize: 11.0,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF15803D),
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24.0),

                    // 2-Column: Start date & End date
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Start date',
                                style: TextStyle(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF8E9BAA),
                                ),
                              ),
                              const SizedBox(height: 5.0),
                              Text(
                                startDateStr,
                                style: const TextStyle(
                                  fontSize: 15.0,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'End date',
                                style: TextStyle(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF8E9BAA),
                                ),
                              ),
                              const SizedBox(height: 5.0),
                              Text(
                                endDateStr,
                                style: const TextStyle(
                                  fontSize: 15.0,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18.0),

                    const Divider(height: 1.0, color: Color(0xFFF1F5F9)),
                    const SizedBox(height: 18.0),

                    // Monthly rent
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Monthly rent',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF8E9BAA),
                          ),
                        ),
                        Text(
                          monthlyRentStr,
                          style: const TextStyle(
                            fontSize: 15.0,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18.0),

                    const Divider(height: 1.0, color: Color(0xFFF1F5F9)),
                    const SizedBox(height: 18.0),

                    // Landlord
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Landlord',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF8E9BAA),
                          ),
                        ),
                        Text(
                          landlordNameStr,
                          style: const TextStyle(
                            fontSize: 15.0,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18.0),

                    const Divider(height: 1.0, color: Color(0xFFF1F5F9)),
                    const SizedBox(height: 18.0),

                    // Payment due
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Payment due',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF8E9BAA),
                          ),
                        ),
                        Text(
                          paymentDueStr,
                          style: const TextStyle(
                            fontSize: 15.0,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18.0),

              // 4. Card 2: Property Address Card
              Container(
                padding: const EdgeInsets.all(20.0),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.035),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 46.0,
                      height: 46.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F7FA),
                        borderRadius: BorderRadius.circular(14.0),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.location_on_outlined,
                        color: Color(0xFF009FD6),
                        size: 24.0,
                      ),
                    ),
                    const SizedBox(width: 14.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Property address',
                            style: TextStyle(
                              fontSize: 12.0,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF8E9BAA),
                            ),
                          ),
                          const SizedBox(height: 4.0),
                          Text(
                            addressStr,
                            style: const TextStyle(
                              fontSize: 15.0,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ==========================================
  // BOTTOM NAVIGATION BAR
  // ==========================================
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
              _buildNavItem(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
              _buildNavItem(1, Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Invoices'),
              _buildNavItem(2, Icons.mode_edit_outline_rounded, Icons.mode_edit_outline_rounded, 'Maintenance'),
              _buildNavItem(3, Icons.more_horiz_rounded, Icons.more_horiz_rounded, 'More'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(
    int index,
    IconData unselectedIcon,
    IconData selectedIcon,
    String label,
  ) {
    final isSelected = _currentTabIndex == index;
    const activeColor = Color(0xFF009FD6);
    const inactiveColor = Color(0xFF94A3B8);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () {
          setState(() {
            if (_currentTabIndex == index && index == 3) {
              _showLeaseInformationSubView = false;
            } else {
              _currentTabIndex = index;
              if (index != 3) {
                _showLeaseInformationSubView = false;
              }
            }
          });
        },
        behavior: HitTestBehavior.opaque,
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
      ),
    );
  }
}


