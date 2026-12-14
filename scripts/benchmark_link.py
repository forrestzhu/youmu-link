"""Run identical authenticated range/seek probes against 0.1.0 and this working tree."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import platform
import statistics
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BASE = '62cf58ca4b0f79da7098b90fdb23c7760f3cbc55'
PROBE = ROOT / 'scripts/range_benchmark.rs'


def prepare(dest, baseline):
    # Copy only tracked Rust inputs into a disposable tree. No checkout or live share.
    sources = ['Cargo.lock', 'Cargo.toml', 'rust-toolchain.toml', 'core', 'desktop']
    args = ['ls-tree', '-r', '--name-only', BASE] if baseline else ['ls-files']
    names = subprocess.check_output(['git', *args, '--', *sources], cwd=ROOT, text=True)
    digest = hashlib.sha256()
    for name in sorted(names.splitlines()):
        data = (subprocess.check_output(['git', 'show', f'{BASE}:{name}'], cwd=ROOT)
                if baseline else (ROOT / name).read_bytes())
        digest.update(name.encode() + b'\0' + hashlib.sha256(data).digest())
        (dest / name).parent.mkdir(exist_ok=True, parents=True)
        (dest / name).write_bytes(data)
    tests = dest / 'desktop/src/runtime_tests.rs'
    text = tests.read_text(encoding='utf-8')
    # The old test fixture forces 4 KiB socket buffers to simulate stalled writes.
    # Use OS defaults in both cases. No change to production server code.
    if baseline:
        start = text.index('async fn isolated_file_server()')
        before, fixture = text[:start], text[start:]
        for side in ('send', 'recv'):
            line = f'socket.set_{side}_buffer_size(4096).unwrap();'
            assert line in fixture
            fixture = fixture.replace(line, '', 1)
        text = before + fixture
    else:
        text = text.replace('isolated_file_server_with(Some(4096)).await',
                            'isolated_file_server_with(None).await')
        assert 'isolated_file_server_with(None).await' in text
    tests.write_text(text + '\n' + PROBE.read_text(encoding='utf-8'), encoding='utf-8')
    return digest.hexdigest()


def run(baseline):
    with tempfile.TemporaryDirectory(prefix='ym-link-range-') as folder:
        root = Path(folder)
        sha = prepare(root, baseline)
        output = subprocess.check_output([
            'cargo', 'test', '--locked', '--release', '-p', 'ymlink-desktop', '--lib',
            'verified_range_report', '--', '--ignored', '--nocapture'],
            cwd=root, text=True, timeout=900, env=dict(os.environ, CARGO_TARGET_DIR=str(root / 'target')))
        rows = [json.loads(line.split('YML_BENCH ', 1)[1]) for line in output.splitlines() if 'YML_BENCH ' in line]
        if len(rows) != 3:
            raise ValueError('expected all three verified trials')
        medians = {key: statistics.median(r[key] for r in rows) for key in rows[0]}
        return dict(source_sha256=sha, trials=rows, median=medians)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--candidate-only', action='store_true')
    args = parser.parse_args()
    report = dict(os=platform.system(), arch=platform.machine(), baseline_revision=BASE,
                  probe_sha256=hashlib.sha256(PROBE.read_bytes()).hexdigest())
    failures = []
    for name in (['candidate'] if args.candidate_only else ['baseline', 'candidate']):
        try:
            report[name] = run(name == 'baseline')
        except (subprocess.SubprocessError, OSError, ValueError, AssertionError) as error:
            report[name] = dict(error=type(error).__name__)
            failures.append(name)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
    print(json.dumps({s: report[s].get('median', report[s]) for s in ('baseline', 'candidate') if s in report}))
    if failures:
        raise SystemExit("Failed benchmark: " + ", ".join(failures))


if __name__ == '__main__':
    main()
