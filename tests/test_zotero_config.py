"""Config handling of the zotero-import script: no personal defaults, and the
.bib path and CrossRef contact email come from the research-vault config."""
import importlib.util
import json
import os
import pathlib
import subprocess
import sys
import tempfile
import unittest

SCRIPT = pathlib.Path(__file__).resolve().parent.parent / "skills" / "zotero-import" / "scripts" / "import_reference.py"


def load_module():
    spec = importlib.util.spec_from_file_location("import_reference", SCRIPT)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


class ZoteroConfigTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.old = os.environ.get("XDG_CONFIG_HOME")
        os.environ["XDG_CONFIG_HOME"] = self.tmp.name
        self.mod = load_module()

    def tearDown(self):
        if self.old is None:
            os.environ.pop("XDG_CONFIG_HOME", None)
        else:
            os.environ["XDG_CONFIG_HOME"] = self.old
        self.tmp.cleanup()

    def write_config(self, text):
        d = pathlib.Path(self.tmp.name, "research-vault")
        d.mkdir(parents=True, exist_ok=True)
        (d / "config.json").write_text(text)

    def test_config_path_uses_xdg(self):
        self.assertEqual(self.mod.config_path(), os.path.join(self.tmp.name, "research-vault", "config.json"))

    def test_user_agent_with_email(self):
        self.assertEqual(self.mod.user_agent("ada@example.org"), "research-vault-zotero-import/0.1.0 (+mailto:ada@example.org)")

    def test_user_agent_without_email(self):
        self.assertEqual(self.mod.user_agent(None), "research-vault-zotero-import/0.1.0")

    def test_default_bib_from_config(self):
        self.write_config(json.dumps({"vault_path": "/v", "bib_path": "/v/refs.bib"}))
        self.assertEqual(self.mod.default_bib(), "/v/refs.bib")

    def test_default_bib_none_without_config(self):
        self.assertIsNone(self.mod.default_bib())

    def test_load_config_broken_file_returns_empty(self):
        self.write_config('{"vault_path": ')
        self.assertEqual(self.mod.load_config(), {})

    def test_append_bib_without_path_exits_2(self):
        env = dict(os.environ, XDG_CONFIG_HOME=self.tmp.name)
        r = subprocess.run([sys.executable, "-I", str(SCRIPT), "--doi", "10.1/x", "--append-bib", "--dry-run"],
                           env=env, capture_output=True, text=True, timeout=60)
        self.assertEqual(r.returncode, 2, r.stdout + r.stderr)

    def test_no_personal_strings(self):
        text = SCRIPT.read_text()
        for s in ("mijangos", "/Users/", "gmail"):
            self.assertNotIn(s, text)


if __name__ == "__main__":
    unittest.main()
