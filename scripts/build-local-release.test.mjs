import test from 'node:test';
import assert from 'node:assert/strict';
import {mkdtempSync, mkdirSync, readFileSync, rmSync, writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join, resolve} from 'node:path';
import {spawnSync} from 'node:child_process';

const root = resolve(import.meta.dirname, '..');
const buildScript = join(root, 'scripts/build-local-release.sh');

function runExistingRelease(replace) {
  const temp = mkdtempSync(join(tmpdir(), 'omnibot-release-guard-'));
  const bin = join(temp, 'bin');
  const output = join(temp, 'assets');
  const calls = join(temp, 'gh-calls');
  mkdirSync(bin);
  mkdirSync(output);
  writeFileSync(join(output, 'OpenOmniBot-v1.2.3-standard.apk'), 'fixture apk');
  writeFileSync(join(bin, 'gh'), `#!/usr/bin/env bash\nprintf '%s\\n' "$*" >> "$GH_CALLS"\nif [[ "$1 $2" == "release view" ]]; then exit 0; fi\nexit 0\n`, {mode: 0o755});
  const args = [buildScript, '--skip-build', '--publish-github', '--non-interactive', '--tag', 'v1.2.3', '--out-dir', output];
  if (replace) args.push('--replace-existing-release');
  const result = spawnSync('bash', args, {
    cwd: root,
    encoding: 'utf8',
    env: {
      ...process.env,
      PATH: `${bin}:${process.env.PATH}`,
      GITHUB_REPOSITORY: 'example/OmniBot',
      GH_TOKEN: 'test-only-placeholder',
      GH_CALLS: calls,
    },
  });
  const ghCalls = readFileSync(calls, 'utf8');
  rmSync(temp, {recursive: true, force: true});
  return {result, ghCalls};
}

test('local publisher refuses to clobber an existing release by default', () => {
  const {result, ghCalls} = runExistingRelease(false);
  assert.notEqual(result.status, 0);
  assert.match(result.stderr, /already exists; refusing to replace/);
  assert.doesNotMatch(ghCalls, /release upload/);
});

test('local publisher only uses --clobber after explicit replacement approval', () => {
  const {result, ghCalls} = runExistingRelease(true);
  assert.equal(result.status, 0, result.stderr);
  assert.match(ghCalls, /release upload .*--clobber/);
});
