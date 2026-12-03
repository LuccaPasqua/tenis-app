import 'package:material_ui/material_ui.dart';
import 'package:flutter_application_1/cubits/event_cubit.dart';
import 'package:flutter_application_1/cubits/match_cubit.dart';
import 'package:flutter_application_1/cubits/player_cubit.dart';
import 'package:flutter_application_1/cubits/sync_cubit.dart';
import 'package:flutter_application_1/services/sync_service.dart';
import 'package:flutter_application_1/repositories/event_repository.dart';
import 'package:flutter_application_1/repositories/match_repository.dart';
import 'package:flutter_application_1/repositories/player_repository.dart';
import 'package:flutter_application_1/shell/widget_main_shell.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void main() {
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<SyncCubit>(
          create: (_) => SyncCubit(service: SyncService()),
        ),
        BlocProvider<PlayerCubit>(
          create: (context) => PlayerCubit(
            repository: PlayerRepository(),
            syncCubit: context.read<SyncCubit>(),
          ),
        ),
        BlocProvider<MatchCubit>(
          create: (context) => MatchCubit(
            repository: MatchRepository(),
            syncCubit: context.read<SyncCubit>(),
          ),
        ),
        BlocProvider<EventCubit>(
          create: (context) => EventCubit(
            repository: EventRepository(),
            syncCubit: context.read<SyncCubit>(),
          ),
        ),
      ],
      child: const TenisApp(),
    ),
  );
}

class TenisApp extends StatelessWidget {
  const TenisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tênis App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color.fromARGB(255, 20, 46, 176),
        scaffoldBackgroundColor: const Color(0xFFF0E8D7),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(),
        ),
      ),
      home: const MainShell(),
    );
  }
}
