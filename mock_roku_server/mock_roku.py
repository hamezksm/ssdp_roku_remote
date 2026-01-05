#!/usr/bin/env python3
"""
Mock Roku Server
Simulates a Roku device for testing SSDP discovery and ECP commands.

Run this on the same network as your Android device to test the Flutter app.

Usage:
    python mock_roku.py

Requirements:
    - Python 3.7+
    - No external dependencies (stdlib only)
"""

import socket
import threading
import http.server
import socketserver
import time
from datetime import datetime

# Configuration
SSDP_ADDR = "239.255.255.250"
SSDP_PORT = 1900
ECP_PORT = 8060
DEVICE_NAME = "Mock Roku (Dev)"
DEVICE_SERIAL = "MOCKROKU123456"


def get_local_ip():
    """Get the local IP address of this machine."""
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("8.8.8.8", 80))
        ip = s.getsockname()[0]
    except Exception:
        ip = "127.0.0.1"
    finally:
        s.close()
    return ip


LOCAL_IP = get_local_ip()


def log(message):
    """Print a timestamped log message."""
    timestamp = datetime.now().strftime("%H:%M:%S.%f")[:-3]
    print(f"[{timestamp}] {message}")


# =============================================================================
# SSDP Server (UDP Multicast)
# =============================================================================

def create_ssdp_response():
    """Create the SSDP M-SEARCH response."""
    response = (
        "HTTP/1.1 200 OK\r\n"
        "Cache-Control: max-age=3600\r\n"
        "ST: roku:ecp\r\n"
        f"Location: http://{LOCAL_IP}:{ECP_PORT}/\r\n"
        f"USN: uuid:roku:ecp:{DEVICE_SERIAL}\r\n"
        "Server: Roku/1.0 UPnP/1.0 Roku/1.0\r\n"
        "\r\n"
    )
    return response.encode()


def run_ssdp_server():
    """Listen for SSDP M-SEARCH requests and respond."""
    log(f"SSDP server starting on {SSDP_ADDR}:{SSDP_PORT}")

    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)

    # Some systems need SO_REUSEPORT
    try:
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEPORT, 1)
    except AttributeError:
        pass

    # Bind to SSDP port
    sock.bind(("", SSDP_PORT))

    # Join multicast group
    mreq = socket.inet_aton(SSDP_ADDR) + socket.inet_aton("0.0.0.0")
    sock.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, mreq)

    log("SSDP server ready - listening for M-SEARCH requests")

    while True:
        try:
            data, addr = sock.recvfrom(1024)
            message = data.decode("utf-8", errors="ignore")

            # Check if it's an M-SEARCH for Roku
            if "M-SEARCH" in message and ("roku:ecp" in message.lower() or "ssdp:all" in message.lower()):
                log(f"SSDP M-SEARCH received from {addr[0]}:{addr[1]}")
                log(f"  Request:\n{message.strip()}")

                # Send response back to the requester
                response = create_ssdp_response()
                sock.sendto(response, addr)
                log(f"  Sent SSDP response to {addr[0]}:{addr[1]}")

        except Exception as e:
            log(f"SSDP error: {e}")


# =============================================================================
# ECP Server (HTTP on port 8060)
# =============================================================================

class ECPHandler(http.server.BaseHTTPRequestHandler):
    """Handle ECP HTTP requests."""

    def log_message(self, format, *args):
        """Override to use our custom logging."""
        pass

    def send_xml_response(self, xml_content, status=200):
        """Send an XML response."""
        self.send_response(status)
        self.send_header("Content-Type", "application/xml")
        self.send_header("Content-Length", len(xml_content))
        self.end_headers()
        self.wfile.write(xml_content.encode())

    def do_GET(self):
        """Handle GET requests (queries)."""
        log(f"ECP GET {self.path} from {self.client_address[0]}")

        if self.path == "/" or self.path == "/query/device-info":
            # Device info query
            xml = f"""<?xml version="1.0" encoding="UTF-8"?>
<device-info>
    <udn>12345678-1234-1234-1234-{DEVICE_SERIAL}</udn>
    <serial-number>{DEVICE_SERIAL}</serial-number>
    <device-id>{DEVICE_SERIAL}</device-id>
    <vendor-name>Roku</vendor-name>
    <model-number>4200X</model-number>
    <model-name>Roku 3 (Mock)</model-name>
    <model-region>US</model-region>
    <wifi-mac>00:11:22:33:44:55</wifi-mac>
    <network-type>wifi</network-type>
    <user-device-name>{DEVICE_NAME}</user-device-name>
    <software-version>11.0.0</software-version>
    <software-build>1234</software-build>
    <developer-enabled>true</developer-enabled>
    <power-mode>PowerOn</power-mode>
</device-info>"""
            self.send_xml_response(xml)
            log(f"  Responded with device-info")

        elif self.path == "/query/apps":
            # List installed apps
            xml = """<?xml version="1.0" encoding="UTF-8"?>
<apps>
    <app id="12" version="1.0.0">Netflix</app>
    <app id="13" version="1.0.0">Amazon Video</app>
    <app id="14" version="1.0.0">YouTube</app>
</apps>"""
            self.send_xml_response(xml)
            log(f"  Responded with apps list")

        else:
            self.send_error(404, "Not Found")
            log(f"  Unknown GET path: {self.path}")

    def do_POST(self):
        """Handle POST requests (commands)."""
        log(f"ECP POST {self.path} from {self.client_address[0]}")

        if self.path.startswith("/keypress/"):
            key = self.path.replace("/keypress/", "")
            log(f"  *** KEYPRESS: {key} ***")

            # Respond with 200 OK (empty body)
            self.send_response(200)
            self.send_header("Content-Length", 0)
            self.end_headers()

            # Visual feedback
            key_display = {
                "Up": "⬆️  UP",
                "Down": "⬇️  DOWN",
                "Left": "⬅️  LEFT",
                "Right": "➡️  RIGHT",
                "Select": "🔘 SELECT",
                "Home": "🏠 HOME",
                "Back": "◀️  BACK",
            }.get(key, key)
            log(f"  Command received: {key_display}")

        elif self.path.startswith("/keydown/"):
            key = self.path.replace("/keydown/", "")
            log(f"  KEYDOWN: {key}")
            self.send_response(200)
            self.send_header("Content-Length", 0)
            self.end_headers()

        elif self.path.startswith("/keyup/"):
            key = self.path.replace("/keyup/", "")
            log(f"  KEYUP: {key}")
            self.send_response(200)
            self.send_header("Content-Length", 0)
            self.end_headers()

        elif self.path.startswith("/launch/"):
            app_id = self.path.replace("/launch/", "")
            log(f"  LAUNCH APP: {app_id}")
            self.send_response(200)
            self.send_header("Content-Length", 0)
            self.end_headers()

        else:
            log(f"  Unknown POST path: {self.path}")
            self.send_response(200)
            self.send_header("Content-Length", 0)
            self.end_headers()


class ThreadedHTTPServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
    """HTTP server that handles each request in a new thread."""
    allow_reuse_address = True


def run_ecp_server():
    """Run the ECP HTTP server."""
    server = ThreadedHTTPServer(("", ECP_PORT), ECPHandler)
    log(f"ECP server starting on http://{LOCAL_IP}:{ECP_PORT}")
    log("ECP server ready - listening for keypress commands")
    server.serve_forever()


# =============================================================================
# Main
# =============================================================================

def main():
    print("=" * 60)
    print("  MOCK ROKU SERVER")
    print("=" * 60)
    print(f"  Device Name:  {DEVICE_NAME}")
    print(f"  Serial:       {DEVICE_SERIAL}")
    print(f"  Local IP:     {LOCAL_IP}")
    print(f"  SSDP:         {SSDP_ADDR}:{SSDP_PORT}")
    print(f"  ECP:          http://{LOCAL_IP}:{ECP_PORT}")
    print("=" * 60)
    print()
    print("The mock server is now running.")
    print("Your Flutter app should discover this device via SSDP.")
    print("Keypress commands will be logged below.")
    print()
    print("Press Ctrl+C to stop the server.")
    print("-" * 60)
    print()

    # Start SSDP server in a background thread
    ssdp_thread = threading.Thread(target=run_ssdp_server, daemon=True)
    ssdp_thread.start()

    # Give SSDP a moment to start
    time.sleep(0.5)

    # Run ECP server in the main thread
    try:
        run_ecp_server()
    except KeyboardInterrupt:
        print("\n\nShutting down mock server...")


if __name__ == "__main__":
    main()
