import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/router.dart';
import 'core/theme.dart';

/// Root Sap Moni application widget.
class SapMoniApp extends ConsumerWidget {
  /// Creates the app.
  const SapMoniApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Sap Moni — Sierra Leone',
      debugShowCheckedModeBanner: false,
      theme: SapTheme.light(),
      routerConfig: router,
    );
  }
}
