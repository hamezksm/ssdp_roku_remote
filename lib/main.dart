import 'package:flutter/material.dart';

import 'screens/discovery_screen.dart';
import 'services/roku_command_service.dart';

void main() {
  runApp(const RokuRemoteApp());
}

/// Main application entry point
class RokuRemoteApp extends StatelessWidget {
  const RokuRemoteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Roku Remote',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.purple),
        useMaterial3: true,
      ),
      home: DiscoveryScreen(commandService: RokuCommandService()),
    );
  }
}
