import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'data/in_memory_repositories.dart';
import 'data/in_memory_store.dart';
import 'data/supabase_repositories.dart';
import 'domain/repositories.dart';
import 'presentation/providers.dart';

/// Supabase project URL (public — protected by Row Level Security).
/// Override at build time with --dart-define=SUPABASE_URL=... if needed.
const String kSupabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://stzabbiqogyxwrscezoy.supabase.co',
);

/// Supabase publishable/anon key (public by design; RLS protects the data).
/// Override with --dart-define=SUPABASE_ANON_KEY=... if needed.
const String kSupabaseAnonKey = String.fromEnvironment(
  'SUPABASE_ANON_KEY',
  defaultValue: 'sb_publishable_0zFj5nab1tXAB3OwHCOPng_vnePktqO',
);

/// Sap Moni entry point.
///
/// Uses the Supabase backend when URL + key are configured (default), and
/// falls back to the in-memory demo repository when they are empty
/// (`--dart-define=SUPABASE_URL=` with an empty value).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SapMoniRepository repository;
  if (kSupabaseUrl.isNotEmpty && kSupabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(url: kSupabaseUrl, publishableKey: kSupabaseAnonKey);
    repository = SupabaseSapMoniRepository(Supabase.instance.client);
  } else {
    repository = InMemorySapMoniRepository(InMemoryStore());
  }
  runApp(
    ProviderScope(
      overrides: [repositoryProvider.overrideWithValue(repository)],
      child: const SapMoniApp(),
    ),
  );
}
