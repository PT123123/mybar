# mybar —— WinRust topbar 的自用构建入口
# just --list 查看全部命令。
set windows-shell := ["powershell.exe", "-NoLogo", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command"]
root := justfile_directory()

# 列出所有命令
default:
    @just --list

# 编译 release，并同步到 bin\topbar.exe
build:
    @& "{{root}}/tools/build.ps1"

# 单元测试（topbar + winrust-common）
test:
    @Set-Location "{{root}}/upstream"; & cargo test -p topbar -p winrust-common; exit $LASTEXITCODE

# 构建并启动栏（会隐藏 Windows 任务栏）
run: build
    @& "{{root}}/tools/start-topbar.ps1"

# 停止栏并恢复 Windows 任务栏
stop:
    @& "{{root}}/tools/stop-topbar.ps1"

# patch 版本 +1，编译，部署到 C:\workshop\mybar-<version>
deploy:
    @& "{{root}}/tools/deploy-workshop.ps1" -Name mybar

# 不推进版本，用当前版本重新部署（目标目录已存在时会被覆盖）
deploy-current:
    @& "{{root}}/tools/deploy-workshop.ps1" -Name mybar -NoBump

# 只推进 patch 版本号（不改代码、不构建）
bump:
    @& "{{root}}/tools/deploy-workshop.ps1" -BumpOnly

# 复测 topbar 内存并把 Windows 任务栏恢复
measure:
    @& "{{root}}/tools/measure-topbar.ps1"

# 清理 Cargo 构建产物
clean:
    @Set-Location "{{root}}/upstream"; & cargo clean
