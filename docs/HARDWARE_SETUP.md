# Weather Poetry · AHT20 与 ThinkInk

适用于 `v4_261130`。

**AHT20 测温湿度 → Feather 经 USB 把读数给本地 Jupyter Notebook → Notebook 生成 2–5 行诗 → Processing 排版并发送四色画面 → 墨水屏刷新。**

解压后一起保留三个文件夹。打开 Arduino 草图和 Processing 草图时，也保留各自的同名目录及其内容。

| 打开的文件 | 用途 |
|---|---|
| `arduino/WeatherPoetry_ThinkInk/WeatherPoetry_ThinkInk.ino` | Feather 固件，读取 AHT20、测试墨水屏和接收画面 |
| `notebook/Weather_Poetry_Two_Approaches.ipynb` | 准备语料、设定室温基准并按温度随机重组诗句 |
| `processing/WeatherVersions/WeatherVersions.pde` | 自动读取诗和温湿度，预览、导出并发送画面 |
| `processing/WeatherVersions/data/bridge-config.json` | 两个电脑程序共用的串口设置 |

## 1. 接上 AHT20 和墨水屏

主板选 **Adafruit Feather RP2040 ThinkINK**。温湿度模块是 **Adafruit AHT20**，用 I²C，地址为 `0x38`。最简单的做法是用一根 **4 芯 STEMMA QT** 线连两块板的白色 **STEMMA QT** 插座。用四根线时，按板上丝印接。 [Feather 官方引脚图](https://learn.adafruit.com/adafruit-rp2040-feather-thinkink/pinouts) · [AHT20 接线](https://learn.adafruit.com/adafruit-aht20/arduino)

| AHT20 | Feather RP2040 ThinkInk |
|---|---|
| `VIN` | `3V`（3.3 V） |
| `GND` | `GND` |
| `SDA` | `SDA`（GPIO2） |
| `SCL` | `SCL`（GPIO3） |

照片上的屏背标 `ZJY180384-0352AJH-E5` 对应 **3.52 英寸 384×180 四色墨水屏**（Adafruit #6414，JD79667）。安装或重插前先拔 USB，并断开电池（如果有）。屏的排线触点与标准 Feather 插座相反，接法是 **屏的原装排线 → 随屏 FPC 转接板 → Flex A-B 排线 → Feather 的 24 针插座**。插进 Feather 的一端按官方图让金属触点朝上，插到位后扣紧。 [这款屏与转接件实物图](https://learn.adafruit.com/bare-e-ink-displays-crash-course/3-52-340x180-quad-color-eink) · [产品与背标数据表](https://www.adafruit.com/product/6414)

## 2. 安装 Arduino 库并上传

1. 在 Arduino IDE 2 打开 **Settings / Preferences → Additional Boards Manager URLs**，加入下面的地址。在 **Boards Manager** 搜索并安装 **Raspberry Pi Pico/RP2040/RP2350 by Earle F Philhower, III**。 [Arduino IDE 官方设置](https://learn.adafruit.com/adafruit-rp2040-feather-thinkink/arduino-ide-setup)

   ~~~text
   https://github.com/earlephilhower/arduino-pico/releases/download/global/package_rp2040_index.json
   ~~~

2. 在 **Library Manager** 安装 **Adafruit AHTX0** 和 **Adafruit EPD**（至少 4.6.5），弹窗选 **Install all**，IDE 会装依赖。验证时使用的开发板包是 6.4.0，Arduino 库为 AHTX0 2.0.6 和 EPD 4.6.15。 [AHTX0 安装](https://learn.adafruit.com/adafruit-aht20/arduino) · [Adafruit EPD 版本](https://github.com/adafruit/Adafruit_EPD/releases)
3. 用支持数据的 USB-C 线接 Feather。打开包内 `WeatherPoetry_ThinkInk.ino`，在 **Tools → Board** 选 **Adafruit Feather RP2040 ThinkINK**，**Tools → USB Stack** 用默认 **Pico SDK**。选实际串口后点 **Upload**。
4. 如果首次上传时找不到端口或上传失败，按住 **BOOT**，点按并松开 **RESET**。看到 `RPI-RP2` 磁盘后松开 BOOT，再点 Upload。板子重启后选新出现的串口。 [Feather 的上传和 BOOT 操作](https://learn.adafruit.com/adafruit-rp2040-feather-thinkink/arduino-usage)

打开 **Tools → Serial Monitor**，设为 **115200**。先后发送下面两个大写字母。

| 发送 | 正常时会看到 |
|---|---|
| `T` | 串口给出一行类似 `{"sensor":"AHT20","temperatureC":23.75,"humidityRH":52.40}` 的数据 |
| `D` | 串口先显示 `EPD_TEST`。等屏上出现 `Weather Poetry / ThinkInk` 和白、黑、红、黄四色，串口会回 `EPD_OK` |

每次等墨水屏刷新结束再进行下一步。刷新时可能闪几次，在环境光下看屏幕正面。测试好后点 **Serial Monitor 标签上的 ×**，把端口交给 Notebook。

## 3. 设置串口并启动本地 Notebook

打开 `bridge-config.json`，把 `serial_port` 设为 Arduino IDE 的 **Tools → Port** 显示的端口。macOS 常见 `/dev/cu.usbmodem1101`，Windows 例如 `COM3`。下面是 macOS 的示例，实际以 IDE 显示为准。

~~~json
{
  "manifest_path": "../../notebook/two_approaches_output/processing_bridge.json",
  "serial_port": "/dev/cu.usbmodem1101"
}
~~~

在项目根目录 **v4_261130** 打开终端。第一次安装 Python 依赖和准备英文词性模型时需要联网。

**macOS 终端**

~~~bash
python3 -m venv .venv
.venv/bin/python -m pip install -r notebook/requirements.txt
.venv/bin/python -m jupyterlab
~~~

**Windows PowerShell**

~~~powershell
py -3 -m venv .venv-win
.\.venv-win\Scripts\python.exe -m pip install -r .\notebook\requirements.txt
.\.venv-win\Scripts\python.exe -m jupyterlab
~~~

在 JupyterLab 打开 `notebook/Weather_Poetry_Two_Approaches.ipynb`，点 **Run → Run All Cells**。第一次先保留实测调用的注释，等词库和 `processing_bridge.json` 生成。该文件记录同一个 Python 环境，Processing 用它运行桥接脚本。

## 4. 采一笔温湿度，把诗送上屏

1. 在 **Processing 4（Java Mode）** 打开包内的 `WeatherVersions.pde`，点 **Run**。
2. 在 Notebook 中找到 **设定室温基准 T₀**。让传感器在展示地点达到稳定室温后，取消 `room_baseline_c = calibrate_room_temperature()` 的注释并运行这一格。程序取 5 笔读数的中位数。
3. 在 **AHT20 采集（实测温湿度）** 单独运行下面这行。每次采一笔，Notebook 会生成一首 2–5 行的诗，并写入 `live_poem.json`。

   ~~~python
   sample = capture_poem()
   ~~~

4. T₀ 设置好后，在 Notebook 第 12 节运行 `start_auto_weather()` 所在的自动采样格。Processing 底部显示 **AHT20 AUTO**。连续两笔读数进入新档后会换诗并刷屏。要暂停自动采样，单独运行 `stop_auto_weather()`。
5. 点一下 Processing 预览窗口，按 **S** 会按当前温度档换一首，再保存成 384×180 PNG 并发给墨水屏。刷新中会等这一帧完成，再送最新的一首。按空格可在预览里另换一首。`V` 换版式，`F` 换字体。`1–4` 分别锁定晴、云、雨、雪，`0` 回到自动。**Enter** 发送当前选好的诗、图案和字体。

实测温度低于 T₀ + 1°C 时选 `quiet`，从 T₀ + 1°C 到低于 T₀ + 2°C 时选 `gentle`，达到 T₀ + 2°C 时选 `bright`。温度低于或等于 T₀ − 1°C 时自动用雪点阵，其余 quiet 档用云，gentle 用雨，bright 用晴。随机生成的诗会在部分行末加入 `, . ? !`。换场地后重新设定 T₀。

## 卡在哪一步就查哪一项

| 看到的情况 | 下一步 |
|---|---|
| `T` 回 `AHT20_READ_FAILED` | 检查 STEMMA QT 插头是否插实，或核对 `3V / GND / SDA / SCL` 四根线 |
| `D` 后屏上没出现测试图 | 断电核对屏背标、FPC 转接板和排线触点朝向，再重新上电发送 `D`。若串口也卡在 `EPD_TEST`，重点检查排线锁扣与接触 |
| `Resource busy` 或 `Access is denied` | 关闭 Serial Monitor / Serial Plotter，等 Processing 刷完屏，再采样 |
| Notebook 打印诗，Processing 还显示 `SIMULATED WEATHER` | 检查运行的 `.ipynb` 和 `.pde` 是否来自同一个解压目录。确认 `processing/WeatherVersions/data/live_poem.json` 已生成 |
| Processing 提示设置端口或找不到 Python | 核对 `bridge-config.json` 的 `serial_port`，从安装依赖的终端启动 JupyterLab 并 Run All 后，再按 S |
| Processing 底部显示 `ThinkInk error` | 看 Processing IDE 底部控制台的具体错误。若提示刷新超时，回到第 2 步单独验证 `D` |

## 素材

Notebook 沿用 Mabel Powers 的动物故事语料。想换素材时，编辑 Notebook 第 2 节的 `text`，再 Run All。 [*Stories the Iroquois Tell Their Children*（1917，Project Gutenberg #22096）](https://www.gutenberg.org/ebooks/22096)

Processing 使用系统字体作为后备。原有的三款可选字体及作者见 `processing/WeatherVersions/data/fonts/FONT-SOURCES.md`。
