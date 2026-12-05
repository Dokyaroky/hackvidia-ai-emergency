import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/repositories/medifirst_repository.dart';
import 'data/services/medifirst_api_service.dart';
import 'routing/app_router.dart';
import 'ui/core/app_state.dart';
import 'ui/core/medifirst_theme.dart';
import 'ui/core/widgets/medifirst_scaffold.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final apiService = MedifirstApiService();
  final repository = MedifirstRepository(apiService: apiService);
  final appState = MedifirstAppState(
    repository: repository,
    autoStartSosPolling: true,
  );
  await appState.initialize();

  runApp(MedifirstApp(state: appState));
}

class MedifirstApp extends StatefulWidget {
  const MedifirstApp({
    super.key,
    required this.state,
    this.initialLocation = '/',
  });

  final MedifirstAppState state;
  final String initialLocation;

  @override
  State<MedifirstApp> createState() => _MedifirstAppState();
}

class _MedifirstAppState extends State<MedifirstApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = createMedifirstRouter(
      widget.state,
      initialLocation: widget.initialLocation,
    );
    widget.state.onIncomingRemoteSos = () {
      final currentPath = _router.routerDelegate.currentConfiguration.fullPath;
      if (currentPath != '/sos-nakes') {
        _router.push('/sos-nakes');
      }
    };
    if (widget.state.isAlarmRinging && widget.state.activeSos != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.state.onIncomingRemoteSos?.call();
      });
    }
  }

  @override
  void dispose() {
    widget.state.onIncomingRemoteSos = null;
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Medifirst — AI Emergency Healthcare',
      debugShowCheckedModeBanner: false,
      theme: buildMedifirstTheme(),
      routerConfig: _router,
      builder: (context, child) => MedifirstViewportFrame(
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
