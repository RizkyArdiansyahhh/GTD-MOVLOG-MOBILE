import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/network/connectivity/connectivity_providers.dart';
import 'core/router/app_router.dart';
import 'core/sync/app_lifecycle_sync_coordinator.dart';
import 'core/theme/app_theme.dart';

void main() {
  runApp(const ProviderScope(child: GTDLogisticsApp()));
}

/// Root application widget for GTD Logistics Mobile App.
class GTDLogisticsApp extends StatelessWidget {
  const GTDLogisticsApp({super.key});

  @override
  Widget build(BuildContext context) {
    try {
      ProviderScope.containerOf(context, listen: false);
      return const _GTDAppRoot();
    } catch (_) {
      return const ProviderScope(child: _GTDAppRoot());
    }
  }
}

class _GTDAppRoot extends ConsumerWidget {
  const _GTDAppRoot();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(connectivitySyncCoordinatorProvider);
    ref.watch(appLifecycleSyncCoordinatorProvider);
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
