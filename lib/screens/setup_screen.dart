import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../logic/connection_bloc.dart';

class SetupScreen extends StatelessWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Connection Status")),
      body: Center(
        child: BlocConsumer<ConnectionBloc, ConnectionState>(
          // [NEW] Listener ensures we can react to changes instantly
          listener: (context, state) {
            // Optional: You could show a snackbar here when connection returns
          },
          builder: (context, state) {
            if (state is ConnectionLoading) {
              return const CircularProgressIndicator();
            }
            if (state is ConnectionSuccess) {
              // Automatically switches to Success View when cable is plugged in
              return _buildSuccessView(context, state.machineName);
            }
            // Default to Failure view for Initial or Failure states
            String msg = "Checking...";
            if (state is ConnectionFailure) msg = state.message;
            return _buildErrorView(context, msg);
          },
        ),
      ),
    );
  }

  Widget _buildSuccessView(BuildContext context, String machine) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.check_circle_outline, size: 80, color: Colors.green),
        const SizedBox(height: 20),
        Text(
          "Connected to Brain",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.green[800]),
        ),
        const SizedBox(height: 10),
        Text(
          "Machine ID: $machine",
          style: const TextStyle(fontSize: 16, color: Colors.grey),
        ),
        const SizedBox(height: 40),
        ElevatedButton(
          onPressed: () => Navigator.pop(context), // Go back to Chat
          child: const Text("Back to Agent"),
        )
      ],
    );
  }

  Widget _buildErrorView(BuildContext context, String error) {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.usb_off, size: 80, color: Colors.red),
          const SizedBox(height: 20),
          const Text(
            "Connection Failed",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Text(
            error,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 30),
          const Text("Diagnostic Checklist:", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          const Text("1. Is USB Cable connected?"),
          const Text("2. Is server.py running on PC?"),
          const Text("3. Did you run 'adb reverse tcp:8000 tcp:8000'?"),
          const SizedBox(height: 30),
          // We keep this for manual impatience, but the loop works automatically now
          ElevatedButton(
            onPressed: () => context.read<ConnectionBloc>().add(CheckConnection()),
            child: const Text("Retry Now"),
          ),
        ],
      ),
    );
  }
}