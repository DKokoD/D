import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart' as auth;

import 'firebase_options.dart';
import 'database.dart';
import 'models/prayer_models.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseInitialized = false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint("Firebase Initialization Error: $e");
  } finally {
    // Only treat Firebase as ready if an app instance actually exists.
    firebaseInitialized = Firebase.apps.isNotEmpty;
  }

  runApp(ChurchPrayerApp(firebaseInitialized: firebaseInitialized));
}

// Theme Constants
const Color _primaryBlue = Color(0xFF1A237E);
const Color _secondaryGold = Color.fromARGB(255, 218, 177, 102);

class ChurchPrayerApp extends StatelessWidget {
  final bool firebaseInitialized;

  const ChurchPrayerApp({super.key, required this.firebaseInitialized});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _primaryBlue,
          primary: _primaryBlue,
          secondary: _secondaryGold,
          surface: const Color(0xFFFFFFFF),
        ),
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          },
        ),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          backgroundColor: Colors.white,
          foregroundColor: _primaryBlue,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: _primaryBlue,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: Colors.grey),
          ),
          clipBehavior: Clip.antiAlias,
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: _secondaryGold,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
            textStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _primaryBlue, width: 2),
          ),
        ),
      ),
      home: firebaseInitialized
          ? const _AuthGate()
          : Scaffold(
              body: Center(
                child: Text(
                  "Firebase is not initialized. Check your firebase_options.dart and configuration.",
                  textAlign: TextAlign.center,
                ),
              ),
            ),
    );
  }
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _authAvailable = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();

    // Critical: auth.FirebaseAuth.instance can throw on Web if no app exists.
    try {
      // Accessing FirebaseAuth.instance is the risky part.
      // If it succeeds, we can safely use authStateChanges().
      // ignore: unused_local_variable
      final _ = auth.FirebaseAuth.instance;
      _authAvailable = true;
    } catch (e) {
      debugPrint("FirebaseAuth unavailable: $e");
      _authAvailable = false;
    } finally {
      if (mounted) {
        setState(() {
          _checking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!_authAvailable) {
      return Scaffold(
        body: Center(
          child: Text(
            "Firebase Auth is not available. Check Firebase initialization on this device.",
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return StreamBuilder<auth.User?>(
      stream: auth.FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (authSnapshot.hasData && authSnapshot.data != null) {
          final firebaseUserEmail = authSnapshot.data?.email;

          if (firebaseUserEmail == null) {
            return Scaffold(
              body: Center(
                child: Text("Error: Authenticated user has no email."),
              ),
            );
          }

          return FutureBuilder<User?>(
            future: Database.getUser(firebaseUserEmail),
            builder: (context, userProfileSnapshot) {
              if (userProfileSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              if (userProfileSnapshot.hasData &&
                  userProfileSnapshot.data != null) {
                currentUser = userProfileSnapshot.data!;
                return HomeScreen(
                  onLogout: () => _showLogoutDialog(context),
                );
              }

              return Scaffold(
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("User profile not found in database."),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () async {
                          await auth.FirebaseAuth.instance.signOut();
                        },
                        child: const Text("Logout"),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        }


        return LoginScreen(
          onLoginSuccess: () {
            // Immediately route to Calendar (today's prayers screen)
            // so user doesn't need to tap the calendar icon.
            if (!mounted) return;
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => HomeScreen(
                  onLogout: () => _showLogoutDialog(context),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

Future<void> _showLogoutDialog(BuildContext context) async {
  final bool? confirm = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text("Logout"),
      content: const Text("Are you sure you want to log out?"),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text("Cancel"),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text("Logout", style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );

  if (confirm == true) {
    await auth.FirebaseAuth.instance.signOut();
    currentUser = User(
      id: 'guest',
      name: 'Guest',
      experience: false,
    );
  }
}
