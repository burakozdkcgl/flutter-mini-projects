import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/product_provider.dart';

/// Dedicated settings screen for database export, import, and reset actions.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  void _showMessage(BuildContext context, String message, {bool isError = false}) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        ),
      );
  }

  Future<void> _exportDb(BuildContext context) async {
    try {
      final bytes = await context.read<ProductProvider>().exportDatabaseBytes();
      final savedPath = await FilePicker.saveFile(
        dialogTitle: 'Export SQLite Database',
        fileName: 'products.db',
        bytes: bytes,
      );
      if (savedPath != null || kIsWeb) {
        if (context.mounted) {
          _showMessage(context, 'Database exported (products.db).');
        }
      }
    } catch (e) {
      if (context.mounted) {
        _showMessage(context, 'Export failed: $e', isError: true);
      }
    }
  }

  Future<void> _importDb(BuildContext context) async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['db', 'sqlite', 'sqlite3'],
      );
      if (files.isEmpty) return;
      final bytes = await files.first.readAsBytes();
      if (!context.mounted) return;
      await context.read<ProductProvider>().importDatabaseBytes(bytes);
      if (context.mounted) {
        _showMessage(context, 'Database imported successfully.');
      }
    } catch (e) {
      if (context.mounted) {
        _showMessage(context, 'Import failed: $e', isError: true);
      }
    }
  }

  Future<void> _resetToSampleData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Database'),
        content: const Text(
          'Replace all current products with the initial sample data?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<ProductProvider>().resetToMockData();
      if (context.mounted) {
        _showMessage(context, 'Database reset to sample data.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final productCount = context.watch<ProductProvider>().products.length;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.storage_rounded, color: colorScheme.primary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Local SQLite Database',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Table: ProductTable • $productCount products stored',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: colorScheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.download_outlined),
                      title: const Text('Export DB (.db)'),
                      subtitle: const Text('Download or save products.db file'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _exportDb(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.upload_file_outlined),
                      title: const Text('Import DB (.db)'),
                      subtitle: const Text(
                        'Load an existing SQLite database with ProductTable',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _importDb(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.restart_alt, color: colorScheme.error),
                      title: Text(
                        'Reset to Sample Data',
                        style: TextStyle(color: colorScheme.error),
                      ),
                      subtitle: const Text(
                        'Restore the initial mock products in ProductTable',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _resetToSampleData(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
