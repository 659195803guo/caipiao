# iPhone 17 Pro 安装与 7 天自动续签指南（AltStore Classic）

本指南适用于在 **无需本机安装 Xcode** 的前提下，通过 **GitHub Actions 云端编译 + AltStore Classic（Mac 有线/无线自动续签）** 将原生双色球定量研究 App（**SSQQuant**）与桌面小组件长期安装到 iPhone 17 Pro。

---

## 第 1 步：获取云端编译的 `.ipa` 安装包

1. 打开仓库 GitHub Actions 页面：`https://github.com/659195803guo/caipiao/actions/workflows/build-ipa.yml`
2. 点进最新绿色 ✅ 的 **`Build iOS IPA`** 构建记录。
3. 拉到页面最底部的 **Artifacts** 区域，下载 **`SSQQuant-unsigned-ipa`** 并双击解压得到 **`SSQQuant.ipa`**。

---

## 第 2 步：Mac 与 iPhone 初次配对（仅此一次）

1. 在 Mac 安装并打开免费官方工具 **[AltServer](https://altstore.io)**，在顶部菜单栏菱形图标勾选 **`Launch at Login`**（开机自启）。
2. 用 Type-C 数据线把 iPhone 17 Pro 接入 Mac，解锁手机点击「信任此电脑」。
3. 打开 Mac **访达（Finder）** → 左侧选中你的 iPhone → 勾选 **「连接到 Wi-Fi 时显示此 iPhone」** → 点击右下角 **应用**。
   > 注：只要 Mac（插网线或连 Wi-Fi 均可）与 iPhone 处于同一路由器局域网内，后续即可全自动无线续签。
4. 点击 Mac 顶部 AltServer 图标 → **`Install AltStore`** → 选中你的 iPhone 并登录免费个人 Apple ID。
5. 手机打开 **「设置 → 通用 → VPN 与设备管理」** 信任证书，并在 **「设置 → 隐私与安全性 → 开发者模式」** 打开开关。

---

## 第 3 步：安装 SSQQuant（含桌面小组件）

### 方式 A（推荐，可完整保留桌面小组件）
1. 将 `SSQQuant.ipa` 通过隔空投送发送到 iPhone（若无弹窗，默认保存在「文件 → 我的 iPhone → 下载」）。
2. 打开手机上的 **AltStore** → `Settings` 登录同一个 Apple ID → 切到 **My Apps** 点左上角 **`+`** 号选择 `SSQQuant.ipa`。
3. 当提示包含 App Extensions 时，**务必选择「Keep App Extensions（保留扩展）」**，确保桌面小组件生效。

### 方式 B（Mac 快捷直推更新）
- 按住键盘 **`Option (⌥)`** 点击 Mac 顶部 AltServer 图标 → **`Sideload .ipa...`** → 选中手机与 `SSQQuant.ipa`。
- 日后更新版本直接覆盖安装，**不会丢失**手机里已收藏的选号本、账本与自进化策略记录。

---

## 第 4 步：添加 iPhone 17 Pro 桌面小组件

1. 先打开一次 **`SSQQuant`** 主 App，使其将最新开奖与下期推荐写入共享容器。
2. 回到手机主屏幕，长按空白处 → 左上角 **「编辑 → 添加小组件」**。
3. 搜索 **`SSQQuant`**，选择 **小号（下期最优 6+1 推荐）** 或 **中号（最新开奖 + 下期推荐 + 2026 福运奖状态）** 添加即可。

---

## 第 5 步：7 天自动续签与国内数据源

- **无线自动续签**：只要 Mac 开机（网线连接即可）且手机连接家里同一 Wi-Fi，AltStore 会在后台自动把 App 与小组件续签回 **7 天**。也可在手机「快捷指令 → 自动化」新增每 3 天自动运行 **`AltStore → Refresh All Apps`**。
- **国内免代理抓数**：App 内置全量历史开奖数据，主方案支持国内 5G/Wi-Fi **端侧直连**同步；同时仓库内 [.github/workflows/sync-data.yml](file:///Users/gzg/Desktop/caopiao/.github/workflows/sync-data.yml) 会每周二/四/日 22:00 自动更新 [data/ssq.json](file:///Users/gzg/Desktop/caopiao/data/ssq.json)，可对接国内免费静态托管作为永久兜底源。
