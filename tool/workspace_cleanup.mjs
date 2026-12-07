/** Conservative Flutter housekeeping. Dry-run unless --apply is supplied.
 * Run from anywhere: node tool/workspace_cleanup.mjs [--apply]
 * Close builds/previews first. Never use this to purge private/history folders.
 */
import { createHash } from 'node:crypto';
import { createReadStream } from 'node:fs';
import { copyFile, lstat, mkdir, readdir, realpath, unlink, writeFile } from 'node:fs/promises';
import { execFile as execFileCallback } from 'node:child_process';
import { promisify } from 'node:util';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const execFile = promisify(execFileCallback);
const targets = [
  'build/app', 'build/audioplayers_android', 'build/shared_preferences_android',
  'build/jni', 'build/jni_flutter', 'build/flutter_assets', 'build/native_assets',
  'build/test_cache', 'build/unit_test_assets', 'build/web',
  '.dart_tool/flutter_build', '.dart_tool/hooks_runner',
  '.widget_preview/build', '.widget_preview/.dart_tool',
];
const protectedFile = /\.(?:apk|aab|apks|symbols|sym|jks|keystore|p12|pfx|pem|key|zip|bak|backup)$|(?:^|\/)(?:mapping[^/]*|[^/]*verification[^/]*|[^/]*signing[^/]*|[^/]*config\.php)$/i;

export async function sha256(file) {
  const hash = createHash('sha256');
  for await (const chunk of createReadStream(file)) hash.update(chunk);
  return hash.digest('hex');
}

/** Refuse directory links/junctions and resolved paths outside the workspace. */
async function checked(root, relative) {
  const absolute = path.resolve(root, relative);
  if (!absolute.startsWith(root + path.sep)) throw new Error('Path escapes workspace');
  let current = root;
  for (const part of path.relative(root, absolute).split(path.sep)) {
    current = path.join(current, part);
    const info = await lstat(current);
    if (info.isSymbolicLink()) throw new Error(`Link requires review: ${relative}`);
  }
  if (await realpath(absolute) !== absolute) throw new Error(`Redirected path: ${relative}`);
  return absolute;
}

async function exists(file) {
  try { await lstat(file); return true; }
  catch (error) { if (error.code === 'ENOENT') return false; throw error; }
}

/** Plan only explicit generated subtrees; unknown build children remain untouched. */
export async function planCleanup(workspace) {
  const root = await realpath(workspace);
  if (!await exists(path.join(root, 'pubspec.yaml')) || !await exists(path.join(root, 'lib'))) {
    throw new Error('Expected Flutter workspace');
  }
  const { stdout } = await execFile('git', ['ls-files', '-z'], { cwd: root, maxBuffer: 8 * 1024 * 1024 });
  const tracked = new Set(stdout.split('\0'));
  const files = [];
  async function walk(relative) {
    const absolute = await checked(root, relative);
    const info = await lstat(absolute);
    if (info.isDirectory()) {
      for (const name of await readdir(absolute)) await walk(`${relative}/${name}`);
    } else if (info.isFile()) {
      if (tracked.has(relative)) throw new Error(`Tracked file requires review: ${relative}`);
      files.push({ path: relative, bytes: info.size, modified: info.mtimeMs,
        preserve: protectedFile.test(relative) || relative.startsWith('build/app/outputs/') });
    } else throw new Error(`Unsupported file: ${relative}`);
  }
  for (const relative of targets) if (await exists(path.join(root, relative))) await walk(relative);
  // Only known compiler blobs at the root; no wildcard directory deletion.
  if (await exists(path.join(root, 'build'))) {
    await checked(root, 'build');
    for (const name of await readdir(path.join(root, 'build'))) {
      if (/^[a-f0-9]{32}\.cache\.dill\.track\.dill$/.test(name)) await walk(`build/${name}`);
    }
  }
  return { root, files };
}

/** Copy and verify every valuable output before deleting any planned file.
 * Originals stay intact if preservation fails. Archive is always workspace-local.
 * Deletion is per file; mixed directories and unknown siblings are never removed.
 */
export async function applyCleanup(plan) {
  const { root, files } = plan;
  const parent = path.join(root, '.tmp');
  if (!await exists(parent)) await mkdir(parent);
  await checked(root, '.tmp');
  const relative = `.tmp/workspace-cleanup-${Date.now()}`;
  const archive = path.join(root, relative);
  await mkdir(archive); // Never overwrite an earlier preservation set.
  const manifest = [];
  for (const file of files.filter(file => file.preserve)) {
    const source = await checked(root, file.path);
    const hash = await sha256(source);
    const destination = path.join(archive, hash);
    if (!await exists(destination)) await copyFile(source, destination);
    if (await sha256(destination) !== hash) throw new Error('Preservation checksum failed');
    manifest.push({ path: file.path, bytes: file.bytes, sha256: hash });
  }
  await writeFile(path.join(archive, 'manifest.json'), JSON.stringify(manifest, null, 2) + '\n');
  // Preflight all files again before the first deletion. Do not run alongside builds.
  for (const file of files) {
    const info = await lstat(await checked(root, file.path));
    if (info.size !== file.bytes || info.mtimeMs !== file.modified) throw new Error(`Changed during cleanup: ${file.path}`);
  }
  const deleted = [];
  try {
    for (const file of files) {
      await unlink(await checked(root, file.path));
      deleted.push({ path: file.path, bytes: file.bytes });
    }
  } finally {
    await writeFile(path.join(archive, 'deleted.json'), JSON.stringify(deleted) + '\n');
  }
  return { archive: relative, preserved: manifest.length, deleted: deleted.length,
    bytesRemoved: deleted.reduce((sum, file) => sum + file.bytes, 0) };
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  try {
    const args = process.argv.slice(2);
    if (args.some(arg => !['--apply', '--dry-run'].includes(arg)) || (args.includes('--apply') && args.includes('--dry-run'))) {
      throw new Error('Usage: node tool/workspace_cleanup.mjs [--dry-run | --apply]');
    }
    const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
    const plan = await planCleanup(root);
    console.log(JSON.stringify({ mode: args.includes('--apply') ? 'apply' : 'dry-run',
      files: plan.files.length, bytes: plan.files.reduce((sum, file) => sum + file.bytes, 0),
      preserve: plan.files.filter(file => file.preserve).length,
      retained: 'historical previews, reports, private storage, browser state, dependencies, source, config and package metadata' }));
    if (args.includes('--apply')) console.log(JSON.stringify(await applyCleanup(plan)));
  } catch (error) { console.error(error.message); process.exitCode = 1; }
}
