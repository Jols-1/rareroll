import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, mkdir, writeFile, readFile, rm, symlink, unlink } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { execFile as callbackExecFile } from 'node:child_process';
import { promisify } from 'node:util';
import { planCleanup, applyCleanup, sha256 } from './workspace_cleanup.mjs';

const execFile = promisify(callbackExecFile);
async function fixture(t) {
  const temp = path.resolve(os.tmpdir());
  const root = await mkdtemp(path.join(temp, 'rareroll-cleanup-'));
  t.after(async () => {
    assert.ok(path.resolve(root).startsWith(temp + path.sep));
    assert.ok(path.basename(root).startsWith('rareroll-cleanup-'));
    await rm(root, { recursive: true, force: true });
  });
  await mkdir(path.join(root, 'lib'));
  await writeFile(path.join(root, 'pubspec.yaml'), 'name: fixture');
  await execFile('git', ['init', '-q'], { cwd: root });
  return root;
}
async function put(root, file, data = 'generated') {
  await mkdir(path.dirname(path.join(root, file)), { recursive: true });
  await writeFile(path.join(root, file), data);
}

test('dry-run preserves all files; apply protects outputs and unknown siblings', async t => {
  const root = await fixture(t);
  await put(root, 'build/app/outputs/app-release.apk', 'valuable');
  await put(root, 'build/app/cache.bin');
  await put(root, 'build/phase7-before/unique.png', 'evidence');
  await put(root, '.tmp/backup.zip', 'private');
  const plan = await planCleanup(root);
  assert.equal(plan.files.length, 2);
  assert.equal(await readFile(path.join(root, 'build/app/cache.bin'), 'utf8'), 'generated');
  const hash = await sha256(path.join(root, 'build/app/outputs/app-release.apk'));
  const result = await applyCleanup(plan);
  const manifest = JSON.parse(await readFile(path.join(root, result.archive, 'manifest.json')));
  assert.equal(manifest[0].sha256, hash);
  assert.equal(await readFile(path.join(root, result.archive, hash), 'utf8'), 'valuable');
  assert.equal(await readFile(path.join(root, 'build/phase7-before/unique.png'), 'utf8'), 'evidence');
  assert.equal(await readFile(path.join(root, '.tmp/backup.zip'), 'utf8'), 'private');
  assert.equal((await planCleanup(root)).files.length, 0);
});

test('tracked generated files abort without deletion', async t => {
  const root = await fixture(t);
  await put(root, 'build/app/user.txt');
  await execFile('git', ['add', 'build/app/user.txt'], { cwd: root });
  await assert.rejects(planCleanup(root), /Tracked file/);
});

test('changed files abort before any deletion', async t => {
  const root = await fixture(t);
  await put(root, 'build/app/cache.bin');
  const plan = await planCleanup(root);
  await put(root, 'build/app/cache.bin', 'changed content');
  await assert.rejects(applyCleanup(plan), /Changed during cleanup/);
  assert.equal(await readFile(path.join(root, 'build/app/cache.bin'), 'utf8'), 'changed content');
});

test('directory junctions abort before scanning external files', async t => {
  const root = await fixture(t);
  await mkdir(path.join(root, 'build'));
  await mkdir(path.join(root, 'elsewhere'));
  await writeFile(path.join(root, 'elsewhere/keep.txt'), 'keep');
  await symlink(path.join(root, 'elsewhere'), path.join(root, 'build/app'), 'junction');
  await assert.rejects(planCleanup(root), /Link|Redirected/);
  await unlink(path.join(root, 'build/app'));
});
