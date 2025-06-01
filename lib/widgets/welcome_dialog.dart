import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WelcomeDialog extends StatelessWidget {
  const WelcomeDialog({super.key});

  static const String _prefKey = 'welcomeDialogShown';

  static Future<bool> shouldShowDialog() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_prefKey) ?? false);
  }

  static Future<void> setDialogShown() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
      ),
      title: const Text(
        'Welcome to Redo List!',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 16),
            // App icon
            Center(
              child: Image.asset('assets/images/app_icon.png', height: 100),
            ),
            const SizedBox(height: 24),
            // Feature 1
            _buildSectionTitle('🔄 Flexible Task Management'),
            _buildBulletPoint('Custom reset periods for tasks'),
            _buildBulletPoint('Rank tasks by importance'),
            const SizedBox(height: 16),
            // Feature 2
            _buildSectionTitle('⚡ Track Your Progress'),
            _buildBulletPoint('Build and maintain streaks'),
            _buildBulletPoint('Perfect for building habits'),
            const SizedBox(height: 16),
            // Feature 3
            _buildSectionTitle('🎨 Customize Your View'),
            _buildBulletPoint('Swipe to edit/delete'),
            _buildBulletPoint('Personalizable task display'),
            const SizedBox(height: 16),
            // Feature 4
            _buildSectionTitle('📤 Share & Organize'),
            _buildBulletPoint('Export your custom views'),
            _buildBulletPoint('Perfect for work and personal use'),
          ],
        ),
      ),
      actions: [
        CheckboxListTile(
          title: const Text('Don\'t show this again'),
          value: false,
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: const EdgeInsets.only(left: 8, right: 24),
          onChanged: (value) {
            if (value == true) {
              setDialogShown();
            }
          },
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Get Started'),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, top: 4.0),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.blue,
        ),
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0, bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '• ',
            style: TextStyle(fontSize: 16, color: Colors.blue, height: 1.4),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, height: 1.4, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> show(BuildContext context) async {
    final shouldShow = await shouldShowDialog();
    if (shouldShow && context.mounted) {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const WelcomeDialog(),
      );
    }
  }
}
