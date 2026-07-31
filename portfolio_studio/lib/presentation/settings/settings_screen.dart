import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/di.dart';
import '../../domain/entities/portfolio_project.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  final PortfolioProject project;
  const SettingsScreen({super.key, required this.project});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _domainController = TextEditingController();
  bool _fieldInitialized = false;

  @override
  void dispose() {
    _domainController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(settingsControllerProvider(widget.project));
    final controller = ref.read(settingsControllerProvider(widget.project).notifier);

    if (!_fieldInitialized && !state.isLoading) {
      _domainController.text = state.customDomain ?? '';
      _fieldInitialized = true;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: state.isLoading
          ? const Center(child: CircularProgressIndicator())
          : Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Custom Domain', style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        'Writes a CNAME file that GitHub Pages reads directly — nothing inside '
                        'the site\'s own HTML, CSS, or JS is touched (architecture doc §7.9). '
                        'You\'ll still need to point your domain\'s DNS at GitHub Pages yourself.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _domainController,
                        decoration: const InputDecoration(
                          labelText: 'Domain',
                          hintText: 'www.example.com',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          FilledButton(
                            onPressed: state.isSaving ? null : () => controller.saveCustomDomain(_domainController.text),
                            child: const Text('Save'),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: state.isSaving
                                ? null
                                : () {
                                    _domainController.clear();
                                    controller.saveCustomDomain(null);
                                  },
                            child: const Text('Remove domain'),
                          ),
                          if (state.isSaving) ...[
                            const SizedBox(width: 12),
                            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                          ],
                        ],
                      ),
                      if (state.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(state.errorMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
