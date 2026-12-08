"""Test behaviour of the syntax checker, including non-execution guarantees."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

CHECKER = Path(__file__).resolve().parents[1] / "tools" / "check_python.py"


class SyntaxCheckTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)

    def check(self, content):
        path = self.root / "spaces ' ; $() [x] ü.py"
        path.write_bytes(content)
        result = subprocess.run(
            [sys.executable, "-I", "-S", str(CHECKER), str(path)],
            capture_output=True, text=True, check=False,
        )
        return path, result

    def test_no_execution_or_bytecode(self):
        marker = self.root / "must-not-exist"
        _, result = self.check(
            ("from pathlib import Path\nPath(" + repr(str(marker))
             + ").touch()\nraise RuntimeError('do not execute')\n").encode()
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stdout, "")
        self.assertFalse(marker.exists())
        self.assertFalse((self.root / "__pycache__").exists())

    def test_syntax_location(self):
        path, result = self.check(b"value = 1\nif True\n    pass\n")
        self.assertEqual(result.returncode, 1)
        error = json.loads(result.stdout)
        self.assertEqual(error["filename"], str(path))
        self.assertEqual(error["lnum"], 2)
        self.assertGreater(error["col"], 0)
        self.assertTrue(error["message"])

    def test_encoding_cookie_crlf_and_unicode(self):
        _, result = self.check('# coding: latin-1\r\nword = "café"\r\n'.encode("latin-1"))
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        _, result = self.check('\ufeffword = "日本語"\n'.encode("utf-8"))
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def test_bad_indentation(self):
        _, result = self.check(b"if True:\npass\n")
        self.assertEqual(result.returncode, 1)
        self.assertEqual(json.loads(result.stdout)["lnum"], 2)

    def test_bad_encoding(self):
        _, result = self.check(b"# coding: not-a-real-encoding\n")
        self.assertNotEqual(result.returncode, 0)
        self.assertTrue(json.loads(result.stdout)["message"])

    def test_missing_file(self):
        result = subprocess.run(
            [sys.executable, "-I", "-S", str(CHECKER), str(self.root / "missing.py")],
            capture_output=True, text=True, check=False,
        )
        self.assertEqual(result.returncode, 2)
        self.assertTrue(json.loads(result.stdout)["message"])


if __name__ == "__main__":
    unittest.main()
