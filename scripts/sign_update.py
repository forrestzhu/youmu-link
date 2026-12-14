"""Sign a stable release's update feed locally. Never uploads files or handles private key bytes."""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[1]
PUBLIC = ROOT / 'macos/Sources/YM_Link/Resources/update-public.pem'
LIMIT = 160 * 1024 * 1024


def manifest(directory, version, revision):
    if not re.fullmatch(r'(?:0|[1-9][0-9]{0,3})(?:\.(?:0|[1-9][0-9]{0,3})){2}', version):
        raise ValueError("expected a stable x.y.z version")
    if not re.fullmatch('[0-9a-f]{40}', revision):
        raise ValueError("expected a full lowercase revision")
    result = dict(version=version, revision=revision)
    for platform, suffix in [('macos-arm64', '.zip'), ('windows-x64', '-setup.exe')]:
        path = directory / f'YM_Link-{version}-{platform}-{revision[:12]}{suffix}'
        if not 0 < path.stat().st_size <= LIMIT:
            raise ValueError("unsupported asset size")
        digest = hashlib.sha256()
        with path.open('rb') as file:
            for block in iter(lambda: file.read(1024 * 1024), b''):
                digest.update(block)
        result[platform] = dict(bytes=path.stat().st_size, sha256=digest.hexdigest())
    return json.dumps(result, sort_keys=True, separators=(',', ':')).encode('ascii')


def sign(payload, private_key, public_key=PUBLIC):
    public = subprocess.check_output(['openssl', 'pkey', '-in', str(private_key), '-pubout'])
    if public.split() != public_key.read_bytes().split():
        raise ValueError("private key does not match the shipped public key")
    signature = subprocess.check_output(['openssl', 'dgst', '-sha256', '-sign', str(private_key)], input=payload)
    return json.dumps(dict(payload=base64.b64encode(payload).decode('ascii'),
                           signature=base64.b64encode(signature).decode('ascii'))) + '\n'


if __name__ == '__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('directory', type=Path)
    cli.add_argument('--revision', required=True)
    cli.add_argument('--key', required=True, type=Path)
    args = cli.parse_args()
    version = re.search(r'(?m)^version = "([^"]+)"$', (ROOT / "Cargo.toml").read_text()).group(1)
    envelope = sign(manifest(args.directory, version, args.revision), args.key)
    with (args.directory / 'ym-link-update.json').open('x', encoding='ascii') as out:
        out.write(envelope)
