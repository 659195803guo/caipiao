# SSQQuant 无线应用内更新 & 免费云端备份指南

本指南只需配一次（约 2 分钟），即可同时打通：
1. **iPhone 软件内一键无线更新**（告别插数据线、告别隔空投送）；
2. **手机 ↔ 免费私有云 / iCloud ↔ Mac 电脑**的购彩记录、概率研究与升级日志双向同步。

---

## 一、App 内一键无线更新与免电脑续签（SideStore 主力 / AltStore 兼容）

以后每次在电脑上帮你升级代码并推送到 GitHub 后，云端会自动发布带有新版本号的 Release 与专属更新源（已补齐 `Camera` / `PhotoLibrary` / `App Groups` 权限声明，消除红字权限警告）。

1. **首次订阅更新源（仅需点 1 次）**：
   - 装好本版 App 后，打开 `SSQQuant` → 切到 **「进化」** 页 → 找到 **「软件无线更新与免电脑续签」** 卡片。
   - 签名商店默认 **「自动识别」**（优先 SideStore，未安装则回退 AltStore），点击 **「订阅 SideStore 更新源」** 即可自动添加专属源。
2. **日后如何一键更新与免电脑续签**：
   - 打开 `SSQQuant` 时会自动静默检测新版；如有新版，「推荐」页顶部会弹出翡翠绿更新条（或去「进化」页点 **「检查更新」**）。
   - **SideStore 用户**：开启本地环回 VPN（`LocalDevVPN` / `StosVPN`）后，点 **「一键更新」** 或 **「打开续签」** 即可脱离电脑在任意 Wi-Fi 完成更新与 7 天续签；完整迁移与快捷指令自动化见 [INSTALL_GUIDE.md](INSTALL_GUIDE.md)。
   - **AltStore 用户**：保持 Mac 上 `AltServer` 运行且同局域网即可无线覆盖更新。
   - 若国内直连 GitHub 较慢，可在卡片输入框填写加速前缀（例如可用的公益代理域名 `https://.../`）。

---

## 二、轨道 1（推荐）：GitHub 免费私有仓库静默双向同步

公开仓库 `caipiao` 只存放代码；你的个人购彩号码、投入金额、Token 与研究报告**必须存放在单独的私有仓库**中。

### 第 1 步：建一个免费私有仓库（1 分钟）
1. 登录 GitHub，右上角 **`+` → `New repository`**。
2. `Repository name` 填 `caipiao-vault`，权限务必选 **`Private（私有）`**，勾选 `Add a README file` 后点创建。

### 第 2 步：生成一个仅限该私有库的细粒度令牌 PAT（1 分钟）
1. 打开 GitHub **Settings → Developer settings → Personal access tokens → Fine-grained tokens → Generate new token**。
2. `Repository access` 选择 **`Only select repositories`** → 只勾选刚建的 **`caipiao-vault`**。
3. `Permissions → Repository permissions` 中找到 **`Contents`**，设为 **`Read and write`**，生成并复制这段 `github_pat_...`。

### 第 3 步：填入手机 App 与 Mac
- **iPhone 端**：打开 `SSQQuant` → **「进化」** → **「免费云端保险库」** → 点 **「配置私有库」**，核对用户名/仓库名（默认 `659195803guo` / `caipiao-vault`），粘贴 PAT 保存（仅加密存入手机 Keychain）。建议开启 **「录单 / 策略升级后自动云同步」**。
- **Mac 端**：在项目目录执行一次初始化（配置存本地 `.vault_config.json`，已加入 `.gitignore` 绝不外泄）：
  ```bash
  python3 scripts/vault_sync.py init --owner 659195803guo --repo caipiao-vault --token github_pat_你的令牌
  ```

---

## 三、轨道 2（零配置备选）：苹果 iCloud 云盘同步

不想折腾私有仓库或当前没挂代理时，随时用苹果自带 iCloud 云盘同步：
- **手机导出**：`SSQQuant` → **「进化」** → 点 **「导出到 iCloud 云盘」**，存到「iCloud 云盘」下任意文件夹（如 `SSQQuant/SSQQuantVault.json`）。
- **Mac 读取**：iCloud 文件会自动同步到 Mac 的 `~/Library/Mobile Documents/com~apple~CloudDocs/...`，Mac 端合并或升级后再点手机 **「从文件合并导入」** 即可无缝回流。

---

## 四、Mac 电脑端一键归档与研究报告

在 Mac 项目根目录随时运行：

```bash
# 1. 拉取手机最新记录 + 按时间戳自动归档 + 生成最新实盘研究报告
python3 scripts/vault_sync.py pull

# 查看报告（含：实盘 vs 理论概率检验、分流派/版本归因、个人选号偏误、500期升级评估）
cat vault_backups/latest_report.md

# 2. 电脑端完成策略迭代或备忘后，一键推回云端供手机同步
python3 scripts/vault_sync.py push --journal-note "电脑端完成实盘归因复盘"
```
