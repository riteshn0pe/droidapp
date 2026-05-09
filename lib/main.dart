import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'api_service.dart';
import 'logic/connection_bloc.dart';
import 'logic/task_bloc.dart';
import 'logic/macro_bloc.dart';
import 'screens/chat_screen.dart';

void main() {
  final apiService = ApiService();

  runApp(MultiBlocProvider(
    providers: [
      //  Connection Logic - Trigger Check immediately on creation
      BlocProvider<ConnectionBloc>(
        create: (context) => ConnectionBloc(apiService)..add(CheckConnection()),
      ),
      //  Task Logic
      BlocProvider<TaskBloc>(
        create: (context) => TaskBloc(apiService),
      ),
      //  Macro Logic - Fetch both Macros and App Guides
      BlocProvider<MacroBloc>(
        create: (context) => MacroBloc(apiService)..add(FetchData()),
      ),
    ],
    child: const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: ChatScreen(), 
    ),
  ));
}

