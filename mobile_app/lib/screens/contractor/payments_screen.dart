import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../providers/app_state.dart';

class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final currentSite = state.currentSite;

    final subcontractors = state.subcontractors.where((s) => s.siteId == currentSite?.id).toList();
    final payments = state.payments.where((p) => p.siteId == currentSite?.id).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payments & Dues'),
        backgroundColor: const Color(0xFF1E40AF),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Section 1: Outstanding from Clients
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
                      const Text('Client Invoices & Receivables', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
                        child: const Text('Receivable', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF))),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(backgroundColor: Color(0xFFEFF6FF), child: Icon(Icons.person, color: Color(0xFF1E40AF))),
                    title: const Text('Sharma ji (Client)', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: const Text('Milestone 3 Due: 2nd Floor Slab\nDue Date: 15 Oct 2026', style: TextStyle(fontSize: 12)),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: const [
                        Text('₹1,50,000', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E40AF))),
                        Text('Pending', style: TextStyle(fontSize: 11, color: Colors.orange)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(40),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('📲 Payment reminder WhatsApp message queued to Sharma ji (+91 98345 67890)')),
                      );
                    },
                    icon: const Icon(Icons.send, size: 16),
                    label: const Text('Send Reminder on WhatsApp'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Section 2: Subcontractors Due Tracker
          const Text('Subcontractor Payables', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (subcontractors.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No subcontractors added yet.')))
          else
            ...subcontractors.map((sub) {
              final due = sub.contractAmount - sub.paidAmount;
              return Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(sub.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              Text(sub.trade, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Due: ₹${due.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                              Text('Total: ₹${sub.contractAmount.toStringAsFixed(0)}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFF1E40AF)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              ),
                              onPressed: () {
                                _showMarkPaidDialog(context, state, sub, due);
                              },
                              icon: const Icon(Icons.check, size: 16, color: Color(0xFF1E40AF)),
                              label: const Text('Mark Paid', style: TextStyle(color: Color(0xFF1E40AF))),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.call, color: Color(0xFF2563EB)),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Calling ${sub.name} (${sub.phone})...')),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 16),

          // Section 3: Payment History
          const Text('Recent Payment Ledger', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          ...payments.map((p) {
            final isReceived = p.type == 'received';
            return Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(
                  backgroundColor: isReceived ? Colors.green.shade50 : Colors.red.shade50,
                  child: Icon(
                    isReceived ? Icons.arrow_downward : Icons.arrow_upward,
                    color: isReceived ? Colors.green : Colors.red,
                    size: 16,
                  ),
                ),
                title: Text(p.party, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${p.date} • ${p.description}'),
                trailing: Text(
                  '${isReceived ? "+" : "-"}₹${p.amount.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isReceived ? Colors.green.shade800 : Colors.red.shade800,
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _showMarkPaidDialog(BuildContext context, AppState state, SubcontractorModel sub, double due) {
    final controller = TextEditingController(text: due > 0 ? (due > 10000 ? '10000' : due.toStringAsFixed(0)) : '5000');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Record Payment to ${sub.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (₹)', border: OutlineInputBorder()),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E40AF), foregroundColor: Colors.white),
            onPressed: () {
              final amt = double.tryParse(controller.text) ?? 0.0;
              if (amt > 0) {
                state.markSubcontractorPaid(sub, amt);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Payment of ₹$amt recorded for ${sub.name}')),
                );
              }
            },
            child: const Text('Confirm Payment'),
          ),
        ],
      ),
    );
  }
}
