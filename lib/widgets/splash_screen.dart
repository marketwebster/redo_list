import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/redo_provider.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final redoProvider = Provider.of<RedoProvider>(context, listen: false);
    
    // Wait for initial load
    while (redoProvider.isLoading) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    
    // Trigger initial check of redo items
    await redoProvider.checkAndResetPeriods();
    
    // Navigate to home page
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
} 