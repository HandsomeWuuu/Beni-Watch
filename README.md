# Beni-Watch

给 Garmin Forerunner 255 做的圣诞表盘。抬腕时，戴红帽子的 Beni 会转一圈、来个空翻，或者两轮贴地左右压腿。每次播放约 3 秒，随后回到笑眼常显画面。

**[观看 30 秒宣传片](https://handsomewuuu.github.io/Beni-Watch/#film)** · **[在线体验 Beni 动画](https://handsomewuuu.github.io/Beni-Watch/)** · [下载表盘 BENI.PRG](https://github.com/HandsomeWuuu/Beni-Watch/releases/latest/download/BENI.PRG) · [离线预览](https://github.com/HandsomeWuuu/Beni-Watch/releases/latest/download/Beni.html) · [实现与编译](docs/implementation.md) · [版本记录](https://github.com/HandsomeWuuu/Beni-Watch/releases)

<p align="center">
  <a href="https://handsomewuuu.github.io/Beni-Watch/"><img src="preview/Beni.gif" width="330" alt="佩戴圣诞帽的 Beni 在圆形表盘中轮播十个动作"></a>
</p>

> 目前只支持 **Forerunner 255 标准版**（设备 ID 为 `fr255`，260 × 260）。255S、255 Music 和 255S Music 需要单独适配。上图是加上表壳的模拟预览，真机每次唤醒只播一段。

## 装到手表

1. 下载上面的 **BENI.PRG**，保持文件名不变。直接安装只需要这个文件。想先试一试，打开[在线预览](https://handsomewuuu.github.io/Beni-Watch/)，点击表盘模拟抬腕，也可以切换动作或拖动时间、电量和步数滑块。
2. 用支持数据传输的 USB 线连接手表。打开手表内部存储的 `GARMIN/APPS`（也可能显示为 `Garmin/Apps`），把 `BENI.PRG` 复制进去。如果已有同名文件，先确认来源并备份。
3. 等待传输完成，断开连接。回到手表时间页，长按左中键 **UP**，进入 **表盘**，用 UP / DOWN 找到 **Beni**，按右上角 **START**，选择 **应用**。[佳明 255 表盘设置说明](https://www8.garmin.com/manuals-apac/webhelp/forerunner255series/ZH-CN/GUID-4E8C0CFC-2252-4FAA-95CE-F99EF767B57D-4630.html)

<details>
<summary>macOS 在 Finder 中看不到手表？</summary>

这款手表可以通过 MTP 传输文件。可以用支持 MTP 的文件管理器复制，也可以用项目中的命令行工具。请先安装 Xcode 命令行工具和 Homebrew，关闭占用手表的其他传输软件。以下命令假设下载的 `BENI.PRG` 在「下载」目录中。

```bash
git clone https://github.com/HandsomeWuuu/Beni-Watch.git
cd Beni-Watch
brew install libmtp
./tools/install-fr255-mac.sh "$HOME/Downloads/BENI.PRG"
```

脚本只接受一台型号和 USB 标识都匹配的 Forerunner 255。它会拒绝覆盖已有的 `BENI.PRG`，传完后重新读取文件并逐字节比较。看到「回读校验一致」后再拔线。安装脚本不会更改系统背光或睡眠设置。

</details>

## Beni 什么时候会动？

系统唤醒表盘时，Beni 按当前时间、电量和步数选择动作。白天三个步数区间都能看到全部九个动作，变化的是起始动作和顺序。换区间或重新加载表盘后，从该组第一个动作开始。

| 条件 | 第一个动作 | 后续抬腕 |
| --- | --- | --- |
| 06:00 至 21:59，电量高于 20%，不足 5,000 步 | 左右压腿 | 轮换九个动作 |
| 同上，5,000 至 9,999 步 | 滑行 | 轮换九个动作 |
| 同上，达到 10,000 步 | 跳跃 | 轮换九个动作 |
| 22:00 至次日 06:00 前，或电量 ≤ 20% | 打盹 | 只播放打盹，优先于步数规则 |

表盘显示 24 小时时间、英文星期、月/日、电量、最近一次有效心率和当日步数。心率缺失时显示 `--`，底部进度条在 10,000 步时填满。数据在手表本地读取，表盘没有联网或上传逻辑。

## 抬腕时 Beni 会动，屏幕却没亮？

动画唤醒和背光由系统分别管理。Beni 的夜间规则只决定播哪个动作。实机上曾出现按 LIGHT 能亮、抬腕有动画但背光没亮的情况，具体原因尚未确认。

- 长按 **UP → 系统 → 背光 → 日常使用 → 抬手显示**，检查是否开启。部分固件将「背光」放在「显示」菜单里。[佳明背光设置](https://www8.garmin.com/manuals-apac/webhelp/forerunner255series/ZH-CN/GUID-CB6E753C-B3B5-452C-8B46-832ACA63C097-779.html)
- 如果只在晚上出现，检查 **系统 → 睡眠模式** 下的时间表、背光与勿扰选项。[睡眠模式说明](https://www8.garmin.com/manuals/webhelp/GUID-676967A0-1B23-4384-9BC9-76F3D643F1C8/EN-GB/GUID-10B3BD3D-5B72-4C4F-9B2D-93432AF67E43.html)
- 保持其他条件一致，换回原厂表盘对照。如果仅在 Beni 上复现，欢迎在 [Issues](https://github.com/HandsomeWuuu/Beni-Watch/issues) 里注明固件版本、发生时段和两种表盘的表现。

## 自己改动作

打开 [Beni.mc](ConnectIQ/source/Beni.mc)，修改 `_cycles` 中的编号即可调整顺序。比如把第一组开头的 `3, 0` 改成 `0, 3`，当天不足 5,000 步时就会先转圈，再左右压腿。编译、模拟器测试、动作编号和资源校验见[开发说明](docs/implementation.md)。

这是以妙动科技 Beni 机器人为灵感的个人作品，与 Garmin 和妙动科技无官方隶属关系。
