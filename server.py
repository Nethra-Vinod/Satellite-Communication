"""
server.py
SatLink-DT — Digital Twin Backend Server & API Bridge
"""

import http.server
import socketserver
import json
import os
import subprocess
import sys
from pathlib import Path

PORT = 8000
BASE_DIR = Path(__file__).parent.resolve()
MATLAB_DIR = BASE_DIR / "matlab"
RESULTS_DIR = BASE_DIR / "matlab" / "results"
DIST_DIR = BASE_DIR / "web_dashboard" / "dist"

class SatelliteDigitalTwinHandler(http.server.SimpleHTTPRequestHandler):
    def translate_path(self, path):
        # Serve dynamic_scenario_results.json from results or dataset folder
        if path == "/dynamic_scenario_results.json" or path == "/api/scenario":
            json_path = RESULTS_DIR / "dynamic_scenario_results.json"
            if not json_path.exists():
                json_path = BASE_DIR / "dataset" / "dynamic_scenario_results.json"
            if json_path.exists():
                return str(json_path)

        # Serve static web dashboard assets if built
        if DIST_DIR.exists():
            rel_path = path.lstrip('/')
            target = DIST_DIR / rel_path
            if target.exists() and not target.is_dir():
                return str(target)
            return str(DIST_DIR / "index.html")

        return super().translate_path(path)

    def do_GET(self):
        if self.path == "/api/status":
            self.send_response(200)
            self.send_header('Content-type', 'application/json')
            self.send_header('Access-Control-Allow-Origin', '*')
            self.end_headers()
            status = {
                "status": "online",
                "system": "SatLink-DT Satellite Communication Digital Twin",
                "phase": 15,
                "amc_thresholds_dB": [5.0, 11.0],
                "carrier_frequency_GHz": 12.0
            }
            self.wfile.write(json.dumps(status).encode('utf-8'))
            return

        return super().do_GET()

def run_server():
    os.chdir(BASE_DIR)
    handler = SatelliteDigitalTwinHandler
    socketserver.TCPServer.allow_reuse_address = True
    with socketserver.TCPServer(("", PORT), handler) as httpd:
        print(f"============================================================")
        print(f" SatLink-DT Digital Twin Server running at http://localhost:{PORT}")
        print(f"============================================================")
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nShutting down server.")

if __name__ == "__main__":
    run_server()
