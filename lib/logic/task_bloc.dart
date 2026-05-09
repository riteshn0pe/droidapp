import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../api_service.dart';

// Events
abstract class TaskEvent extends Equatable {
  @override
  List<Object> get props => [];
}
class SubmitTask extends TaskEvent {
  final String task;
  final String? appCard;
  final bool reasoning; // [NEW]
  SubmitTask(this.task, {this.appCard, this.reasoning = false});
}
class PollUpdate extends TaskEvent {} // The heartbeat
class StopTask extends TaskEvent {}   // The Kill Switch

// States
abstract class TaskState extends Equatable {
  @override
  List<Object> get props => [];
}
class TaskIdle extends TaskState {} // Ready to type
class TaskInitializing extends TaskState {} // Spinner
class TaskRunning extends TaskState {
  final String command;
  final String currentStep;
  final List<String> logs;
  TaskRunning(this.command, this.currentStep, this.logs);
  @override
  List<Object> get props => [command, currentStep, logs];
}
class TaskSuccess extends TaskState {
  final String result;
  TaskSuccess(this.result);
}
class TaskFailure extends TaskState {
  final String error;
  TaskFailure(this.error);
}

// BLoC
class TaskBloc extends Bloc<TaskEvent, TaskState> {
  final ApiService api;
  Timer? _pollTimer;

  TaskBloc(this.api) : super(TaskIdle()) {
    on<SubmitTask>(_onSubmit);
    on<PollUpdate>(_onPoll);
    on<StopTask>(_onStop);
  }

  Future<void> _onSubmit(SubmitTask event, Emitter<TaskState> emit) async {
    emit(TaskInitializing());
    try {
      await api.sendCommand(event.task, appCard: event.appCard, reasoning: event.reasoning);      // Start Polling immediately
      _pollTimer?.cancel();
      _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
        add(PollUpdate());
      });
    } catch (e) {
      emit(TaskFailure("Failed to send: $e"));
    }
  }

  Future<void> _onPoll(PollUpdate event, Emitter<TaskState> emit) async {
    try {
      final data = await api.getStatus();
      final status = data['status'];
      final logs = List<String>.from(data['logs'] ?? []);
      final command = data['current_task'] ?? "Unknown";
      final lastLog = logs.isNotEmpty ? logs.last : "Processing...";

      if (status == 'running') {
        emit(TaskRunning(command, lastLog, logs));
      } else if (status == 'completed') {
        _pollTimer?.cancel();
        emit(TaskSuccess("Task Completed Successfully!"));
      } else if (status == 'failed') {
        _pollTimer?.cancel();
        emit(TaskFailure(data['last_error'] ?? "Agent Failed"));
      }
    } catch (e) {
      _pollTimer?.cancel();
      emit(TaskFailure("Lost connection during task!"));
    }
  }

  Future<void> _onStop(StopTask event, Emitter<TaskState> emit) async {
    await api.stopAgent();
    _pollTimer?.cancel();
    emit(TaskFailure("🛑 STOPPED BY USER"));
  }

  @override
  Future<void> close() {
    _pollTimer?.cancel();
    return super.close();
  }
}