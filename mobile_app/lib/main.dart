import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'models/app_models.dart';
import 'providers/app_state.dart';
import 'services/sync_service.dart';
import 'services/supabase_config.dart';
import 'screens/auth/login_screen.dart';
import 'screens/supervisor/supervisor_home_screen.dart';
import 'screens/contractor/contractor_dashboard_screen.dart';
import 'screens/chatgpt/chatgpt_site_manager_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('[Firebase] Init error: $e');
  }

  try {
    await SupabaseConfig.initialize();
  } catch (e) {
    debugPrint('[Supabase] Init error: $e');
  }

  runApp(const SiteManagerApp());
}

class SiteManagerApp extends StatelessWidget {
  const SiteManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SyncService.instance),
        ChangeNotifierProvider(create: (_) => AppState()),
      ],
      child: MaterialApp(
        title: 'KARIGAR',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Roboto',
          scaffoldBackgroundColor: const Color(0xFFF8FAFC),
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF1E40AF),
            primary: const Color(0xFF1E40AF),
            secondary: const Color(0xFF2563EB),
            surface: Colors.white,
          ),
          appBarTheme: const AppBarTheme(
            elevation: 0,
            centerTitle: false,
            backgroundColor: Color(0xFF1E40AF),
            foregroundColor: Colors.white,
          ),
          cardTheme: CardThemeData(
            elevation: 1,
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: EdgeInsets.zero,
          ),
        ),
        home: const RoleRouter(),
      ),
    );
  }
}

class RoleRouter extends StatelessWidget {
  const RoleRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);

    if (state.isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: Color(0xFF1E40AF)),
              SizedBox(height: 16),
              Text(
                'Loading KARIGAR...',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E40AF)),
              ),
            ],
          ),
        ),
      );
    }

    final user = state.currentUser;
    if (user == null) {
      return const LoginScreen();
    }

    // Modern ChatGPT-style Chat UI as the primary interface for both Supervisor and Contractor
    return const ChatGptSiteManagerScreen();
  }
}
