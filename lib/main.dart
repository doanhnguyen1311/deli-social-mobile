import 'package:deli_social_mobile/pages/dashboard/dashboard.dart';
import 'package:deli_social_mobile/pages/layout/appLayout.dart';
import 'package:deli_social_mobile/pages/login/login.dart';
import 'package:deli_social_mobile/pages/message/message.dart';
import 'package:deli_social_mobile/pages/profile/profile.dart';
import 'package:deli_social_mobile/pages/setting/setting.dart';
import 'package:deli_social_mobile/pages/social/game_page.dart';
import 'package:deli_social_mobile/pages/social/groups_page.dart';
import 'package:deli_social_mobile/pages/social/notifications_page.dart';
import 'package:deli_social_mobile/pages/social/people_page.dart';
import 'package:deli_social_mobile/pages/social/tools_page.dart';
import 'package:deli_social_mobile/pages/social/watch_page.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        scrollbars: false,
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => LoginPage(),
        "/home": (context) => AppLayout(child: Dashboard()),
        "/people": (context) => const AppLayout(child: PeoplePage()),
        "/messages": (context) => const AppLayout(child: MessagesPage()),
        "/groups": (context) => const AppLayout(child: GroupsPage()),
        "/watch": (context) => const AppLayout(child: WatchPage()),
        "/game": (context) => const AppLayout(child: GamePage()),
        "/notifications": (context) => const AppLayout(child: NotificationsPage()),
        "/profile": (context) => AppLayout(child: Profile()),
        "/settings": (context) => AppLayout(child: Settings()),
        "/tools": (context) => const AppLayout(child: ToolsPage()),
      },
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('You have pushed the button this many times:'),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ),
    );
  }
}
