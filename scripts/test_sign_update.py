import base64
import hashlib
import json
from pathlib import Path
import plistlib
import re
import shutil
import subprocess
import tempfile
import unittest
import xml.etree.ElementTree as ET

from sign_update import ROOT, manifest, sign


class UpdateTests(unittest.TestCase):
    def test_candidate_versions_and_names(self):
        version = re.search(r'(?m)^version = "([^"]+)"$', (ROOT / "Cargo.toml").read_text()).group(1)
        self.assertEqual(plistlib.loads((ROOT / "macos/Info.plist").read_bytes())["CFBundleShortVersionString"], version)
        self.assertEqual(ET.parse(ROOT / "windows/YM_Link/YM_Link.csproj").findtext(".//Version"), version)
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp)
            for platform, suffix in [('macos-arm64', '.zip'), ('windows-x64', '-setup.exe')]:
                (path / f'YM_Link-{version}-{platform}-aaaaaaaaaaaa{suffix}').write_bytes(platform.encode())
            data = json.loads(manifest(path, version, 'a' * 40))
            for platform in ('macos-arm64', 'windows-x64'):
                self.assertEqual(data[platform], dict(bytes=len(platform), sha256=hashlib.sha256(platform.encode()).hexdigest()))
            for invalid in ['0.2.0-preview', '0.02.0', '0.3', '../file']:
                with self.assertRaises(ValueError):
                    manifest(path, invalid, 'a' * 40)
            with self.assertRaises(ValueError):
                manifest(path, version, 'a' * 12)

    @unittest.skipUnless(shutil.which("openssl"), "OpenSSL signing tool unavailable")
    def test_ephemeral_key_roundtrip_and_wrong_key(self):
        with tempfile.TemporaryDirectory() as tmp:
            key, pub, sig = [Path(tmp) / name for name in ('key', 'pub', 'sig')]
            subprocess.run(['openssl', 'ecparam', '-name', 'prime256v1', '-genkey', '-noout', '-out', str(key)], check=True)
            subprocess.run(['openssl', 'pkey', '-in', str(key), '-pubout', '-out', str(pub)], check=True)
            payload = b'{"sample":1}'
            with self.assertRaises(ValueError):
                sign(payload, key)
            envelope = json.loads(sign(payload, key, pub))
            sig.write_bytes(base64.b64decode(envelope['signature'], validate=True))
            self.assertEqual(base64.b64decode(envelope['payload'], validate=True), payload)
            subprocess.run(['openssl', 'dgst', '-sha256', '-verify', str(pub), '-signature', str(sig)], input=payload, check=True)
