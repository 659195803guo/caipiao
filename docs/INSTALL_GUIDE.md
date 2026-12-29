# iPhone 17 Pro 安装、免电脑续签与应急过渡指南（SideStore 主力 + Xcode 应急）

本指南采用 **「双轨免断档方案」**：
- **平时主力：`SideStore`（完全免费 · 脱离电脑）** — 首次用 Mac 配对生成一次 Pairing File 后，以后在**任何地点、任意 Wi-Fi** 开启本地环回 VPN 即可在手机上独立续签与无线 OTA 更新（完整保留桌面小组件）。
- **特殊应急：`Xcode` 原地覆盖过渡（完全免费 · 零丢数据）** — 当苹果临时调整服务器接口导致 SideStore / AltStore 出现 `-20970` 等登录故障时，用官方 Xcode + 一键脚本原地覆盖续签主 App，**100% 保留选号本、实买账单与快照**；等 SideStore 修复后再原地切回并恢复小组件。

---

## 一、主力方案：SideStore 零丢数据迁移与免电脑续签

> [!IMPORTANT]
> **零丢数据铁律（从旧 AltStore 切换到 SideStore）**：
> 1. **绝对不要卸载**手机上现有的 `SSQQuant`！只需卸载过期的 `AltStore`（免费 Apple ID 最多同时装 3 个 App，腾出 1 个名额即可）。
> 2. 在 SideStore 里登录**与原来 AltStore 完全相同的 Apple ID**。
> 3. 覆盖安装 `SSQQuant` 时务必选择 **`Keep App Extensions（保留扩展）`**，这样既 100% 保留所有本地记录，又让桌面小组件继续生效。

### 第 1 步：首次安装 SideStore 并导入 Pairing File（仅需电脑 1 次）
1. 前往官方站点 [sidestore.io](https://sidestore.io) 或 GitHub Releases 按最新指引安装 `SideStore` 到 iPhone，并生成该设备的 Pairing File（`.mobiledevicepairing`）导入 SideStore。
2. 手机「设置 → 通用 → VPN 与设备管理」信任证书，「设置 → 隐私与安全性 → 开发者模式」保持开启。
3. 在手机安装 **本地环回 VPN** 工具（`LocalDevVPN` 或 `StosVPN`，或按 SideStore 文档导入 WireGuard 本地 `.conf` 配置）。
   - *说明*：这类 VPN 只在手机内部建立本地环回通道，**不走任何外部服务器、不影响正常上网和国内直连**。

### 第 2 步：订阅专属更新源并原地覆盖 `SSQQuant`
1. 开启本地环回 VPN 并连接任意 Wi-Fi；
2. 打开 `SideStore` → 登录**同一 Apple ID**；
3. 点底部 **`Sources` → 右上角 `+`**，填入本仓库专属源地址（也可直接在新版 App 的「进化」页一键点 **「订阅 SideStore 更新源」**）：
   ```text
   https://github.com/659195803guo/caipiao/releases/download/latest/altstore-source.json
   ```
   > 本源已补齐 `Camera` / `PhotoLibrary` / `App Groups` 权限声明（`appPermissions`），不会再弹出红色权限警告。
4. 安装 `SSQQuant` 时如提示包含 App Extensions，务必选 **`Keep App Extensions`**。

### 第 3 步：手机端全自动 7 天续签（彻底脱离电脑）
打开 iPhone 自带 **「快捷指令」App → 底部「自动化」→ 右上角 `+`**：
- **触发条件**：`特定时间`（例如每 3 天或每天 22:00，选择 **「立即运行」**，关闭运行前询问）
- **依次添加 4 个操作**：
  1. `设定 VPN` → **连接** `LocalDevVPN`（或 `StosVPN`）
  2. `等待` → **2 秒**
  3. `SideStore` → **`Refresh All Apps`**
  4. `设定 VPN` → **断开** `LocalDevVPN`

以后只要手机连着任意 Wi-Fi（家里、公司、酒店都行），完全不用开电脑即可永久续签。

---

## 二、应急方案：Xcode 一键原地过渡（苹果 `-20970` 接口抽风时使用）

当 SideStore / AltStore 因苹果接口临时变更而无法登录（如 `-20970`）时，用苹果官方 Xcode 直接签名**不受任何第三方认证限制**：

1. **首次安装 Xcode（仅需一次）**：
   - Mac App Store 直达：<https://apps.apple.com/app/xcode/id497799835>
   - 或 Apple Developer 官网下载：<https://developer.apple.com/download/all/?q=Xcode>
   - 装好后打开一次 Xcode，同意协议，在 **Xcode → Settings → Accounts** 登录你**之前的同一个免费 Apple ID**。
   - 在终端执行一次切换到完整 Xcode：
     ```bash
     sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
     ```
2. **运行仓库一键应急脚本**（自动检测 `xcodegen`、参数化 Bundle ID 为 `com.personal.ssqquant.app.<TEAM_ID>`，与 AltStore/SideStore **逐字符一致**）：
   ```bash
   ./scripts/xcode_emergency.sh
   ```
   - 应急工程会暂时移除免费账号不支持的 App Groups 与 Widget 扩展，因此**主 App 100% 原地保留 `Documents/SSQQuant/` 下的全部选号本、实买账单和快照**。
3. **在 Xcode 中点 2 下恢复手机 App**：
   - 用数据线连接 iPhone，顶部设备栏选中你的 iPhone；
   - 按 **`Cmd + R`（或左上角 ▶ Run）** 编译并原地覆盖安装到手机。
4. **故障恢复后切回 SideStore**：
   - 等 SideStore 发布修复版后，直接打开手机 `SideStore`（开启本地环回 VPN）对 `SSQQuant` 点更新/覆盖安装并选 **`Keep App Extensions`**，**桌面小组件与免电脑续签立即全部恢复**，数据零丢失！

---

## 三、添加桌面小组件（SideStore / AltStore 模式）

1. 先打开一次 **`SSQQuant`** 主 App，将最新开奖与下期推荐写入共享容器。
2. 回到手机主屏幕，长按空白处 → 左上角 **「编辑 → 添加小组件」** → 搜索 **`SSQQuant`** 添加小号或中号组件。

---

## 四、备选方案（折叠）：AltStore Classic（需 Mac 同局域网）

<details>
<summary>点击展开：AltStore Classic 安装与无线续签</summary>

1. 在 Mac 安装 [AltServer](https://altstore.io) 并勾选 `Launch at Login`。
2. 首次用数据线连接 iPhone，在访达选中 iPhone 勾选「连接到 Wi-Fi 时显示此 iPhone」。
3. 点击 AltServer 图标 → `Install AltStore` → 选择 iPhone 并登录免费 Apple ID。
4. 手机打开 `SSQQuant` →「进化」→ 签名商店选 **AltStore**（或保持「自动识别」）→ 点「订阅 AltStore 更新源」即可。

</details>

---

## 五、国内免代理数据源

- App 内置全量历史开奖数据，支持国内 5G/Wi-Fi **端侧直连**同步；
- 仓库内 [.github/workflows/sync-data.yml](file:///Users/gzg/Desktop/caopiao/.github/workflows/sync-data.yml) 每周二/四/日 22:00 自动更新 [data/ssq.json](file:///Users/gzg/Desktop/caopiao/data/ssq.json)，可对接国内免费静态托管作为永久兜底源。
