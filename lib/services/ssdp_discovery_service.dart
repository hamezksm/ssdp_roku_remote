import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/roku_device.dart';

/// SSDP Discovery Service for finding Roku devices on the local network
class SsdpDiscoveryService {
  static const String _multicastAddress = '239.255.255.250';
  static const int _ssdpPort = 1900;
  static const Duration _discoveryTimeout = Duration(seconds: 5);

  /// M-SEARCH request for Roku devices
  /// Roku responds to both roku:ecp and ssdp:all search targets
  static const String _mSearchRequest =
      'M-SEARCH * HTTP/1.1\r\n'
      'HOST: 239.255.255.250:1900\r\n'
      'MAN: "ssdp:discover"\r\n'
      'MX: 3\r\n'
      'ST: roku:ecp\r\n'
      '\r\n';

  RawDatagramSocket? _socket;
  final Set<RokuDevice> _discoveredDevices = {};

  /// Discover Roku devices on the local network
  /// Returns a list of discovered devices after the timeout period
  Future<List<RokuDevice>> discoverDevices() async {
    _discoveredDevices.clear();

    try {
      // Bind to any available port on all interfaces
      _socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
        reuseAddress: true,
      );

      debugPrint('[SSDP] Socket bound to port ${_socket!.port}');

      // Set up the response listener
      _socket!.listen(
        (RawSocketEvent event) {
          if (event == RawSocketEvent.read) {
            final datagram = _socket!.receive();
            if (datagram != null) {
              _handleResponse(datagram);
            }
          }
        },
        onError: (error) {
          debugPrint('[SSDP] Socket error: $error');
        },
      );

      // Send M-SEARCH request
      _sendMSearch();

      // Wait for responses
      await Future.delayed(_discoveryTimeout);

      // Clean up
      _socket?.close();
      _socket = null;

      debugPrint(
        '[SSDP] Discovery complete. Found ${_discoveredDevices.length} device(s)',
      );
      return _discoveredDevices.toList();
    } catch (e) {
      debugPrint('[SSDP] Discovery error: $e');
      _socket?.close();
      _socket = null;
      return [];
    }
  }

  /// Send the M-SEARCH multicast request
  void _sendMSearch() {
    if (_socket == null) return;

    final targetAddress = InternetAddress(_multicastAddress);
    final data = _mSearchRequest.codeUnits;

    // Send the M-SEARCH request multiple times for reliability
    for (int i = 0; i < 3; i++) {
      _socket!.send(data, targetAddress, _ssdpPort);
    }

    debugPrint('[SSDP] M-SEARCH request sent to $_multicastAddress:$_ssdpPort');
    debugPrint('[SSDP] Request:\n$_mSearchRequest');
  }

  /// Handle SSDP response and extract device information
  void _handleResponse(Datagram datagram) {
    final response = String.fromCharCodes(datagram.data);
    final senderAddress = datagram.address.address;

    debugPrint('[SSDP] Response received from $senderAddress:');
    debugPrint(response);

    // Check if this is a Roku device response
    if (!_isRokuResponse(response)) {
      debugPrint('[SSDP] Not a Roku device, ignoring');
      return;
    }

    // Parse device information
    final device = _parseResponse(response, senderAddress);
    if (device != null) {
      _discoveredDevices.add(device);
      debugPrint('[SSDP] Roku device discovered: $device');
    }
  }

  /// Check if the response is from a Roku device
  bool _isRokuResponse(String response) {
    final lowerResponse = response.toLowerCase();
    return lowerResponse.contains('roku') ||
        lowerResponse.contains('ecp') ||
        lowerResponse.contains('dial');
  }

  /// Parse SSDP response to extract device information
  RokuDevice? _parseResponse(String response, String senderAddress) {
    String? usn;
    String? friendlyName;

    // Parse headers from response
    final lines = response.split('\r\n');
    for (final line in lines) {
      final lowerLine = line.toLowerCase();

      // Extract USN (Unique Service Name)
      if (lowerLine.startsWith('usn:')) {
        usn = line.substring(4).trim();
      }

      // Extract Location header to trigger friendly name fetch
      if (lowerLine.startsWith('location:')) {
        // Fetch device-info from the device to get friendly name
        _fetchFriendlyName(senderAddress);
      }

      // Some Roku devices include server info
      if (lowerLine.startsWith('server:') && lowerLine.contains('roku')) {
        // This confirms it's a Roku device
      }
    }

    return RokuDevice(
      ipAddress: senderAddress,
      friendlyName: friendlyName,
      usn: usn,
    );
  }

  /// Fetch friendly name from Roku device-info endpoint
  Future<void> _fetchFriendlyName(String ipAddress) async {
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 2);

      final request = await client.getUrl(
        Uri.parse('http://$ipAddress:8060/query/device-info'),
      );
      final response = await request.close();

      if (response.statusCode == 200) {
        final body = await response
            .transform(const SystemEncoding().decoder)
            .join();

        // Parse XML to extract friendly-device-name
        final nameMatch = RegExp(
          r'<friendly-device-name>([^<]+)</friendly-device-name>',
        ).firstMatch(body);

        if (nameMatch != null) {
          final name = nameMatch.group(1);
          // Update the device with friendly name
          final existingDevice = _discoveredDevices
              .where((d) => d.ipAddress == ipAddress)
              .firstOrNull;

          if (existingDevice != null) {
            _discoveredDevices.remove(existingDevice);
            _discoveredDevices.add(
              RokuDevice(
                ipAddress: ipAddress,
                friendlyName: name,
                usn: existingDevice.usn,
              ),
            );
            debugPrint('[SSDP] Updated device friendly name: $name');
          }
        }
      }
      client.close();
    } catch (e) {
      debugPrint('[SSDP] Failed to fetch friendly name for $ipAddress: $e');
    }
  }

  /// Stop discovery and clean up resources
  void dispose() {
    _socket?.close();
    _socket = null;
  }
}
