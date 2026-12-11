---
title: 从头开始配置一台 Ubuntu 22.04 LTS 设备
published: 2024-02-28
updated: 2026-12-11
description: 本文记录了一台新安装的 Ubuntu 22.04 LTS 设备（无论是物理机、本地虚拟机还是云服务器）从零开始的常用初始化与个性化配置步骤，大部分内容在高版本时仍然适用。
image: ""
tags:
  - Ubuntu
  - SSH
  - Linux
category: Technique
draft: false
comment: true
slug: ubuntu-2204-setup
---

本文记录了一台新安装的 Ubuntu 22.04 LTS 设备（无论是物理机、本地虚拟机还是云服务器）从零开始的常用初始化与个性化配置步骤。若你在本地控制台直接操作，可以跳过远程连接章节，直接从系统配置开始；若使用的是云服务器，文中也保留了针对云服务商常见预设环境的处理说明。

> [!NOTE] 版本适用性说明
> 本文基于发布时最新的长期支持版本 **Ubuntu 22.04 LTS** 撰写。文中绝大部分通用配置在更新的 Ubuntu 版本中依然有效，但无法保证完全兼容；已知的版本差异均已在对应小节中单独注明，如用于更高版本系统，必要时请结合最新官方文档加以核对。

## 连接到设备

如果是在本地物理机或虚拟机控制台上直接操作，直接打开终端即可。如果是远程主机或云服务器，先获取设备或云服务器提供商给出的用户名（通常是 `root`）以及 IP 地址（形如 `xxx.xxx.xxx.xxx`），然后使用 SSH 连接到设备。

> [!TIP] 通过终端发起 SSH 连接
> 如果你使用终端命令发起 SSH 连接，请在自己的客户端设备上执行以下命令（如有需要，将 `root` 替换为你的用户名）：
>
> ```bash
> ssh root@xxx.xxx.xxx.xxx
> ```
>
> 若首次连接出现类似如下提示：
>
> ```text
> The authenticity of host 'xxx.xxx.xxx.xxx (xxx.xxx.xxx.xxx)' can't be established.
> xxxxxx key fingerprint is xxxxxx:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.
> This key is not known by any other names
> Are you sure you want to continue connecting (yes/no/[fingerprint])?
> ```
>
> 输入 `yes` 后按 `Enter`，再输入密码（输入时不会回显），输完按 `Enter` 即可连接。
>
> 若出现类似如下提示：
>
> ```text
> @@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
> @    WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED!     @
> @@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@@
> IT IS POSSIBLE THAT SOMEONE IS DOING SOMETHING NASTY!
> Someone could be eavesdropping on you right now (man-in-the-middle attack)!
> It is also possible that a host key has just been changed.
> The fingerprint for the xxxxxx key sent by the remote host is
> xxxxxx:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx.
> Please contact your system administrator.
> Add correct host key in /home/akivili/.ssh/known_hosts to get rid of this message.
> Offending xxxxxx key in /home/akivili/.ssh/known_hosts:n
>   remove with:
>   ssh-keygen -f "/home/akivili/.ssh/known_hosts" -R "xxx.xxx.xxx.xxx"
> Host key for xxx.xxx.xxx.xxx has changed and you have requested strict checking.
> Host key verification failed.
> ```
>
> 则说明目标主机的主机识别密钥自上次连接后发生了改动。对于自用设备或云服务器，发生中间人攻击的可能性不大，最常见的原因是你重装或重置过系统，导致主机密钥重新生成。
>
> 这时只需要按照提示，复制 `remove with:` 下一行的命令并执行即可。例如在这里，应该执行以下命令：
>
> ```bash
> ssh-keygen -f "/home/akivili/.ssh/known_hosts" -R "xxx.xxx.xxx.xxx"
> ```
>
> 如果客户端是 Windows 系统且不方便使用 `ssh-keygen`，也可以手动编辑 `known_hosts` 文件。在 PowerShell 中执行以下命令以在记事本中打开该文件：
>
> ```powershell
> notepad.exe "$env:HOMEPATH\.ssh\known_hosts"
> ```
>
> 并删除提示中 `Offending xxxxxx key in x:\xxxxx\xxxx\.ssh\known_hosts:n` 所指的第 `n` 行。

## 禁用部分安全设置（可选）

### 停用密码复杂度策略

在一台启用了密码复杂度策略的设备上，如果尝试为用户设置简单密码，可能会遇到类似如下报错：`BAD PASSWORD: The password is a palindrome`。

设置复杂的密码可以一定程度上保护设备免遭入侵，因此该步骤存在一定安全风险，通常建议跳过。如果你执意停用密码复杂度策略并设置简单密码，请务必在后文为 SSH 服务配置仅使用密钥登录。

使用管理员权限（`root` 用户或具有 `sudo` 权限的普通用户）编辑 `/etc/pam.d/common-password` 文件：

```bash
sudo vim /etc/pam.d/common-password
```

通过在多余行的行首添加 `#` 或直接修改、删除某些行的方式，使得该文件中不以 `#` 开头的行只有以下 3 行，然后保存并退出：

```ini
password        [success=1 default=ignore]      pam_unix.so obscure yescrypt
password        requisite                       pam_deny.so
password        required                        pam_permit.so
```

如果你正在配置桌面环境，则 `optional` 行（如果原本存在）也应该保留，例如 GNOME 桌面的钥匙串策略：

```ini
password        optional        pam_gnome_keyring.so
```

完成修改后，通过 `passwd` 命令更改密码将不再受密码复杂度限制。

### 禁用或卸载内置防火墙

对于云服务器，提供商通常会在系统外部（如安全组面板）提供额外防火墙。在控制台中管理往往更直观，因此部分用户会选择禁用系统内置的 `ufw` 防火墙以避免重复规则干扰。如果是物理机或没有外部防火墙保护的环境，建议保留 `ufw` 并仅放行所需端口。

查看防火墙状态：

```bash
sudo ufw status
```

若出现 `Status: inactive` 字样，则说明防火墙已禁用；若出现 `Status: active` 字样，则说明防火墙已启用。

启用防火墙：

```bash
sudo ufw enable
```

禁用防火墙：

```bash
sudo ufw disable
```

卸载防火墙：

```bash
sudo apt purge ufw
```

### 禁用 SELinux

SELinux 是 Linux 系统对文件权限提供的额外一层防护（Ubuntu 默认通常使用 AppArmor，未启用 SELinux，部分镜像或环境可能安装了相关组件）。如无使用需求，可以按以下步骤检查并禁用。

查看 SELinux 状态：

```bash
getenforce
```

若提示命令未找到或状态为 `Disabled`（已禁用），则无需后续处理。若当前状态为 `Enforcing` 或 `Permissive`，修改配置文件：

```bash
sudo vim /etc/selinux/config
```

找到 `SELINUX=...` 一行并修改为：

```ini
SELINUX=disabled
```

保存后重启设备即可生效（可等后续配置一并完成后再重启）。

## 删除 cloud-init 服务（云服务器可选）

`cloud-init` 是云镜像或云服务器提供商在首次初始化设备时使用的自动化配置工具。如果你的设备不是云服务器，或并未安装该组件，可以跳过本节；若在云服务器上确认初始化已经完成且不再需要它，可以执行如下命令将其彻底删除：

```bash
sudo apt purge cloud-init -y && sudo rm -rf /etc/cloud /var/lib/cloud/
```

> [!NOTE]
> `apt purge` 表示在卸载软件包的同时删除其配置文件。

## 配置用户

### 临时使用 root 用户登录 SSH

如果你已经直接以 `root` 用户登录，则可跳过此节。

部分云服务器提供商或云镜像默认只提供普通临时登录用户（例如 `ubuntu`），而非直接开放 `root` 登录。如果当前是以普通用户登录（即使该用户拥有 `sudo` 权限），直接执行删除用户操作时，会因为当前会话仍被该用户占用而无法将其删除。因此，若希望先清理系统自带的多余普通用户、再创建自己专用的普通用户来管理设备，需要先切换为直接以 `root` 身份登录（本地控制台在设置 `root` 密码后可直接注销并用 `root` 登录；SSH 连接则需先临时允许 `root` 登录）。

> [!NOTE]
> 笔者习惯使用自己创建的普通用户来管理系统，而不是沿用系统镜像或云服务商预设的用户名。

执行命令设置或更改 `root` 用户的密码：

```bash
sudo passwd root
```

输入当前用户密码后，即可为 `root` 设置新密码。

之后，执行以下命令修改 SSH 服务端配置，临时允许 `root` 用户通过输入密码登录（后文会给出还原默认配置及禁用的方法）：

```bash
sudo sed -i '1i PasswordAuthentication yes\nPermitRootLogin yes' /etc/ssh/sshd_config && sudo systemctl restart sshd
```

> [!NOTE] Ubuntu 24.04 LTS 等高版本的 SSH 重启方式差异
> 在 **Ubuntu 22.04 LTS** 中，SSH 服务端由 `ssh.service`（别名 `sshd.service`）常驻管理，因此直接执行 `sudo systemctl restart sshd` 即可生效。
>
> 自 **Ubuntu 22.10 / 24.04 LTS** 起，`openssh-server` 默认改为了 systemd socket 按需激活模式（由 `ssh.socket` 负责监听端口并拉起 `ssh.service`）。如果在高版本系统上执行上述重启命令可能会找不到服务或无法让 `Port`、`ListenAddress` 等监听配置生效。正确做法是先校验语法、重载配置，再同时重启 socket 与 service（[下文](#测试密钥登录)同理）：
>
> ```bash
> sudo sshd -t && sudo systemctl daemon-reload && sudo systemctl restart ssh.socket ssh.service
> ```

现在可以向设备发起新连接并使用 `root` 用户登录，并**关闭此前使用预设临时用户的 SSH 会话**（避免旧用户进程占用会话导致后续无法删除）。

### 删除多余普通用户

部分系统或云服务器在初始化时会预设普通用户（如 `ubuntu`），如果不再需要，建议先将它们全部清理。

> [!NOTE]
> 通常来说，`root` 用户的 UID 为 `0`，系统用户的 UID 为 `1` 到 `999`，普通用户的 UID 则大于等于 `1000`。`/etc/login.defs` 中的 `UID_MIN` 和 `UID_MAX` 定义了普通用户 UID 的上下界，通常分别为 `1000` 和 `60000`。

<!--  -->

> [!TIP] 删除单个指定用户
> 若只想删除某一个已知的预设用户（将 `xxxxxx` 替换为要删除的用户名，加上 `--remove-home` 可同时删除其家目录）：
>
> ```bash
> deluser --remove-home xxxxxx
> ```

若要直接批量删除当前系统中所有的普通用户（即 UID 介于 `UID_MIN` 和 `UID_MAX` 之间的所有用户）及其家目录，请确保当前是以 `root` 身份登录，并已退出这些普通用户的所有终端会话：

> [!WARNING]
> 执行批量删除前，请务必确认：
>
> - 当前确实以 `root` 用户直接登录，且**尚未创建**你打算长期使用的普通用户（否则会被一并删除）；
> - 如果此前是通过系统预设的旧普通用户登录 SSH，即使中途用 `su` 切换到了 `root`，旧用户的登录进程仍在占用会话，尝试删除该用户时会失败（提示 `userdel: user xxx is currently used by process ...`）。请先用 `root` 新开连接并断开旧连接。

```bash
awk -v UID_MIN="$(grep "^UID_MIN" /etc/login.defs | awk '{print $2}')" -v UID_MAX="$(grep "^UID_MAX" /etc/login.defs | awk '{print $2}')" -F ':' '$3 >= UID_MIN && $3 <= UID_MAX' /etc/passwd | cut -d: -f1 | xargs -I {} userdel -r {}
```

> [!NOTE]
> 执行命令时可能会看到类似如下提示：
>
> ```text
> xxxxxx mail spool (/var/mail/xxxxxx) not found
> ```
>
> 这只是提示该用户的邮件目录不存在（通常未启用本地邮件时不会创建），忽略即可，用户本身及其家目录已被成功删除。

### 创建普通用户

清理完多余用户后，就可以创建自己的普通用户了。直接使用 `root` 用户进行日常远程管理是不被推荐的，因为这会带来误操作风险、安全性问题以及潜在的文件权限问题。推荐创建一个具有 `sudo` 权限的普通用户来管理系统。

以下示例假设将要创建的用户名为 `akivili`。

> [!WARNING]
> Linux 系统对大小写敏感，创建用户名时尽量全部使用小写字母，避免大小写混用带来的不便。

在 Ubuntu 中，推荐使用交互式命令 `adduser` 来创建用户。在 `root` 权限下分别执行创建用户和赋予 `sudo` 权限的命令：

```bash
adduser akivili
adduser akivili sudo
```

此时可以先发起一个新的 SSH 连接，确认新创建的用户 `akivili` 能够正常登录并执行 `sudo` 命令。

在此之后，建议不再直接使用 `root` 用户登录，而是切换到新创建的普通用户进行后续配置。如果确实需要 `root` 权限，可以执行 `sudo`，或在必要时临时切换用户：

```bash
su - root
```

> [!WARNING]
> `su` 是切换用户命令，命令中的短横杠 `-` 表示切换用户后一并切换工作目录并加载目标用户的环境变量。省略短横杠可能导致部分命令或环境变量异常。

### 配置当前普通用户 sudo 免密码（可选）

如果希望当前普通用户在执行 `sudo` 命令时无需反复输入密码，可以通过 `visudo` 在 `/etc/sudoers` 末尾为当前用户追加一条免密规则。

> [!WARNING]
> 开启 `sudo` 免密码会降低权限隔离强度：一旦当前用户的终端或会话被他人控制，对方无需密码即可直接获取 `root` 权限。若启用此项，请务必配合后文的「禁用 SSH 密码登录，仅使用密钥登录」使用。

确保当前已经切换到目标普通用户（如 `akivili`），执行以下单行命令即可自动将当前用户的免密规则安全写入 `/etc/sudoers`（`visudo` 会在写入前自动校验语法）：

```bash
echo "$(whoami) ALL=(ALL:ALL) NOPASSWD:ALL" | sudo env EDITOR="tee -a" visudo
```

执行后即可生效。可以执行 `sudo -k && sudo whoami` 测试：若不再提示输入密码并直接输出 `root`，即配置成功。

> [!TIP]
> 如需取消免密码、恢复每次 `sudo` 需要输入密码的默认设置，可以执行 `sudo visudo`（若不习惯默认的 `nano` 编辑器，可改用 `sudo env EDITOR=vim visudo`），在文件末尾删除对应的 `<用户名> ALL=(ALL:ALL) NOPASSWD:ALL` 一行并保存退出即可。

## 配置 apt 软件源

部分系统镜像或云服务商会将默认的 `apt` 软件源替换为自建镜像，如果遇到源异常或下载缓慢的情况，可以考虑先重置为官方源，再按需更换为国内镜像源。

> [!WARNING] 仅适用于 Ubuntu 22.04 LTS 及更早版本
> 自 **Ubuntu 24.04 LTS (Noble Numbat)** 起，Ubuntu 的 APT 软件源改为采用 **DEB822** 格式，主配置文件也从 `/etc/apt/sources.list` 迁移至 `/etc/apt/sources.list.d/ubuntu.sources`，配置格式与路径均已发生较大变化。
>
> 以下修改 `/etc/apt/sources.list` 的方式**仅适用于 Ubuntu 22.04 LTS 及以下版本**，请勿在 Ubuntu 24.04 LTS 及以上版本中直接套用。

### 备份文件

在修改软件源之前，先备份当前配置文件：

```bash
sudo mv /etc/apt/sources.list /etc/apt/sources.list.old
```

> [!NOTE]
> 备份后如果配置出错，可以随时用以下命令恢复原文件：
>
> ```bash
> sudo mv /etc/apt/sources.list.old /etc/apt/sources.list
> ```

<!--  -->

> [!NOTE]
> `/etc/apt/sources.list.d/` 目录下所有后缀为 `.list` 和 `.sources` 的文件也会被 `apt` 读取并生效。如果该目录中存在额外源文件，请先检查其内容，保留需要的第三方源，或清理、禁用不需要的文件（参考：[Ubuntu Manpage: sources.list](https://manpages.ubuntu.com/manpages/jammy/man5/sources.list.5.html)）。
>
> 列出该目录下的文件：
>
> ```bash
> ls -la /etc/apt/sources.list.d/
> ```
>
> 若确认无需保留，删除该目录下的所有文件：
>
> ```bash
> sudo rm -rf /etc/apt/sources.list.d/*
> ```
>
> 若只想暂时禁用这些文件，只需重命名使其不再以 `.list` 或 `.sources` 结尾即可（例如追加 `.disable`）：
>
> ```bash
> sudo bash -c 'for file in /etc/apt/sources.list.d/*.{list,sources}; do [ -e "$file" ] && mv "$file" "${file}.disable"; done'
> ```

### 明确系统版本代号

如果是 Ubuntu 22.04 LTS 或更早的 LTS 版本，可以先确认当前系统的发行版代号，以核对软件源配置。

执行以下命令，输出结果的 `Codename` 字段即为系统代号：

```bash
lsb_release -a
```

示例输出：

```text
lucien@lava:~$ lsb_release -a
No LSB modules are available.
Distributor ID: Ubuntu
Description:    Ubuntu 22.04.4 LTS
Release:        22.04
Codename:       jammy
```

Ubuntu 22.04 LTS 的代号为 `jammy`。

> [!NOTE] 适用于传统 `sources.list` 格式的旧版 Ubuntu LTS 代号参考
>
> | 系统版本 | 代号 |
> | :----------- | :----- |
> | Ubuntu 16.04 | xenial |
> | Ubuntu 18.04 | bionic |
> | Ubuntu 20.04 | focal |
> | Ubuntu 22.04 | jammy |

### 重置默认源

先将软件源重置为 Ubuntu 22.04 LTS 官方默认源，如有需要再批量替换为国内镜像站域名。

编辑软件源文件（由于前面已将原文件移走备份，此时会新建一个空文件）：

```bash
sudo vim /etc/apt/sources.list
```

> [!TIP]
> 如果你已经从对应镜像站的帮助页面直接复制了适用于当前版本的配置文本，也可以直接粘贴保存，并跳过下一节的「换源」步骤。

填入 Ubuntu 22.04 LTS（`jammy`）官方源配置并保存：

```text
deb http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse
# deb-src http://archive.ubuntu.com/ubuntu/ jammy main restricted universe multiverse

deb http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse
# deb-src http://archive.ubuntu.com/ubuntu/ jammy-updates main restricted universe multiverse

deb http://archive.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse
# deb-src http://archive.ubuntu.com/ubuntu/ jammy-security main restricted universe multiverse

deb http://archive.ubuntu.com/ubuntu/ jammy-backports main restricted universe multiverse
# deb-src http://archive.ubuntu.com/ubuntu/ jammy-backports main restricted universe multiverse
```

> [!NOTE]
> 带有 `deb-src` 的行是源码仓库地址，日常使用一般无需启用，这里已用 `#` 注释；如有编译源码包的需求可取消注释。如果你操作的是更早的 20.04（`focal`）或 18.04（`bionic`）等版本，请将上述内容中的 `jammy` 替换为对应系统代号，例如针对 20.04 可执行 `sudo sed -i 's/jammy/focal/g' /etc/apt/sources.list`。

### 换源

如果设备处于国内网络环境、访问官方源较慢，可更换为常用的国内开源镜像站：

| 镜像站名称 | 地址 |
| :--- | :--- |
| 清华大学开源软件镜像站 | <https://mirrors.tuna.tsinghua.edu.cn/ubuntu/> |
| 中国科学技术大学开源软件镜像站 | <https://mirrors.ustc.edu.cn/ubuntu/> |
| 阿里云镜像站 | <https://mirrors.aliyun.com/ubuntu/> |

选择一个镜像地址并赋值给变量 `replace`（以清华大学开源软件镜像站为例）：

```bash
replace=https://mirrors.tuna.tsinghua.edu.cn/ubuntu/
```

紧接着执行以下命令完成域名替换：

```bash
default=http://archive.ubuntu.com/ubuntu/ && sudo sed -i "s@$default@$replace@g" /etc/apt/sources.list
```

> [!TIP]
> 可以执行以下命令确认替换后的文件内容是否正确：
>
> ```bash
> cat /etc/apt/sources.list
> ```

### 更新

执行以下命令刷新软件包索引并升级所有已安装的软件包：

```bash
sudo apt update && sudo apt upgrade
```

如果终端弹出类似如下对话框：

```text
Which services should be restarted?
      ...
      [ ]xxxxxxxxxxxxxxxxxx
      ...
      [*]xxxxxxxxxxxxxxxxxx
      ...
        <Ok>    <Cancel>
```

这表示部分底层库更新后需要重启关联服务，通常建议保留或全选需要重启的服务：使用方向键上下移动，按空格键选中或取消（前面出现 `[*]` 表示已选中），最后按 `Enter` 确认。

如果弹出类似如下对话框：

```text
Configuration file 'xxx'
    ==> File on system created by you or by a script.
    ==> File also in package provided by package maintainer.
    What would you like to do about it? Your options are:
        Y or I  : install the package maintainer's version
        N or O  : keep your currently-installed version
          D     : show the differences between the versions
          Z     : start a shell to examine the situation
    The default action is to keep your current version.
```

这表示某个软件包的配置文件被本地修改过，新版本询问是否要用包维护者的默认配置覆盖当前文件。若确认自己修改过配置，建议直接按 `Enter` 选择默认选项（`N` / 保留当前版本）。

系统内核等关键组件更新完毕后，建议重启设备使新内核生效。

> [!NOTE]
> 确认更新和软件源均正常后，可以删除之前备份的旧源文件：
>
> ```bash
> sudo rm /etc/apt/sources.list.old
> ```

### 清理

执行以下命令自动移除不再需要的依赖包：

```bash
sudo apt autoremove
```

再次执行更新命令确认所有软件包均已是最新状态：

```bash
sudo apt update && sudo apt upgrade
```

如果遇到 `xxx has been kept back` 提示（部分包因依赖变化被暂缓升级），在确认无冲突的情况下可以手动安装更新：

```bash
sudo apt install xxx
```

## 配置 SSH

出于安全考虑，建议为 SSH 服务配置密钥登录、禁用密码登录，并禁止 `root` 用户通过密码登录。

### 创建密钥

如果你还没有自己的 SSH 密钥，可以在客户端本地（Linux、macOS 或 Windows 下的终端 / Git Bash）生成一对新密钥，也可以在目标设备上生成后再将私钥传回客户端。

当前推荐首选 **`ed25519`** 算法：它的密钥更短、加解密性能更好，且安全性高于传统的 RSA 算法。在客户端终端执行以下命令（将示例邮箱替换为你的邮箱或任意识别注释）：

```bash
ssh-keygen -t ed25519 -C "your_email@example.com"
```

> [!TIP] 使用 Bitwarden 管理与生成 SSH 密钥
> 如果你平时使用 Bitwarden 密码管理器，现在也推荐直接使用 Bitwarden 来生成并集中管理 SSH 密钥（目前 Bitwarden 的 SSH 密钥功能仅支持 `ed25519` 算法）。后续会另写一篇介绍 Bitwarden 的文章详细说明。

<!--  -->

> [!NOTE] 旧版本客户端的兼容性说明
> 如果你需要兼容尚未支持 OpenSSH 新密钥格式或 `ed25519` 算法的旧版本客户端（例如老旧版本的 PuTTY），再退而选择 4096 位的 `RSA` 算法，并附加 `-m PEM` 参数以生成传统 PEM 格式的私钥：
>
> ```bash
> ssh-keygen -m PEM -t rsa -b 4096 -C "your_email@example.com"
> ```

执行 `ssh-keygen` 后，系统首先会提示选择密钥保存位置，一般直接按 `Enter` 使用默认路径即可。

> [!WARNING]
> 如果该设备上此前已经使用默认路径和文件名生成过同类型密钥，直接回车会覆盖旧密钥。如有需要，请手动输入一个新的文件路径或名称。

接着，系统会提示设置私钥密码（passphrase）；如果不需要每次使用私钥时输入密码，可以直接连续按两次 `Enter` 留空。

随后密钥生成完成，终端会输出私钥和公钥的保存路径（使用 `ed25519` 时默认分别为 `~/.ssh/id_ed25519` 和 `~/.ssh/id_ed25519.pub`；若使用 RSA 则分别为 `~/.ssh/id_rsa` 和 `~/.ssh/id_rsa.pub`）。

示例输出：

```text
akivili@Inazuma:~$ ssh-keygen -t ed25519 -C "xxx@xxxx.xxx"
Generating public/private ed25519 key pair.
Enter file in which to save the key (/home/akivili/.ssh/id_ed25519):
Enter passphrase (empty for no passphrase):
Enter same passphrase again:
Your identification has been saved in /home/akivili/.ssh/id_ed25519
Your public key has been saved in /home/akivili/.ssh/id_ed25519.pub
The key fingerprint is:
SHA256:xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx xxx@xxxx.xxx
The key's randomart image is:
+--[ED25519 256]--+
|      .o+..      |
|     . o + .     |
|    . + * o      |
|   . o * B .     |
|    . S * + .    |
|     + = * +     |
|    o + B = .    |
|     . + = .     |
|      E.o        |
+----[SHA256]-----+
```

### 将公钥加入到允许列表

在需要被远程登录的 Ubuntu 设备上，切换到目标用户（例如 `akivili`），编辑授权公钥列表文件（若目录或文件不存在会自动创建）：

```bash
[ -d ~/.ssh ] || mkdir ~/.ssh && vim ~/.ssh/authorized_keys
```

> [!CAUTION]
> 这里**绝对不要使用 `sudo`**！你想为哪位用户配置密钥登录，就切换到那位用户再执行操作，否则新建出的目录和文件所有权会变成 `root`，导致 SSH 拒绝密钥登录。

打开你本地的公钥文件（后缀为 `.pub`，如 `id_ed25519.pub`），将里面的全部内容（正常情况下只有一行）完整复制并粘贴到 `~/.ssh/authorized_keys` 的新一行中，然后保存退出。

> [!TIP]
> 如果你就是在这台远程设备上生成的密钥，或公钥文件已经存在于这台设备上，可以直接用以下命令追加导入（若使用 RSA，请将路径中的 `id_ed25519.pub` 替换为 `id_rsa.pub`）：
>
> ```bash
> cat ~/.ssh/id_ed25519.pub >> ~/.ssh/authorized_keys
> ```

### 修改文件权限

SSH 服务对密钥相关目录和文件的权限有严格要求，必须确保只有文件所有者本人具备相应权限，否则公钥认证会直接失效。

在目标用户下依次执行以下命令：

```bash
sudo chown "$(id -u):$(id -g)" ~/.ssh
chmod 700 ~/.ssh
sudo chown "$(id -u):$(id -g)" ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

### 修改 SSH 服务端配置

部分系统镜像或云服务商对 `/etc/ssh/sshd_config` 做过定制修改，建议先备份原文件并还原为 Ubuntu 22.04 LTS 默认配置，再按需调整。

> [!WARNING]
> 以下配置步骤请一气呵成。如果在配置未完成或语法有误的情况下重启了 SSH 服务，可能导致无法通过网络重新连接设备。

先备份原 SSH 服务端配置文件：

```bash
sudo mv /etc/ssh/sshd_config /etc/ssh/sshd_config.old
```

> [!NOTE]
> 如果需要恢复备份，执行：
>
> ```bash
> sudo mv /etc/ssh/sshd_config.old /etc/ssh/sshd_config
> ```

<!--  -->

> [!NOTE]
> `/etc/ssh/sshd_config.d/` 目录下所有后缀为 `.conf` 的文件也会被并入 SSH 服务端配置中。如果该目录中包含配置文件，请仔细检查其内容，保留所需配置，删除或禁用不需要的预设配置（例如云服务商生成的 `50-cloud-init.conf`）。
>
> 当多个配置文件中出现相同配置项时，**排在最前面的配置优先有效**。由于默认主配置文件 `/etc/ssh/sshd_config` 开头就包含了 `Include /etc/ssh/sshd_config.d/*.conf`，因此 `/etc/ssh/sshd_config.d/` 中的配置优先级高于主配置文件，目录内部则按文件名字符串排序靠前者优先。
>
> 列出该目录下的文件：
>
> ```bash
> ls -la /etc/ssh/sshd_config.d/
> ```
>
> 若确认无需保留，删除该目录下的所有文件：
>
> ```bash
> sudo rm -rf /etc/ssh/sshd_config.d/*
> ```
>
> 若只想暂时禁用该目录下的所有文件，只需让文件名不再以 `.conf` 结尾即可（例如追加 `.disable`）：
>
> ```bash
> sudo bash -c 'for file in /etc/ssh/sshd_config.d/*.conf; do [ -e "$file" ] && mv "$file" "${file}.disable"; done'
> ```

<!--  -->

> [!WARNING]
> 应用以下默认配置前，请先了解其中的关键默认行为：
>
> - 在 `22` 端口监听所有来源的连接请求；
> - 默认仍允许密码登录（下文确认密钥登录可用后再关闭），但禁止空密码；
> - 允许使用公钥登录；
> - **禁止 `root` 用户通过输入密码登录**（`PermitRootLogin prohibit-password`）。
>
> 请确保你此时并非依赖 `root` 密码登录来维持后续操作。

编辑新的 SSH 服务端配置文件（由于原文件已移走备份，此时会打开一个空文件）：

```bash
sudo vim /etc/ssh/sshd_config
```

填入 Ubuntu 22.04 LTS 的默认 `sshd_config` 配置内容并保存：

```ini title="/etc/ssh/sshd_config"
# This is the sshd server system-wide configuration file.  See
# sshd_config(5) for more information.

# This sshd was compiled with PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/usr/games

# The strategy used for options in the default sshd_config shipped with
# OpenSSH is to specify options with their default value where
# possible, but leave them commented.  Uncommented options override the
# default value.

Include /etc/ssh/sshd_config.d/*.conf

#Port 22
#AddressFamily any
#ListenAddress 0.0.0.0
#ListenAddress ::

#HostKey /etc/ssh/ssh_host_rsa_key
#HostKey /etc/ssh/ssh_host_ecdsa_key
#HostKey /etc/ssh/ssh_host_ed25519_key

# Ciphers and keying
#RekeyLimit default none

# Logging
#SyslogFacility AUTH
#LogLevel INFO

# Authentication:

#LoginGraceTime 2m
#PermitRootLogin prohibit-password
#StrictModes yes
#MaxAuthTries 6
#MaxSessions 10

#PubkeyAuthentication yes

# Expect .ssh/authorized_keys2 to be disregarded by default in future.
#AuthorizedKeysFile     .ssh/authorized_keys .ssh/authorized_keys2

#AuthorizedPrincipalsFile none

#AuthorizedKeysCommand none
#AuthorizedKeysCommandUser nobody

# For this to work you will also need host keys in /etc/ssh/ssh_known_hosts
#HostbasedAuthentication no
# Change to yes if you don't trust ~/.ssh/known_hosts for
# HostbasedAuthentication
#IgnoreUserKnownHosts no
# Don't read the user's ~/.rhosts and ~/.shosts files
#IgnoreRhosts yes

# To disable tunneled clear text passwords, change to no here!
#PasswordAuthentication yes
#PermitEmptyPasswords no

# Change to yes to enable challenge-response passwords (beware issues with
# some PAM modules and threads)
KbdInteractiveAuthentication no

# Kerberos options
#KerberosAuthentication no
#KerberosOrLocalPasswd yes
#KerberosTicketCleanup yes
#KerberosGetAFSToken no

# GSSAPI options
#GSSAPIAuthentication no
#GSSAPICleanupCredentials yes
#GSSAPIStrictAcceptorCheck yes
#GSSAPIKeyExchange no

# Set this to 'yes' to enable PAM authentication, account processing,
# and session processing. If this is enabled, PAM authentication will
# be allowed through the KbdInteractiveAuthentication and
# PasswordAuthentication.  Depending on your PAM configuration,
# PAM authentication via KbdInteractiveAuthentication may bypass
# the setting of "PermitRootLogin without-password".
# If you just want the PAM account and session checks to run without
# PAM authentication, then enable this but set PasswordAuthentication
# and KbdInteractiveAuthentication to 'no'.
UsePAM yes

#AllowAgentForwarding yes
#AllowTcpForwarding yes
#GatewayPorts no
X11Forwarding yes
#X11DisplayOffset 10
#X11UseLocalhost yes
#PermitTTY yes
PrintMotd no
#PrintLastLog yes
#TCPKeepAlive yes
#PermitUserEnvironment no
#Compression delayed
#ClientAliveInterval 0
#ClientAliveCountMax 3
#UseDNS no
#PidFile /run/sshd.pid
#MaxStartups 10:30:100
#PermitTunnel no
#ChrootDirectory none
#VersionAddendum none

# no default banner path
#Banner none

# Allow client to pass locale environment variables
AcceptEnv LANG LC_*

# override default of no subsystems
Subsystem       sftp    /usr/lib/openssh/sftp-server

# Example of overriding settings on a per-user basis
#Match User anoncvs
#       X11Forwarding no
#       AllowTcpForwarding no
#       PermitTTY no
#       ForceCommand cvs server
```

### 测试密钥登录

首先验证配置文件语法无误后再重启 SSH 服务端（Ubuntu 24.04 LTS 等高版本请按前文「[临时使用 root 用户登录 SSH](#临时使用-root-用户登录-ssh)」中的方式重启 `ssh.socket` 与 `ssh.service`）：

```bash
sudo sshd -t && sudo systemctl restart sshd
```

接下来在**客户端设备**上尝试使用对应私钥连接目标主机。注意私钥必须保存在客户端本地，仅留在服务器上的私钥无法用于登录。

私钥本身是纯文本文件，你可以把客户端需要使用的私钥放到客户端 `~/.ssh/` 目录下（注意客户端私钥同样需要较严格的权限，如 Linux/macOS 下建议 `chmod 600`）。

> [!TIP]
> 如果你之前是在远程设备上生成的密钥，可以在**客户端终端**执行以下命令将私钥下载到本地当前目录（将 `akivili@xxx.xxx.xxx.xxx` 替换为你的用户名和主机地址，若使用 RSA 请将 `id_ed25519` 替换为 `id_rsa`）：
>
> ```bash
> scp akivili@xxx.xxx.xxx.xxx:~/.ssh/id_ed25519 .
> ```
>
> 命令末尾的 `.` 表示保存到客户端当前工作目录。

在客户端使用私钥测试登录，正常情况下无需输入账户密码即可直接进入系统。

> [!TIP]
> 如果私钥不在客户端默认路径中，可以通过 `-i` 参数手动指定私钥路径：
>
> ```bash
> ssh akivili@xxx.xxx.xxx.xxx -i /path/to/id_ed25519
> ```

### 再次修改 SSH 服务端配置（禁用密码登录）

确认密钥登录已经完全可用后，编辑配置文件关闭密码登录：

```bash
sudo vim /etc/ssh/sshd_config
```

> [!WARNING]
> 请务必确认密钥登录已经成功后再进行这一步修改，否则一旦关闭密码登录，密钥又不可用，将无法通过 SSH 登录设备！

找到 `#PasswordAuthentication yes` 这一行（约第 56 行），取消行首的 `#` 注释并将其值改为 `no`：

```ini
PasswordAuthentication no
```

检查配置语法无误后，重启 `sshd` 服务：

> [!CAUTION]
> 重启 `sshd` 服务后**不要立即关闭当前 SSH 会话**！请另外新开一个终端窗口再次测试密钥登录，确认一切正常后再关闭旧连接，以免配置出错导致失联。

```bash
sudo sshd -t && sudo systemctl restart sshd
```

新开连接验证登录成功后，即可删除此前备份的配置文件：

```bash
sudo rm /etc/ssh/sshd_config.old
```

## 修改主机名

主机名可以看作设备在网络和终端中的标识名称。

观察终端提示符中 `@` 后面的字符即可得知当前主机名，也可以通过以下命令查询：

```bash
uname -n
```

在 Ubuntu 系统中，主机名保存在 `/etc/hostname` 中。编辑该文件，将内容替换为新的主机名后保存（重启后永久生效，也可以配合 `sudo hostnamectl set-hostname <新主机名>` 立即生效）：

```bash
sudo vim /etc/hostname
```

## 重启系统

如果是云服务器，云服务商通常会在网页控制台中提供重启按钮，建议优先通过面板执行重启。

也可以直接在终端执行以下命令重启系统：

```bash
sudo reboot
```
