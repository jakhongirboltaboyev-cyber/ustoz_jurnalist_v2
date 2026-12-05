import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../data/catalog.dart';
import '../../ui/design.dart';
import '../accounts/service.dart';
import '../pr_center/page.dart';

const String _defaultServerUrl = String.fromEnvironment(
  'USTOZ_ACCOUNT_SERVER',
  defaultValue: 'https://ustoz-jurnalist-v2.onrender.com',
);

enum PrTask {
  pressRelease(
    'press_release',
    'Press-reliz',
    Icons.newspaper_rounded,
    'OAV va jamoatchilik uchun rasmiy yangilik va reliz loyihasi',
    'Masalan: Samarqandda yangi IT-park filiali ochilishi, 500 ta yangi ish o‘rni, 2026-yil 1-dekabr.',
  ),
  officialStatement(
    'official_statement',
    'Rasmiy bayonot / Raddiya',
    Icons.gavel_rounded,
    'Tashkilot pozitsiyasi, rasmiy munosabat yoki asossiz xabarlarga raddiya',
    'Masalan: Ijtimoiy tarmoqlarda tarqalgan asossiz ayblovlarga nisbatan tashkilotning huquqiy pozitsiyasi.',
  ),
  crisis(
    'crisis_communication',
    'Inqirozli xabar',
    Icons.warning_amber_rounded,
    'Favqulodda vaziyatda tezkor holding statement va xolis xabar',
    'Masalan: Qurilish maydonidagi texnik nosozlik, o‘rganish ishlari boshlangani, qurbonlar yo‘qligi.',
  ),
  mediaPitch(
    'media_pitch',
    'Media pitch',
    Icons.send_rounded,
    'Jurnalist yoki muharrirni qiziqtiruvchi taklif xati',
    'Masalan: Suv isrofgarchiligini 40% ga qisqartiruvchi yangi startap haqida tahliliy maqola taklifi.',
  ),
  qa(
    'qa_preparation',
    'Savol-javob (Q&A)',
    Icons.question_answer_rounded,
    'Matbuot anjumani uchun o‘tkir savollar va rasmiy javob tezislari',
    'Masalan: Jamoat transporti tariflari oshirilishi sabablari va ijtimoiy yengilliklar.',
  ),
  analysis(
    'report_analysis',
    'PR tahlil',
    Icons.analytics_outlined,
    'PR hisobotlari va OAV monitoringi ma’lumotlarini baholash',
    'Masalan: O‘tgan oyda chiqqan 120 ta material, tonallik va auditoriya qamrovi tahlili.',
  );

  final String keyName;
  final String title;
  final IconData icon;
  final String description;
  final String placeholder;
  const PrTask(this.keyName, this.title, this.icon, this.description, this.placeholder);
}

class PrPage extends StatefulWidget {
  final DemoState state;
  const PrPage({super.key, required this.state});

  @override
  State<PrPage> createState() => _PrPageState();
}

class _PrPageState extends State<PrPage> {
  PrTask _selectedTask = PrTask.pressRelease;
  String _script = 'latin';
  final TextEditingController _inputController = TextEditingController();
  final TextEditingController _resultController = TextEditingController();

  bool _loading = false;
  bool _isRealAi = false;
  String _aiMode = 'mock_preview';
  String _modelName = 'Shablon Dvigateli (Mock Preview)';
  String _statusMessage = 'Model holati tekshirilmoqda…';
  bool _missingInfoFlag = false;
  List<String> _warnings = [];

  @override
  void initState() {
    super.initState();
    _checkStatus();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _resultController.dispose();
    super.dispose();
  }

  Future<void> _checkStatus() async {
    try {
      const base = _defaultServerUrl;
      final uri = Uri.parse(base).replace(path: '/v1/pr/status');
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200 && mounted) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        setState(() {
          _isRealAi = data['is_real_ai'] == true;
          _aiMode = data['ai_mode'] ?? 'mock_preview';
          _modelName = data['model_name'] ?? 'Standart PR Dvigatel';
          _statusMessage = data['message'] ?? '';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isRealAi = false;
          _aiMode = 'mock_preview';
          _modelName = 'Lokal Shablon Rejimi';
          _statusMessage = 'Server bilan aloqa cheklangan, standart qoidalar ishlatiladi.';
        });
      }
    }
  }

  Future<void> _generate() async {
    final text = _inputController.text.trim();
    if (text.length < 10) {
      notice(context, 'Iltimos, kamida 10 ta belgidan iborat faktlarni kiriting.');
      return;
    }

    setState(() {
      _loading = true;
      _missingInfoFlag = false;
      _warnings = [];
    });

    try {
      final account = AccountScope.of(context);
      const base = _defaultServerUrl;
      final token = account?.token;

      final uri = Uri.parse(base).replace(path: '/v1/pr/generate');
      final reqHeaders = <String, String>{
        'Content-Type': 'application/json',
      };
      if (token != null) {
        reqHeaders['Authorization'] = 'Bearer $token';
      }

      final res = await http.post(
        uri,
        headers: reqHeaders,
        body: jsonEncode({
          'task': _selectedTask.keyName,
          'script': _script,
          'input_text': text,
        }),
      ).timeout(const Duration(seconds: 40));

      if (!mounted) return;

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final resultText = data['result'] as String? ?? '';
        setState(() {
          _resultController.text = resultText;
          _isRealAi = data['is_real_ai'] == true;
          _aiMode = data['ai_mode'] ?? 'mock_preview';
          _missingInfoFlag = data['missing_info_flag'] == true;
          _warnings = List<String>.from(data['warnings'] ?? []);
        });
      } else if (res.statusCode == 401) {
        // Fallback for unauthenticated guest: generate client-side preview
        _generateLocalFallback(text);
        notice(context, 'To‘liq AI xizmatidan foydalanish uchun hisobingizga kiring.');
      } else {
        _generateLocalFallback(text);
      }
    } catch (_) {
      if (mounted) {
        _generateLocalFallback(text);
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _generateLocalFallback(String text) {
    final isCyr = _script == 'cyrillic';
    String draft = '';
    switch (_selectedTask) {
      case PrTask.pressRelease:
        draft = isCyr
            ? "ПРЕСС-РЕЛИЗ\n\nЗудлик билан тарқатиш учун\n\nРАСМИЙ ХАБАР\n\n$text\n\nЭслатма: Маълумотларни тўлиқлигини текширинг.\n\nОАВ учун алоқа: Матбуот хизмати"
            : "PRESS-RELIZ\n\nZudlik bilan tarqatish uchun\n\nRASMIY AXBOROT\n\n$text\n\nEslatma: Ma'lumotlarni to'liq tekshiring.\n\nOAV uchun aloqa: Matbuot xizmati";
        break;
      case PrTask.crisis:
        draft = isCyr
            ? "РАСМИЙ МУНОСАБАТ\n\nИжтимоий тармоқларда тарқалган хабарлар юзасидан:\n\n$text\n\nҲолат мутасаддилар томонидан ўрганилмоқда.\n\nМатбуот хизмати"
            : "RASMIY MUNOSABAT\n\nIjtimoiy tarmoqlarda tarqalgan xabarlar yuzasidan:\n\n$text\n\nHolat mutasaddilar tomonidan o'rganilmoqda.\n\nMatbuot xizmati";
        break;
      case PrTask.officialStatement:
        draft = isCyr
            ? "РАСМИЙ БАЁНОТ\n\n$text\n\nТашкилот қонуний позициясини билдиради.\n\nМатбуот хизмати"
            : "RASMIY BAYONOT\n\n$text\n\nTashkilot qonuniy pozitsiyasini bildiradi.\n\nMatbuot xizmati";
        break;
      case PrTask.mediaPitch:
        draft = "Mavzu taklifi: OAV uchun eksklyuziv mavzu\n\nAssalomu alaykum,\n\n$text\n\nHurmat bilan,\nPR xizmati";
        break;
      case PrTask.qa:
        draft = "MATBUOT ANJUMANI SAVOL-JAVOB MATRITsASI\n\n1-savol: Asosiy maqsad nima?\nJavob: $text";
        break;
      case PrTask.analysis:
        draft = "PR TAHLIL VA HISOBOT\n\n$text\n\nXulosa: Materiallar PR talablariga mos keladi.";
        break;
    }
    setState(() {
      _resultController.text = draft;
      _isRealAi = false;
      _aiMode = 'mock_preview';
      _missingInfoFlag = draft.contains('Eslatma') || draft.contains('Эслатма');
      _warnings = ['Natija lokal qoidalar asosida shakllantirildi.'];
    });
  }

  void _copyToClipboard() {
    final text = _resultController.text.trim();
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    notice(context, 'Nusxa olindi!');
  }

  void _showModelInfo() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  _isRealAi ? Icons.check_circle_rounded : Icons.info_outline_rounded,
                  color: _isRealAi ? Palette.green : Colors.amber.shade800,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Text(
                  _isRealAi ? 'Qwen2.5 PR AI Faol' : 'Mock Preview Rejimi',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Joriy dvigatel: $_modelName',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              _statusMessage.isNotEmpty
                  ? _statusMessage
                  : (_isRealAi
                      ? 'Model matbuot kotiblari va jurnalistlar uchun xolis PR matnlarini yaratadi.'
                      : 'Haqiqiy model hali ulanmagan. Qoralamalar rasmiy standartlar bo‘yicha tuziladi.'),
              style: const TextStyle(color: Palette.muted, height: 1.4),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Tushunarli'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PR Ustasi'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: _showModelInfo,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _isRealAi ? Palette.green.withValues(alpha: .12) : Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _isRealAi ? Palette.green : Colors.amber.shade700,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isRealAi ? Palette.green : Colors.amber.shade800,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isRealAi ? 'AI Faol' : 'Mock Preview',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _isRealAi ? Palette.green : Colors.amber.shade900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FilledButton.icon(
                  key: const ValueKey('open-native-pr-center'),
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PrCenterPage())),
                  icon: const Icon(Icons.business_center_outlined),
                  label: const Padding(padding: EdgeInsets.all(12), child: Text('PR markazini oçiş')),
                ),
                const SizedBox(height: 16),
                // Top task selector
                const Text(
                  'PR Vositasini Tanlang',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Palette.ink),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final task in PrTask.values)
                      ChoiceChip(
                        label: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              task.icon,
                              size: 18,
                              color: _selectedTask == task ? Colors.white : Palette.blue,
                            ),
                            const SizedBox(width: 6),
                            Text(task.title),
                          ],
                        ),
                        selected: _selectedTask == task,
                        selectedColor: Palette.blue,
                        labelStyle: TextStyle(
                          color: _selectedTask == task ? Colors.white : Palette.ink,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (selected) {
                          if (selected) {
                            setState(() => _selectedTask = task);
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 16),

                // Description card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: Text(
                    _selectedTask.description,
                    style: TextStyle(color: Colors.blue.shade900, fontSize: 13, height: 1.4),
                  ),
                ),
                const SizedBox(height: 20),

                // Script selector
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Yozuv alifbosi:',
                      style: TextStyle(fontWeight: FontWeight.w700, color: Palette.ink),
                    ),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'latin', label: Text('Lotin')),
                        ButtonSegment(value: 'cyrillic', label: Text('Кирилл')),
                      ],
                      selected: {_script},
                      onSelectionChanged: (set) {
                        setState(() => _script = set.first);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Input field
                const Text(
                  'Faktlar va ma’lumotlar',
                  style: TextStyle(fontWeight: FontWeight.w700, color: Palette.ink),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _inputController,
                  maxLines: 6,
                  decoration: InputDecoration(
                    hintText: _selectedTask.placeholder,
                    hintStyle: const TextStyle(color: Palette.muted, fontSize: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: Color(0xFFDCE3EE)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Generate button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Palette.blue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    onPressed: _loading ? null : _generate,
                    icon: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_rounded),
                    label: Text(
                      _loading ? 'Tayyorlanmoqda…' : 'Material Loyihasini Yaratish',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // Result section
                if (_resultController.text.isNotEmpty) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Tayyorlangan Matn',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Palette.ink),
                      ),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Nusxa olish',
                            onPressed: _copyToClipboard,
                            icon: const Icon(Icons.copy_rounded, color: Palette.blue),
                          ),
                          IconButton(
                            tooltip: 'Tozalash',
                            onPressed: () {
                              setState(() {
                                _resultController.clear();
                                _warnings.clear();
                                _missingInfoFlag = false;
                              });
                            },
                            icon: const Icon(Icons.clear_rounded, color: Palette.muted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (_missingInfoFlag) ...[
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Eslatma: Ayrim muhim ma’lumotlar (sana, kontakt, rasmiy pozitsiya) yetishmayotgan bo‘lishi mumkin.',
                              style: TextStyle(color: Colors.orange.shade900, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (_warnings.isNotEmpty) ...[
                    for (final w in _warnings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Text(
                          '• $w',
                          style: const TextStyle(fontSize: 12, color: Palette.muted, fontStyle: FontStyle.italic),
                        ),
                      ),
                  ],

                  TextField(
                    controller: _resultController,
                    maxLines: 12,
                    style: const TextStyle(fontSize: 15, height: 1.5, color: Palette.ink),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: Color(0xFFDCE3EE)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: _copyToClipboard,
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Nusxa olish'),
                    ),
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
