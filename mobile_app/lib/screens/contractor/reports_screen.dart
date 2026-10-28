import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../providers/app_state.dart';
import '../../services/pdf_report_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final currentSite = state.currentSite;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Site Reports'),
        backgroundColor: const Color(0xFF1E40AF),
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Daily'),
            Tab(text: 'Weekly'),
            Tab(text: 'Monthly'),
            Tab(text: 'Custom'),
          ],
        ),
      ),
      body: currentSite == null
          ? const Center(child: Text('No site selected'))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildReportView('Daily', currentSite, state),
                _buildReportView('Weekly', currentSite, state),
                _buildReportView('Monthly', currentSite, state),
                _buildReportView('Custom', currentSite, state),
              ],
            ),
    );
  }

  Widget _buildReportView(String period, SiteModel site, AppState state) {
    final labours = state.labour.where((l) => l.siteId == site.id).toList();
    final materials = state.materials.where((m) => m.siteId == site.id).toList();
    final expenses = state.expenses.where((e) => e.siteId == site.id).toList();
    final progressList = state.progress.where((p) => p.siteId == site.id).toList();

    final totalLabour = labours.fold(0.0, (sum, l) => sum + (l.count * l.wageRate));
    final totalMaterial = materials.fold(0.0, (sum, m) => sum + m.cost);
    final totalOther = expenses.fold(0.0, (sum, e) => sum + e.amount);
    final totalSpend = totalLabour + totalMaterial + totalOther;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Summary Header Card
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '$period Summary - ${site.name}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
                      child: Text(period, style: const TextStyle(color: Color(0xFF1E40AF), fontWeight: FontWeight.bold, fontSize: 11)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildMetric('Total Spend', '₹${totalSpend.toStringAsFixed(0)}', const Color(0xFF1E40AF)),
                    _buildMetric('Workers Logged', '${labours.fold(0, (s, l) => s + l.count)}', Colors.black87),
                    _buildMetric('Material Cost', '₹${totalMaterial.toStringAsFixed(0)}', Colors.black87),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E40AF),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () {
                          PdfReportService.instance.previewOrSharePdf(
                            site: site,
                            period: period,
                            labours: labours,
                            materials: materials,
                            expenses: expenses,
                            progressUpdates: progressList,
                          );
                        },
                        icon: const Icon(Icons.download, size: 18),
                        label: const Text('Download PDF'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () {
                          PdfReportService.instance.previewOrSharePdf(
                            site: site,
                            period: period,
                            labours: labours,
                            materials: materials,
                            expenses: expenses,
                            progressUpdates: progressList,
                          );
                        },
                        icon: const Icon(Icons.share, size: 18),
                        label: const Text('WhatsApp Share'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Labour Breakdown
        const Text('Labour Attendance Ledger', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...labours.map((l) => Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.blue.shade100,
                  child: Text('${l.count}', style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
                title: Text('${l.trade.toUpperCase()} Attendance'),
                subtitle: Text('Rate: ₹${l.wageRate}/day'),
                trailing: Text('₹${(l.count * l.wageRate).toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            )),
        const SizedBox(height: 16),

        // Materials Log
        const Text('Materials Received & Used', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...materials.map((m) => Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.amber.shade100,
                  child: Icon(Icons.inventory_2, size: 14, color: Colors.amber.shade900),
                ),
                title: Text('${m.quantity} ${m.unit} ${m.item.toUpperCase()}'),
                subtitle: Text('${m.action.toUpperCase()} • ${m.supplier}'),
                trailing: Text('₹${m.cost.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            )),
      ],
    );
  }

  Widget _buildMetric(String label, String val, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        const SizedBox(height: 2),
        Text(val, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}
