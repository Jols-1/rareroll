import 'package:flutter/material.dart';

/// Mounted rooms retain scroll/filter state, but hidden rooms do no state work.
/// The latest authoritative state is rendered immediately when visible again.
class VisibleGameBuilder extends StatefulWidget {
  const VisibleGameBuilder({
    super.key,
    required this.listenable,
    required this.builder,
    this.select,
  });
  final Listenable listenable;
  final WidgetBuilder builder;

  /// Optional immutable value/record. Unrelated notifications do no build work.
  final Object? Function()? select;
  @override
  State<VisibleGameBuilder> createState() => _VisibleGameBuilderState();
}

class _VisibleGameBuilderState extends State<VisibleGameBuilder> {
  bool _visible = true;
  Object? _selected;
  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_changed);
  }

  void _changed() {
    if (!_visible || !mounted) return;
    final next = widget.select?.call();
    if (widget.select != null && next == _selected) return;
    setState(() => _selected = next);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = TickerMode.valuesOf(context).enabled;
  }

  @override
  void didUpdateWidget(VisibleGameBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable != widget.listenable) {
      oldWidget.listenable.removeListener(_changed);
      widget.listenable.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _selected = widget.select?.call();
    return widget.builder(context);
  }
}
