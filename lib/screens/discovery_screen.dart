import 'package:flutter/material.dart';

import '../models/roku_device.dart';
import '../services/ssdp_discovery_service.dart';
import '../services/roku_command_service.dart';
import 'control_screen.dart';

/// Discovery screen - displays list of discovered Roku devices
class DiscoveryScreen extends StatefulWidget {
  final RokuCommandService commandService;

  const DiscoveryScreen({super.key, required this.commandService});

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  final SsdpDiscoveryService _discoveryService = SsdpDiscoveryService();
  List<RokuDevice> _devices = [];
  bool _isScanning = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Start discovery automatically when screen loads
    _startDiscovery();
  }

  @override
  void dispose() {
    _discoveryService.dispose();
    super.dispose();
  }

  Future<void> _startDiscovery() async {
    setState(() {
      _isScanning = true;
      _errorMessage = null;
    });

    try {
      debugPrint('[UI] Starting device discovery...');
      final devices = await _discoveryService.discoverDevices();

      setState(() {
        _devices = devices;
        _isScanning = false;
      });

      if (devices.isEmpty) {
        debugPrint('[UI] No devices found');
      } else {
        debugPrint('[UI] Found ${devices.length} device(s)');
      }
    } catch (e) {
      setState(() {
        _isScanning = false;
        _errorMessage = 'Discovery failed: $e';
      });
      debugPrint('[UI] Discovery error: $e');
    }
  }

  void _selectDevice(RokuDevice device) {
    widget.commandService.selectDevice(device.ipAddress);
    debugPrint('[UI] Device selected: ${device.ipAddress}');

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ControlScreen(
          commandService: widget.commandService,
          device: device,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Roku Discovery'),
        actions: [
          IconButton(
            onPressed: _isScanning ? null : _startDiscovery,
            icon: const Icon(Icons.refresh),
            tooltip: 'Scan again',
          ),
        ],
      ),
      body: Column(
        children: [
          // Status indicator
          if (_isScanning)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 8),
                  Text('Scanning for Roku devices...'),
                ],
              ),
            ),

          // Error message
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                _errorMessage!,
                style: const TextStyle(color: Colors.red),
              ),
            ),

          // Device list
          Expanded(
            child: _devices.isEmpty && !_isScanning
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.tv_off, size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        const Text(
                          'No Roku devices found',
                          style: TextStyle(fontSize: 18),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Make sure your Roku is on the same network',
                          style: TextStyle(color: Colors.grey),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _startDiscovery,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Scan Again'),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: _devices.length,
                    itemBuilder: (context, index) {
                      final device = _devices[index];
                      return ListTile(
                        leading: const Icon(Icons.tv, size: 40),
                        title: Text(device.friendlyName ?? 'Roku Device'),
                        subtitle: Text(device.ipAddress),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _selectDevice(device),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
