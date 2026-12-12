# -*- coding: utf-8 -*-
"""把 ecom_warehouse 上传到虚拟机（改完脚本后跑一次）"""
import os, sys, tarfile, io
import paramiko
import config

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)          # ecom_warehouse


def main():
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w:gz") as tar:
        tar.add(ROOT, arcname=os.path.basename(ROOT))
    data = buf.getvalue()
    print("打包 %.1f KB" % (len(data) / 1024))

    c = paramiko.SSHClient()
    c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
    c.connect(config.HOST, username=config.USER, password=config.PASSWORD,
              timeout=20, look_for_keys=False, allow_agent=False)
    sftp = c.open_sftp()
    remote_tar = "/root/ecom_warehouse.tgz"
    with sftp.open(remote_tar, "wb") as f:
        f.write(data)
    sftp.close()

    cmd = ("cd /root && rm -rf ecom_warehouse && tar -xzf ecom_warehouse.tgz && "
           "find ecom_warehouse -name '*.sh' -exec chmod +x {} \; && ls ecom_warehouse")
    stdin, stdout, stderr = c.exec_command(cmd)
    print(stdout.read().decode("utf-8", "replace"))
    err = stderr.read().decode("utf-8", "replace")
    if err.strip():
        print("stderr:", err)
    c.close()
    print("上传完成：%s" % config.REMOTE_PROJECT)


if __name__ == "__main__":
    main()
