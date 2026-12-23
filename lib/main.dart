import 'package:deli_social_mobile/api/appRoute.dart';
import 'package:deli_social_mobile/pages/dashboard/dashboard.dart';
import 'package:deli_social_mobile/pages/layout/appLayout.dart';
import 'package:deli_social_mobile/pages/login/login.dart';
import 'package:deli_social_mobile/pages/message/message.dart';
import 'package:deli_social_mobile/pages/profile/profile.dart';
import 'package:deli_social_mobile/pages/post_detail.dart';
import 'package:deli_social_mobile/pages/setting/setting.dart';
import 'package:deli_social_mobile/pages/social/game_page.dart';
import 'package:deli_social_mobile/pages/social/groups_page.dart';
import 'package:deli_social_mobile/pages/social/notifications_page.dart';
import 'package:deli_social_mobile/pages/social/people_page.dart';
import 'package:deli_social_mobile/pages/social/tools_page.dart';
import 'package:deli_social_mobile/pages/social/watch_page.dart';
import 'package:deli_social_mobile/service/auth/auth-service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (error) {
    debugPrint('Firebase initialization failed: $error');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    scrollBehavior: const MaterialScrollBehavior().copyWith(scrollbars: false),
    initialRoute: AppRoutes.login,
    routes: {
      AppRoutes.login: (_) => const AuthGate(),
      AppRoutes.home: (_) => AppLayout(child: const Dashboard()),
      AppRoutes.dashboard: (_) => AppLayout(child: const Dashboard()),
      AppRoutes.people: (_) => const AppLayout(child: PeoplePage()),
      AppRoutes.messages: (_) => const AppLayout(child: MessagesPage()),
      AppRoutes.groups: (_) => const AppLayout(child: GroupsPage()),
      AppRoutes.watch: (_) => const AppLayout(child: WatchPage()),
      AppRoutes.game: (_) => const AppLayout(child: GamePage()),
      AppRoutes.notifications: (_) =>
          const AppLayout(child: NotificationsPage()),
      AppRoutes.profile: (_) => AppLayout(child: const Profile()),
      AppRoutes.settings: (_) => AppLayout(child: Settings()),
      AppRoutes.tools: (_) => const AppLayout(child: ToolsPage()),
    },
    onGenerateRoute: (settings) {
      final name = settings.name ?? '';
      if (name.startsWith(AppRoutes.postPrefix)) {
        final postId = name.substring(AppRoutes.postPrefix.length);
        if (postId.isNotEmpty) {
          return MaterialPageRoute(
            settings: settings,
            builder: (_) => PostDetailPage(postId: postId),
          );
        }
      }
      return null;
    },
  );
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<bool> _session;

  @override
  void initState() {
    super.initState();
    _session = _hasValidSession();
  }

  Future<bool> _hasValidSession() async =>
      (await AuthService.autoLogin()).success;

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _session,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return snapshot.data == true
          ? AppLayout(child: const Dashboard())
          : const LoginPage();
    },
  );
}
