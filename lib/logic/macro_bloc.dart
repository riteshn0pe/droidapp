import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../api_service.dart';

// --- Events ---
abstract class MacroEvent extends Equatable {
  @override
  List<Object> get props => [];
}

class FetchData extends MacroEvent {}

class CreateMacro extends MacroEvent {
  final String name;
  final String template;
  // [CORRECTED] No appCard here anymore
  CreateMacro(this.name, this.template);
}

class CreateAppGuide extends MacroEvent {
  final String appName;
  final String title;
  final String content;
  CreateAppGuide(this.appName, this.title, this.content);
}

// --- States ---
abstract class MacroState extends Equatable {
  @override
  List<Object> get props => [];
}

class MacroInitial extends MacroState {}
class MacroLoading extends MacroState {}

class MacroLoaded extends MacroState {
  final List<Map<String, dynamic>> macros;
  final List<Map<String, dynamic>> appGuides;

  MacroLoaded({required this.macros, required this.appGuides});
  
  @override
  List<Object> get props => [macros, appGuides];
}

class MacroError extends MacroState {
  final String message;
  MacroError(this.message);
}

// --- BLoC ---
class MacroBloc extends Bloc<MacroEvent, MacroState> {
  final ApiService api;

  MacroBloc(this.api) : super(MacroInitial()) {
    on<FetchData>((event, emit) async {
      emit(MacroLoading());
      try {
        final macros = await api.getMacros();
        final guides = await api.getAppGuides();
        emit(MacroLoaded(macros: macros, appGuides: guides));
      } catch (e) {
        emit(MacroError("Failed to load data: $e"));
      }
    });

    on<CreateMacro>((event, emit) async {
      try {
        // [CORRECTED] Calling API with only 2 arguments
        await api.saveMacro(event.name, event.template);
        add(FetchData());
      } catch (e) {
        emit(MacroError("Failed to save macro: $e"));
      }
    });

    on<CreateAppGuide>((event, emit) async {
      try {
        await api.saveAppGuide(event.appName, event.title, event.content);
        add(FetchData());
      } catch (e) {
        emit(MacroError("Failed to save guide: $e"));
      }
    });
  }
}
