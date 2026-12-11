#!/usr/bin/env node
import {appendFileSync, readFileSync} from 'node:fs';
import {fileURLToPath} from 'node:url';
import {dirname, resolve} from 'node:path';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const TAG_PATTERN = /^v\d+\.\d+\.\d+(?:\.\d+)?(?:-[0-9A-Za-z.-]+)?$/;

export function resolveReleaseVersion({
  eventName,
  ref,
  inputTag = '',
  eventCreated = 'false',
  runId,
  runNumber,
  sourceSha = '',
  defaultVersionName,
  defaultVersionCode,
}) {
  const numericRunId = Number(runId);
  const numericRunNumber = Number(runNumber);
  const baseCode = Number(defaultVersionCode);
  if (![numericRunId, numericRunNumber, baseCode].every(Number.isSafeInteger) ||
      numericRunId < 1 || numericRunNumber < 1 || baseCode < 1) {
    throw new Error('Release run ID, run number, and base versionCode must be positive integers.');
  }

  let releaseTag;
  if (eventName === 'push' && ref.startsWith('refs/tags/')) {
    if (eventCreated !== 'true') {
      throw new Error('Refusing to release a tag update; publish only newly created tags.');
    }
    releaseTag = ref.slice('refs/tags/'.length);
  } else if (inputTag.trim()) {
    releaseTag = inputTag.trim().replace(/^refs\/tags\//, '');
  } else {
    if (!/^\d+\.\d+\.\d+(?:\.\d+)?$/.test(defaultVersionName)) {
      throw new Error(`Cannot generate a release tag from default versionName: ${defaultVersionName}`);
    }
    releaseTag = `v${defaultVersionName}-build.${numericRunId}`;
  }

  if (!TAG_PATTERN.test(releaseTag)) {
    throw new Error(`Release tag must be vMAJOR.MINOR.PATCH[.BUILD][-PRERELEASE]: ${releaseTag}`);
  }
  const versionName = releaseTag.slice(1);
  if (versionName.length > 100) throw new Error('Release versionName must be at most 100 characters.');
  const versionCode = baseCode + numericRunNumber;
  if (!Number.isSafeInteger(versionCode) || versionCode > 2_100_000_000) {
    throw new Error('Calculated Android versionCode exceeds the platform limit.');
  }
  const safeRefName = releaseTag.replace(/[^A-Za-z0-9._-]/g, '-');

  let releaseTrack = 'custom';
  let prerelease = true;
  if (/^\d+\.\d+\.\d+$/.test(versionName)) {
    releaseTrack = 'stable';
    prerelease = false;
  } else if (/^\d+\.\d+\.\d+\.\d+$/.test(versionName)) {
    releaseTrack = 'beta';
  }

  return {
    releaseTag,
    versionName,
    versionCode,
    safeRefName,
    apkName: `OpenOmniBot-${safeRefName}-standard.apk`,
    sourceSha,
    releaseTrack,
    prerelease,
  };
}

function readDefault(name, source) {
  const match = source.match(new RegExp(`^val ${name} = (?:"([^"\\n]+)"|(\\d+))$`, 'm'));
  if (!match) throw new Error(`Could not read ${name} from app/build.gradle.kts.`);
  return match[1] ?? match[2];
}

function main() {
  const gradle = readFileSync(resolve(ROOT, 'app/build.gradle.kts'), 'utf8');
  const values = resolveReleaseVersion({
    eventName: process.env.GITHUB_EVENT_NAME ?? '',
    ref: process.env.GITHUB_REF ?? '',
    inputTag: process.env.DISPATCH_TAG_NAME ?? '',
    eventCreated: process.env.EVENT_CREATED ?? 'false',
    runId: process.env.GITHUB_RUN_ID ?? '',
    runNumber: process.env.GITHUB_RUN_NUMBER ?? '',
    sourceSha: process.env.GITHUB_SHA ?? '',
    defaultVersionName: readDefault('defaultVersionName', gradle),
    defaultVersionCode: readDefault('defaultVersionCode', gradle),
  });
  if (!process.env.GITHUB_OUTPUT) throw new Error('GITHUB_OUTPUT is required.');
  for (const [key, value] of Object.entries(values)) {
    appendFileSync(process.env.GITHUB_OUTPUT, `${key.replace(/[A-Z]/g, (letter) => `_${letter.toLowerCase()}`)}=${value}\n`);
  }
  console.log(`Resolved release ${values.releaseTag} (versionCode ${values.versionCode}).`);
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    main();
  } catch (error) {
    console.error(error instanceof Error ? error.message : String(error));
    process.exitCode = 1;
  }
}
