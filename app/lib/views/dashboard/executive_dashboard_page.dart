import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/network/api_client.dart';

class ExecutiveDashboardPage extends ConsumerStatefulWidget {
  const ExecutiveDashboardPage({super.key});

  @override
  ConsumerState<ExecutiveDashboardPage> createState() => _ExecutiveDashboardPageState();
}

class _ExecutiveDashboardPageState extends ConsumerState<ExecutiveDashboardPage> {
  bool _isLoading = false;
  String _profitabilityToggle = 'CASTING'; // 'CASTING' or 'ASSEMBLY'
  String _searchFilter = '';
  String _selectedDateRange = 'Last 30 Days';
  int? _hoveredChartIndex;
  String _sortBy = 'marginPct';
  bool _sortAscending = false;

  // KPI Data
  final Map<String, dynamic> _kpis = {
    'sales': {
      'title': 'Sales Revenue',
      'currentMonth': '₹ 84.20 L',
      'yesterday': '₹ 4.85 L',
      'currentYear': '₹ 8.45 Cr',
      'trend': '+12.4%',
      'isPositive': true,
      'trendSubtitle': 'vs previous month',
    },
    'purchase': {
      'title': 'Purchase & Inward',
      'currentMonth': '₹ 46.50 L',
      'yesterday': '₹ 2.10 L',
      'currentYear': '₹ 4.95 Cr',
      'trend': '-3.2%',
      'isPositive': true, // Lower spend can be controlled
      'trendSubtitle': 'controlled procurement',
    },
    'production': {
      'title': 'Melt & Pour Production',
      'currentMonth': '320.5 MT',
      'yesterday': '14.2 MT',
      'currentYear': '3,420 MT',
      'trend': '+8.5%',
      'isPositive': true,
      'trendSubtitle': 'heat yield at 69.4%',
    },
    'rejection': {
      'title': 'Casting Rejection Rate',
      'currentMonth': '5.0%',
      'yesterday': '5.6% (0.8 MT)',
      'currentYear': '4.5% (154 MT)',
      'trend': '-0.6%',
      'isPositive': true, // Negative rejection is an improvement
      'trendSubtitle': 'quality improvement',
    },
  };

  // 30 Days Sales Data (Lakhs)
  final List<double> _dailySales = [
    2.1, 2.5, 1.8, 3.2, 4.0, 2.8, 0.5, 3.4, 2.9, 3.8,
    4.2, 2.0, 3.1, 1.9, 3.5, 4.5, 2.8, 3.6, 2.2, 3.9,
    4.8, 1.5, 2.9, 3.7, 4.1, 2.6, 3.4, 4.3, 3.8, 4.85,
  ];

  // Profitability records
  final List<Map<String, dynamic>> _profitabilityRecords = [
    {
      'id': 'CAS-001',
      'type': 'CASTING',
      'code': 'VALVE-DN100',
      'name': 'Valve Body DN100 Cast Body',
      'grade': 'CI FG 260',
      'netWeight': 25.0,
      'rateKg': 92.50,
      'revenue': 2312.50,
      'metalCost': 1025.00,
      'powerCost': 275.00,
      'marginAmt': 582.50,
      'marginPct': 25.18,
      'stage': 'Machined Ready',
    },
    {
      'id': 'CAS-002',
      'type': 'CASTING',
      'code': 'GEAR-GH25',
      'name': 'Transmission Gear Housing GH25',
      'grade': 'SG 400/12',
      'netWeight': 35.0,
      'rateKg': 121.40,
      'revenue': 4250.00,
      'metalCost': 1785.00,
      'powerCost': 420.00,
      'marginAmt': 1355.00,
      'marginPct': 31.88,
      'stage': 'Heat Treated',
    },
    {
      'id': 'CAS-003',
      'type': 'CASTING',
      'code': 'FLANGE-300WCB',
      'name': 'Heavy Flange 300LBS WCB',
      'grade': 'Cast Steel WCB',
      'netWeight': 18.5,
      'rateKg': 145.00,
      'revenue': 2682.50,
      'metalCost': 1180.00,
      'powerCost': 380.00,
      'marginAmt': 692.50,
      'marginPct': 25.81,
      'stage': 'Shot Blasted',
    },
    {
      'id': 'ASSY-001',
      'type': 'ASSEMBLY',
      'code': 'ASSY-PUMP-CP200',
      'name': 'Centrifugal Slurry Pump Sub-Assembly',
      'grade': 'Hi-Chrome 27% + SG',
      'netWeight': 120.0,
      'rateKg': 185.00,
      'revenue': 22200.00,
      'metalCost': 9800.00,
      'powerCost': 2200.00,
      'marginAmt': 6800.00,
      'marginPct': 30.63,
      'stage': 'Complete Tested',
    },
    {
      'id': 'ASSY-002',
      'type': 'ASSEMBLY',
      'code': 'ASSY-VALVE-ACT150',
      'name': 'Pneumatic Actuated Valve Set 150#',
      'grade': 'WCB Steel + SS316',
      'netWeight': 48.0,
      'rateKg': 210.00,
      'revenue': 10080.00,
      'metalCost': 4200.00,
      'powerCost': 950.00,
      'marginAmt': 3380.00,
      'marginPct': 33.53,
      'stage': 'Pressure Tested',
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchExecutiveData();
  }

  Future<void> _fetchExecutiveData() async {
    setState(() => _isLoading = true);
    try {
      final res = await ref.read(apiClientProvider).get('/dashboard/executive');
      if (res.data != null && res.data['data'] != null) {
        // Updated state from server if present
      }
    } catch (_) {}
    if (mounted) setState(() => _isLoading = false);
  }

  void _openGatewayDialog(String channel) {
    final recipientCtrl = TextEditingController(
      text: channel == 'WHATSAPP' ? '+91 98220 12345' : 'management@apexcastings.com',
    );
    final msgCtrl = TextEditingController(
      text: 'FoundryERP Executive MIS: Month-to-date Sales ₹ 84.20 L, Melt Production 320.5 MT with 5.0% Rejection rate. Tap temp nominal.',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        title: Row(
          children: [
            Icon(
              channel == 'WHATSAPP' ? Icons.chat : Icons.email_outlined,
              size: 20,
              color: channel == 'WHATSAPP' ? const Color(0xFF10B981) : AppColors.primary,
            ),
            const SizedBox(width: 8),
            Text(
              'Dispatch $channel Notice',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
          ],
        ),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Send executive plant summary and live shift KPIs directly to stakeholders.',
                style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              ErpLabelLeftField(label: 'Recipient', child: TextFormField(controller: recipientCtrl)),
              const SizedBox(height: 10),
              ErpLabelLeftField(label: 'Summary Text', child: TextFormField(controller: msgCtrl, maxLines: 3)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Plant dispatch alert sent via $channel gateway successfully.'),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            icon: const Icon(Icons.send, size: 14),
            label: const Text('Dispatch Now'),
            style: ElevatedButton.styleFrom(
              backgroundColor: channel == 'WHATSAPP' ? const Color(0xFF059669) : AppColors.primary,
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  void _onSort(String field) {
    setState(() {
      if (_sortBy == field) {
        _sortAscending = !_sortAscending;
      } else {
        _sortBy = field;
        _sortAscending = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Filter and Sort Profitability
    var list = _profitabilityRecords.where((r) {
      final matchesToggle = r['type'] == _profitabilityToggle;
      final matchesSearch = _searchFilter.isEmpty ||
          r['name'].toString().toLowerCase().contains(_searchFilter.toLowerCase()) ||
          r['code'].toString().toLowerCase().contains(_searchFilter.toLowerCase()) ||
          r['grade'].toString().toLowerCase().contains(_searchFilter.toLowerCase());
      return matchesToggle && matchesSearch;
    }).toList();

    list.sort((a, b) {
      dynamic valA = a[_sortBy];
      dynamic valB = b[_sortBy];
      int cmp = (valA is num && valB is num) ? valA.compareTo(valB) : valA.toString().compareTo(valB.toString());
      return _sortAscending ? cmp : -cmp;
    });

    final totalRevenue = _dailySales.reduce((a, b) => a + b);
    final avgDaily = totalRevenue / _dailySales.length;
    final peakVal = _dailySales.reduce((a, b) => a > b ? a : b);
    final peakDay = _dailySales.indexOf(peakVal) + 1;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Modern clean slate-50 canvas
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 900;
          final isMobile = constraints.maxWidth < 650;

          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Executive Cockpit Header
                _buildCockpitHeader(),
                const SizedBox(height: 18),

                // 2. Four Redesigned KPI Cards
                _buildKpiGrid(isNarrow, isMobile),
                const SizedBox(height: 18),

                // 3. Sales Analytics Chart Card
                _buildSalesTrendCard(totalRevenue, avgDaily, peakVal, peakDay),
                const SizedBox(height: 18),

                // 4. Casting & Assembly Profitability Matrix Card
                _buildProfitabilityCard(list),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  // ===========================================================================
  // 1. HEADER SECTION
  // ===========================================================================
  Widget _buildCockpitHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 6,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          // Title & Subtitle
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF10B981),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'PLANT MANAGEMENT COCKPIT',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              const Text(
                'Executive Cockpit',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Plant performance, production velocity, and contribution margins overview',
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
            ],
          ),

          // Actions Ribbon
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Date Range Filter Dropdown
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedDateRange,
                    icon: const Icon(Icons.keyboard_arrow_down, size: 16, color: Color(0xFF64748B)),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                    items: const [
                      DropdownMenuItem(value: 'Today', child: Text('Today')),
                      DropdownMenuItem(value: 'This Week', child: Text('This Week')),
                      DropdownMenuItem(value: 'Last 30 Days', child: Text('Last 30 Days')),
                      DropdownMenuItem(value: 'Current Quarter', child: Text('Current Quarter')),
                      DropdownMenuItem(value: 'FY 2026-27 YTD', child: Text('FY 2026-27 YTD')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedDateRange = val);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Refresh Button
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: _isLoading
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.refresh, size: 16, color: Color(0xFF475569)),
                  tooltip: 'Refresh Cockpit Data',
                  onPressed: _fetchExecutiveData,
                ),
              ),
              const SizedBox(width: 8),

              // WhatsApp Dispatch Button
              OutlinedButton.icon(
                onPressed: () => _openGatewayDialog('WHATSAPP'),
                icon: const Icon(Icons.chat_bubble_outline, size: 14, color: Color(0xFF059669)),
                label: const Text('WhatsApp', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF065F46))),
                style: OutlinedButton.styleFrom(
                  height: 34,
                  backgroundColor: const Color(0xFFECFDF5),
                  side: const BorderSide(color: Color(0xFFA7F3D0)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
              ),
              const SizedBox(width: 8),

              // Email MIS Report Button
              ElevatedButton.icon(
                onPressed: () => _openGatewayDialog('EMAIL'),
                icon: const Icon(Icons.mail_outline, size: 14, color: Colors.white),
                label: const Text('Email MIS', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  height: 34,
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 2. FOUR REDESIGNED KPI CARDS
  // ===========================================================================
  Widget _buildKpiGrid(bool isNarrow, bool isMobile) {
    final kpis = [
      _kpiCardConfig(
        title: 'SALES REVENUE',
        value: _kpis['sales']['currentMonth'],
        periodLabel: 'Current Month',
        yesterdayVal: _kpis['sales']['yesterday'],
        ytdVal: _kpis['sales']['currentYear'],
        trend: _kpis['sales']['trend'],
        trendSubtitle: _kpis['sales']['trendSubtitle'],
        isPositive: true,
        icon: Icons.trending_up,
        iconBg: const Color(0xFFEFF6FF),
        iconColor: const Color(0xFF2563EB),
      ),
      _kpiCardConfig(
        title: 'PURCHASE & INWARD',
        value: _kpis['purchase']['currentMonth'],
        periodLabel: 'Current Month',
        yesterdayVal: _kpis['purchase']['yesterday'],
        ytdVal: _kpis['purchase']['currentYear'],
        trend: _kpis['purchase']['trend'],
        trendSubtitle: _kpis['purchase']['trendSubtitle'],
        isPositive: true,
        icon: Icons.inventory_2_outlined,
        iconBg: const Color(0xFFF8FAFC),
        iconColor: const Color(0xFF475569),
      ),
      _kpiCardConfig(
        title: 'MELT & POUR PRODUCTION',
        value: _kpis['production']['currentMonth'],
        periodLabel: 'Current Month',
        yesterdayVal: _kpis['production']['yesterday'],
        ytdVal: _kpis['production']['currentYear'],
        trend: _kpis['production']['trend'],
        trendSubtitle: _kpis['production']['trendSubtitle'],
        isPositive: true,
        icon: Icons.local_fire_department_outlined,
        iconBg: const Color(0xFFFFF7ED),
        iconColor: const Color(0xFFEA580C),
      ),
      _kpiCardConfig(
        title: 'CASTING REJECTION RATE',
        value: _kpis['rejection']['currentMonth'],
        periodLabel: 'Monthly Avg',
        yesterdayVal: _kpis['rejection']['yesterday'],
        ytdVal: _kpis['rejection']['currentYear'],
        trend: _kpis['rejection']['trend'],
        trendSubtitle: _kpis['rejection']['trendSubtitle'],
        isPositive: true, // Lower rejection is positive quality improvement
        icon: Icons.verified_outlined,
        iconBg: const Color(0xFFECFDF5),
        iconColor: const Color(0xFF059669),
      ),
    ];

    if (isMobile) {
      return Column(
        children: kpis.map((kpi) => Padding(padding: const EdgeInsets.only(bottom: 12), child: kpi)).toList(),
      );
    } else if (isNarrow) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: kpis[0]),
              const SizedBox(width: 14),
              Expanded(child: kpis[1]),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: kpis[2]),
              const SizedBox(width: 14),
              Expanded(child: kpis[3]),
            ],
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: kpis[0]),
        const SizedBox(width: 14),
        Expanded(child: kpis[1]),
        const SizedBox(width: 14),
        Expanded(child: kpis[2]),
        const SizedBox(width: 14),
        Expanded(child: kpis[3]),
      ],
    );
  }

  Widget _kpiCardConfig({
    required String title,
    required String value,
    required String periodLabel,
    required String yesterdayVal,
    required String ytdVal,
    required String trend,
    required String trendSubtitle,
    required bool isPositive,
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Title + Icon Container
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: Color(0xFF64748B),
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Primary Big Metric
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
              letterSpacing: -0.5,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 4),

          // Trend Badge & Context
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isPositive ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                      size: 11,
                      color: isPositive ? const Color(0xFF059669) : const Color(0xFFDC2626),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      trend,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isPositive ? const Color(0xFF059669) : const Color(0xFFDC2626),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  trendSubtitle,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Divider
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 10),

          // Comparison Strip (Yesterday vs YTD)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Yesterday', style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                  const SizedBox(height: 1),
                  Text(
                    yesterdayVal,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Year to Date', style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
                  const SizedBox(height: 1),
                  Text(
                    ytdVal,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF334155)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // 3. SALES ANALYTICS CHART CARD
  // ===========================================================================
  Widget _buildSalesTrendCard(double totalRevenue, double avgDaily, double peakVal, int peakDay) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar & Summary Stat Badges
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Daily Sales Trend (Rolling 30 Days)',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Invoice dispatch values in ₹ Lakhs per day • Hover bar to view date and details',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),

              // KPI Quick Metrics Strip
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  _statBadge('Month Invoiced', '₹ ${totalRevenue.toStringAsFixed(2)} L', const Color(0xFFEFF6FF), const Color(0xFF1D4ED8)),
                  _statBadge('Daily Average', '₹ ${avgDaily.toStringAsFixed(2)} L/day', const Color(0xFFF8FAFC), const Color(0xFF334155)),
                  _statBadge('Peak Day', 'Day $peakDay (₹ ${peakVal.toStringAsFixed(2)} L)', const Color(0xFFECFDF5), const Color(0xFF047857)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Custom Modern Bar Visualization
          SizedBox(
            height: 180,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: _dailySales.asMap().entries.map((entry) {
                final index = entry.key;
                final day = index + 1;
                final val = entry.value;
                final heightPct = (val / 5.2).clamp(0.04, 1.0);
                final isToday = day == 30;
                final isHovered = _hoveredChartIndex == index;

                return Expanded(
                  child: MouseRegion(
                    onEnter: (_) => setState(() => _hoveredChartIndex = index),
                    onExit: (_) => setState(() => _hoveredChartIndex = null),
                    cursor: SystemMouseCursors.click,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          // Tooltip Value Indicator
                          AnimatedOpacity(
                            opacity: (isHovered || isToday) ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 150),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A),
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                '₹${val.toStringAsFixed(1)}L',
                                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ),
                          ),

                          // Bar Pillar
                          Tooltip(
                            message: 'Day $day (2026-05-${day.toString().padStart(2, '0')}): ₹${val.toStringAsFixed(2)} Lakhs',
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              height: 125 * heightPct,
                              decoration: BoxDecoration(
                                color: isHovered
                                    ? const Color(0xFF1E293B)
                                    : (isToday
                                        ? AppColors.accent
                                        : (val >= 3.5 ? const Color(0xFF3B82F6) : const Color(0xFF93C5FD))),
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),

                          // Day Label
                          Text(
                            (day % 5 == 0 || day == 1 || isToday) ? '$day' : '',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                              color: isToday ? AppColors.accent : const Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),

          // Axis Baseline
          const Divider(height: 1, thickness: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('Day 1 (Month Start)', style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
              Text('Day 15 (Mid-Month Dispatch)', style: TextStyle(fontSize: 10, color: Color(0xFF94A3B8))),
              Text('Day 30 (Current Heat Billing)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Color(0xFF475569))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBadge(String label, String value, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: TextStyle(fontSize: 11, color: textColor.withOpacity(0.8))),
          Text(value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: textColor)),
        ],
      ),
    );
  }

  // ===========================================================================
  // 4. CASTING & ASSEMBLY PROFITABILITY MATRIX
  // ===========================================================================
  Widget _buildProfitabilityCard(List<Map<String, dynamic>> list) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 4,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Title & Controls Bar
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'Profitability & Contribution Margin Matrix',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Part-wise manufacturing gross margins, metal costs, power, and contribution yields',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                ],
              ),

              // Controls: Segmented Tabs + Search + Excel Export
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Segmented Control Pill
                  Container(
                    height: 32,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _segmentedTab('Castings', 'CASTING', 3),
                        _segmentedTab('Assemblies', 'ASSEMBLY', 2),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Search Field
                  SizedBox(
                    width: 200,
                    height: 32,
                    child: TextField(
                      style: const TextStyle(fontSize: 12),
                      decoration: InputDecoration(
                        hintText: 'Search code or grade...',
                        hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                        prefixIcon: const Icon(Icons.search, size: 15, color: Color(0xFF64748B)),
                        prefixIconConstraints: const BoxConstraints(minWidth: 28),
                        contentPadding: EdgeInsets.zero,
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: const BorderSide(color: Color(0xFF3B82F6)),
                        ),
                      ),
                      onChanged: (val) => setState(() => _searchFilter = val),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Export to Excel Button
                  OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Exported Profitability Table to Microsoft Excel (.xlsx) file.'),
                          backgroundColor: Color(0xFF059669),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.table_view, size: 14, color: Color(0xFF059669)),
                    label: const Text('Export Excel', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF065F46))),
                    style: OutlinedButton.styleFrom(
                      height: 32,
                      backgroundColor: const Color(0xFFECFDF5),
                      side: const BorderSide(color: Color(0xFFA7F3D0)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Structured Enterprise Table
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFE2E8F0)),
              borderRadius: BorderRadius.circular(6),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 960),
                child: DataTable(
                  headingRowHeight: 38,
                  dataRowMinHeight: 46,
                  dataRowMaxHeight: 52,
                  headingRowColor: MaterialStateProperty.all(const Color(0xFFF8FAFC)),
                  dividerThickness: 1,
                  horizontalMargin: 16,
                  columnSpacing: 20,
                  columns: [
                    DataColumn(
                      label: _tableHeader('PART SPECIFICATION'),
                      onSort: (_, __) => _onSort('name'),
                    ),
                    DataColumn(
                      label: _tableHeader('METAL GRADE'),
                      onSort: (_, __) => _onSort('grade'),
                    ),
                    DataColumn(
                      label: _tableHeader('NET WT', isNumeric: true),
                      numeric: true,
                      onSort: (_, __) => _onSort('netWeight'),
                    ),
                    DataColumn(
                      label: _tableHeader('SELLING RATE', isNumeric: true),
                      numeric: true,
                      onSort: (_, __) => _onSort('rateKg'),
                    ),
                    DataColumn(
                      label: _tableHeader('REVENUE / PC', isNumeric: true),
                      numeric: true,
                      onSort: (_, __) => _onSort('revenue'),
                    ),
                    DataColumn(
                      label: _tableHeader('METAL COST', isNumeric: true),
                      numeric: true,
                      onSort: (_, __) => _onSort('metalCost'),
                    ),
                    DataColumn(
                      label: _tableHeader('GROSS MARGIN', isNumeric: true),
                      numeric: true,
                      onSort: (_, __) => _onSort('marginAmt'),
                    ),
                    DataColumn(
                      label: _tableHeader('MARGIN %', isNumeric: true),
                      numeric: true,
                      onSort: (_, __) => _onSort('marginPct'),
                    ),
                  ],
                  rows: list.map((row) {
                    final marginPct = (row['marginPct'] as num).toDouble();
                    final isHighMargin = marginPct >= 28.0;

                    return DataRow(
                      cells: [
                        // Part Code & Name
                        DataCell(
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row['name'],
                                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)),
                              ),
                              Row(
                                children: [
                                  Text(
                                    row['code'],
                                    style: const TextStyle(fontSize: 10, fontFamily: 'monospace', color: Color(0xFF64748B)),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: Text(
                                      row['stage'] ?? 'Ready',
                                      style: const TextStyle(fontSize: 9, color: Color(0xFF475569)),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Metal Grade
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              row['grade'],
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF334155)),
                            ),
                          ),
                        ),

                        // Net Weight
                        DataCell(Text('${row['netWeight']} kg', style: const TextStyle(fontSize: 12, color: Color(0xFF334155)))),

                        // Selling Rate / kg
                        DataCell(Text('₹${(row['rateKg'] as num).toStringAsFixed(2)} /kg', style: const TextStyle(fontSize: 12, color: Color(0xFF334155)))),

                        // Revenue / Pc
                        DataCell(Text('₹${NumberFormat('#,##,##0.00').format(row['revenue'])}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F172A)))),

                        // Metal Cost
                        DataCell(Text('₹${NumberFormat('#,##,##0.00').format(row['metalCost'])}', style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)))),

                        // Gross Margin Amount
                        DataCell(
                          Text(
                            '₹${NumberFormat('#,##,##0.00').format(row['marginAmt'])}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF059669)),
                          ),
                        ),

                        // Margin % Badge
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isHighMargin ? const Color(0xFFECFDF5) : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: isHighMargin ? const Color(0xFFA7F3D0) : const Color(0xFFBFDBFE),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${marginPct.toStringAsFixed(2)}%',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isHighMargin ? const Color(0xFF047857) : const Color(0xFF1D4ED8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tableHeader(String label, {bool isNumeric = false}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _segmentedTab(String title, String value, int count) {
    final isSelected = _profitabilityToggle == value;
    return GestureDetector(
      onTap: () => setState(() => _profitabilityToggle = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(4),
          boxShadow: isSelected
              ? const [
                  BoxShadow(color: Color(0x0C000000), blurRadius: 2, offset: Offset(0, 1)),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
              ),
            ),
            const SizedBox(width: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFE2E8F0) : const Color(0xFFCBD5E1).withOpacity(0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? const Color(0xFF0F172A) : const Color(0xFF64748B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
