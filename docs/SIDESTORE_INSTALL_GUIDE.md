# iPhone 17 Pro 零本机 Xcode 安装与 7 天全自动续签指南

本指南帮助你通过 **GitHub Actions 免费云端打包 + SideStore 手机端签名 + iOS 快捷指令自动续签**，在不占用 Mac 十几 GB 硬盘安装 Xcode 的前提下，将原生双色球定量研究 App（**SSQQuant**）长期稳定安装到你的 iPhone 17 Pro 上。

---

## 第 1 步：云端免费编译未签名 `.ipa`

1. 在 GitHub 上新建一个仓库（公开或私有均可，GitHub Actions 对公开仓库完全免费，私有仓库每月也有 2,000 分钟免费额度）。
2. 将 `/Users/gzg/Desktop/caopiao` 整个目录推送到该仓库的 `main` 分支。
3. 打开仓库网页的 **Actions** 标签页，等待 **`Build iOS IPA`** 工作流跑完绿灯（通常 3–5 分钟，期间会自动跑完 `SSQCore` 单元测试并把最新 3,500+ 期历史数据打进包内）。
4. 在工作流底部的 **Artifacts** 区域点击下载 **`SSQQuant-unsigned-ipa`**，解压后即可得到 `SSQQuant.ipa`（也可以直接用 iPhone Safari 打开下载）。

---

## 第 2 步：在 iPhone 17 Pro 通过 SideStore 安装

1. 确保 iPhone 上已按 SideStore 官方教程完成一次性配对（[https://sidestore.io](https://sidestore.io)）。
2. 将 `SSQQuant.ipa` 传到 iPhone「文件」App（隔空投送 AirDrop 或 iPhone Safari 直接下载）。
3. 打开 **SideStore** → 左上角 **`+`** 号 → 选择 `SSQQuant.ipa`。
4. 弹窗提示包含 App Extension（桌面小组件 `SSQWidgetExtension`）时，**务必选择「保留扩展 / Keep App Extensions」**，否则无法添加桌面小组件。
   > 名额提示：免费个人 Apple ID 最多同时激活 3 个侧载 App。`SSQQuant`（含桌面小组件）+ `SideStore` 共仅占 **2 个槽位**，完全够用。
5. 安装完成后回到桌面，打开 **「设置 → 通用 → VPN 与设备管理」** 信任你的个人证书即可启动 App。

---

## 第 3 步：配置 7 天永不掉签「全自动续签」

1. 打开 iPhone 自带 **「快捷指令」App** → 底部 **「自动化」** → 右上角 **`+`**。
2. 选择触发条件：**「特定时间」**（如每 3 天或每周一/四早上 `08:30`），勾选 **「立即运行」**。
3. 操作添加：搜索 **SideStore** → 选择 **`Refresh All Apps`（刷新全部应用）**。
   - 若担心未连接 Wi-Fi 或未开启 SideStore 本地配对 VPN，可在动作前加一步「获取网络详细信息 / 等待 Wi-Fi」，确保回家连上 Wi-Fi 时全自动静默续签（全程无需开电脑！）。

---

## 第 4 步：国内免费抓取与备选静态 JSON 兜底（零费用）

- **主方案（开箱即用）**：App 内置全量 3,540 期离线数据，点右下角绿色刷新按钮即可在 **国内 5G/Wi-Fi 下直连 `500.com` 与福彩官网**同步最新开奖，完全不依赖任何代理或云端服务器。
- **备选方案（国内免费静态 JSON 兜底）**：
  - 本仓库自带 `.github/workflows/sync-data.yml`，每周二、四、日 22:00 自动更新 [data/ssq.json](file:///Users/gzg/Desktop/caopiao/data/ssq.json)。
  - 你可以将该仓库的 `data/` 目录免费绑定到 **腾讯云 EdgeOne Pages**、**阿里云 ESA Pages** 或同步到 **GitCode**，拿到一个国内免代理 `https://.../ssq.json` 地址，填入 App「进化 → 国内免代理数据源与备份」的镜像地址栏中，即可作为永久兜底源。
