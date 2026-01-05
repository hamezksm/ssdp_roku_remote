import 'dart:io';

import 'package:flutter/foundation.dart';

/// Roku External Control Protocol (ECP) command service
/// Sends HTTP POST requests to control Roku devices
class RokuCommandService {
  static const int _ecpPort = 8060;
  static const Duration _timeout = Duration(seconds: 5);

  /// Currently selected device IP
  String? _selectedDeviceIp;

  /// Get the currently selected device IP
  String? get selectedDeviceIp => _selectedDeviceIp;

  /// Set the selected device IP
  void selectDevice(String ipAddress) {
    _selectedDeviceIp = ipAddress;
    debugPrint('[ECP] Selected device: $ipAddress');
  }

  /// Clear the selected device
  void clearSelection() {
    _selectedDeviceIp = null;
    debugPrint('[ECP] Device selection cleared');
  }

  /// Send Up keypress command
  Future<bool> sendUp() => _sendKeypress('up');

  /// Send Down keypress command
  Future<bool> sendDown() => _sendKeypress('down');

  /// Send Left keypress command
  Future<bool> sendLeft() => _sendKeypress('left');

  /// Send Right keypress command
  Future<bool> sendRight() => _sendKeypress('right');

  /// Send a keypress command to the selected Roku device
  /// Uses raw HttpClient to match curl -d '' behavior exactly
  Future<bool> _sendKeypress(String key) async {
    if (_selectedDeviceIp == null) {
      debugPrint('[ECP] Error: No device selected');
      return false;
    }

    final url = 'http://$_selectedDeviceIp:$_ecpPort/keypress/$key';

    try {
      debugPrint('[ECP] Sending POST $url');

      // Use HttpClient for more control over the request
      // This matches: curl -d '' "http://roku:8060/keypress/up"
      final client = HttpClient();
      client.connectionTimeout = _timeout;

      final request = await client.postUrl(Uri.parse(url));
      request.headers.set('Content-Length', '0');
      request.headers.set('Content-Type', 'application/x-www-form-urlencoded');

      final response = await request.close().timeout(_timeout);
      final statusCode = response.statusCode;

      // Drain the response body
      await response.drain();
      client.close();

      debugPrint('[ECP] Response: $statusCode ${response.reasonPhrase}');

      if (statusCode == 200 || statusCode == 202) {
        debugPrint('[ECP] Command "$key" sent successfully');
        return true;
      } else {
        debugPrint('[ECP] Command "$key" failed with status: $statusCode');
        return false;
      }
    } catch (e) {
      debugPrint('[ECP] Error sending command "$key": $e');
      return false;
    }
  }

  /// Check if a device is reachable by querying device-info
  Future<bool> checkDeviceReachable(String ipAddress) async {
    final url = 'http://$ipAddress:$_ecpPort/query/device-info';

    try {
      debugPrint('[ECP] Checking device reachability: $url');

      final client = HttpClient();
      client.connectionTimeout = _timeout;

      final request = await client.getUrl(Uri.parse(url));
      final response = await request.close().timeout(_timeout);

      final reachable = response.statusCode == 200;
      await response.drain();
      client.close();

      debugPrint('[ECP] Device ${reachable ? "is" : "is not"} reachable');
      return reachable;
    } catch (e) {
      debugPrint('[ECP] Device not reachable: $e');
      return false;
    }
  }
}
