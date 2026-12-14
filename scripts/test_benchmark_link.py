import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

import benchmark_link


class BenchmarkTests(unittest.TestCase):
    def test_failed_baseline_preserves_the_candidate_report(self):
        with tempfile.TemporaryDirectory() as directory:
            output = Path(directory) / "report.json"
            failed = subprocess.CalledProcessError(101, "cargo")
            with patch("sys.argv", ["bench", "--output", str(output)]), \
                    patch.object(benchmark_link, "run", side_effect=[failed, {"median": {"bytes": 123}}]):
                with self.assertRaisesRegex(SystemExit, "baseline"):
                    benchmark_link.main()
            result = json.loads(output.read_text())
            self.assertEqual(result["baseline"]["error"], "CalledProcessError")
            self.assertEqual(result["candidate"]["median"]["bytes"], 123)
