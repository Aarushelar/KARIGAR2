import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';

class SiteListScreen extends StatelessWidget {
  const SiteListScreen({super.key});

  Color _getHealthColor(String health) {
    if (health == 'red') return Colors.red;
    if (health == 'yellow') return Colors.amber.shade700;
    return const Color(0xFF10B981);
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Assigned Sites'),
        backgroundColor: const Color(0xFF1E40AF),
        foregroundColor: Colors.white,
      ),
      body: state.sites.isEmpty
          ? const Center(child: Text('No sites assigned.'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: state.sites.length,
              itemBuilder: (ctx, index) {
                final site = state.sites[index];
                final isCurrent = site.id == state.currentSite?.id;
                final healthColor = _getHealthColor(site.health);

                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: isCurrent
                        ? const BorderSide(color: Color(0xFF1E40AF), width: 2)
                        : BorderSide.none,
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    leading: CircleAvatar(
                      backgroundColor: healthColor.withOpacity(0.15),
                      child: Icon(Icons.business, color: healthColor),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            site.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: healthColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            site.health.toUpperCase(),
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: healthColor),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(site.address, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text('Progress: ${site.progressPercentage}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            const Spacer(),
                            Text('Budget: ₹${(site.budget / 100000).toStringAsFixed(1)}L', style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      state.selectSite(site);
                      Navigator.pop(context);
                    },
                  ),
                );
              },
            ),
    );
  }
}
