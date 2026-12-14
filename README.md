<div align="center">
  <img src="docs/images/icon.png" width="104" alt="Snowlit 圣诞老人图标">
  <h1>Snowlit</h1>
  <p>让桌面下起雪，等圣诞老人来发礼物。</p>
  <p><a href="https://github.com/lishuangtong/Snowlit/releases/download/v1.7.1/Snowlit-1.7.1-Windows-Setup.exe"><b>Windows 10 / 11 预览版安装包</b></a>　·　<a href="https://github.com/lishuangtong/Snowlit/releases/download/v1.7.2/Snowlit-1.7.2-Universal.dmg"><b>macOS 13+ 通用版</b></a>　·　<a href="https://github.com/lishuangtong/Snowlit/releases">所有版本与校验值</a></p>
</div>

Snowlit 由[鸽子TechLife](https://github.com/lishuangtong) 基于 [SnowTale](https://github.com/zeyu-snowtale/SnowTale) 独立维护。原作已经有飘雪、积雪、雪人、桌面伙伴和驯鹿雪橇。我在 Mac 版保留了这些互动，又加了一些更好玩的玩法，尤其适合想在副屏养一群企鹅的人。

<p align="center">
  <img src="docs/images/santa.jpg" width="640" alt="巨型圣诞老人双手抛出礼盒的演出预览"><br>
  <sub>礼物雨动画预览 · 实际运行时会叠加在你的桌面上</sub>
</p>

## 软件截图

<p align="center">
  <img src="docs/images/windows-night.png" width="48%" alt="Windows 雪夜面板与播放列表">
  <img src="docs/images/windows-desktop.png" width="48%" alt="Windows 铲雪车与屏保设置"><br>
  <sub>Windows · 雪夜与桌面设置</sub>
</p>

<details>
<summary>查看 Windows 桌面伙伴面板和礼物雨画面</summary>

<img src="docs/images/windows-friends.png" width="480" alt="Windows 六种桌面伙伴的数量调节">
<img src="docs/images/windows-show.png" width="840" alt="Windows 礼物雨渲染预览">

</details>


<p align="center">
  <img src="docs/images/night.png" width="48%" alt="Mac 雪夜与音乐面板">
  <img src="docs/images/friends.png" width="48%" alt="Mac 圣诞伙伴面板"><br>
  <sub>macOS · 雪夜与圣诞伙伴</sub>
</p>

[下载 PNG 图标](docs/images/icon.png) · [Windows ICO](Windows/Snowlit.ico) · [Mac ICNS](assets/Snowlit.icns)

## 先试试这三个按钮

点击 Mac 菜单栏的雪花或 Windows 任务栏托盘里的 Snowlit 图标，三个模式就在插画下方。

| 想做什么 | 点哪里 | 会发生什么 |
| --- | --- | --- |
| 安静工作 | 🌙 安静模式 | 音乐暂停，铃声和礼物音效静音，雪照常下。 |
| 现在就过圣诞节 | 🎉 一键嗨起来 | 播放当前歌曲，来一阵大雪，再召唤一次巨型圣诞老人。 |
| 离开电脑一会儿 | 🏡 屏保模式 | 默认空闲 1 分钟后进入木屋屏保。移动鼠标或按键退出。在「桌面设置」可改为 30 秒、1、3、5 或 10 分钟。 |

只想收礼物？直接点底部的「召唤圣诞老人」。不想每小时被打扰，关掉旁边的「整点礼物雨」就好。

## 和原作相比，增加了哪些玩法？

下面以 macOS 版为准，对照的是 [SnowTale 的 55524eb 版本](https://github.com/zeyu-snowtale/SnowTale/tree/55524ebb2b6dee7c82551109753477957b56e139)。

| 原作已有 | Snowlit 的改动 |
| --- | --- |
| 圣诞老人乘驯鹿雪橇飞过，沿途撒礼物 | 增加独立的巨型圣诞老人演出。眨眼、弯腰、挥手，分 5 波抛出最多 60 个礼盒，配上 7 段合成音效。可以整点触发，也能手动召唤。 |
| 六种桌面伙伴，每种最多 3 只，总共最多 14 只 | 取消固定数量上限。点击 ＋ / − 增减 1 只，按住 Shift 点击增减 10 只。点击名字可清空同类伙伴。数量越多，电脑负担越大。 |
| 默认在主屏显示雪景 | 可指定一块显示器，让主屏工作、副屏下雪。断开副屏时暂回主屏，重连后恢复。切屏会清空当下的积雪和礼物。 |
| 菜单栏控制面板 | 重绘图标与顶部插画，按「雪夜」「圣诞伙伴」「桌面设置」分组。拖动插画可跨屏移动面板，双击复位。面板位置和下雪的屏幕可以分开选。 |
| 内置音乐、导入本地歌曲 | 修复导入后歌名与点击播放的曲目不一致的问题。列表可滚动，重复导入同一文件会选中已有曲目。 |
| 自动铲雪、首页手动出车、四款铲雪车 | 在「桌面设置」也能立即出车，增加定时倒计时和铲雪进度。关闭自动铲雪仍可手动出车。 |
| 木屋屏保与空闲计时 | 把屏保、静音和音乐演出做成三个一键切换的模式。 |

<details>
<summary>查看桌面设置和铲雪车面板</summary>

<img src="docs/images/desktop.png" width="584" alt="桌面设置中的铲雪车涂装、速度、立即铲雪和倒计时">

</details>

## 安装

### Windows 10 / 11 · 1.7.1 首个预览版

1. [下载安装程序](https://github.com/lishuangtong/Snowlit/releases/download/v1.7.1/Snowlit-1.7.1-Windows-Setup.exe)，运行后会在桌面和开始菜单创建快捷方式。也可下载 [免安装 ZIP](https://github.com/lishuangtong/Snowlit/releases/download/v1.7.1/Snowlit-1.7.1-Windows.zip)，完整解压后运行 Snowlit.exe。程序依赖 .NET Framework 4.6.2 或更高版本，安装包未签名。
2. 拖动顶部插画移动面板，用底部「显示器」选择下雪的屏幕。关闭面板后，单击托盘图标重新打开。退出或卸载前请在托盘菜单选择「退出 Snowlit」。
3. Windows 版有三种模式、巨型圣诞老人与礼物雨、音乐和音效、六种伙伴、驯鹿及四款铲雪车。桌面动画允许鼠标穿透，雪堆在桌面底部。窗口边缘积雪、滚雪球堆雪人和拖拽伙伴目前仅限 Mac。音频播放取决于系统解码器。屏保仅展示画面和时间，不会锁屏。

### macOS 13+ · 1.7.2

1. 退出正在运行的 SnowTale 或旧版 Snowlit。
2. 在 [Mac 发布页](https://github.com/lishuangtong/Snowlit/releases/tag/v1.7.2) 下载通用版 DMG，打开后将 **Snowlit** 拖入「应用程序」。也可以下载 ZIP 解压安装。
3. 打开 Snowlit，点击菜单栏的 **❄︎**。第一次使用双屏时，在面板右下角点「显示器」。

支持 macOS 13 Ventura 及以上版本，安装包包含 arm64 和 x86_64。没有在所有机型上实测。

#### 录屏与直播

Mac 版从 1.7.2 开始允许录屏工具只读捕获雪景覆盖窗口。鼠标穿透和伙伴互动保持原有行为。共享显示器时，观众也可能看到飘雪和礼物雨。

1. 在 Snowlit 的「显示器」里选好下雪的屏幕，确认桌面上能看见雪花。
2. 在 Recordly、OBS 或 macOS 系统录屏（⌘ ⇧ 5）中选择同一块完整显示器，并确认没有排除 Snowlit。单窗口或单应用采集可能会漏掉独立的雪景层。
3. 如果进入全屏应用后桌面上的雪也消失了，请在「桌面设置」中打开「全屏上方下雪」。

#### 首次打开时，Mac 提示「已阻止 Snowlit」怎么办？

Snowlit 1.7.2 采用本地签名，未使用 Apple Developer ID 签名，也未完成 Apple 公证。如果 macOS 提示无法验证开发者或无法检查 Snowlit 是否包含恶意软件，请先确认安装包来自[本项目的 Mac 发布页](https://github.com/lishuangtong/Snowlit/releases/tag/v1.7.2)，并核对下载文件的 SHA-256 与发布页的 `SHA256SUMS.txt` 一致。仅在你信任来源并确认文件未被篡改时继续。

1. 从「应用程序」尝试打开 Snowlit。出现上述提示后，关闭提示框。
2. 打开 ** 菜单 → 系统设置 → 隐私与安全性**，向下滚动到 **安全性**。
3. 找到 **已阻止“Snowlit”以保护 Mac** 这一行，点击右侧的 **仍要打开**。按系统提示验证身份，再点击 **打开**。只需为 Snowlit 单独确认，无需更改上方的应用来源设置。

<img src="docs/images/macos-open-anyway.png" width="760" alt="Mac 系统设置的隐私与安全性页面，Snowlit 被阻止提示右侧的仍要打开按钮">

> **请注意**　如果提示应用「已损坏」「将损坏你的电脑」、检测到恶意软件，或校验值不一致，请停止安装。详见 [Apple 关于在 Mac 上安全打开应用的说明](https://support.apple.com/zh-cn/102445)。

#### 使用提示

- 音乐按文件路径保存，移动文件或换电脑后需要重新导入。
- 屏保只显示动画，不能代替系统锁屏。
- 这个版本沿用上游的设置标识和单实例锁，部分偏好会共用。若旧版设置过开机自启，请先在旧版关闭，再到 Snowlit 中开启。

## 从源码运行

Windows 请安装 NSIS 3，使用 PowerShell 运行 `./Windows/build.ps1`，生成文件在 `dist`。也可以在 Actions 手动运行 Windows build and smoke test。

Mac 需要 macOS 和 Xcode 命令行工具。在仓库根目录执行以下命令。

```sh
# 编译并运行
zsh build.sh

# 运行测试
zsh Tests/run.sh

# 构建通用版应用、DMG、ZIP 和 SHA-256 校验文件
zsh package-release.sh "$PWD/dist"
```

打包脚本会替换指定目录中的同名应用和安装包。内置音效已随仓库提供，只有重新生成音效时才需要 Python 和 NumPy。

## 原作、版权与致谢

感谢 [zeyu-snowtale/SnowTale](https://github.com/zeyu-snowtale/SnowTale) 的作者与贡献者，以及原作致谢的 [yike-shi/WINTER_IS_COMING](https://github.com/yike-shi/WINTER_IS_COMING)。Snowlit 是独立衍生版本，更新和问题反馈由本仓库维护。

代码采用 [MIT 许可证](LICENSE)。保留上游版权声明 **Copyright (c) 2026 Shi Yike** 和 **Copyright (c) 2026 SnowTale Contributors**。再分发时请保留完整版权声明与许可文本。

内置的五首音乐由 [Kevin MacLeod](https://incompetech.com/) 创作，采用 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) 许可。曲目、文件来源和修改说明见 [NOTICE.md](NOTICE.md)。

Snowlit 维护者：[鸽子TechLife](https://v.douyin.com/llSXBPzpKzI/) · [www.lishuangtong.com](https://www.lishuangtong.com)

## ☕ 打赏

如果 Snowlit 让你的桌面多了一点圣诞节的快乐，欢迎请我喝杯咖啡。谢谢你支持 Snowlit 的后续开发！

以下打赏由 Snowlit 维护者 **鸽子TechLife** 收取。

<p>
  <a href="docs/images/support/wechat.png"><img src="docs/images/support/wechat.png" width="300" alt="微信支付打赏二维码"></a>
  <a href="docs/images/support/alipay.png"><img src="docs/images/support/alipay.png" width="300" alt="支付宝打赏二维码"></a>
</p>
