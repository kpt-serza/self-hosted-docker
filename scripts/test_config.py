from pathlib import Path
import yaml, re, xml.etree.ElementTree as ET
p=Path(__file__).resolve().parents[1]
c=yaml.safe_load((p/'docker-compose.yml').read_text())
s=c['services']
assert set(s)=={'reverse-proxy','webik','database','icecast','shoutcast','liquidsoap','history','gitea','gitea-runner','portainer'}
assert not s['database'].get('ports')
assert set(s['database']['networks'])=={'backend'} and c['networks']['backend']['internal']
for n in ('portainer','gitea-runner'): assert s[n]['profiles']
for n,v in s.items():
    assert ':latest' not in v.get('image','')
    for port in v.get('ports',[]): assert '127.0.0.1' in port
    for dep in v.get('depends_on',{}): assert dep in s
for f in [p/'.gitea/workflows/ci.yml',p/'.github/workflows/ci.yml',p/'ci/runner.yaml']: yaml.safe_load(f.read_text())
ET.fromstring((p/'radio/icecast/icecast.xml.template').read_text())
assert 'host="icecast", port=8000' in (p/'radio/script.liq.template').read_text()
assert 'relayurl=' not in (p/'shoutcast/sc_serv.conf.template').read_text()
print('Static config checks OK (not Compose engine validation).')
