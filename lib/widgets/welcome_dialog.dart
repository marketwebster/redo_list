import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WelcomeDialog extends StatefulWidget {
  const WelcomeDialog({super.key});

  static Future<bool> shouldShowDialog() => _WelcomeDialogState.shouldShowDialog();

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

  @override
  State<WelcomeDialog> createState() => _WelcomeDialogState();
}

class _WelcomeDialogState extends State<WelcomeDialog> {
  bool _dontShowAgain = false;

  static const String _prefKey = 'welcomeDialogShown';

  static Future<bool> shouldShowDialog() async {
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getBool(_prefKey) ?? false);
  }

  Future<void> _setDialogShown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final success = await prefs.setBool(_prefKey, true);
      if (!success && mounted) {
        throw Exception('Failed to save preference');
      }
    } catch (e) {
      debugPrint('Error saving dialog preference: $e');
      rethrow;
    }
  }

  @override
  void initState() {
    super.initState();
    _loadPreference();
  }

  Future<void> _loadPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _dontShowAgain = prefs.getBool(_prefKey) ?? false;
        });
      }
    } catch (e) {
      debugPrint('Error loading dialog preference: $e');
    }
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
            // App icon with error handling
            Center(
              child: Image.asset(
                'assets/images/app_icon.png',
                height: 100,
                errorBuilder: (context, error, stackTrace) {
                  debugPrint('Error loading app icon: $error');
                  return Icon(
                    Icons.check_circle_outline,
                    size: 100,
                    color: theme.colorScheme.primary,
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            // Feature 1
            _buildSectionTitle('🔄 Flexible Task Management', theme),
            _buildBulletPoint('Custom reset periods for tasks.', theme),
            _buildBulletPoint('Rank tasks by importance.', theme),
            const SizedBox(height: 16),
            // Feature 2
            _buildSectionTitle('⚡ Track Your Progress', theme),
            _buildBulletPoint('Build and maintain streaks.', theme),
            _buildBulletPoint('Perfect for building habits.', theme),
            const SizedBox(height: 16),
            // Feature 3
            _buildSectionTitle('🎨 Customize Your View', theme),
            _buildBulletPoint('Personalizable task display.', theme),
            _buildBulletPoint('Swipe to edit/delete & hold to reorder.', theme),
            const SizedBox(height: 16),
            // Feature 4
            _buildSectionTitle('📤 Share & Organize', theme),
            _buildBulletPoint('Export your custom views.', theme),
            _buildBulletPoint('Perfect for work and personal use.', theme),
          ],
        ),
      ),
      actions: [
        CheckboxListTile(
          title: const Text('Don\'t show this again'),
          value: _dontShowAgain,
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: const EdgeInsets.only(left: 8, right: 24),
          onChanged: (value) async {
            final newValue = value ?? false;
            setState(() {
              _dontShowAgain = newValue;
            });
            
            if (newValue) {
              try {
                await _setDialogShown();
              } catch (e) {
                // Revert checkbox state on error
                if (mounted) {
                  setState(() {
                    _dontShowAgain = false;
                  });
                }
                // Show error to user
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: const Text('Failed to save preference'),
                      behavior: SnackBarBehavior.floating,
                      margin: const EdgeInsets.all(16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  );
                }
              }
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

  Widget _buildSectionTitle(String text, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, top: 4.0),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }

  Widget _buildBulletPoint(String text, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0, bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• ',
            style: TextStyle(fontSize: 16, color: theme.colorScheme.primary, height: 1.4),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 14, height: 1.4, color: theme.colorScheme.onSurface),
            ),
          ),
        ],
      ),
    );
  }


}
