import 'package:flutter/widgets.dart';

import '../../services/game_haptics.dart';
import '../../view_models/pack_view_model.dart';

class GameHapticFeedback extends StatefulWidget {
  const GameHapticFeedback({
    super.key,
    required this.viewModel,
    required this.child,
  });
  final PackViewModel viewModel;
  final Widget child;
  @override
  State<GameHapticFeedback> createState() => _GameHapticFeedbackState();
}

class _GameHapticFeedbackState extends State<GameHapticFeedback>
    with WidgetsBindingObserver {
  final _limiter = HapticLimiter();
  int? _serial;
  bool _foreground = true;
  @override
  void initState() {
    super.initState();
    _serial = widget.viewModel.feedback?.serial;
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    widget.viewModel.addListener(_changed);
    WidgetsBinding.instance.addObserver(this);
  }

  void _changed() {
    final event = widget.viewModel.feedback;
    if (event == null || event.serial == _serial) return;
    _serial = event.serial;
    if (!_foreground ||
        !widget.viewModel.vibrationEnabled ||
        event.kind == GameFeedbackKind.automatic) {
      return;
    }
    _limiter.pulse();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
  }

  @override
  void didUpdateWidget(GameHapticFeedback old) {
    super.didUpdateWidget(old);
    if (old.viewModel != widget.viewModel) {
      old.viewModel.removeListener(_changed);
      _serial = widget.viewModel.feedback?.serial;
      widget.viewModel.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
