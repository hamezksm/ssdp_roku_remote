/// Represents a discovered Roku device
class RokuDevice {
  final String ipAddress;
  final String? friendlyName;
  final String? usn;

  RokuDevice({required this.ipAddress, this.friendlyName, this.usn});

  @override
  String toString() {
    return 'RokuDevice(ip: $ipAddress, name: ${friendlyName ?? "Unknown"})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is RokuDevice && other.ipAddress == ipAddress;
  }

  @override
  int get hashCode => ipAddress.hashCode;
}
