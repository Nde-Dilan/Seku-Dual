import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart';
import '../services/onboarding_service.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _playerAController = TextEditingController();
  final TextEditingController _playerBController = TextEditingController();

  int _questionsPerGame = 10;
  bool _tutorialEnabled = true;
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
      final tutorialEnabled = await OnboardingService.isTutorialEnabled();
      setState(() {
        _playerAController.text = prefs.getString('playerAName') ?? 'Player A';
        _playerBController.text = prefs.getString('playerBName') ?? 'Player B';
        _questionsPerGame = prefs.getInt('questionsPerGame') ?? 10;
        _tutorialEnabled = tutorialEnabled;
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
      await OnboardingService.setTutorialEnabled(_tutorialEnabled);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('settings_saved'.tr()),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('save_failed'.tr(namedArgs: {'error': e.toString()})),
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
        title: Text('reset_settings'.tr()),
        content: Text('reset_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('cancel'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('reset'.tr()),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _playerAController.text = 'Player A';
        _playerBController.text = 'Player B';
        _questionsPerGame = 10;
        _tutorialEnabled = true;
      });
      await _saveSettings();
      await OnboardingService.resetOnboarding();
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
        title: Text('settings'.tr()),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetToDefaults,
            tooltip: 'reset_defaults'.tr(),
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
                    'player_names'.tr(),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _playerAController,
                    decoration: InputDecoration(
                      labelText: 'player_a_name'.tr(),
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
                      labelText: 'player_b_name'.tr(),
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
                    'game_options'.tr(),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),

                  // Questions per game slider
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('questions_per_game'.tr()),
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
                    'questions_description'.tr(),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey,
                        ),
                  ),
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 8),

                  // Tutorial toggle
                  SwitchListTile(
                    value: _tutorialEnabled,
                    onChanged: (value) {
                      setState(() => _tutorialEnabled = value);
                    },
                    title: Text('enable_tutorial'.tr()),
                    subtitle: Text('tutorial_description'.tr()),
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.school_outlined),
                  ),

                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),

                  // Language switcher
                  ListTile(
                    leading: const Icon(Icons.language),
                    title: Text('app_language'.tr()),
                    subtitle: Text(context.locale.languageCode == 'en'
                        ? 'English'
                        : 'Français'),
                    trailing: const Icon(Icons.chevron_right),
                    contentPadding: EdgeInsets.zero,
                    onTap: () => _showLanguagePicker(context),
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
                    'about'.tr(),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: const Text('Seku Dual'),
                    subtitle: Text('version'.tr()),
                    contentPadding: EdgeInsets.zero,
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.quiz_outlined),
                    title: Text('powered_by'.tr()),
                    subtitle: Text('opentdb_desc'.tr()),
                    contentPadding: EdgeInsets.zero,
                    isThreeLine: true,
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text('how_to_play'.tr()),
                    subtitle: Text('face_to_face'.tr()),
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
            label: Text('save_settings'.tr()),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.all(16),
            ),
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('app_language'.tr()),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading:
                  const Icon(Icons.check_circle, color: Colors.transparent),
              title: const Text('English'),
              trailing: context.locale.languageCode == 'en'
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
              onTap: () {
                context.setLocale(const Locale('en'));
                Navigator.pop(context);
                _showLanguageNote(context);
              },
            ),
            ListTile(
              leading:
                  const Icon(Icons.check_circle, color: Colors.transparent),
              title: const Text('Français'),
              trailing: context.locale.languageCode == 'fr'
                  ? const Icon(Icons.check_circle, color: Colors.green)
                  : null,
              onTap: () {
                context.setLocale(const Locale('fr'));
                Navigator.pop(context);
                _showLanguageNote(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageNote(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('language_note'.tr()),
        content: Text('language_note_message'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('got_it'.tr()),
          ),
        ],
      ),
    );
  }

  void _showHowToPlay(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('how_to_play_title'.tr()),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'step_1_title'.tr(),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('step_1_desc'.tr()),
              const SizedBox(height: 12),
              Text(
                'step_2_title'.tr(),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('step_2_desc'.tr()),
              const SizedBox(height: 12),
              Text(
                'step_3_title'.tr(),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('step_3_desc'.tr()),
              const SizedBox(height: 12),
              Text(
                'step_4_title'.tr(),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('step_4_desc'.tr()),
              const SizedBox(height: 12),
              Text(
                'step_5_title'.tr(),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('step_5_desc'.tr()),
              const SizedBox(height: 12),
              Text(
                'step_6_title'.tr(),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text('step_6_desc'.tr()),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('got_it'.tr()),
          ),
        ],
      ),
    );
  }
}
