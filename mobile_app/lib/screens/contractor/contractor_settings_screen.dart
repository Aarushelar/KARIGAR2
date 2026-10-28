import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../auth/login_screen.dart';

class ContractorSettingsScreen extends StatefulWidget {
  const ContractorSettingsScreen({super.key});

  @override
  State<ContractorSettingsScreen> createState() => _ContractorSettingsScreenState();
}

class _ContractorSettingsScreenState extends State<ContractorSettingsScreen> {
  bool _dailyDigestPush = true;
  bool _budgetThresholdAlert = true;
  bool _autoGpsTracking = true;

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final user = state.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Contractor Profile & Settings'),
        backgroundColor: const Color(0xFF1E40AF),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Profile Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Color(0xFFEFF6FF),
                    child: Icon(Icons.business_center, size: 34, color: Color(0xFF1E40AF)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.name ?? 'Vikram Malhotra', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(user?.phone ?? '+91 98765 43210', style: const TextStyle(color: Colors.grey, fontSize: 13)),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(8)),
                          child: const Text('Verified Civil Contractor', style: TextStyle(fontSize: 11, color: Color(0xFF1E40AF), fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Language Setting
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('App Language (भाषा)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      {'name': 'English', 'code': 'en'},
                      {'name': 'हिन्दी (Hindi)', 'code': 'hi'},
                      {'name': 'Hinglish', 'code': 'hinglish'},
                    ].map((entry) {
                      final isSel = state.currentLanguage == entry['code'];
                      return ChoiceChip(
                        label: Text(entry['name']!),
                        selected: isSel,
                        selectedColor: const Color(0xFFEFF6FF),
                        labelStyle: TextStyle(
                          color: isSel ? const Color(0xFF1E40AF) : Colors.black87,
                          fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                        ),
                        side: BorderSide(color: isSel ? const Color(0xFF1E40AF) : Colors.grey.shade300),
                        onSelected: (val) {
                          if (val) {
                            state.setLanguage(entry['code']!);
                          }
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Real-time Notification & Live Tracking Settings Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            elevation: 1,
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.my_location, color: Color(0xFF1E40AF)),
                  title: const Text('Live Supervisor Geofence Monitoring'),
                  subtitle: const Text('Get instant alerts when supervisor enters or leaves site'),
                  value: _autoGpsTracking,
                  activeColor: const Color(0xFF2563EB),
                  onChanged: (val) => setState(() => _autoGpsTracking = val),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active, color: Color(0xFF1E40AF)),
                  title: const Text('Daily 8 PM Digest Push'),
                  subtitle: const Text('Receive end-of-day site summary and PDF report'),
                  value: _dailyDigestPush,
                  activeColor: const Color(0xFF2563EB),
                  onChanged: (val) => setState(() => _dailyDigestPush = val),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.warning_amber, color: Colors.amber),
                  title: const Text('Budget Threshold Alerts'),
                  subtitle: const Text('Alert when material or labour crosses 50% budget'),
                  value: _budgetThresholdAlert,
                  activeColor: const Color(0xFF2563EB),
                  onChanged: (val) => setState(() => _budgetThresholdAlert = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Secure Logout
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade50,
              foregroundColor: Colors.red.shade700,
              elevation: 0,
              side: BorderSide(color: Colors.red.shade200),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Log Out?'),
                  content: const Text('Are you sure you want to log out of KARIGAR?'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Log Out'),
                    ),
                  ],
                ),
              );

              if (confirm == true && mounted) {
                await state.logout();
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            icon: const Icon(Icons.logout, size: 20),
            label: const Text('Log Out of KARIGAR Account', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
