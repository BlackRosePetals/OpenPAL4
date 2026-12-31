# OpenPAL4 主仓库与更新发布

源码主仓库：[CNB OpenPAL4/OpenPAL4](https://cnb.cool/OpenPAL4/OpenPAL4)。[GitHub](https://github.com/betesla/OpenPAL4) 是构建与下载回退仓库。发布脚本只接受这两个目标。Gitee 仅保留旧客户端使用的历史附件、清单和兼容标签，Switch 停在 0.1.10，不再上传、同步或回读。只从公开仓库工作，不从内部工作区推送。

## 生产流程

1. 在主仓库提交并推送 main。在公开 CNB 克隆的 main 运行 `python -B tools/ci/release_git.py`，仅将已在 CNB 公开的分支头快进到 GitHub，触发构建。发布进程使用 `CNB_TOKEN` 和 `GH_TOKEN` 两个环境变量，不把凭据写入仓库。
2. Switch 使用成功的 GitHub Actions Switch VK main 运行编号：`python -B tools/ci/switch_release.py RUN_ID`。该入口验证来源、NRO 版本和内置证书，在可信发布机自动生成 HOME NSP；两个站点的双包及校验文件回读成功后才推进 OTA。绿色构建不等于发布。
3. 其他平台用 `python -B tools/ci/promote_update.py CHANNEL PATH_TO_INDEX --publish FULL_COMMIT_SHA [--package FILE] [--asset EXTRA]`。可重复指定其他附件；主包和清单会自动包含。Android 正式签名包开启 `-Ppal4OnlineUpdates=true`，Apple 正式包开启 `-DPAL4_APPLE_UPDATES=ON`。使用已签名或对应平台核验完毕的正式产物。
4. 工具核验两个公开 main 的来源、旧版和标签冲突，先发布 CNB Release 附件，再发布 GitHub 的相同附件。逐文件匿名回读通过后，才快进两端的 updates 分支，其他频道不变。中断后用同一份包重跑，不覆盖原标签或同名文件。
5. 九个频道为 android、windows、windows-arm64、linux、linux-arm64、switch、ios、macos-arm64、macos-x86_64。更新源顺序、清单和附件模板统一在 `launcher/core/update/generate_sources.py`，改后运行该脚本生成 C++ / Java / Python 绑定，并加 `--check` 验证。客户端先取 CNB，失败再试 GitHub；用户取消不重试。下载必须满足同一清单的大小和 SHA-256。

## Windows / Linux 桌面 ARM64

`Desktop ARM64 VK` 在 main 推送时自动构建；只在对应 `launcher/versions/{windows,linux}.txt` 变更时发布新版本。
首次发布或单独补发可在 main 手动运行，选择平台并开启 `publish`。普通手动运行只生成可下载的 Actions 产物。
Windows 使用 windows-2022 交叉编译；Linux 使用 ubuntu-24.04-arm 原生编译。ARM64 与同系统 x64 共用端版本，不共用附件、标签或清单：

| 通道 | 标签 | 包名 |
| --- | --- | --- |
| windows-arm64 | windows-arm64-vVERSION | OpenPAL4-Windows-VK-VERSION-arm64.zip |
| linux-arm64 | linux-arm64-vVERSION | OpenPAL4-Linux-arm64.tar.gz |

构建任务只读。发布任务使用 cnb-production 环境的 CNB_TOKEN 和工作流临时 GitHub token。
在可信发布机补发时，下载同一 main 提交的 OpenPAL4-VK-CHANNEL-SHA 产物到 DIR，
运行 `python -B tools/ci/desktop_arm64.py CHANNEL DIR` 复核后执行
`python -B tools/ci/promote_update.py CHANNEL DIR/CHANNEL.json --publish SHA`。
只重试原产物，不用重新编译的同版文件覆盖。旧 x64 频道不变。

## Switch 双包发布

从 0.2.2 开始，同一标签同时提供 `OpenPAL4-HOME-版本.nsp`（首次安装）和
`OpenPAL4-Switch-版本.nro`（hbmenu / 后续 OTA）。`latest.json` 与 `updates/switch.json`
仍只指向 NRO。NSP 独立附带同名 `.sha256`，不改写原有清单或 SHA256SUMS.txt。

- 使用装有 [HOME 工具链](../../tools/switch_home/README.md) 的可信 Windows/WSL 发布机，Python 3.11+。
  在用户目录 `.openpal4/switch-release.json` 配置 `keys`（本机打包文件绝对路径）及可选 `cache`
  （WSL 可访问的本机持久目录），也可用 `PAL4_SWITCH_KEYS` 和 `PAL4_SWITCH_HOME_CACHE` 覆盖。
  不提交该配置或打包文件，不把它们放入构建产物。配置一次后使用原发布命令，无需另行打包。
- 主入口与通用双站发布入口共用同一逻辑。内置 NRO 的回读哈希必须等于本次正式 NRO。
  在首次写入标签前，按版本和 NRO SHA-256 缓存 NSP、校验文件及本地回读记录。不要清理正在发布的缓存；
  中断后原命令重跑，禁止重新随机打包替换同名附件。换机应恢复原缓存。只公开 NSP 和校验文件，
  不上传中间目录或 verification.json。同版本复核仅补缺失附件，已有同名文件冲突则停止。
- 普通 GitHub 托管机只检查契约。若使用 Actions 代替本地发布，须为受保护的生产工作流单独配置可信、
  隔离的 Windows 发布机标签（仓库变量 `SWITCH_HOME_RUNNER`）、Git Bash、gh、上述本机配置和
  cnb-production 的 CNB_TOKEN。不要将持有打包文件的机器开放给不受信任的工作流。
  未启用时在已授权的本地发布机使用上述同一入口，不能降级为仅发布 NRO。

## 单站历史导入（不是日常发布入口）

目标固定为 `OpenPAL4/OpenPAL4`。输入是在 GitHub 发布阶段核验过的本地文件和对应源码的完整 40 位小写提交 SHA，不是任意工作目录。脚本不下载 GitHub 资产，不同步源码、不移动标签、不修改旧 Release 描述，也不创建 `updates` 分支。先把源码提交同步到 CNB，并初始化独立的 `updates` 分支。

从仓库根运行，使用 Python 3.9+ 标准库；推进更新还需要支持 `GIT_CONFIG_COUNT` 的 Git。通过 CI 密钥或本机进程环境注入 `CNB_TOKEN`（读取仓库代码、读取和写入 Release；推进需允许写入 `updates`）。不要将令牌、预签名 URL 或完整上传响应写入命令、工件或日志。

## 发布与复核

以下是 Windows 和 Ubuntu 都可用的单行命令。将 `COMMIT_SHA` 和文件路径替换为实际值。

```text
python -B tools/ci/cnb_release.py --channel switch --index dist/latest.json --commit COMMIT_SHA --asset dist/latest.json --asset dist/SHA256SUMS.txt --asset dist/NVK-NOTICE.md
```

默认仅发布和核验，**不会推进 OTA**。若要推进，重复原命令并加 `--promote`；也可首次就指定。主程序按清单 `file` 在 `--index` 同目录查找，或用 `--asset` 显式指定同名文件。其余附件（包括 Release 上的 `latest.json`）逐一列出，不扫描目录。可加 `--name` 和 UTF-8 `--body-file`。清单复用 `promote_update.py` 的各平台校验，最多 4096 字节，主程序大小和 SHA-256 必须匹配。

没有 OTA 清单的独立 Release 用 `--tag TAG --commit COMMIT_SHA --asset PATH`，不能用 `--promote`。自动化也可在 `tools/ci` 模块搜索路径下调用 `cnb_release.Client(token)`、`publish_release(client, tag, commit, assets)` 或 `publish_channel(client, channel, index, commit, assets, promote=True)`。函数返回 Release 记录，不要整条打印。

## 一致性和失败恢复

1. 按 [CNB 官方 Swagger](https://api.cnb.cool/swagger.json) 用 Bearer 访问 `api.cnb.cool`。已存在的标签必须指向指定提交。对缺失附件请求永久、禁止覆盖的预签名地址，独立 PUT 后确认。认证请求不跟随重定向，存储 PUT 不发送 Bearer。
2. 通过 `https://cnb.cool/OpenPAL4/OpenPAL4/-/releases/download/<tag>/<file>` 匿名下载每个指定附件，流式复核大小和 SHA-256。已存在的同名永久附件必须完全一致，发现冲突先停止，不删除或替换。发布并非事务，失败可能留下部分附件；在源包不变的前提下重跑，可补齐缺失项。
3. 仅所有指定附件验证通过后，在临时裸库读取最新 `updates` 树，单独修改根目录 `<channel>.json`，保留其他所有文件。禁止倒退、同序号换包或改写同版清单。相同 JSON 无需再提交。并发更新时停止，从新分支头重试；不强推。
4. 推送后再次核验远端分支头及 `https://cnb.cool/OpenPAL4/OpenPAL4/-/git/raw/updates/<channel>.json` 匿名原文。若此处失败，远端可能已经更新；检查公开内容，等待缓存刷新后重跑原命令，不回滚到旧版。Git 凭据只在远端子进程环境内设置，不改本地 Git 配置。

离线测试（从仓库根进入下列目录，模拟 HTTP 和 Git，不访问远端）：

```text
cd tools/ci
python -B -m unittest test_cnb_release test_switch_release test_switch_home_release test_updates.PublicEndpoints
```
