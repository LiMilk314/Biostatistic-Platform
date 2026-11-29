import base64
import csv
import io
import json
import time
import zipfile
from pathlib import Path
import requests

api = "http://127.0.0.1:8000"
def post(route, data):
    r = requests.post(api+route,json=data,timeout=30)
    r.raise_for_status()
    return r.json()

d = post("/demo",{})
cfg = dict(dataset=d["id"],group="TRT01P",continuous=["AGE","BMIBL"],categorical=["SEX","ECOG"],
           filter="",filter_value="Y",digits=1,overall=True,statistics=["mean","median","range"],
           title="Table 1. Baseline Characteristics",group_order=[],category_orders={})
job = post("/baseline",cfg)["id"]
for _ in range(60):
    s = requests.get(f"{api}/jobs/{job}",timeout=10).json()
    if s["status"] in ("complete","failed"):
        break
    time.sleep(.5)
assert s["status"]=="complete",s
assert s["result"]["n"]==240
assert post("/baseline",cfg)["id"]==job
for fmt in ("docx","csv"):
    r = requests.get(f"{api}/download/{job}/{fmt}",timeout=30)
    assert r.status_code==200,(r.status_code,r.text[:500])
    if fmt=="docx":
        z = zipfile.ZipFile(io.BytesIO(r.content))
        xml = z.read("word/document.xml").decode()
        assert "tblHeader" in xml and "Baseline Characteristics" in xml
    else:
        rows = list(csv.reader(io.StringIO(r.content.decode("utf-8"))))
        assert rows[1][0]==s["result"]["rows"][0]["label"]
        assert len(rows)==len(s["result"]["rows"])+1
page = requests.get(f"{api}/data/{d['id']}?page=1").json()
assert len(page["rows"])==10
payload = base64.b64encode(b"USUBJID,ARM,AGE\n1,A,10\n2,B,20\n").decode()
uploaded = post("/upload",dict(filename="test.csv",content=payload))
assert uploaded["n"]==2
Path("runtime/last_test_job.txt").write_text(job)
print("PASS: API, independent R worker, cache, paginated preview, CSV upload, DOCX and CSV exports.")
print("Job:",job)
