import 'package:flutter/material.dart';
import 'package:tanimart_sas/pages/login.dart';
import 'package:tanimart_sas/pages/register.dart';
import 'package:tanimart_sas/pages/users/beranda.dart';
import 'package:tanimart_sas/pages/admin/beranda.dart';
import 'package:tanimart_sas/pages/farmer/beranda.dart';
import 'package:tanimart_sas/services/api.services.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      routes: {
        '/login': (context) => LoginPage(),
        '/register': (context) => RegisterPage(),
        '/home': (context) => HomePage(),
      },
      initialRoute: '/login',
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<String?> _token;
  late Future<int?> _role;
  @override
  void initState() {
    super.initState();
    _token = ApiService.getToken();
    _role = ApiService.getRole();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _token,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.data == null) {
          return LoginPage();
        }

        return FutureBuilder(
          future: _role,
          builder: (context, roleSnapshot) {
            if (roleSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }
            switch (roleSnapshot.data) {
              case 1:
                return HomePage_Admin();

              case 2:
                return HomePage_Farmer();

              case 3:
                return HomePage();

              default:
                return LoginPage();
            }
          },
        );
      },
    );
  }
}
