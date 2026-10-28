import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/app_models.dart';
import '../../providers/app_state.dart';
import '../auth/login_screen.dart';

class ProfileSettingsScreen extends StatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  State<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends State<ProfileSettingsScreen> {
  bool _notificationsEnabled = true;
  bool _gpsAutoDetection = true;

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final user = state.currentUser;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Profile & Settings'),
        backgroundColor: const Color(0xFF1E40AF),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User Profile Card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: const Color(0xFFEFF6FF),
                    child: Icon(
                      user?.role == UserRole.contractor ? Icons.engineering : Icons.person_pin,
                      size: 42,
                      color: const Color(0xFF1E40AF),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? 'User',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Phone: ${user?.phone ?? "+91 98123 45678"}',
                          style: const TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            (user?.role.name ?? 'supervisor').toUpperCase(),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1E40AF),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // App Settings Section
          const Text('App Preferences', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),

          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Column(
              children: [
                // Language Selection
                ListTile(
                  leading: const Icon(Icons.language, color: Color(0xFF1E40AF)),
                  title: const Text('App Language (भाषा)'),
                  subtitle: Text(
                    state.currentLanguage == 'hi'
                        ? 'हिन्दी (Hindi)'
                        : (state.currentLanguage == 'mr'
                            ? 'मराठी (Marathi)'
                            : (state.currentLanguage == 'gu'
                                ? 'ગુજરાતી (Gujarati)'
                                : (state.currentLanguage == 'en' ? 'English' : 'Hinglish'))),
                  ),
                  trailing: DropdownButton<String>(
                    value: state.currentLanguage,
                    underline: const SizedBox(),
                    items: const [
                      DropdownMenuItem(value: 'en', child: Text('English')),
                      DropdownMenuItem(value: 'hi', child: Text('हिन्दी (Hindi)')),
                      DropdownMenuItem(value: 'hinglish', child: Text('Hinglish')),
                      DropdownMenuItem(value: 'mr', child: Text('मराठी (Marathi)')),
                      DropdownMenuItem(value: 'gu', child: Text('ગુજરાતી (Gujarati)')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        state.setLanguage(val);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Language updated to ${val.toUpperCase()}')),
                        );
                      }
                    },
                  ),
                ),
                const Divider(height: 1),

                // Real-Time Notifications
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined, color: Color(0xFF1E40AF)),
                  title: const Text('Real-Time Work Alerts'),
                  subtitle: const Text('Get instant alerts on emergency hazards & overdue tasks'),
                  value: _notificationsEnabled,
                  activeColor: const Color(0xFF2563EB),
                  onChanged: (val) {
                    setState(() => _notificationsEnabled = val);
                  },
                ),
                const Divider(height: 1),

                // GPS Auto Detection
                SwitchListTile(
                  secondary: const Icon(Icons.location_on_outlined, color: Color(0xFF1E40AF)),
                  title: const Text('GPS Auto-Location Priority'),
                  subtitle: const Text('Automatically open the nearest site where you are located'),
                  value: _gpsAutoDetection,
                  activeColor: const Color(0xFF2563EB),
                  onChanged: (val) {
                    setState(() => _gpsAutoDetection = val);
                    if (val) {
                      state.detectAndSelectSite();
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Role Switch / Authentication Protection Note
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: const Row(
              children: [
                Icon(Icons.shield_outlined, color: Color(0xFF1E40AF)),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Role security enabled: Switching roles requires secure logout and OTP verification to protect site financials.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF1E40AF)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Logout Button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              await state.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Log Out / Switch Account', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
