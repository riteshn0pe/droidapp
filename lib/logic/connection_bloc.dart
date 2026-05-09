import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../api_service.dart';

// Events
abstract class ConnectionEvent extends Equatable {
  @override
  List<Object> get props => [];
}
// Triggered manually (e.g., Retry button)
class CheckConnection extends ConnectionEvent {} 
// [NEW] Triggered automatically by the timer
class _HeartbeatTick extends ConnectionEvent {}

// States
abstract class ConnectionState extends Equatable {
  @override
  List<Object> get props => [];
}
class ConnectionInitial extends ConnectionState {}
class ConnectionLoading extends ConnectionState {} // Only for manual checks
class ConnectionSuccess extends ConnectionState {
  final String machineName;
  ConnectionSuccess(this.machineName);
  @override
  List<Object> get props => [machineName];
}
class ConnectionFailure extends ConnectionState {
  final String message;
  ConnectionFailure(this.message);
  @override
  List<Object> get props => [message];
}

// BLoC
class ConnectionBloc extends Bloc<ConnectionEvent, ConnectionState> {
  final ApiService api;
  Timer? _monitorTimer;

  ConnectionBloc(this.api) : super(ConnectionInitial()) {
    on<CheckConnection>(_onManualCheck);
    on<_HeartbeatTick>(_onHeartbeat);

    // [SMART APPROACH] Start monitoring immediately upon creation
    _startMonitoring();
  }

  void _startMonitoring() {
    // Poll every 3 seconds. This is the "Goldilocks" zone:
    // Fast enough to feel responsive, slow enough to not waste battery.
    _monitorTimer?.cancel();
    _monitorTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      add(_HeartbeatTick());
    });
  }

  // Handles manual "Retry" clicks (shows loading spinner)
  Future<void> _onManualCheck(CheckConnection event, Emitter<ConnectionState> emit) async {
    emit(ConnectionLoading());
    await _performCheck(emit);
  }

  // Handles background ticks (updates silently, no loading spinner)
  Future<void> _onHeartbeat(_HeartbeatTick event, Emitter<ConnectionState> emit) async {
    await _performCheck(emit);
  }

  // Shared Logic
  Future<void> _performCheck(Emitter<ConnectionState> emit) async {
    try {
      final bool isAlive = await api.checkHealth();
      
      if (isAlive) {
        // Only emit if state actually changed or we need to refresh data
        // (Equatable handles the equality check, so we can just emit)
        emit(ConnectionSuccess("Connected PC"));
      } else {
        emit(ConnectionFailure("PC not found. Check USB & Server."));
      }
    } catch (e) {
      emit(ConnectionFailure("Connection Error: $e"));
    }
  }

  @override
  Future<void> close() {
    _monitorTimer?.cancel();
    return super.close();
  }
}