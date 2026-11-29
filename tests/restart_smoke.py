"""Requires a running managed local instance; restarts its two services."""
import time
import requests

base = "http://127.0.0.1:8050"
before = requests.get(base+"/local/ready",timeout=5).json()
assert before["ready"]
assert requests.post(base+"/local/restart",timeout=5).status_code==403
assert requests.post("http://127.0.0.1:8051/restart",timeout=5).status_code==403
r = requests.post(base+"/local/restart",headers={"X-Baseline-Restart":"1"},timeout=25)
assert r.status_code==202,r.text
generation = r.json()["generation"]
assert generation!=before["generation"]
for _ in range(60):
    try:
        after = requests.get(base+"/local/ready",timeout=2).json()
        if after["ready"] and after["generation"]==generation:
            print("PASS: both services recovered with a new generation; unauthorized requests rejected.")
            break
    except (requests.RequestException,ValueError):
        pass
    time.sleep(.5)
else:
    raise AssertionError(requests.get("http://127.0.0.1:8051/health").text)
