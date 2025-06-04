import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/settings_service.dart';
import '../widgets/gradient_background.dart';

class SettingsPage extends StatelessWidget {
  final SettingsService settingsService;
  final ValueChanged<Color> onColorThemeChanged;
  final Color primaryColor;

  const SettingsPage({
    super.key,
    required this.settingsService,
    required this.onColorThemeChanged,
    required this.primaryColor,
  });

  // Helper to convert "HH:mm" 24h format to 12h AM/PM format
  String _formatTimeTo12Hour(String time24) {
    final parts = time24.split(':');
    if (parts.length != 2) return time24;

    int hour = int.tryParse(parts[0]) ?? 0;
    int minute = int.tryParse(parts[1]) ?? 0;

    if (hour >= 0 && hour < 24 && minute >= 0 && minute < 60) {
      String period = hour >= 12 ? 'PM' : 'AM';
      int hour12 = hour > 12
          ? hour - 12
          : hour == 0
          ? 12
          : hour;
      return '$hour12:${parts[1]} $period';
    }

    return time24; // fallback if invalid
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: const Text(
          'Settings',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: GradientBackground(
        primaryColor: primaryColor,
        child: Consumer<SettingsService>(
          builder: (context, settings, child) {
            return ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                SwitchListTile(
                  title: const Text('Enable Priority Colors'),
                  subtitle: const Text('Red for high, Green for medium, Blue for low'),
                  value: settings.enablePriorityColors,
                  onChanged: (value) async {
                    await settings.setEnablePriorityColors(value);
                  },
                  activeColor: primaryColor,
                  inactiveThumbColor: Colors.grey[400],
                  inactiveTrackColor: Colors.grey[200],
                ),
                const SizedBox(height: 16.0),
                SwitchListTile(
                  title: const Text('Enable Priority Numerals'),
                  subtitle: const Text('I for high, II for medium, III for low'),
                  value: settings.enablePriorityNumbers,
                  onChanged: (value) async {
                    await settings.setEnablePriorityNumbers(value);
                  },
                  activeColor: primaryColor,
                  inactiveThumbColor: Colors.grey[400],
                  inactiveTrackColor: Colors.grey[200],
                ),
                const SizedBox(height: 16.0),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                  ),
                  child: ListTile(
                    title: const Text('Daily Start Time'),
                    subtitle: const Text('Time when daily tasks reset'),
                    trailing: Container(
                      width: 85, // Slightly wider to accommodate the time
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 5), // Add 5px right padding
                      child: Text(
                        _formatTimeTo12Hour(settings.dailyStartTime),
                        style: const TextStyle(fontSize: 16, color: Colors.black87),
                      ),
                    ),
                    onTap: () async {
                      final TimeOfDay? time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay(
                          hour: int.parse(settings.dailyStartTime.split(':')[0]),
                          minute: int.parse(settings.dailyStartTime.split(':')[1]),
                        ),
                      );
                      if (time != null) {
                        final formattedTime =
                            '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                        await settings.setDailyStartTime(formattedTime);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 16.0),
                ListTile(
                  title: const Text('Week Start Day'),
                  subtitle: const Text('Day when weekly tasks reset'),
                  trailing: DropdownButton<String>(
                    value: settings.weekStart,
                    items: ['monday', 'sunday'].map((String day) {
                      return DropdownMenuItem<String>(
                        value: day,
                        child: Text(day[0].toUpperCase() + day.substring(1)),
                      );
                    }).toList(),
                    onChanged: (value) async {
                      if (value != null) {
                        await settings.setWeekStart(value);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 16.0),
                ListTile(
                  title: const Text('Color Theme'),
                  subtitle: const Text('App primary color'),
                  trailing: ColorThemeDropdown(
                    onColorThemeChanged: onColorThemeChanged,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class ColorThemeDropdown extends StatelessWidget {
  final ValueChanged<Color> onColorThemeChanged;

  const ColorThemeDropdown({
    super.key,
    required this.onColorThemeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsService>(
      builder: (context, settings, child) {
        final colorThemes = settings.colorThemes;
        final currentColor = colorThemes.firstWhere(
              (c) => c.value == settings.colorTheme.value,
          orElse: () => colorThemes.first,
        );

        return DropdownButton<Color>(
          value: currentColor,
          items: colorThemes.map((Color color) {
            return DropdownMenuItem<Color>(
              value: color,
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    color: color,
                  ),
                  const SizedBox(width: 8),
                  Text(_colorName(color)),
                ],
              ),
            );
          }).toList(),
          onChanged: (Color? newColor) async {
            if (newColor != null) {
              await settings.setColorTheme(newColor);
              onColorThemeChanged(newColor);
            }
          },
        );
      },
    );
  }

  String _colorName(Color color) {
    if (color == Colors.blue) return 'Blue';
    if (color == Colors.teal) return 'Teal';
    if (color == Colors.green) return 'Green';
    if (color == Colors.purple) return 'Purple';
    if (color == Colors.red) return 'Red';
    if (color == Colors.orange) return 'Orange';
    return 'Custom';
  }
}
