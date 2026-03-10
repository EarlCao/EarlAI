import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/app_theme.dart';
import '../providers/theme_provider.dart';

class ThemeSettingsScreen extends ConsumerStatefulWidget {
  const ThemeSettingsScreen({super.key});

  @override
  ConsumerState<ThemeSettingsScreen> createState() => _ThemeSettingsScreenState();
}

class _ThemeSettingsScreenState extends ConsumerState<ThemeSettingsScreen> {
  bool _editDark = false;

  @override
  Widget build(BuildContext context) {
    final themeState = ref.watch(themeProvider);
    final notifier = ref.read(themeProvider.notifier);
    final palette = _editDark ? themeState.darkPalette : themeState.lightPalette;

    return Scaffold(
      appBar: AppBar(title: const Text('Theme Colors')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Edit dark theme'),
            value: _editDark,
            onChanged: (value) => setState(() => _editDark = value),
          ),
          const SizedBox(height: 8),
          _ColorRow(
            label: 'User bubble',
            color: palette.userBubble,
            onPick: (c) => _update(notifier, palette.copyWith(userBubble: c)),
          ),
          _ColorRow(
            label: 'Assistant bubble',
            color: palette.assistantBubble,
            onPick: (c) => _update(notifier, palette.copyWith(assistantBubble: c)),
          ),
          _ColorRow(
            label: 'Input border',
            color: palette.inputBorder,
            onPick: (c) => _update(notifier, palette.copyWith(inputBorder: c)),
          ),
          _ColorRow(
            label: 'Send button',
            color: palette.sendButton,
            onPick: (c) => _update(notifier, palette.copyWith(sendButton: c)),
          ),
          _ColorRow(
            label: 'Chat background',
            color: palette.historyBackground,
            onPick: (c) => _update(notifier, palette.copyWith(historyBackground: c)),
          ),
          _ColorRow(
            label: 'Download primary',
            color: palette.downloadPrimary,
            onPick: (c) => _update(notifier, palette.copyWith(downloadPrimary: c)),
          ),
          _ColorRow(
            label: 'Download outline',
            color: palette.downloadOutline,
            onPick: (c) => _update(notifier, palette.copyWith(downloadOutline: c)),
          ),
        ],
      ),
    );
  }

  Future<void> _update(ThemeNotifier notifier, AppThemeColors next) async {
    await notifier.updatePalette(forDark: _editDark, palette: next);
  }
}

class _ColorRow extends StatelessWidget {
  const _ColorRow({
    required this.label,
    required this.color,
    required this.onPick,
  });

  final String label;
  final Color color;
  final ValueChanged<Color> onPick;

  static const List<Color> _options = [
    Color(0xFF0C7A5B),
    Color(0xFF2EE6A6),
    Color(0xFF1F6FEB),
    Color(0xFF2563EB),
    Color(0xFF7C3AED),
    Color(0xFFDB2777),
    Color(0xFFDC2626),
    Color(0xFFF59E0B),
    Color(0xFF10B981),
    Color(0xFF374151),
    Color(0xFF111827),
    Color(0xFFF3F4F6),
    Color(0xFFFFFFFF),
  ];

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: InkWell(
        onTap: () => _showPicker(context),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.black12),
          ),
        ),
      ),
    );
  }

  Future<void> _showPicker(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Pick color for $label'),
          content: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _options
                .map(
                  (c) => GestureDetector(
                    onTap: () {
                      onPick(c);
                      Navigator.pop(context);
                    },
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: Colors.black12),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }
}
