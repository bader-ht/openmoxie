import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
STARTUP = ROOT / 'scripts' / 'start-mqtt.sh'


class MqttTLS(unittest.TestCase):
    def test_direct_ip_certificate_is_valid_and_persists(self):
        self.assertTrue(STARTUP.is_file(), 'broker has no runtime certificate provisioning')
        with tempfile.TemporaryDirectory() as directory:
            env = {**os.environ, 'MQTT_TLS_DIR': directory, 'MQTT_TLS_SAN': 'IP:192.168.3.13'}
            def start():
                subprocess.run(['sh', str(STARTUP), 'true'], env=env, check=True, capture_output=True)
            start()
            pem = Path(directory) / 'broker.pem'
            before = pem.read_bytes()
            self.assertEqual(pem.stat().st_mode & 0o777, 0o600)
            for option, name in [('-checkip', '192.168.3.13'), ('-checkhost', 'mqtt')]:
                info = subprocess.check_output(['openssl', 'x509', '-in', str(pem), '-noout', option, name], text=True)
                self.assertIn('does match certificate', info)
            subprocess.run(['openssl', 'x509', '-in', str(pem), '-checkend', '126144000', '-noout'], check=True, capture_output=True)
            subprocess.run(['openssl', 'verify', '-CAfile', str(pem), '-verify_ip', '192.168.3.13', str(pem)], check=True, capture_output=True)
            start()
            self.assertEqual(pem.read_bytes(), before)


if __name__ == '__main__':
    unittest.main()
