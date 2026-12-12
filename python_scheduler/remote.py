# -*- coding: utf-8 -*-
"""SSH 封装：在虚拟机上执行命令，边跑边回显 + 落日志。"""
import time
import paramiko


class Remote:
    def __init__(self, host, port, user, password):
        self.host, self.port, self.user, self.password = host, port, user, password
        self.client = None

    def connect(self):
        if self.client:
            return self
        c = paramiko.SSHClient()
        c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
        c.connect(self.host, port=self.port, username=self.user, password=self.password,
                  timeout=20, look_for_keys=False, allow_agent=False)
        self.client = c
        return self

    def close(self):
        if self.client:
            try:
                self.client.close()
            finally:
                self.client = None

    def run(self, command, timeout=600, log_path=None, echo=True, prefix="    "):
        self.connect()
        tr = self.client.get_transport()
        tr.set_keepalive(30)
        chan = tr.open_session()
        chan.settimeout(timeout)
        chan.exec_command(command)

        out = []
        fh = open(log_path, "w", encoding="utf-8") if log_path else None
        deadline = time.time() + timeout
        try:
            while True:
                if chan.recv_ready():
                    chunk = chan.recv(65536).decode("utf-8", "replace")
                    out.append(chunk)
                    if fh:
                        fh.write(chunk); fh.flush()
                    if echo:
                        for line in chunk.splitlines():
                            print(prefix + line, flush=True)
                if chan.exit_status_ready() and not chan.recv_ready():
                    break
                if time.time() > deadline:
                    chan.close()
                    raise TimeoutError("步骤超时（%ss）" % timeout)
                time.sleep(0.2)
            code = chan.recv_exit_status()
            while chan.recv_ready():
                chunk = chan.recv(65536).decode("utf-8", "replace")
                out.append(chunk)
                if fh:
                    fh.write(chunk)
                if echo:
                    for line in chunk.splitlines():
                        print(prefix + line, flush=True)
            chan.close()
            return code, "".join(out)
        finally:
            if fh:
                fh.close()
