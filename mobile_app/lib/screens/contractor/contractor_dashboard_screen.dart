import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../providers/app_state.dart';
import '../common/add_site_modal.dart';
import '../common/profile_settings_screen.dart';
import '../ai/voice_ai_assistant_screen.dart';
import 'site_detail_screen.dart';
import '../auth/login_screen.dart';

class ContractorDashboardScreen extends StatefulWidget {
  const ContractorDashboardScreen({super.key});

  @override
  State<ContractorDashboardScreen> createState() => _ContractorDashboardScreenState();
}

class _ContractorDashboardScreenState extends State<ContractorDashboardScreen> {
  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    return _buildDashboardHome(context, state);
  }

  void _showSpendBreakdownModal(BuildContext context, AppState state) {
    final materials = state.materials;
    final labour = state.labour;
    final expenses = state.expenses;

    final totalMat = materials.fold(0.0, (s, m) => s + m.cost);
    final totalLab = labour.fold(0.0, (s, l) => s + (l.count * l.wageRate));
    final totalExp = expenses.fold(0.0, (s, e) => s + e.amount);
    final grandTotal = totalMat + totalLab + totalExp;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Today\'s Spend Breakdown', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('Total: ₹${grandTotal.toStringAsFixed(0)}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue)),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                children: [
                  // Materials Section
                  const Text('📦 Materials Consumed / Received', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 6),
                  if (materials.isEmpty)
                    const Text('No material costs logged today.', style: TextStyle(color: Colors.grey, fontSize: 12))
                  else
                    ...materials.map((m) => Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: ListTile(
                            dense: true,
                            title: Text('${m.quantity} ${m.unit} ${m.item.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('Supplier: ${m.supplier} • Action: ${m.action}'),
                            trailing: Text('₹${m.cost.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        )),
                  const Divider(height: 24),

                  // Labour Wages Section
                  const Text('👥 Labour Payouts & Daily Wages', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 6),
                  if (labour.isEmpty)
                    const Text('No labour logged today.', style: TextStyle(color: Colors.grey, fontSize: 12))
                  else
                    ...labour.map((l) => Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: ListTile(
                            dense: true,
                            title: Text('${l.count} ${l.trade.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('Wage Rate: ₹${l.wageRate}/day'),
                            trailing: Text('₹${(l.count * l.wageRate).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        )),
                  const Divider(height: 24),

                  // Operational Expenses Section
                  const Text('💰 Direct Expenses & Site Petty Cash', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  const SizedBox(height: 6),
                  if (expenses.isEmpty)
                    const Text('No direct expenses logged today.', style: TextStyle(color: Colors.grey, fontSize: 12))
                  else
                    ...expenses.map((e) => Card(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          child: ListTile(
                            dense: true,
                            title: Text(e.payee, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${e.category.toUpperCase()} • ${e.description}'),
                            trailing: Text('₹${e.amount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showWorkersBreakdownModal(BuildContext context, AppState state) {
    final labour = state.labour;
    final totalCount = labour.fold(0, (s, l) => s + l.count);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Labour Attendance Roster', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('$totalCount Present', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.teal)),
              ],
            ),
            const SizedBox(height: 16),
            if (labour.isEmpty)
              const Center(child: Padding(padding: EdgeInsets.all(16), child: Text('No attendance recorded today.')))
            else
              ...labour.map((l) => Card(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    child: ListTile(
                      leading: const CircleAvatar(backgroundColor: Color(0xFFE0F2F1), child: Icon(Icons.person, color: Colors.teal)),
                      title: Text('${l.count} ${l.trade.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('Daily Wage: ₹${l.wageRate} • Total: ₹${(l.count * l.wageRate).toStringAsFixed(0)}'),
                    ),
                  )),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardHome(BuildContext context, AppState state) {
    final totalActiveSites = state.sites.length;
    final totalWorkersToday = state.labour.fold(0, (sum, l) => sum + l.count);
    final totalSpendToday = state.materials.fold(0.0, (sum, m) => sum + m.cost) +
        state.expenses.fold(0.0, (sum, e) => sum + e.amount) +
        state.labour.fold(0.0, (sum, l) => sum + (l.count * l.wageRate));

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E40AF),
        foregroundColor: Colors.white,
        elevation: 1,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('KARIGAR', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
            Text('${state.tr('contractor')}: ${state.currentUser?.name ?? "Vikram Malhotra"}', style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profile & Settings',
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileSettingsScreen()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: state.tr('logout'),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: Text(state.tr('logout')),
                  content: const Text('Are you sure you want to log out of Contractor account?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(state.tr('cancel'))),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(state.tr('logout')),
                    ),
                  ],
                ),
              );
              if (confirm == true && mounted) {
                await state.logout();
                if (mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                }
              }
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1D4ED8),
        foregroundColor: Colors.white,
        elevation: 4,
        tooltip: 'AI Chatbot',
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const VoiceAiAssistantScreen()),
          );
        },
        child: const Icon(Icons.chat_bubble_rounded),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await state.loadSites();
          await state.loadSiteData();
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Top Task Bar (Add Site)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6, offset: const Offset(0, 2)),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () => AddSiteModal.show(context),
                  icon: const Icon(Icons.add_business, size: 20),
                  label: Text('+ ${state.tr("add_site")}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // 0. PORTFOLIO PROGRESS OVERVIEW CARD
            Container(
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E40AF), Color(0xFF1D4ED8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF1E40AF).withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3)),
                ],
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'PORTFOLIO PROGRESS OVERVIEW',
                        style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '${state.sites.isNotEmpty ? (state.sites.fold(0, (s, site) => s + site.progressPercentage) / state.sites.length).round() : 0}% Avg Complete',
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: state.sites.isNotEmpty
                          ? ((state.sites.fold(0, (s, site) => s + site.progressPercentage) / state.sites.length) / 100.0).clamp(0.0, 1.0)
                          : 0.0,
                      minHeight: 8,
                      backgroundColor: Colors.white24,
                      color: const Color(0xFF60A5FA),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildPortfolioMetric('Active Sites', '$totalActiveSites', Icons.apartment),
                      _buildPortfolioMetric('On Track', '${state.sites.where((s) => s.health == 'green').length}', Icons.check_circle_outline),
                      _buildPortfolioMetric('Alerts', '${state.sites.where((s) => s.health != 'green').length}', Icons.warning_amber_rounded),
                      _buildPortfolioMetric('Value', '₹${(state.sites.fold(0.0, (s, site) => s + site.budget) / 10000000).toStringAsFixed(2)} Cr', Icons.account_balance),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Top Clickable Summary Cards (Spend Today, Workers, Active Sites)
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _showSpendBreakdownModal(context, state),
                    child: _buildMetricCard(
                      title: state.tr('spend_today'),
                      val: '₹${totalSpendToday.toStringAsFixed(0)}',
                      icon: Icons.account_balance_wallet_rounded,
                      gradientColors: const [Color(0xFF1E3A8A), Color(0xFF2563EB)],
                      badgeText: 'DETAILS',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _showWorkersBreakdownModal(context, state),
                    child: _buildMetricCard(
                      title: state.tr('workers_on_site'),
                      val: '$totalWorkersToday',
                      icon: Icons.groups_rounded,
                      gradientColors: const [Color(0xFF065F46), Color(0xFF059669)],
                      badgeText: 'ROSTER',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMetricCard(
                    title: state.tr('active_sites'),
                    val: '$totalActiveSites',
                    icon: Icons.apartment_rounded,
                    gradientColors: const [Color(0xFF581C87), Color(0xFF7C3AED)],
                    badgeText: 'SYNCED',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Site Cards Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(state.tr('all_sites'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text('${state.sites.length} Projects', style: const TextStyle(color: Colors.grey, fontSize: 13)),
              ],
            ),
            const SizedBox(height: 12),

            // Site Cards
            if (state.sites.isEmpty)
              const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('No sites available.')))
            else
              ...state.sites.map((site) => _buildSiteCard(context, site, state)),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String val,
    required IconData icon,
    required List<Color> gradientColors,
    String? badgeText,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withOpacity(0.3),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.22),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    badgeText,
                    style: const TextStyle(fontSize: 8, color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            val,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(fontSize: 10, color: Colors.white70, fontWeight: FontWeight.w600),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildPortfolioMetric(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white70, size: 18),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10)),
      ],
    );
  }

  Widget _buildSiteCard(BuildContext context, SiteModel site, AppState state) {
    final siteLabours = state.labour.where((l) => l.siteId == site.id).toList();
    final siteMaterials = state.materials.where((m) => m.siteId == site.id).toList();
    final siteExpenses = state.expenses.where((e) => e.siteId == site.id).toList();
    final siteAlerts = state.alerts.where((a) => a.siteId == site.id && !a.isRead).toList();

    final workerCount = siteLabours.fold(0, (s, l) => s + l.count);
    final spend = siteMaterials.fold(0.0, (s, m) => s + m.cost) +
        siteExpenses.fold(0.0, (s, e) => s + e.amount) +
        siteLabours.fold(0.0, (s, l) => s + (l.count * l.wageRate));

    Color healthColor = const Color(0xFF10B981);
    String healthEmoji = '🟢';
    if (site.health == 'red' || siteAlerts.any((a) => a.severity == 'high')) {
      healthColor = Colors.red;
      healthEmoji = '🔴';
    } else if (site.health == 'yellow' || siteAlerts.isNotEmpty) {
      healthColor = Colors.amber.shade700;
      healthEmoji = '🟡';
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          state.selectSite(site);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => SiteDetailScreen(site: site)),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(site.name, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(
                          '${site.type.toUpperCase()} • ${site.address}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: healthColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(healthEmoji, style: const TextStyle(fontSize: 12)),
                        const SizedBox(width: 4),
                        Text(
                          site.health.toUpperCase(),
                          style: TextStyle(color: healthColor, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Milestone Progress', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  Text('${site.progressPercentage}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF))),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: (site.progressPercentage / 100.0).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade200,
                  color: const Color(0xFF1E40AF),
                ),
              ),
              const SizedBox(height: 14),

              Row(
                children: [
                  _buildMiniStat(Icons.currency_rupee, 'Spend: ₹${spend.toStringAsFixed(0)}'),
                  const SizedBox(width: 14),
                  _buildMiniStat(Icons.people, '$workerCount workers'),
                  const Spacer(),
                  if (siteAlerts.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber, size: 12, color: Colors.red),
                          const SizedBox(width: 3),
                          Text('${siteAlerts.length} alert', style: const TextStyle(fontSize: 11, color: Colors.red, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, color: Colors.grey),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniStat(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.black54),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.black87)),
      ],
    );
  }
}
