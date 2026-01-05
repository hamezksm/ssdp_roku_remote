import 'package:flutter/material.dart';

import '../models/roku_device.dart';
import '../services/roku_command_service.dart';

/// Control screen - directional pad for controlling Roku device
class ControlScreen extends StatefulWidget {
  final RokuCommandService commandService;
  final RokuDevice device;

  const ControlScreen({
    super.key,
    required this.commandService,
    required this.device,
  });

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  String? _lastCommand;
  bool _isSending = false;

  Future<void> _sendCommand(
    String direction,
    Future<bool> Function() command,
  ) async {
    if (_isSending) return;

    setState(() {
      _isSending = true;
      _lastCommand = 'Sending $direction...';
    });

    debugPrint('[UI] Sending command: $direction');

    final success = await command();

    setState(() {
      _isSending = false;
      _lastCommand = success
          ? '$direction sent successfully'
          : '$direction failed';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.device.friendlyName ?? 'Roku Control')),
      body: Column(
        children: [
          // Device info
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const Icon(Icons.tv, size: 48),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.device.friendlyName ?? 'Roku Device',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          widget.device.ipAddress,
                          style: const TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Directional pad
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Up button
                  _DirectionalButton(
                    icon: Icons.keyboard_arrow_up,
                    label: 'Up',
                    onPressed: () =>
                        _sendCommand('Up', widget.commandService.sendUp),
                    enabled: !_isSending,
                  ),

                  // Left and Right buttons row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _DirectionalButton(
                        icon: Icons.keyboard_arrow_left,
                        label: 'Left',
                        onPressed: () => _sendCommand(
                          'Left',
                          widget.commandService.sendLeft,
                        ),
                        enabled: !_isSending,
                      ),
                      const SizedBox(width: 60), // Space in the middle
                      _DirectionalButton(
                        icon: Icons.keyboard_arrow_right,
                        label: 'Right',
                        onPressed: () => _sendCommand(
                          'Right',
                          widget.commandService.sendRight,
                        ),
                        enabled: !_isSending,
                      ),
                    ],
                  ),

                  // Down button
                  _DirectionalButton(
                    icon: Icons.keyboard_arrow_down,
                    label: 'Down',
                    onPressed: () =>
                        _sendCommand('Down', widget.commandService.sendDown),
                    enabled: !_isSending,
                  ),
                ],
              ),
            ),
          ),

          // Status message
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              _lastCommand ?? 'Tap a direction to send command',
              style: TextStyle(
                color: _lastCommand?.contains('failed') == true
                    ? Colors.red
                    : Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Directional button widget
class _DirectionalButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool enabled;

  const _DirectionalButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(80, 80),
          shape: const CircleBorder(),
        ),
        child: Icon(icon, size: 40),
      ),
    );
  }
}
