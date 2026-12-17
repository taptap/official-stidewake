# 九号台  /  STATION 9

2189 年，最后一座山从地图上消失了。九号台听见了海面下的敲门声。驾驶海燕号，沿着断裂的高架驶向潮汐环，找出谁还留在水下。

## 海底四站 · 深蓝裂谷
- 从 GitHub 下载时，请先安装 Git LFS，再克隆仓库。已克隆可运行 `git lfs pull` 获取演示视频和 GLB 美术源文件。Windows 启动前请确认 `Play.ps1` 中的 `$versions` 指向本机 UrhoX Editor 的 `versions` 目录。
- 直接看海底，双击 **Deep.cmd**。默认从末班车站进入水下摄影，不读写存档。按 **U** 在 14 个机位间轮换，第二个看座头鲸，最后六个近看车窗、旧钟、风机、温室、天线和空座。按住右键环视，WASD 移动，E/Q 升降，滚轮变焦，H 隐藏界面，L 开关灯，F4 换时刻。F1 退出到无存档航行。
- 玩救援，双击 **Play.cmd**。到信标 38 米内按 F 下潜。C 下沉，空格上浮，WS 前后，AD 转向。距救生舱 16 米内按 E 取日志，F 回收。四站分别记进度。
- [沉没遗址 · 30 秒实机](docs/Undertide.mp4) · [车站同机位对比（上旧下新）](docs/Undertide-Compare.jpg) · [四站驾驶视角](docs/Undertide-Pilot.jpg) · [潜航操作与制作说明](docs/深蓝裂谷.md)。

## 人物与旧岸重制
九号台的乔岚已换用独立骨骼模型。看[乔岚实机近景](docs/QiaoLan-Close.png)、[眨眼慢放](docs/QiaoLan-Blink.mp4)和[脸部设定](art/cast/QiaoLan/Portrait.png)。慢放以 90 Hz 取样、30 fps 播放，方便看清眼睑和睫毛的动作。

早期版本留档：[两位主角的同机位对照](docs/CastCompare.jpg) 左旧右新，[港口追船对照](docs/HarborCompare.jpg) 上旧下新。另有[实际驾驶](docs/helm.png)、[桥下溢流](docs/cut4.png)、[林澈听筒近景](docs/act3.png)、[乔岚回应](docs/act2.png)。

## 主线与新章 · 第七十三声
- 双击 **Play.cmd**。新航程从九号台的求救信号开始。仓库自带 8 秒实机通话；另行安装完整的授权特写资源后，开场换成 5 秒敲窗与接听，两个种植结局和摄影模式也会使用同一版林澈和乔岚。两版都实时渲染，不需要视频。授权角色模型和贴图不随仓库分发。
- 网页端首次进入时点击接听。接入或通话时按空格、回车或点右上角「跳过」，即可驾驶海燕号去听音浮标。已有存档直接续航。驾驶时按 **K** 或在触屏菜单点「重听通话」重播最近一通，按 J 切换原救援线和姐妹线。
- 第一章「两短一长」驶向听音浮标，减速至 28 km/h 以下，31 米内按 E，按 1、1、2 回敲。第二章「升降索断电」靠近潮汐发电机 45 米内减速按 E，等指针两次通过青色区分别按 E。答错可重试，B 离开再来。
- 第三章「下班的路」驶到救生艇 28 米内减速按 E，拖带穿过两盏蓝灯，再到橙帆浮港 43 米内减速按 E。回敲、并网和接缆后的通话都能边听边开。按 1 或 2 选择种植点，随后点名和一年后画面各 2.5 秒，均可跳过。雷雨中有闪电。
- 双击 Show.cmd 直接进入摄影，不读写玩家存档。按 F6 依次切换 14 个机位，第 11 至 14 个是高架暮潮、末班车站、断环灯室和潮汐环全景。按 H 隐藏界面，F4 换时刻，F5 换雨量。
- 游戏中驾驶时按 F1 进出摄影，WASD 移动，E/Q 升降，Shift 加速，按住右键环视，滚轮变焦。人物机位使用局部坐标。F2 依次选效果并定位，F3 开关，F7 天空，F8 暂停项目海况和动作时间，F9 开关自适应曝光。引擎粒子、云和时域历史仍会更新。
- [旧版 80.5 秒剧情演示](docs/Echoes.mp4) 含结局画面和雷电，不代表当前游玩时长。另有[旧岸片头](docs/Tidewake.mp4)、[技术清单及 14 组对照](docs/技术清单.md)、[性能与验收](docs/导演手册.md)。

## 原救援线
- 本机 Windows 双击 Play.cmd。启动器选取本机版本清单中最新且配套完整的 UrhoX 桌面 Runtime，直接以单机延迟管线运行 scripts/main.lua。依赖本机 UrhoX 安装，首次编译会有短暂停顿。
- 原版 40 秒序章改为驾驶时按 P 选看。空格或回车跳过，返回当前存档。单独观看成片请打开 docs/Tidewake.mp4。片头包含雷电闪光。
- 在青色信标周围 32 米内制动，速度低于 32 km/h 后按 E。三个地点可以任意排序。全部接入后去断环中央，按 1 或 2 作最终选择。结局后按空格继续航行，长按 N 两秒重开并覆盖当前航程。

## 驾驶
- W / S 前进、倒车，A / D 转向。Shift 加速，空格制动。按住鼠标右键环视，滚轮调整距离。
- Q 声呐扫出附近漂流物资，19 米内按 E 打捞。遇到橙帆浮港，在 42 米内按 E 修理和补给，每两个零件自动升一级，最多三级。电量耗尽仍可低速航行，停船回充。淡水耗尽会损伤船体。风暴中高速行驶和碰撞会损伤船体。
- Tab 切换目标，M 开关海图，图中按 1—3 选信标。青色菱形显示目标相对方向。H 隐藏界面，P 重播片头。退格键请拖船带回起点，最多扣一件零件。
- 信标 38 米内按 F 放出潜航器。W / S 前后，A / D 转向，C 下潜、空格上浮，右键环视，L 开关探照灯。下潜至约 20 米，距救生舱 16 米内按 E 提取日志与零件，F 回收。潜航器的活动半径 43 米，90 秒后自动回收。四处日志为支线。
- 单机自动存档。存档位置由 fileSystem:GetAppPreferencesDir("Tidewake","EastSea") 返回，文件名 voyage.json。测试模式单独使用工程缓存，避免影响玩家。

## 工程
- Lua 运行时搭景，场景树随启动创建。编辑器空白场景不代表运行画面。美术源在 art，运行资产在 assets，机制与关卡在 scripts。脚本按米、Y 向上、Z 向前设计。
- 运行时直接加载预生成模型和贴图。仅重建资产时需 Python、NumPy、Numba、SciPy 与 Pillow。从工程根目录运行 `python -B art/petrel.py` 重建海燕号和自遮蔽。art/occlusion.py 将遮蔽值与边缘遮罩打入 UV。模型资源名 Kestrel，旧 Petrel 用于远景船队。
- 用 `python -B art/atoll.py` 重建海上温室楼、植被、码头、溢流、外海楼群和飞艇。脚本也输出 scripts/atoll.lua，包含外海楼群碰撞位置。浮港船体、弧帆、楼体外构件和高架列车由 art/breakwater.py 生成。art/life.py 生成救生舱细节、水母和补给浮标，art/spray.py 生成飞沫粒子种子。art/atmosphere_bake.py 与 art/surface_fields.py 重建云层散射和材质数据。art/city.py 与 art/abyss.py 生成原有城市和海底模型。重新生成会覆盖对应资产和材质索引。
- 港口构件、珊瑚、海草、拱门和水母的远景 LOD 与近景共用顶点，生成器将两级索引写入同一个 `.mdl`。重建时保留 `art/mesh.py` 中按材质筛面的规则，避免误删着色器展开或驱动的几何。
- art/radio.ps1 需用 UTF-8 读取并运行，使用本机 Microsoft Huihui Desktop 合成虚构电台声线。art/score.py 用 SciPy、NumPy 和 ffmpeg 生成音乐、广播混音和音效。重制前需先创建 .cache/look，已有成品无需这些开发依赖。
- 角色重建前先用 `git lfs pull` 取回 `art/cast/` 下的 GLB。`python -B art/linche.py` 生成林澈和共享眼部贴图，`python -B art/qiaolan.py` 生成乔岚，后者另需 `meshoptimizer==0.2.30a0`。`art/portraits.py` 只导出驾驶舱和对应的材质索引。直接游玩无需重建。
- art/stations.py 重建浮标、发电机、叶轮、救生艇和幼树。art/echoes.json 是对白与动作标记源，art/voices.ps1 和 art/dialogue.py 依次生成语音原件、混音及 scripts/lines.lua。
- 在 PowerShell 用 .\Play.ps1 加单个参数复验。-trials 原线，-echo 新章，-screen 摄影与帧时，-pairs 14 组对照，-takes 定机位，-studio 海上摄影，-cast 角色动作，-master 片头，-storyfilm 新片。均使用 .cache/look 作输出目录，测试会覆盖同名测试存档或帧。正式航程不受影响。影片需分别录取，同一批次结束即编码。新片用 python -B art/reel.py 生成 .cache/look/Echoes.mp4，已有同名成片时拒绝覆盖。
- 海底专用参数为 `-undersea -seacheck`、`-reef`、`-seapairs`、`-seafilm`，用途和编码命令见 [深蓝裂谷](docs/深蓝裂谷.md)。
