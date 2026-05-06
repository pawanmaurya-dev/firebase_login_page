import 'package:flutter/material.dart';

import '../../biometric_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final BiometricService _biometricService = BiometricService();
  bool _authenticated = false;
  bool _loading = false;

  Future<void> _authenticateOnTap() async {
    setState(() => _loading = true);

    final success = await _biometricService.authenticate();

    if (!mounted) return;

    setState(() {
      _authenticated = success;
      _loading = false;
    });

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Authentication failed"),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Home")),
      body: Center(
        child: _authenticated
            ? const Text(
          "✅ Home",
          style: TextStyle(fontSize: 24),
        )
            : _loading
            ? const CircularProgressIndicator()
            : ElevatedButton(
          onPressed: _authenticateOnTap,
          child: const Text("Login with Fingerprint / PIN"),
        ),
      ),
    );
  }
}
