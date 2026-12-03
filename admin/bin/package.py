"""Reproduce the InfinityFree deployment tree without copying runtime secrets/data."""
import argparse, hashlib, json, re, zipfile
from pathlib import Path

source = Path(__file__).resolve().parents[1]
workspace = source.parent
parser = argparse.ArgumentParser()
parser.add_argument('--output', default=str(workspace / 'admin-infinityfree' / 'htdocs'))
parser.add_argument('--check', action='store_true')
parser.add_argument('--https-host', help='Force HTTPS to this approved shared-host name.')
parser.add_argument('--archive', help='Write only the allowlisted code to a new ZIP inside .tmp/.')
args = parser.parse_args()
if args.https_host and not re.fullmatch(r'[a-z0-9](?:[a-z0-9.-]*[a-z0-9])?', args.https_host):
    raise SystemExit('Use a plain lowercase HTTPS host name.')
target = Path(args.output).resolve()
if not target.is_relative_to(workspace) or target in (workspace, source) or target.is_relative_to(source):
    raise SystemExit('Output must be a dedicated directory inside the workspace, outside admin/.')
files = {}
for folder in ('public', 'src'):
    for path in sorted((source / folder).rglob('*')):
        if not path.is_file() or path.is_symlink():
            continue
        name = path.relative_to(source / 'public').as_posix() if folder == 'public' else path.relative_to(source).as_posix()
        data = path.read_bytes()
        if folder == 'public' and path.suffix == '.php':
            data = data.decode('utf-8').replace('dirname(__DIR__)', 'dirname(__DIR__)' if path.relative_to(source / 'public').parts[0] == 'admin' else '__DIR__').encode('utf-8')
        files[name] = data
files['storage/.htaccess'] = b'Require all denied\n'
files['private/.htaccess'] = b'Require all denied\n'
files['config.example.php'] = (source / 'config.example.php').read_bytes()
if args.https_host:
    files['.htaccess'] = (
        'RewriteEngine On\nRewriteCond %{HTTPS} !=on\n'
        f'RewriteRule ^ https://{args.https_host}%{{REQUEST_URI}} [R=301,L,NE]\n'
    ).encode() + files['.htaccess']
manifest = {name: hashlib.sha256(data).hexdigest() for name, data in sorted(files.items())}
files['.package-manifest.json'] = (json.dumps(manifest, indent=2) + '\n').encode()
unexpected = [str(p.relative_to(target)) for p in target.rglob('*')
    if p.is_file() and p.relative_to(target).as_posix() not in files
    and p.relative_to(target).as_posix() != 'config.local.php'
    and p.relative_to(target).as_posix() != 'private/config.php'
    and not p.relative_to(target).as_posix().startswith('storage/')]
if unexpected:
    raise SystemExit('Unmanaged deployment files require review: ' + ', '.join(unexpected))
if args.check:
    differences = [name for name,data in files.items() if not (target/name).is_file() or (target/name).read_bytes()!=data]
    if differences:
        raise SystemExit('Deployment copy differs: ' + ', '.join(differences))
    print(f'Package verified: {len(manifest)} files; no runtime data included.')
else:
    # No recursive removal. Existing runtime configuration/uploads are preserved.
    for name,data in files.items():
        dest = target / name
        if dest.is_symlink() or not dest.resolve().is_relative_to(target):
            raise SystemExit('Unsafe output path: ' + name)
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(data)
    print(f'Packaged {len(manifest)} files; private runtime files preserved and excluded.')
if args.archive:
    archive = (workspace / args.archive).resolve()
    if not archive.is_relative_to(workspace / '.tmp') or archive.exists():
        raise SystemExit('Archive must be a new ZIP inside .tmp/.')
    archive.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(archive, 'x', zipfile.ZIP_DEFLATED) as bundle:
        for name, data in sorted(files.items()):
            info = zipfile.ZipInfo(name, date_time=(2026, 1, 1, 0, 0, 0))
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o644 << 16
            bundle.writestr(info, data)
    with zipfile.ZipFile(archive) as bundle:
        if bundle.testzip() is not None or set(bundle.namelist()) != set(files):
            raise SystemExit('Archive integrity failed.')
        if any(bundle.read(name) != data for name, data in files.items()):
            raise SystemExit('Archive bytes differ from the reviewed package.')
    print(f'Verified release ZIP: {archive.relative_to(workspace)}; SHA-256 {hashlib.sha256(archive.read_bytes()).hexdigest()}')
