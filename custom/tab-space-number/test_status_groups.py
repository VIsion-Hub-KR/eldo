"""Exercise session readback using synthetic, offline records."""

import json
import os
import struct
import tempfile
import unittest
from pathlib import Path

from status_groups import number_missing, observe

GROUP = bytes(range(16))


def record(kind, payload):
    return struct.pack("<HB", len(payload) + 1, kind) + payload


def title(s):
    text = s.encode("utf-16le")
    return record(27, bytes(4) + GROUP + struct.pack("<I", len(text) // 2) + text)


class Groups(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        folder = self.root / "profile/Default/Sessions"
        folder.mkdir(parents=True)
        self.session = folder / "Session_1"
        (self.root / "run.json").write_text(json.dumps({"chromePid": os.getpid()}))
        spaces = {
            "281": {"pages": {"p1": 42}},
            "9": {"profile": "other", "pages": {"p1": 42}},
            "8": {"doneAt": 1, "pages": {"p1": 42}},
        }
        (self.root / "spaces.json").write_text(json.dumps({"spaces": spaces}))
        self.header = (
            b"SNSS" + bytes(4) + record(25, struct.pack("<I4x16sB7x", 42, GROUP, 1))
        )

    def test_missing_and_wrong_id(self):
        for name in ["mcp", "#282 mcp", "#2810 mcp"]:
            with self.subTest(name=name):
                self.session.write_bytes(self.header + title(name))
                self.assertTrue(number_missing(self.root))

    def test_latest_name_and_active_profile_only(self):
        self.session.write_bytes(self.header + title("mcp") + title("#281 mcp"))
        self.assertEqual(observe(self.root), {"281": "numbered"})
        self.assertFalse(number_missing(self.root))

    def test_unavailable_or_done(self):
        for data in [
            title("Done"),
            title("mcp")[:-2],
            title("mcp") + record(16, struct.pack("<I", 42)),
        ]:
            self.session.write_bytes(self.header + data)
            self.assertEqual(observe(self.root), {"281": "unknown"})

    def test_unsupported_file(self):
        self.session.write_bytes(b"broken")
        with self.assertRaises(ValueError):
            observe(self.root)
        self.assertFalse(number_missing(self.root))
