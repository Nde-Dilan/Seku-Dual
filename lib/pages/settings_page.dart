import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _playerAController = TextEditingController();
  final TextEditingController _playerBController = TextEditingController();

  int _questionsPerGame = 10;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _playerAController.dispose();
    _playerBController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        _playerAController.text = prefs.getString('playerAName') ?? 'Player A';
        _playerBController.text = prefs.getString('playerBName') ?? 'Player B';
        _questionsPerGame = prefs.getInt('questionsPerGame') ?? 10;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'playerAName',
          _playerAController.text.trim().isEmpty
              ? 'Player A'
              : _playerAController.text.trim());
      await prefs.setString(
          'playerBName',
          _playerBController.text.trim().isEmpty
              ? 'Player B'
              : _playerBController.text.trim());
      await prefs.setInt('questionsPerGame', _questionsPerGame);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save settings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _resetToDefaults() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Settings'),
        content: const Text('Reset all settings to default values?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _playerAController.text = 'Player A';
        _playerBController.text = 'Player B';
        _questionsPerGame = 10;
      });
      await _saveSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetToDefaults,
            tooltip: 'Reset to defaults',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Player Names Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Player Names',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _playerAController,
                    decoration: InputDecoration(
                      labelText: 'Player A Name',
                      hintText: 'Player A',
                      prefixIcon: Icon(Icons.person, color: Colors.blue[300]),
                      border: const OutlineInputBorder(),
                    ),
                    maxLength: 20,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _playerBController,
                    decoration: InputDecoration(
                      labelText: 'Player B Name',
                      hintText: 'Player B',
                      prefixIcon: Icon(Icons.person, color: Colors.orange[300]),
                      border: const OutlineInputBorder(),
                    ),
                    maxLength: 20,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Game Options Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Game Options',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),

                  // Questions per game slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Questions per game:'),
                      Text(
                        '$_questionsPerGame',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                      ),
                    ],
                  ),
                  Slider(
                    value: _questionsPerGame.toDouble(),
                    min: 5,
                    max: 50,
                    divisions: 9,
                    label: '$_questionsPerGame questions',
                    onChanged: (value) {
                      setState(() {
                        _questionsPerGame = value.round();
                      });
                    },
                  ),
                  Text(
                    'Set the number of questions for each game (5-50)',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // About Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'About',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  const ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('Seku Dual'),
                    subtitle: Text('Version 1.0.0'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  const Divider(),
                  const ListTile(
                    leading: Icon(Icons.quiz_outlined),
                    title: Text('Questions powered by OpenTDB'),
                    subtitle: Text('Open Trivia Database\nopentdb.com'),
                    contentPadding: EdgeInsets.zero,
                    isThreeLine: true,
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: const Text('How to Play'),
                    subtitle: const Text('Face-to-face two-player quiz game'),
                    contentPadding: EdgeInsets.zero,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _showHowToPlay(context),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 32),

          // Save Button
          FilledButton.icon(
            onPressed: _saveSettings,
            icon: const Icon(Icons.save),
            label: const Text('Save Settings'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.all(16),
            ),
          ),
        ],
      ),
    );
  }

  void _showHowToPlay(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('How to Play'),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '1. Download Questions',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Get questions from OpenTDB or import CSV files'),
              SizedBox(height: 12),
              Text(
                '2. Start a Game',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Select a question bank and tap to start'),
              SizedBox(height: 12),
              Text(
                '3. Face-to-Face Play',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Sit opposite each other with the device between you'),
              SizedBox(height: 12),
              Text(
                '4. Answer Questions',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Tap ✓ for True or ✗ for False'),
              SizedBox(height: 12),
              Text(
                '5. Independent Progress',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Each player advances at their own pace'),
              SizedBox(height: 12),
              Text(
                '6. Win!',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('Game ends when first player finishes. Highest score wins!'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }
}
