import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
WORKFLOW = ROOT / '.github/workflows/release.yml'


class ReleasePrereleaseTests(unittest.TestCase):
    def run_release_step(self, prerelease):
        workflow = WORKFLOW.read_text(encoding='utf-8')
        section = workflow.split('      - name: Publish GitHub release\n', 1)[1]
        body = section.split('        run: |\n', 1)[1].split('      - name:', 1)[0]
        script = '\n'.join(line[10:] for line in body.splitlines() if line.startswith('          '))
        prefix = '''git() { return 0; }
gh() {
  if [ "$1" = release ] && [ "$2" = view ]; then return 1; fi
  if [ "$1" = release ] && [ "$2" = create ]; then printf '%s\\n' "$@"; return 0; fi
  return 1
}
'''
        bash = shutil.which('bash') if os.name != 'nt' else r'C:\Program Files\Git\bin\bash.exe'
        env = dict(os.environ, TAG='v0.1.0', VERSION='0.1.0', GITHUB_SHA='a' * 40,
                   PRERELEASE='true' if prerelease else 'false')
        with tempfile.TemporaryDirectory() as directory:
            return subprocess.run([bash, '-s'], input=prefix + script, text=True,
                                  capture_output=True, cwd=directory, env=env)

    def test_prerelease_flag_reaches_github_release_command(self):
        result = self.run_release_step(True)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('--prerelease', result.stdout.splitlines())

    def test_stable_release_does_not_get_prerelease_flag(self):
        result = self.run_release_step(False)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertNotIn('--prerelease', result.stdout.splitlines())


if __name__ == '__main__':
    unittest.main()
