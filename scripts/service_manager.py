"""Own local child processes; never kill an unrelated port owner."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import secrets
import socket
import subprocess
import sys
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import requests

ROOT = Path(__file__).resolve().parents[1]
RUNTIME = ROOT / "runtime"
TEMP_DIR = RUNTIME / "temp"
PROJECT = hashlib.sha256(str(ROOT).encode()).hexdigest()
URL = "http://127.0.0.1:8051"
NO_WINDOW = subprocess.CREATE_NO_WINDOW if os.name == "nt" else 0


class Manager:
    def __init__(self):
        self.token = secrets.token_urlsafe(32)
        self.children = []
        self.lock = threading.Lock()
        self.state = "starting"
        self.error = ""
        self.generation = ""
        self.rscript = os.environ.get("RSCRIPT_PATH")
        if not self.rscript:
            self.rscript = shutil.which("Rscript")
        if not self.rscript:
            roots = [Path(os.environ.get("ProgramFiles", "C:/Program Files")) / "R",
                     Path(os.environ.get("LOCALAPPDATA", "")) / "Programs" / "R"]
            paths = [p for root in roots if root.is_dir() for p in root.glob("**/Rscript.exe")]
            if paths:
                self.rscript = str(sorted(paths, reverse=True)[0])
        if not self.rscript or not Path(self.rscript).is_file():
            raise RuntimeError("Rscript.exe not found. Install R or set RSCRIPT_PATH to its full path.")

    def preflight(self):
        TEMP_DIR.mkdir(parents=True, exist_ok=True)
        try:
            for path in [ROOT/"app.py",ROOT/"variable_labels.py",ROOT/"variable_picker.py",ROOT/"survival_ui.py",ROOT/"ae_ui.py",ROOT/"dose_ui.py"]:
                compile(path.read_text(encoding="utf-8-sig"),str(path),"exec")
        except SyntaxError as e:
            raise ValueError(f"Python 语法错误：{Path(e.filename).name} 第 {e.lineno} 行：{e.msg}。请保存修正后重试。")
        env = dict(os.environ,LC_ALL="English_United States.utf8",
                   TEMP=str(TEMP_DIR),TMP=str(TEMP_DIR),TMPDIR=str(TEMP_DIR))
        check = subprocess.run([self.rscript,"--vanilla","-e",
            "for(f in list.files('backend',pattern='[.]R$',full.names=TRUE)) parse(f,encoding='UTF-8')"],
            cwd=ROOT,env=env,capture_output=True,creationflags=NO_WINDOW,timeout=15)
        if check.returncode:
            raise ValueError("R 文件语法检查失败，请修复后重试："+check.stderr.decode("utf-8",errors="replace")[:600])
        packages = ("plumber", "jsonlite", "processx", "digest", "haven", "flextable", "officer", "survival")
        package_list = ",".join(f"'{package}'" for package in packages)
        package_check = subprocess.run(
            [self.rscript, "--vanilla", "-e",
             f".libPaths(c(normalizePath('.r-library'),.libPaths())); p<-c({package_list}); cat(p[!vapply(p,requireNamespace,logical(1),quietly=TRUE)],sep=',')"],
            cwd=ROOT,env=env,capture_output=True,creationflags=NO_WINDOW,timeout=30)
        if package_check.returncode:
            raise RuntimeError("无法检查 R 依赖："+package_check.stderr.decode("utf-8",errors="replace")[:400])
        missing = package_check.stdout.decode("utf-8",errors="replace").strip()
        if missing:
            raise RuntimeError(f"缺少 R 依赖：{missing}。请运行 install.ps1 后重新启动。")

    def stop(self):
        for process, logfiles in reversed(self.children):
            if process.poll() is None:
                subprocess.run(["taskkill","/PID",str(process.pid),"/T","/F"],
                               capture_output=True,creationflags=NO_WINDOW)
                process.wait(timeout=15)
            for f in logfiles:
                f.close()
        self.children = []
        # Windows can release child sockets slightly after taskkill returns.
        for _ in range(40):
            occupied = False
            for port in (8000,8050):
                with socket.socket() as s:
                    s.settimeout(.15)
                    occupied |= s.connect_ex(("127.0.0.1",port))==0
            if not occupied:
                break
            time.sleep(.1)

    def start(self,generation):
        TEMP_DIR.mkdir(parents=True, exist_ok=True)
        for port in (8000,8050):
            with socket.socket() as s:
                s.settimeout(.15)
                if s.connect_ex(("127.0.0.1",port))==0:
                    raise RuntimeError(f"端口 {port} 被未受管理的服务占用，请先停止旧服务。")
        env = dict(os.environ,LC_ALL="English_United States.utf8",
                   SERVICE_MANAGER_TOKEN=self.token,SERVICE_GENERATION=generation,
                   TEMP=str(TEMP_DIR),TMP=str(TEMP_DIR),TMPDIR=str(TEMP_DIR))
        for name,cmd in [
            ("api",[self.rscript,"--vanilla",str(ROOT/"backend/api.R")]),
            ("dash",[sys.executable,str(ROOT/"app.py")])]:
            logs = [open(RUNTIME/f"{name}.{suffix}.log","ab") for suffix in ("out","err")]
            process = subprocess.Popen(cmd,cwd=ROOT,env=env,stdout=logs[0],stderr=logs[1],creationflags=NO_WINDOW)
            self.children.append((process,logs))
        for _ in range(60):
            if any(p.poll() is not None for p,_ in self.children):
                raise RuntimeError("服务启动失败，请检查 runtime/api.err.log 或 runtime/dash.err.log。")
            try:
                r = requests.get("http://127.0.0.1:8050/local/ready",timeout=2).json()
                if r.get("ready") and r.get("generation")==generation:
                    self.state="ready"
                    self.generation=generation
                    return
            except (requests.RequestException,ValueError):
                pass
            time.sleep(.5)
        raise RuntimeError("服务启动超时，请检查 runtime 中的日志。")

    def restart(self):
        if not self.lock.acquire(blocking=False):
            raise ValueError("正在重启，请稍候。")
        try:
            self.preflight()
            if self.state=="ready":
                try:
                    r = requests.post("http://127.0.0.1:8000/prepare-restart",json={},
                                      headers={"X-Service-Token":self.token},timeout=3)
                    if not r.ok:
                        raise ValueError(r.json().get("error","请等待当前分析完成后再重启。"))
                except requests.RequestException:
                    pass
            generation = secrets.token_hex(16)
            self.state="restarting"
            self.error=""
            threading.Thread(target=self.replace,args=(generation,),daemon=True).start()
            return generation
        except Exception:
            self.lock.release()
            raise

    def replace(self,generation):
        try:
            time.sleep(.7)
            self.stop()
            self.start(generation)
        except Exception as e:
            self.state="failed"
            self.error=str(e)
            print(self.error,flush=True)
        finally:
            self.lock.release()


def main():
    RUNTIME.mkdir(exist_ok=True)
    session = RUNTIME/"service-manager.json"
    try:
        state = requests.get(URL+"/health",timeout=2).json()
    except (requests.RequestException,ValueError):
        state = None
    if state:
        if state.get("project")!=PROJECT:
            raise RuntimeError("Port 8051 belongs to another service.")
        token = json.loads(session.read_text())["token"]
        r = requests.post(URL+"/restart",headers={"X-Service-Token":token},timeout=25)
        body = r.json()
        if not r.ok:
            raise RuntimeError(body.get("error","Restart failed"))
        print("Restart requested. Open http://127.0.0.1:8050",flush=True)
        return
    manager = Manager()
    class Handler(BaseHTTPRequestHandler):
        def respond(self,code,data):
            raw = json.dumps(data,ensure_ascii=False).encode()
            self.send_response(code)
            self.send_header("Content-Type","application/json; charset=utf-8")
            self.send_header("Content-Length",str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)
        def do_GET(self):
            self.respond(200,dict(project=PROJECT,status=manager.state,error=manager.error))
        def do_POST(self):
            if self.path!="/restart" or not secrets.compare_digest(self.headers.get("X-Service-Token",""),manager.token):
                self.respond(403,dict(error="Unauthorized"))
                return
            try:
                self.respond(202,dict(generation=manager.restart()))
            except Exception as e:
                self.respond(409,dict(error=str(e)))
        def log_message(self,*args):
            pass
    server = ThreadingHTTPServer(("127.0.0.1",8051),Handler)
    session.write_text(json.dumps(dict(token=manager.token,pid=os.getpid())))
    try:
        manager.preflight()
        manager.start(secrets.token_hex(16))
        print("Ready: http://127.0.0.1:8050 | Ctrl+C to stop",flush=True)
        server.serve_forever()
    finally:
        server.server_close()
        manager.stop()
        session.unlink(missing_ok=True)


if __name__=="__main__":
    try:
        main()
    except KeyboardInterrupt:
        pass
    except Exception as e:
        print(str(e),file=sys.stderr,flush=True)
        sys.exit(1)
