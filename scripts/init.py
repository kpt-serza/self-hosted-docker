#!/usr/bin/env python3
"""Create missing local files only. Never overwrite secrets or runtime data."""
from pathlib import Path
import os, secrets, sys
ROOT = Path(__file__).resolve().parents[1]
os.chdir(ROOT)
os.umask(0o077)
runtime = Path('runtime')
runtime.mkdir(mode=0o700, exist_ok=True)
os.chmod(runtime, 0o700)
uid = os.getuid() or 10001
gid = os.getgid() or 10001

def new(path, data, mode=0o600):
    p = Path(path)
    if p.exists(): return False
    fd = os.open(p, os.O_CREAT | os.O_EXCL | os.O_WRONLY, mode)
    with os.fdopen(fd, 'w') as f: f.write(data)
    os.chmod(p, mode)
    return True

new('.env', Path('.env.example').read_text().replace('SERVICE_UID=10001',f'SERVICE_UID={uid}').replace('SERVICE_GID=10001',f'SERVICE_GID={gid}'))
for name in ('db_root','db_app','ice_source','ice_admin','ice_relay','sc_source','sc_admin'):
    new(runtime/name, secrets.token_hex(24) + '\n', 0o444)
new(runtime/'runner_token', '', 0o444)
values = {name.upper(): (runtime/name).read_text().strip() for name in ('ice_source','ice_admin','ice_relay','sc_source','sc_admin')}
for template, output in [('radio/icecast/icecast.xml.template','icecast.xml'),('radio/script.liq.template','script.liq'),('shoutcast/sc_serv.conf.template','sc_serv.conf')]:
    content=Path(template).read_text()
    for key,value in values.items(): content=content.replace('@'+key+'@',value)
    new(runtime/output,content,0o444)
for name in ('history','shoutcast/logs','shoutcast/control'):
    p=runtime/name; p.mkdir(parents=True, exist_ok=True)
    if not any(p.iterdir()):
        os.chmod(p,0o755)
        if os.getuid()==0: os.chown(p,uid,gid)
Path('music').mkdir(exist_ok=True,mode=0o755)
if new(runtime/'history/history.json','[]\n',0o644) and os.getuid()==0:
    os.chown(runtime/'history/history.json',uid,gid)
print('Lokální konfigurace připravena. Existující soubory nebyly přepsány.')
