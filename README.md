<div align="center">
  <img src="docs/images/icon.png" width="104" alt="Snowlit 圣诞老人图标">
  <h1>Snowlit</h1>
  <p>让桌面下起雪，等圣诞老人来发礼物。</p>
  <p><a href="https://github.com/lishuangtong/Snowlit/releases/download/v1.7.1/Snowlit-1.7.1-Windows-Setup.exe"><b>Windows 10 / 11 预览版安装包</b></a>　·　<a href="https://github.com/lishuangtong/Snowlit/releases/download/v3.0.1/Snowlit-3.0.1-Universal.dmg"><b>macOS 13+ 通用版</b></a>　·　<a href="https://github.com/lishuangtong/Snowlit/releases">所有版本与校验值</a></p>
</div>

Snowlit 由[鸽子TechLife](https://github.com/lishuangtong) 基于 [SnowTale](https://github.com/zeyu-snowtale/SnowTale) 独立维护。原作已经有飘雪、积雪、雪人、桌面伙伴和驯鹿雪橇。我在 Mac 版保留了这些互动，又加了一些更好玩的玩法，尤其适合想在副屏养一群企鹅的人。

<p align="center">
  <img src="docs/images/santa.jpg" width="640" alt="巨型圣诞老人双手抛出礼盒的演出预览"><br>
  <sub>礼物雨动画预览 · 实际运行时会叠加在你的桌面上</sub>
</p>

**Mac 版 3.0.1 已发布**　[录屏、左右键操作与伙伴成长指南](RELEASE-3.0.1.md) · [下载 ZIP](https://github.com/lishuangtong/Snowlit/releases/download/v3.0.1/Snowlit-3.0.1-Universal.zip)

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

### macOS 13+ · 3.0.1

1. 退出正在运行的 SnowTale 或旧版 Snowlit。
2. 在 [Mac 发布页](https://github.com/lishuangtong/Snowlit/releases/tag/v3.0.1) 下载通用版 DMG，打开后将 **Snowlit 3** 拖入「应用程序」。也可以下载 ZIP 解压安装。
3. 打开 Snowlit 3，点击菜单栏的 **❄︎**。第一次使用双屏时，在面板右下角点「显示器」。

支持 macOS 13 Ventura 及以上版本，安装包包含 arm64 和 x86_64。没有在所有机型上实测。

#### 从选屏到保存视频

1. 退出旧版，打开 DMG，把 **Snowlit 3** 拖入「应用程序」。也可解压 ZIP 安装。若旧版启用了开机自启，先在旧版关闭，再到新版重新开启。
2. 左击菜单栏雪花，点面板右下角「显示器」，选择要录的屏幕。想边剪辑边展示雪景，就把雪景放在副屏。
3. 点「录屏」，面板自动收起。首次使用请按 macOS 提示允许录屏与系统音频，必要时退出并重开。雪花旁的红点表示录屏会话已开启，启用「减弱动态效果」时红点常亮。
4. 录制中左击雪花，照常切歌、调雪量、增减伙伴、立即铲雪或召唤圣诞老人。再点一次收起面板。只想拍雪景时，可把控制面板拖到另一块屏幕。
5. 点面板中的红色「停止录屏」，或右击雪花选「停止录屏」。正常保存后 Finder 会定位到「影片 → Snowlit」中的 MP4 文件，路径为 `~/Movies/Snowlit/`。

#### 菜单栏雪花怎么用

| 操作 | 功能 |
| --- | --- |
| 左键单击 | 显示或收起完整面板，录制中仍可操作 |
| 右键单击 | 打开快捷菜单，触控板可用辅助点按 |
| 左键双击 | 未录屏时可打开快捷菜单。录屏中请用右键打开菜单 |

**右键快捷菜单的六项功能**

| 菜单项 | 作用 |
| --- | --- |
| 录屏（含系统声音）／停止录屏 | 开始录制雪景所在的整块显示器。录制时此项变红，点它结束并保存 |
| 暂停下雪／继续下雪 | 暂停或恢复雪景动画，录屏仍在继续 |
| 召唤巨型圣诞老人 | 雪景正常运行时立即触发一场礼物雨，无需等到整点。暂停、屏保或全屏隐藏时请先恢复雪景 |
| 整点礼物雨 | 切换整点自动派送，勾选表示开启。关闭后仍能手动召唤 |
| 显示器 | 跟随系统主屏，或按编号、名称和尺寸指定屏幕。录屏时锁定目标，切换前请先停止录制 |
| 退出 Snowlit 3 | 退出应用。正在录制时会先尝试完成文件写入，建议先点停止并确认视频已保存 |

#### 画质、声音与隐私

- 按所选显示器的像素尺寸等比录制，横屏最高 3840 × 2160，竖屏最高 2160 × 3840。小屏幕不强制放大。帧率上限 30 fps，H.264 视频目标码率最高 50 Mbps，AAC 双声道音频。
- 录制范围为整块屏幕，包含其上可见的其他窗口。声音来自整个系统，包括 Snowlit 的歌曲、礼物音效、其他应用和通知声，不录麦克风。只录副屏也可能录到主屏应用的声音。
- 分享前请检查画面中的私人信息，并确认有权分享录入的音乐。安装包只含五首署名的内置曲目和七段礼物音效，不包含个人导入的歌曲或歌单。
- 如果录制目标断开或发生变化，程序会尝试停止录制。长时间录制前建议先试录几秒，检查画面、声音和磁盘空间。

#### 六种桌面伙伴一起长大

在「圣诞伙伴」里开启桌面伙伴，把鼠标移到想放大的那一只身上。**右击伙伴**每次增加原尺寸的 5%，第 10 次为 1.5 倍，第 20 次为 2 倍，继续点击不再增大。按住 **Option（⌥）右击**恢复原大小。每只单独计数，不影响同类伙伴。

从高处松开伙伴，降落伞和伞绳会跟随它的大小。扔出的雪球、堆出的雪人、梯子、头顶礼盒和部分互动特效也会按比例调整。雪球离手后保留当时的大小。

#### 更新后开关已打开，仍然录不了？

本版采用本地签名，未使用 Apple Developer ID 签名或完成 Apple 公证。升级后 macOS 可能仍保留旧版签名对应的录屏授权。

1. 完全退出 Snowlit，确认新版已放进「应用程序」。
2. 打开「系统设置 → 隐私与安全性 → 屏幕与系统音频录制」（部分版本显示为「屏幕录制」）。
3. 选中旧的 Snowlit 授权条目，点「−」移除，再点「＋」添加「应用程序」中的 **Snowlit 3.app**，开启权限并重启应用。
4. 若仍失败，请记录报错、macOS 版本、屏幕分辨率和剩余磁盘空间，方便排查。

#### 使用其他工具录屏与直播

Mac 版从 1.7.2 开始允许录屏工具只读捕获雪景覆盖窗口。鼠标穿透和伙伴互动保持原有行为。共享显示器时，观众也可能看到飘雪和礼物雨。

1. 在 Snowlit 的「显示器」里选好下雪的屏幕，确认桌面上能看见雪花。
2. 在 Recordly、OBS 或 macOS 系统录屏（⌘ ⇧ 5）中选择同一块完整显示器，并确认没有排除 Snowlit。单窗口或单应用采集可能会漏掉独立的雪景层。
3. 如果进入全屏应用后桌面上的雪也消失了，请在「桌面设置」中打开「全屏上方下雪」。

#### 首次打开时，Mac 提示「已阻止 Snowlit」怎么办？

Snowlit 3.0.1 采用本地签名，未使用 Apple Developer ID 签名，也未完成 Apple 公证。如果 macOS 提示无法验证开发者或无法检查 Snowlit 是否包含恶意软件，请先确认安装包来自[本项目的 Mac 发布页](https://github.com/lishuangtong/Snowlit/releases/tag/v3.0.1)，并核对下载文件的 SHA-256 与发布页的 `SHA256SUMS.txt` 一致。仅在你信任来源并确认文件未被篡改时继续。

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
