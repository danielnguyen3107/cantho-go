import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Env.hasSupabase) {
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
    );
    debugPrint('[CầnThơ Go] Nguồn dữ liệu: Supabase');
  } else {
    debugPrint('[CầnThơ Go] Nguồn dữ liệu: Mock (chưa có env.json)');
  }

  runApp(const ProviderScope(child: CanThoGoApp()));
}
