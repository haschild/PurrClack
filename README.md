# PurrClack 🐱⌨️

> **一款零 Electron、纯原生 Swift + AppKit 的 macOS 敲键盘猫咪桌宠** —— 新增原创三花猫（Calico）、坐垫支点整条脊柱弯曲、3/4 侧身圆柱透视、零 `cmake` 快速编译，并附带开源造猫素材与提示词库 [`cat-kit/`](./cat-kit/)。
>
> *A pure native Swift + AppKit macOS desktop typing-cat companion forked from MIT-licensed [chanke17/KuroCat](https://github.com/chanke17/KuroCat), featuring an original Calico coat, full-spine Line-of-Action bending, cylindrical 3/4 turn perspective, zero-`cmake` fast builds, and an open-source cat-creation toolkit (`cat-kit/`).*

<p align="center">
  <img src="cat-kit/showcase/calico_34turn.png" alt="PurrClack Calico 3/4 Turn Preview" width="46%" />
  <img src="cat-kit/showcase/calico_live.png" alt="PurrClack Calico Idle Preview" width="46%" />
</p>

<p align="center">
  <img src="cat-kit/showcase/calico_style_grid.png" alt="PurrClack 4-Cat Style Comparison Grid" width="94%" />
</p>

---

## ✨ PurrClack 二次开发增强（对比上游 KuroCat）

PurrClack 基于优秀的 MIT 开源项目 [**chanke17/KuroCat**](https://github.com/chanke17/KuroCat)（v1.9.1）进行二次开发，在保留纯原生低占用与全键盘/鼠标实时同步的基础上，重点打磨了以下增强：

| 维度 | 上游 `KuroCat`（v1.9.1） | `PurrClack` 二次开发增强 |
| :--- | :--- | :--- |
| **内置猫咪皮肤** | 黑猫 / 暹罗猫 / 橘白猫（及 `.kurocat` 外挂） | **新增第 4 只原创内置皮肤：三花猫 `calico`**（`builtin:4`，鸳鸯耳、奶油暖白底、不对称橘黑斑块、琥珀金瞳、橘黑双色尾），同步支持睡眠蜷缩动势 |
| **握鼠标与脊柱动势** | 握鼠标时躯干整体平移、手臂线性拉伸 | **原地零漂移**（`targetShiftX = 0`）+ **坐垫支点整条脊柱弯曲**（`spineOffset` 让背廓、花纹、贴纸白边与头部沿同一条圆弧倾倒，彻底消除“头偏背直”与橡胶长臂） |
| **3/4 侧身立体透视** | 平面 2D 左右偏移 | 新增 **`bodyYaw` 弹簧驱动 3/4 侧身**：左侧腰臀自然收窄使左臂成为外轮廓，右侧大背饱满外扩，三花斑块随 `cylindricalBodyX` 产生圆柱面透视与前后双臂立体遮挡 |
| **macOS 编译体验** | 强依赖 `cmake` 与 Universal 双架构编译 | 支持 **`KUROCAT_ARM64_ONLY=1` 零 `cmake` 快速编译**（无 `cmake` 时优雅降级跳过 MediaRemoteAdapter，数秒出包） |
| **二创造猫生态** | 仅代码层维护矢量点集 | 新增开源 [**`cat-kit/`**](./cat-kit/)：**3 步造猫指南 + 中英 AI 生图提示词模板 + 负面避坑清单 + 原型图与 `.kurocat` 模板** |

---

## 🚀 快速开始（macOS）

### 1. 一键编译并运行（Apple Silicon，无需安装 `cmake`）

```bash
git clone https://github.com/haschild/PurrClack.git
cd PurrClack
KUROCAT_ARM64_ONLY=1 bash build.sh && open KuroCat.app
```

> 如需构建 Universal（arm64 + x86_64）通用安装包，去掉环境变量直接运行 `bash build.sh` 即可（若本机已安装 `cmake`，会自动编入 MediaRemoteAdapter 音乐联动模块；未安装则自动降级跳过，不影响主体功能）。

### 2. 首次启动授权（Input Monitoring）

1. 启动后如果猫咪底部出现 **「点击开启全局/游戏键盘监听 🔑」** 提示，点击该提示或前往 **系统设置 → 隐私与安全性 → 输入监控（Input Monitoring）**；
2. 勾选启用 `KuroCat`（即 PurrClack 原生应用包）；
3. 重启应用即可体验全局键盘敲击、鼠标移动与 3/4 侧身跟随效果。

### 3. 切换三花猫皮肤

- 点击顶部菜单栏猫咪图标，或在猫咪窗口上右键 → **外观 / 皮肤** → 选择 **「三花猫」**（`builtin:4`）；
- 也可以直接导入 [`cat-kit/templates/calico.kurocat`](./cat-kit/templates/calico.kurocat) 作为自定义皮肤模板微调。

---

## 🎨 开源造猫素材库 & 提示词包（`cat-kit/`）

想把自己的主子（蓝猫、布偶、奶牛猫、狸花猫、缅因……）也变成桌宠？直接打开 [**`cat-kit/README.md`**](./cat-kit/README.md)：

- 📐 **440×392 构图规范 & Hex 色板体系**：与原生渲染器严丝合缝的坐标、轮廓与色彩标准；
- 🧠 [**`cat-kit/prompts/cat_style_prompt.md`**](./cat-kit/prompts/cat_style_prompt.md)：中英双语、开箱即用的 AI 生图提示词模板 + 负面避坑清单（去粗黑描边 / 去卡通大嘴 / 去亮粉大耳）+ 品种色板槽位；
- 🧩 [**`cat-kit/templates/calico.kurocat`**](./cat-kit/templates/calico.kurocat)：完整三花猫皮肤定义模板；
- 🖼️ **`cat-kit/references/` & `cat-kit/showcase/`**：三花猫 AI 原型参考图与实机多形态展示图。

---

## 🙏 上游来源与致谢（Attribution & License）

- **上游项目**：[**chanke17/KuroCat**](https://github.com/chanke17/KuroCat)（MIT License）
  - 感谢 `chanke17` 打造了如此轻量、丝滑、跨平台的原生猫咪桌宠底座；
  - 本仓库完整保留上游 Git 历史与 `LICENSE` 版权声明。
- **开源协议**：本项目遵循 [**MIT License**](./LICENSE)，欢迎自由二开、制作新猫咪皮肤与分享。

---

## 📝 版本记录

查看完整二开变更历史：[**CHANGELOG.md**](./CHANGELOG.md)
