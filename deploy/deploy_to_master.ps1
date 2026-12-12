# 把 ecom_warehouse 打包上传到虚拟机并解压（Windows 侧执行）
param(
    [string]$HostIp = "192.168.175.100",
    [string]$User = "root",
    [string]$Password = "123456",
    [string]$RemoteDir = "/root"
)
$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot          # ecom_warehouse
$tar = Join-Path $env:TEMP "ecom_warehouse.tgz"

Write-Host "打包 $root ..."
tar.exe -czf $tar -C (Split-Path -Parent $root) (Split-Path -Leaf $root)

Write-Host "上传 $tar -> ${HostIp}:${RemoteDir}/ ..."
$py = @"
import paramiko, sys
h,u,p,local,remote = sys.argv[1:6]
c = paramiko.SSHClient(); c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
c.connect(h, username=u, password=p, timeout=20, look_for_keys=False, allow_agent=False)
s = c.open_sftp(); s.put(local, remote); s.close(); c.close()
print("uploaded", remote)
"@
$pyFile = Join-Path $env:TEMP "up_tmp.py"
Set-Content -Path $pyFile -Value $py -Encoding UTF8
python $pyFile $HostIp $User $Password $tar "$RemoteDir/ecom_warehouse.tgz"

Write-Host "远端解压 ..."
$cmd = "cd $RemoteDir && rm -rf ecom_warehouse && tar -xzf ecom_warehouse.tgz && chmod +x ecom_warehouse/**/*.sh 2>/dev/null; find ecom_warehouse -name '*.sh' -exec chmod +x {} \; ; ls ecom_warehouse"
python -c "import paramiko,sys;c=paramiko.SSHClient();c.set_missing_host_key_policy(paramiko.AutoAddPolicy());c.connect('$HostIp',username='$User',password='$Password');i,o,e=c.exec_command('''$cmd''');print(o.read().decode());print(e.read().decode());c.close()"
