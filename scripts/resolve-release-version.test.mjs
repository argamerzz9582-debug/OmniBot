import test from 'node:test';
import assert from 'node:assert/strict';
import {resolveReleaseVersion} from './resolve-release-version.mjs';

const base = {
  eventName: 'workflow_dispatch',
  ref: 'refs/heads/main',
  runId: '90001',
  runNumber: '8',
  defaultVersionName: '0.7.0.6',
  defaultVersionCode: '22',
  sourceSha: 'feed1234',
};

test('manual run without a tag derives a unique version tag and prerelease versionName', () => {
  const result = resolveReleaseVersion(base);
  assert.equal(result.releaseTag, 'v0.7.0.6-build.90001');
  assert.equal(result.versionName, '0.7.0.6-build.90001');
  assert.equal(result.versionCode, 30);
  assert.equal(result.sourceSha, 'feed1234');
  assert.equal(result.prerelease, true);
  assert.equal(result.apkName, 'OpenOmniBot-v0.7.0.6-build.90001-standard.apk');
});

test('manual semver tag maps exactly to versionName and stable track', () => {
  const result = resolveReleaseVersion({...base, inputTag: 'v1.2.3'});
  assert.equal(result.releaseTag, 'v1.2.3');
  assert.equal(result.versionName, '1.2.3');
  assert.equal(result.releaseTrack, 'stable');
  assert.equal(result.prerelease, false);
});

test('workflow run numbers yield monotonically increasing unique Android version codes', () => {
  const first = resolveReleaseVersion({...base, runNumber: '8'}).versionCode;
  const second = resolveReleaseVersion({...base, runNumber: '9'}).versionCode;
  assert.ok(second > first);
});

test('tag push is accepted only for a newly created tag', () => {
  const tagEvent = {...base, eventName: 'push', ref: 'refs/tags/v1.2.3', eventCreated: 'true'};
  assert.equal(resolveReleaseVersion(tagEvent).releaseTag, 'v1.2.3');
  assert.throws(() => resolveReleaseVersion({...tagEvent, eventCreated: 'false'}), /tag update/);
});

test('invalid tags and Android versionCode overflow are rejected', () => {
  assert.throws(() => resolveReleaseVersion({...base, inputTag: 'release-latest'}), /Release tag must be/);
  assert.throws(() => resolveReleaseVersion({...base, inputTag: `v1.2.3-${'x'.repeat(101)}`}), /versionName/);
  assert.throws(() => resolveReleaseVersion({...base, runNumber: '2100000000'}), /versionCode/);
});
