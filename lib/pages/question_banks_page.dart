import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:showcaseview/showcaseview.dart';
import '../models/question_bank.dart';
import '../services/storage_service.dart';
import '../services/csv_service.dart';
import '../services/opentdb_service.dart';
import '../services/onboarding_service.dart';
import 'game_page.dart';
import 'settings_page.dart';

class QuestionBanksPage extends StatefulWidget {
  const QuestionBanksPage({super.key});

  @override
  State<QuestionBanksPage> createState() => _QuestionBanksPageState();
}

class _QuestionBanksPageState extends State<QuestionBanksPage> {
  final StorageService _storageService = StorageService();
  final CsvService _csvService = CsvService();
  final OpenTDBService _openTDBService = OpenTDBService();

  List<QuestionBank> _questionBanks = [];
  bool _isLoading = true;
  String _searchQuery = '';

  // Showcase keys for tutorial
  final GlobalKey _searchKey = GlobalKey();
  final GlobalKey _importKey = GlobalKey();
  final GlobalKey _downloadKey = GlobalKey();
  final GlobalKey _settingsKey = GlobalKey();
  final GlobalKey _banksListKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _loadQuestionBanks();
    _checkAndShowOnboarding();
  }

  Future<void> _checkAndShowOnboarding() async {
    // Wait a bit for the UI to settle
    await Future.delayed(const Duration(milliseconds: 500));

    final hasSeenOnboarding = await OnboardingService.hasSeenHomeOnboarding();
    final tutorialEnabled = await OnboardingService.isTutorialEnabled();

    if (!hasSeenOnboarding && tutorialEnabled && mounted) {
      _showWelcomeDialog();
    }
  }

  Future<void> _showWelcomeDialog() async {
    final startTour = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text('welcome_title'.tr()),
        content: Text('welcome_message'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('skip'.tr()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('start_tour'.tr()),
          ),
        ],
      ),
    );

    await OnboardingService.setHomeOnboardingSeen();

    if (startTour == true && mounted) {
      // Small delay before starting showcase
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        ShowCaseWidget.of(context).startShowCase([
          _banksListKey,
          _searchKey,
          _importKey,
          _downloadKey,
          _settingsKey,
        ]);
      }
    }
  }

  void startTutorial() {
    ShowCaseWidget.of(context).startShowCase([
      _banksListKey,
      _searchKey,
      _importKey,
      _downloadKey,
      _settingsKey,
    ]);
  }

  Future<void> _loadQuestionBanks() async {
    setState(() => _isLoading = true);

    try {
      final files = await _storageService.listBankFiles();
      final banks = <QuestionBank>[];

      for (var file in files) {
        try {
          final filePath = file.path;
          final csvContent = await File(filePath).readAsString();
          final bank = await _csvService.parseCsvToBank(
            csvContent: csvContent,
            filename: filePath.split(Platform.pathSeparator).last,
          );
          banks.add(bank);
        } catch (e) {
          debugPrint('Error loading bank ${file.path}: $e');
        }
      }

      setState(() {
        _questionBanks = banks;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        _showError('Failed to load question banks: $e');
      }
    }
  }

  Future<void> _importCsv() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      if (file.path == null) {
        _showError('Could not access selected file');
        return;
      }

      final csvContent = await File(file.path!).readAsString();

      // Validate CSV
      final error = await _csvService.validateCsvStructure(csvContent);
      if (error != null) {
        _showError('Invalid CSV file: $error');
        return;
      }

      // Get summary
      final summary = await _csvService.getCsvSummary(csvContent);

      // Show warning if file is too large
      if (summary['questionCount'] > 500) {
        final shouldContinue = await _showConfirmDialog(
          'Large File Warning',
          'This file contains ${summary['questionCount']} questions. '
              'For better performance, we recommend files with 50-500 questions. '
              'Continue anyway?',
        );
        if (shouldContinue != true) return;
      }

      // Generate filename and save
      final filename =
          _storageService.generateFilename(file.name.replaceAll('.csv', ''));
      await _storageService.saveBank(filename, csvContent);

      await _loadQuestionBanks();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Imported ${summary['questionCount']} questions'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      _showError('Failed to import CSV: $e');
    }
  }

  Future<void> _downloadFromOpenTDB() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const OpenTDBDialog(),
    );

    if (result == null) return;

    try {
      setState(() => _isLoading = true);

      final questions = await _openTDBService.fetchQuestions(
        amount: result['amount'] as int,
        category: result['categoryId'] as int?,
        difficulty: result['difficulty'] as String?,
        type: result['type'] as String? ?? 'boolean',
      );

      final csvContent = _csvService.generateCsv(questions);

      // Use category name in filename, fallback to 'OpenTDB'
      final categoryName = result['category'] as String?;
      final baseName = categoryName != null && categoryName != 'Any Category'
          ? categoryName
              .replaceAll(RegExp(r'[^\w\s-]'), '')
              .replaceAll(' ', '_')
          : 'OpenTDB';
      final filename = _storageService.generateFilename(baseName);

      await _storageService.saveBank(filename, csvContent);
      await _loadQuestionBanks();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Downloaded ${questions.length} questions'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      _showError('Failed to download questions: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteBank(QuestionBank bank) async {
    final confirm = await _showConfirmDialog(
      'delete_bank'.tr(),
      'delete_confirm'.tr(namedArgs: {'title': bank.title}),
    );

    if (confirm != true) return;

    try {
      await _storageService.deleteBank(bank.id);
      await _loadQuestionBanks();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('deleted'.tr())),
        );
      }
    } catch (e) {
      _showError('delete_failed'.tr(namedArgs: {'error': e.toString()}));
    }
  }

  Future<void> _startGame(QuestionBank bank) async {
    // Load questions per game setting
    final prefs = await SharedPreferences.getInstance();
    final questionsPerGame = prefs.getInt('questionsPerGame') ?? 10;

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ShowCaseWidget(
            builder: (context) => GamePage(
              questionBank: bank,
              questionsPerGame: questionsPerGame,
            ),
          ),
        ),
      );
    }
  }

  List<QuestionBank> get _filteredBanks {
    if (_searchQuery.isEmpty) return _questionBanks;

    return _questionBanks.where((bank) {
      return bank.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          bank.categories.any(
              (cat) => cat.toLowerCase().contains(_searchQuery.toLowerCase()));
    }).toList();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Future<bool?> _showConfirmDialog(String title, String message) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('app_title'.tr()),
        actions: [
          Showcase(
            key: _settingsKey,
            title: 'showcase_settings_title'.tr(),
            description: 'showcase_settings_desc'.tr(),
            targetBorderRadius: BorderRadius.circular(40),
            child: IconButton(
              icon: const Icon(Icons.settings),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const SettingsPage()),
                );
              },
              tooltip: 'settings'.tr(),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadQuestionBanks,
            tooltip: 'refresh'.tr(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Showcase(
              key: _searchKey,
              title: 'showcase_search_title'.tr(),
              description: 'showcase_search_desc'.tr(),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'search'.tr(),
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (value) => setState(() => _searchQuery = value),
              ),
            ),
          ),

          // Action buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Expanded(
                  child: Showcase(
                    key: _importKey,
                    title: 'showcase_import_title'.tr(),
                    description: 'showcase_import_desc'.tr(),
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _importCsv,
                      icon: const Icon(Icons.file_upload),
                      label: Text('import_csv'.tr()),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Showcase(
                    key: _downloadKey,
                    title: 'showcase_download_title'.tr(),
                    description: 'showcase_download_desc'.tr(),
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _downloadFromOpenTDB,
                      icon: const Icon(Icons.download),
                      label: Text('download'.tr()),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Question banks list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredBanks.isEmpty
                    ? _buildEmptyState()
                    : Showcase(
                        key: _banksListKey,
                        title: 'showcase_banks_title'.tr(),
                        description: 'showcase_banks_desc'.tr(),
                        child: ListView.builder(
                          itemCount: _filteredBanks.length,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemBuilder: (context, index) {
                            final bank = _filteredBanks[index];
                            return _buildBankCard(bank);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.quiz, size: 64, color: Colors.grey[600]),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty ? 'no_banks_yet'.tr() : 'no_match'.tr(),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isEmpty
                ? 'no_banks_message'.tr()
                : 'try_different'.tr(),
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildBankCard(QuestionBank bank) {
    return Dismissible(
      key: Key(bank.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) => _showConfirmDialog(
        'Delete Question Bank',
        'Are you sure you want to delete "${bank.title}"?',
      ),
      onDismissed: (direction) async {
        try {
          await _storageService.deleteBank(bank.id);
          await _loadQuestionBanks();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Question bank deleted')),
            );
          }
        } catch (e) {
          _showError('Failed to delete bank: $e');
        }
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          onTap: () => _startGame(bank),
          onLongPress: () => _deleteBank(bank),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        bank.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    const Icon(Icons.play_arrow, color: Colors.purpleAccent),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      'questions_count'.tr(
                          namedArgs: {'count': bank.questionCount.toString()}),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const Spacer(),
                    Text(
                      'swipe_to_delete'.tr(),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                            fontSize: 10,
                          ),
                    ),
                  ],
                ),
                if (bank.categories.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: bank.categories.take(3).map((cat) {
                      return Chip(
                        label: Text(cat, style: const TextStyle(fontSize: 10)),
                        padding: EdgeInsets.zero,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Dialog for OpenTDB download options
class OpenTDBDialog extends StatefulWidget {
  const OpenTDBDialog({super.key});

  @override
  State<OpenTDBDialog> createState() => _OpenTDBDialogState();
}

class _OpenTDBDialogState extends State<OpenTDBDialog> {
  int _amount = 10;
  String? _difficulty;
  String? _category;
  String _type = 'boolean';

  final List<String> _difficulties = ['easy', 'medium', 'hard'];
  final List<String> _types = ['boolean', 'multiple'];

  // OpenTDB categories with IDs
  final Map<String, int> _categories = {
    'Any Category': -1,
    'General Knowledge': 9,
    'Books': 10,
    'Film': 11,
    'Music': 12,
    'Musicals & Theatres': 13,
    'Television': 14,
    'Video Games': 15,
    'Board Games': 16,
    'Science & Nature': 17,
    'Computers': 18,
    'Mathematics': 19,
    'Mythology': 20,
    'Sports': 21,
    'Geography': 22,
    'History': 23,
    'Politics': 24,
    'Art': 25,
    'Celebrities': 26,
    'Animals': 27,
    'Vehicles': 28,
    'Comics': 29,
    'Gadgets': 30,
    'Anime & Manga': 31,
    'Cartoon & Animations': 32,
  };

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Download from OpenTDB'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              decoration: const InputDecoration(
                labelText: 'Number of questions',
                hintText: '10',
              ),
              keyboardType: TextInputType.number,
              onChanged: (value) {
                final num = int.tryParse(value);
                if (num != null && num > 0 && num <= 50) {
                  _amount = num;
                }
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Category',
              ),
              value: _category,
              items: _categories.keys.map((categoryName) {
                return DropdownMenuItem(
                  value: categoryName,
                  child: Text(categoryName),
                );
              }).toList(),
              onChanged: (value) => setState(() => _category = value),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Type',
              ),
              value: _type,
              items: _types.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(
                      type == 'boolean' ? 'True / False' : 'Multiple Choice'),
                );
              }).toList(),
              onChanged: (value) => setState(() => _type = value ?? 'boolean'),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              decoration: const InputDecoration(
                labelText: 'Difficulty (Optional)',
              ),
              value: _difficulty,
              items: [
                const DropdownMenuItem(value: null, child: Text('Any')),
                ..._difficulties.map((d) => DropdownMenuItem(
                      value: d,
                      child: Text(d[0].toUpperCase() + d.substring(1)),
                    )),
              ],
              onChanged: (value) => setState(() => _difficulty = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, {
              'amount': _amount,
              'difficulty': _difficulty,
              'category': _category,
              'categoryId': _category != null ? _categories[_category!] : null,
              'type': _type,
            });
          },
          child: const Text('Download'),
        ),
      ],
    );
  }
}
