import '../../features/notiqlik/progress_adapter.dart';
import '../../features/notiqlik/session.dart' show notiqlikAccount;

import 'dart:async';

import '../../features/accounts/module_sync.dart';

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../features/accounts/service.dart';
import '../../repositories/local_repository_base.dart';
import '../models.dart';
import 'controller.dart';
import 'repository.dart';

class JourneyScope extends InheritedNotifier<JourneyController> {
  const JourneyScope({
    super.key,
    required JourneyController? controller,
    required super.child,
  }) : super(notifier: controller);
  static JourneyController? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<JourneyScope>()?.notifier;
  static JourneyController? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<JourneyScope>()?.notifier;
}

class JourneyHost extends StatefulWidget {
  final DemoState state;
  final Widget child;
  final Future<LocalRepository> Function(String)? repositoryOpener;
  const JourneyHost({
    super.key,
    required this.state,
    required this.child,
    this.repositoryOpener,
  });
  @override
  State<JourneyHost> createState() => _JourneyHostState();
}

class _JourneyHostState extends State<JourneyHost> with WidgetsBindingObserver {
  JourneyController? controller;
  String? owner;
  void Function(ActivityEvent)? bridge;
  @override
  void initState() {
    super.initState();
    widget.state.journeyManaged = true;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final account = AccountScope.of(context);
    final key = account?.hasLocalAccount == true
        ? 'account:${AccountController.base}:${account!.storageUid}'
        : 'guest-local';
    if (owner != key) {
      owner = key;
      controller?.dispose();
      controller = null;
      unawaited(_open(key));
    }
  }

  Future<void> _open(String key) async {
    final scope = sha256.convert(utf8.encode(key)).toString();
    // A repository failure leaves all existing modules usable; no silent memory-only success.
    try {
      final local =
          await (widget.repositoryOpener?.call(scope) ??
              openActivityRepository(scope));
      final repo = SyncedModuleRepository(
        local,
        widget.state,
        'journey',
        actor: scope,
      );
      final c = JourneyController(
        repository: repo,
        actor: scope,
        purge: (data) async {
          await repo.write(data);
          await purgeActivityHistory(scope, data);
        },
      );
      final recovered = widget.state.readOnly
          ? await widget.state.recoverActivityMemory()
          : null;
      await c.load(legacy: recovered ?? widget.state.core);
      if (mounted && owner == key && !c.readOnly) {
        final summary = await readNotiqlikSummary(
          notiqlikAccount(widget.state, AccountScope.of(context)),
        );
        if (summary != null) {
          await c.reconcileNotiqlik(
            summary.lessons,
            summary.exercises,
            summary.breathingCycles,
          );
        }
      }
      if (!mounted || owner != key) {
        c.dispose();
        return;
      }
      bridge = c.legacy;
      widget.state.journeyObserver = bridge;
      setState(() => controller = c);
    } catch (_) {
      if (!mounted || owner != key) return;
      final c = JourneyController(repository: MemoryRepository(), actor: scope)
        ..ready = true
        ..readOnly = true
        ..error =
            'Lokal tavsiya xotirasi hozir ochilmadi. Boshqa vositalar ishlaydi.';
      setState(() => controller = c);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed &&
        controller?.ready == true &&
        !controller!.readOnly) {
      unawaited(controller!.refresh().catchError((Object _) {}));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.state.journeyObserver == bridge) {
      widget.state.journeyObserver = null;
    }
    controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      JourneyScope(controller: controller, child: widget.child);
}
