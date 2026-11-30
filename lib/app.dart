import 'package:flutter/material.dart';

import 'core/theme/rare_roll_theme.dart';
import 'features/pack_opening/view_models/pack_view_model.dart';
import 'features/pack_opening/views/menu_screen.dart';
import 'features/pack_opening/services/catalog_repository.dart';
import 'features/pack_opening/services/save_repository.dart';

class RareRollApp extends StatefulWidget {
  const RareRollApp({super.key, this.connectToAdmin = true, this.viewModel});
  final bool connectToAdmin;
  final PackViewModel? viewModel;

  @override
  State<RareRollApp> createState() => _RareRollAppState();
}

class _RareRollAppState extends State<RareRollApp> {
  late final PackViewModel _viewModel;
  @override
  void initState() {
    super.initState();
    _viewModel = widget.viewModel ?? PackViewModel(
      repository: widget.connectToAdmin ? CatalogRepository() : null,
      saveRepository: SaveRepository(),
    );
    _init();
  }

  Future<void> _init() async {
    if (widget.connectToAdmin) await _viewModel.loadCatalog();
    await _viewModel.loadSave();
  }

  @override
  void dispose() {
    if (widget.viewModel == null) _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'RareRoll',
    debugShowCheckedModeBanner: false,
    theme: RareRollTheme.dark,
    home: MenuScreen(viewModel: _viewModel),
  );
}
