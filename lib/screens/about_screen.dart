import 'package:flutter/material.dart';

import '../utils/constants.dart';
import '../widgets/app_logo.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const AppLogo(size: 78),
          const SizedBox(height: 10),
          Text(
            AppConstants.appName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            'Version ${AppConstants.appVersion}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 22),
          const Divider(),
          const Text('Developer', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('EARL FRANCIS JHIAN P. CAO'),
          const SizedBox(height: 16),
          const Text('Institution', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text(
            'TRINIDAD MUNICIPAL COLLEGE\n'
            'College of Computer Studies\n'
            'Bachelor of Science in Information Technology (BSIT)',
          ),
          const Divider(height: 28),
          const Text(
            'This application runs entirely on your device using a local language model. '
            'No internet connection is required after setup. Your conversations are private '
            'and never sent to any server.',
          ),
          const SizedBox(height: 24),
          Text(
            'Built with Flutter & llama.cpp',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
