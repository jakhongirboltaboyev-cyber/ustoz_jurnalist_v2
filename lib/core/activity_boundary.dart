import 'package:flutter/material.dart';

import '../data/catalog.dart';

/// One event per route mount, never per rebuild. No content/text is inspected.
class CoreActivity extends StatefulWidget {
  final DemoState state;
  final String contentId;
  final Widget child;
  const CoreActivity({
    super.key,
    required this.state,
    required this.contentId,
    required this.child,
  });
  @override
  State<CoreActivity> createState() => _CoreActivityState();
}

class _CoreActivityState extends State<CoreActivity> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.state.beginCoreActivity(widget.contentId);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
