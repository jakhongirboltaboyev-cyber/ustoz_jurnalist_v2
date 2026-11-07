import 'news_page.dart';

import 'dart:convert';

import 'package:flutter/material.dart';

import '../../ui/design.dart';
import '../accounts/service.dart';

class AdminPage extends StatefulWidget {
  final AccountController controller;
  const AdminPage({super.key, required this.controller});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  AccountController get c => widget.controller;

  // Users tab state
  List<Map<String, dynamic>> _users = [];
  bool _loadingUsers = false;
  String _userSearch = '';
  final _searchController = TextEditingController();

  // Audit tab state
  List<Map<String, dynamic>> _audits = [];
  bool _loadingAudits = false;

  // Moderation tab state
  List<Map<String, dynamic>> _contents = [];
  bool _loadingContents = false;

  // Stats tab state
  Map<String, dynamic>? _stats;
  bool _loadingStats = false;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 4,
      initialIndex: c.isAdmin ? 0 : 2,
      vsync: this,
    );
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      _loadTab(_tabController.index);
    });
    _loadTab(_tabController.index);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _loadTab(int index) {
    if (!c.isEditor && !c.isAdmin) return;
    if (index != 2 && !c.isAdmin) return;
    switch (index) {
      case 0:
        _loadUsers();
        break;
      case 1:
        _loadAudits();
        break;
      case 2:
        _loadContents();
        break;
      case 3:
        _loadStats();
        break;
    }
  }

  Future<void> _loadUsers() async {
    setState(() {
      _loadingUsers = true;
      _errorMessage = null;
    });
    try {
      final res = await c.fetchAdminUsers(search: _userSearch);
      if (!mounted) return;
      final items = res['items'] as List? ?? [];
      setState(() {
        _users = items.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      });
    } on AccountForbidden {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Ruxsat berilmadi: Admin huquqi talab qilinadi.',
      );
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Foydalanuvchilarni yuklashda xatolik yuz berdi.',
      );
    } finally {
      if (mounted) setState(() => _loadingUsers = false);
    }
  }

  Future<void> _loadAudits() async {
    setState(() {
      _loadingAudits = true;
      _errorMessage = null;
    });
    try {
      final res = await c.fetchAdminAudit();
      if (!mounted) return;
      final items = res['items'] as List? ?? [];
      setState(() {
        _audits = items
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } on AccountForbidden {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Ruxsat berilmadi: Admin huquqi talab qilinadi.',
      );
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Audit jurnalini yuklashda xatolik yuz berdi.',
      );
    } finally {
      if (mounted) setState(() => _loadingAudits = false);
    }
  }

  Future<void> _loadContents() async {
    setState(() {
      _loadingContents = true;
      _errorMessage = null;
    });
    try {
      final res = await c.fetchAdminContent();
      if (!mounted) return;
      final items = res['items'] as List? ?? [];
      setState(() {
        _contents = items
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      });
    } on AccountForbidden {
      if (!mounted) return;
      setState(
        () => _errorMessage =
            'Ruxsat berilmadi: Muharrir yoki admin huquqi talab qilinadi.',
      );
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Kontentlarni yuklashda xatolik yuz berdi.',
      );
    } finally {
      if (mounted) setState(() => _loadingContents = false);
    }
  }

  Future<void> _loadStats() async {
    setState(() {
      _loadingStats = true;
      _errorMessage = null;
    });
    try {
      final res = await c.fetchAdminStats();
      if (!mounted) return;
      setState(() {
        _stats = res;
      });
    } on AccountForbidden {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Ruxsat berilmadi: Admin huquqi talab qilinadi.',
      );
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _errorMessage = 'Statistikani yuklashda xatolik yuz berdi.',
      );
    } finally {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  Future<bool> _confirm(String text) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Tasdiqlang'),
            content: Text(text),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Bekor qilish'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Tasdiqlash'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _toggleUserStatus(Map<String, dynamic> user) async {
    final uid = user['user_id'] as String;
    final currentStatus = user['status'] as String? ?? 'active';
    final newStatus = currentStatus == 'blocked' ? 'active' : 'blocked';
    final actionText = newStatus == 'blocked'
        ? 'bloklash'
        : 'blokdan chiqarish';

    if (await _confirm(
      'Haqiqatan ham foydalanuvchi $uid ni $actionText ni xohlaysizmi?',
    )) {
      try {
        await c.setAdminUserStatus(uid, newStatus);
        if (mounted) notice(context, 'Foydalanuvchi holati o‘zgartirildi.');
        await _loadUsers();
      } catch (e) {
        if (mounted) notice(context, 'Holatni o‘zgartirib bo‘lmadi: $e');
      }
    }
  }

  Future<void> _manageUserRoles(Map<String, dynamic> user) async {
    final uid = user['user_id'] as String;
    final userRoles = List<String>.from(
      (user['roles'] as List? ?? []).map((e) => e.toString()),
    );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        var isEditor = userRoles.contains('editor');
        var isAdmin = userRoles.contains('admin');

        return StatefulBuilder(
          builder: (innerContext, setDialogState) => AlertDialog(
            title: Text('Foydalanuvchi rollari: ${uid.substring(0, 8)}...'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CheckboxListTile(
                  title: const Text('Muharrir (editor)'),
                  subtitle: const Text('Dars va qoralamalarni tahrirlash'),
                  value: isEditor,
                  onChanged: (val) async {
                    if (val == null) return;
                    try {
                      if (val) {
                        await c.grantAdminRole(uid, 'editor');
                        userRoles.add('editor');
                      } else {
                        await c.revokeAdminRole(uid, 'editor');
                        userRoles.remove('editor');
                      }
                      setDialogState(() => isEditor = val);
                      await _loadUsers();
                    } catch (e) {
                      if (mounted) {
                        notice(context, 'Rolni o‘zgartirib bo‘lmadi: $e');
                      }
                    }
                  },
                ),
                CheckboxListTile(
                  title: const Text('Admin (admin)'),
                  subtitle: const Text(
                    'Foydalanuvchilarni boshqarish va nashr qilish',
                  ),
                  value: isAdmin,
                  onChanged: (val) async {
                    if (val == null) return;
                    try {
                      if (val) {
                        await c.grantAdminRole(uid, 'admin');
                        userRoles.add('admin');
                      } else {
                        await c.revokeAdminRole(uid, 'admin');
                        userRoles.remove('admin');
                      }
                      setDialogState(() => isAdmin = val);
                      await _loadUsers();
                    } catch (e) {
                      if (mounted) {
                        notice(context, 'Rolni o‘zgartirib bo‘lmadi: $e');
                      }
                    }
                  },
                ),
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Yopish'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _editContent(Map<String, dynamic> item) async {
    final key = item['content_key'] as String;
    Map<String, dynamic> detail;
    try {
      detail = await c.fetchAdminContentDetail(item['content_key'] as String);
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'Kontent yuklanmadi. Hech qanday o‘zgarish saqlanmadi.',
        );
      }
      return;
    }
    if (!mounted) return;
    if (key.startsWith('news:')) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => NewsAdminPage(controller: c, existing: detail),
        ),
      );
      await _loadContents();
      return;
    }
    item = detail;
    var status = item['status'] as String? ?? 'draft';
    final payloadJson = const JsonEncoder.withIndent('  ')
        .convert(item['payload'] ?? {});
    final payloadCtrl = TextEditingController(text: payloadJson);

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (innerContext, setDialogState) => AlertDialog(
          title: Text('Kontent: $key'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(
                    labelText: 'Holat (Status)',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'draft',
                      child: Text('Qoralama (draft)'),
                    ),
                    DropdownMenuItem(
                      value: 'published',
                      child: Text('Nashr qilingan (published)'),
                    ),
                    DropdownMenuItem(
                      value: 'archived',
                      child: Text('Arxivlangan (archived)'),
                    ),
                  ],
                  onChanged: c.isAdmin
                      ? (val) {
                          if (val != null) setDialogState(() => status = val);
                        }
                      : null, // Only admin can publish/archive
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: payloadCtrl,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Payload (JSON)',
                    helperText: 'Kontent tarkibi',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Bekor qilish'),
            ),
            FilledButton(
              onPressed: () async {
                try {
                  Map<String, dynamic>? parsedPayload;
                  if (payloadCtrl.text.trim().isNotEmpty) {
                    parsedPayload = Map<String, dynamic>.from(
                      jsonDecode(payloadCtrl.text.trim()) as Map,
                    );
                  }
                  await c.updateAdminContent(
                    key,
                    status: status,
                    payload: parsedPayload,
                  );
                  if (!mounted) return;
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                  notice(context, 'Kontent muvaffaqiyatli saqlandi.');
                  await _loadContents();
                } catch (e) {
                  if (mounted) {
                    notice(context, 'Saqlab bo‘lmadi: $e');
                  }
                }
              },
              child: const Text('Saqlash'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: c,
    builder: (context, _) => _build(context),
  );
  Widget _build(BuildContext context) {
    if (!c.isEditor && !c.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('Boshqaruv paneli')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline, size: 64, color: Palette.red),
                const SizedBox(height: 16),
                Text(
                  'Ruxsat yo‘q',
                  style: Theme.of(context).textTheme.headlineMedium
                      ?.copyWith(color: Palette.red),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ushbu bo‘lim faqat tizim boshqaruvchilari va muharrirlari uchun mo‘ljallangan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Palette.muted),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Boshqaruv paneli'),
        actions: [
          IconButton(
            tooltip: 'Yangilik qo‘shish',
            icon: const Icon(Icons.add_link),
            onPressed: () => openPage(context, NewsAdminPage(controller: c)),
          ),
          if (c.isAdmin)
            IconButton(
              tooltip: 'Chat shikoyatlari',
              icon: const Icon(Icons.flag_outlined),
              onPressed: () =>
                  openPage(context, CommunityModerationPage(controller: c)),
            ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(icon: Icon(Icons.people_outline), text: 'Foydalanuvchilar'),
            Tab(icon: Icon(Icons.history_edu_outlined), text: 'Audit jurnali'),
            Tab(icon: Icon(Icons.article_outlined), text: 'Moderatsiya'),
            Tab(icon: Icon(Icons.insights_outlined), text: 'Statistika'),
          ],
        ),
      ),
      body: _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: Palette.red,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _errorMessage!,
                      style: const TextStyle(color: Palette.red, fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => _loadTab(_tabController.index),
                      child: const Text('Qayta urinish'),
                    ),
                  ],
                ),
              ),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildUsersTab(),
                _buildAuditsTab(),
                _buildContentsTab(),
                _buildStatsTab(),
              ],
            ),
    );
  }

  Widget _buildUsersTab() {
    return RefreshIndicator(
      onRefresh: _loadUsers,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText:
                          'Foydalanuvchi ID yoki niki bo‘yicha qidirish...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _userSearch.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _userSearch = '');
                                _loadUsers();
                              },
                            )
                          : null,
                    ),
                    onSubmitted: (val) {
                      setState(() => _userSearch = val);
                      _loadUsers();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadingUsers ? null : _loadUsers,
                ),
              ],
            ),
          ),
          if (_loadingUsers) const LinearProgressIndicator(),
          Expanded(
            child: _users.isEmpty && !_loadingUsers
                ? const Center(child: Text('Foydalanuvchilar topilmadi.'))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: _users.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final u = _users[idx];
                      final uid = u['user_id'] as String;
                      final nick = u['nickname'] as String?;
                      final uStatus = u['status'] as String? ?? 'active';
                      final uRoles = List<String>.from(
                        (u['roles'] as List? ?? []).map((e) => e.toString()),
                      );
                      final isBlocked = uStatus == 'blocked';
                      final isSelf = uid == c.uid;
                      final isTargetSuper = uRoles.contains('superadmin');

                      return Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 20,
                                    backgroundColor: isBlocked
                                        ? Colors.red.shade100
                                        : Colors.blue.shade100,
                                    child: Icon(
                                      isBlocked ? Icons.block : Icons.person,
                                      color: isBlocked
                                          ? Colors.red
                                          : Palette.blue,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          nick != null && nick.isNotEmpty
                                              ? '@$nick'
                                              : 'Nomsiz foydalanuvchi',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          'ID: $uid',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Palette.muted,
                                            fontFamily: 'monospace',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isBlocked
                                          ? Colors.red.shade50
                                          : Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: isBlocked
                                            ? Colors.red
                                            : Colors.green,
                                      ),
                                    ),
                                    child: Text(
                                      isBlocked ? 'Bloklangan' : 'Faol',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: isBlocked
                                            ? Colors.red
                                            : Colors.green,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (uRoles.isEmpty)
                                    const Chip(
                                      label: Text(
                                        'user',
                                        style: TextStyle(fontSize: 11),
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  for (final r in uRoles)
                                    Chip(
                                      label: Text(
                                        r,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      backgroundColor: r == 'superadmin'
                                          ? Colors.purple.shade100
                                          : r == 'admin'
                                          ? Colors.amber.shade100
                                          : Colors.blue.shade100,
                                      visualDensity: VisualDensity.compact,
                                    ),
                                ],
                              ),
                              const Divider(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  if (c.isSuperAdmin && !isSelf)
                                    TextButton.icon(
                                      icon: const Icon(
                                        Icons.manage_accounts,
                                        size: 18,
                                      ),
                                      label: const Text('Rollar'),
                                      onPressed: () => _manageUserRoles(u),
                                    ),
                                  const SizedBox(width: 8),
                                  if (c.isAdmin &&
                                      !isSelf &&
                                      (!isTargetSuper || c.isSuperAdmin))
                                    FilledButton.tonalIcon(
                                      style: FilledButton.styleFrom(
                                        foregroundColor: isBlocked
                                            ? Colors.green
                                            : Colors.red,
                                      ),
                                      icon: Icon(
                                        isBlocked
                                            ? Icons.check_circle_outline
                                            : Icons.block,
                                        size: 18,
                                      ),
                                      label: Text(
                                        isBlocked ? 'Ochish' : 'Bloklash',
                                      ),
                                      onPressed: () => _toggleUserStatus(u),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuditsTab() {
    return RefreshIndicator(
      onRefresh: _loadAudits,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Audit yozuvlari (${_audits.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),

                IconButton.filledTonal(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadingAudits ? null : _loadAudits,
                ),
              ],
            ),
          ),
          if (_loadingAudits) const LinearProgressIndicator(),
          Expanded(
            child: _audits.isEmpty && !_loadingAudits
                ? const Center(child: Text('Audit yozuvlari mavjud emas.'))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: _audits.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final item = _audits[idx];
                      final action = item['action'] as String? ?? 'Noma’lum';
                      final actorId =
                          item['actor_user_id'] as String? ?? 'Tizim';
                      final targetId = item['target_id'] as String?;
                      final createdAt = item['occurred_at'];
                      final details = item['metadata'] as Map<String, dynamic>?;

                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.blueGrey.shade100,
                            child: const Icon(
                              Icons.history,
                              color: Palette.blue,
                            ),
                          ),
                          title: Text(
                            action,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bajaruvchi: $actorId',
                                style: const TextStyle(fontSize: 12),
                              ),
                              if (targetId != null)
                                Text(
                                  'Nishon: $targetId',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              if (details != null && details.isNotEmpty)
                                Text(
                                  'Tafsilotlar: ${jsonEncode(details)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Palette.muted,
                                  ),
                                ),
                              if (createdAt != null)
                                Text(
                                  'Vaqt: $createdAt',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Palette.muted,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildContentsTab() {
    return RefreshIndicator(
      onRefresh: _loadContents,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Kontent moderatsiyasi (${_contents.length})',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),

                IconButton.filledTonal(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadingContents ? null : _loadContents,
                ),
              ],
            ),
          ),
          if (_loadingContents) const LinearProgressIndicator(),
          Expanded(
            child: _contents.isEmpty && !_loadingContents
                ? const Center(child: Text('Kontentlar mavjud emas.'))
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: _contents.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final item = _contents[idx];
                      final key = item['content_key'] as String? ?? '';
                      final cStatus = item['status'] as String? ?? 'draft';
                      final updatedBy = item['updated_by'] as String?;
                      final isPublished = cStatus == 'published';

                      return Card(
                        child: ListTile(
                          leading: Icon(
                            isPublished ? Icons.check_circle : Icons.edit_note,
                            color: isPublished ? Colors.green : Colors.orange,
                          ),
                          title: Text(
                            key,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Holat: $cStatus${updatedBy != null ? ' • Oxirgi tahrirchi: $updatedBy' : ''}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: FilledButton.tonal(
                            onPressed: () => _editContent(item),
                            child: const Text('Tahrirlash'),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsTab() {
    return RefreshIndicator(
      onRefresh: _loadStats,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Tizim ko‘rsatkichlari',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),

                IconButton.filledTonal(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadingStats ? null : _loadStats,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.blue.shade200),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined, color: Palette.blue),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Zero-PII tamoyili: Ushbu statistika mutlaqo umumlashtirilgan bo‘lib, shaxsiy ma’lumotlarni o‘z ichiga olmaydi.',
                      style: TextStyle(fontSize: 13, color: Palette.blue),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_loadingStats)
              const Center(child: CircularProgressIndicator())
            else if (_stats == null)
              const Center(child: Text('Statistika mavjud emas.'))
            else ...[
              _buildStatCard(
                'Jami foydalanuvchilar',
                '${_stats!['total_users'] ?? 0}',
                Icons.people,
                Colors.blue,
              ),
              _buildStatCard(
                'Bloklangan foydalanuvchilar',
                '${_stats!['blocked_users'] ?? 0}',
                Icons.block,
                Colors.red,
              ),
              _buildStatCard(
                'Faol sessiyalar',
                '${_stats!['active_sessions'] ?? 0}',
                Icons.devices,
                Colors.green,
              ),
              _buildStatCard(
                'Sinxronlangan nusxalar',
                '${_stats!['synced_records'] ?? 0}',
                Icons.cloud_done,
                Colors.teal,
              ),
              _buildStatCard(
                'Audit yozuvlari',
                '${_stats!['audit_events'] ?? 0}',
                Icons.history,
                Colors.purple,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 16,
                ),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
