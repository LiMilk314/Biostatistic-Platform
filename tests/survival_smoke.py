"""Live API/worker/export regression; start services first."""
import time
import requests
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import app  # Includes the Windows MIME registry workaround before Dash import.
import survival_ui

API = 'http://127.0.0.1:8000'
def post(path, body):
    r = requests.post(API + path, json=body, timeout=30)
    r.raise_for_status()
    return r.json()

d = post('/survival-demo', {})
cfg = dict(dataset=d['tte']['id'], adsl=d['adsl']['id'], endpoint='PARAMCD',
           endpoints=['OS', 'PFS'], time='AVAL', censor='CNSR', group='TRT01P',
           reference='Control', comparison='Treatment', event_value='0', censor_values=['1'],
           source_unit='DAYS', display_unit='MONTHS', continuous=['ADSL:AGE'], categorical=['ADSL:SEX'],
           population_var='', record_var='')
job = post('/survival', cfg)['id']
for _ in range(90):
    s = requests.get(f'{API}/jobs/{job}', timeout=15).json()
    if s['status'] in ('complete', 'failed'):
        break
    time.sleep(.5)
assert s['status'] == 'complete', s
assert survival_ui.render(s['result'])  # Exercise API JSON nulls and chart construction.
for ep in s['result']['endpoints']:
    assert ep['n'] == 240
    assert len(ep['models']) == 1
    assert ep['models'][0]['status'] == 'ok'
assert post('/survival', cfg)['id'] == job
for fmt in ('pdf', 'csv', 'json'):
    for base in (f'{API}/survival-download', 'http://127.0.0.1:8050/survival-export'):
        r = requests.get(f'{base}/{job}/{fmt}', timeout=30)
        assert r.status_code == 200, (fmt, r.text[:200])
        assert len(r.content) > 100
        if fmt == 'pdf':
            assert r.content.startswith(b'%PDF')
bad = requests.post(API + '/survival', json={**cfg, 'comparison': cfg['reference']}, timeout=30)
assert bad.status_code == 400, bad.text
assert 'sv-reference' in bad.text
print('PASS: generated OS/PFS demo, adjusted Cox, independent worker, cache, API/UI exports, mapped validation.')
