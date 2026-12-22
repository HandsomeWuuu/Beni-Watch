# 从三维动作到 255 表盘

[返回安装说明](../README.md) · [表盘逻辑](../ConnectIQ/source/Beni.mc) · [帧表](../ConnectIQ/source/BeniImages.mc) · [位图资源](../ConnectIQ/resources/drawables/)

<p align="center"><img src="../preview/Beni-moves.gif" width="460" alt="转圈、轮子贴地左右压腿、前空翻和后空翻的对比"></p>

## 1. 离线制作动作

电脑端先为头、身体和两侧轮腿设计关键帧。左右压腿时先固定两只轮子的位置，再用 70 mm 和 75 mm 两段连杆反求关节角度，让身体交替向两侧倾斜。前后空翻共用起跳和落地节奏，机身绕横轴旋转的方向相反。圣诞帽的绒球跟着动作摆动。

通过正交投影、深度缓冲和 4 倍超采样生成 170 × 118 的角色画面。每个 RGB 通道取 0、85、170 或 255，共 64 种颜色。10 段动作都从同一个待机姿态开始，3 秒后回到原位。每段按 100 ms 采样，算上收尾帧共 31 个位置。310 个位置去重后只需 280 张姿态图。

仓库包含编译表盘所需的全部位图和索引。三维模型、原始照片和制作环境不随仓库分发。打开[在线预览](https://handsomewuuu.github.io/Beni-Watch/)，选中动作后点击「慢放」，即可逐个观察姿态。也可以下载 [Beni.html](https://github.com/HandsomeWuuu/Beni-Watch/releases/latest/download/Beni.html) 离线使用。预览的时间和健康数据都是演示值。

## 2. 在手表上播放

1. `onExitSleep()` 读取当前时间、步数和电量，按组选择动作，并启动间隔 100 ms 的定时器。每组首个动作和后续顺序由 `_cycles` 决定。
2. `tick()` 用实际经过的毫秒数除以 100 得到帧序号。即使某次回调延迟，也会跳到当前应显示的姿态。目标为每秒 10 帧，实际帧率受设备调度影响。
3. `drawPose()` 清空从 (45, 87) 开始的 170 × 118 区域，按当前索引加载裁去黑边的 PNG。偏移量打包为 `x × 256 + y`，绘制时分别取高位和低八位。分钟不变时，动画中间帧只重画这个区域。
4. 到 3 秒时停止定时器，恢复第 0 帧。最后一个采样点与第 0 帧相同。`onEnterSleep()` 和 `onHide()` 也会停止定时器。常显阶段由系统发起刷新。

| 编号 | 动作 | 编号 | 动作 |
| --- | --- | --- | --- |
| 0 | 转圈 | 5 | 左右摆肩 |
| 1 | 前空翻 | 6 | 歪头 |
| 2 | 后空翻 | 7 | 滑行 |
| 3 | 左右压腿 | 8 | 跳跃 |
| 4 | 正面点头 | 9 | 打盹 |

改动夜间或低电量触发条件时，请同步修改 `Beni.mc` 的 `onExitSleep()` 和网页里的 `select()`。网页上的连播、慢放和手动选动作仅用于演示。

## 3. 编译与模拟

在 [Garmin SDK Manager](https://developer.garmin.com/connect-iq/sdk/) 安装 Connect IQ SDK 和 Devices 中的 **Forerunner 255** 机型包。本版使用 SDK 9.3.1。准备好 Java 环境和自己的开发者签名密钥，将密钥保存在仓库外。

**VS Code** 安装 Garmin Monkey C 扩展，打开包含 `monkey.jungle` 的 [ConnectIQ](../ConnectIQ/) 目录，运行 `Monkey C: Verify Installation`。首次开发可用 `Monkey C: Generate a Developer Key` 生成密钥。执行 `Monkey C: Build for Device`，选择 `fr255`。

**命令行** 将 SDK 的 `bin` 目录加入 PATH，使 `monkeyc`、`connectiq`、`monkeydo` 可用。从仓库根目录执行以下命令，将密钥路径替换为自己的绝对路径。

```bash
export CIQ_KEY="$HOME/.garmin/developer_key.der"
./tools/build-fr255.sh
connectiq
# 等待模拟器启动后运行
monkeydo build/BENI.PRG fr255
```

在模拟器中切换高低功耗模式，检查唤醒和回到常显的过程。建议用 05:59 / 06:00、21:59 / 22:00、20% / 21%、4,999 / 5,000 步和 9,999 / 10,000 步测试分组边界。

真机安装见[首页](../README.md)。macOS 下运行 `./tools/install-fr255-mac.sh` 会使用刚编译出的 `build/BENI.PRG`。安装脚本会检查设备和文件传输结果，请自行核对输入文件来源。

## 4. 核对每一帧

以下检查只依赖 Python 3 和 Pillow，无需手表或 SDK。

```bash
python3 -m venv .venv
.venv/bin/python -m pip install Pillow
.venv/bin/python tools/check-poses.py
```

脚本从网页内嵌的图集和帧表读取参考图，再按 Monkey C 的资源编号和坐标还原每帧，逐像素比较。同时检查左右压腿的第 4 至 27 帧，两轮底部都应落在角色区域的第 108 行（从 0 计）。它不测试设备帧率、续航或背光。

## 5. 更新在线预览

修改 `preview/Beni.html` 或 `preview/media/` 并推送到 `main` 后，[发布工作流](../.github/workflows/pages.yml) 会把网页复制为 `index.html`，并一起部署宣传片和海报。访问 [宣传片直达链接](https://handsomewuuu.github.io/Beni-Watch/#film) 会直接打开播放器，普通预览页在点击播放后才加载视频。可以在 [Actions](https://github.com/HandsomeWuuu/Beni-Watch/actions/workflows/pages.yml) 查看进度或手动重新部署。更新网站不会替换已发布的手表安装包。
