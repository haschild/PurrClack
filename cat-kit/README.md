# PurrClack 造猫工具包（`cat-kit/`）🎨🐱

> **3 步打造你的专属桌宠猫咪**：从 AI 概念定妆 → 矢量花纹与 `.kurocat` 皮肤 → 编译进原生 macOS 应用并实机验证。

## 目录结构

```text
cat-kit/
├── README.md                        # 本指南（3 步造猫完整流程）
├── prompts/
│   └── cat_style_prompt.md          # 中英对照 AI 生图提示词模板 + 负面避坑清单 + 品种色板槽位
├── templates/
│   └── calico.kurocat               # 三花猫完整 .kurocat 皮肤模板（可直接改色/改点集复用）
├── references/
│   └── calico_prototype.png         # 三花猫 AI 定妆参考原图（构图与风格基准）
└── showcase/
    ├── calico_34turn.png            # 实机 3/4 侧身握鼠标渲染效果
    ├── calico_live.png              # 实机待机渲染效果
    └── calico_style_grid.png        # 4 只猫咪（黑猫/暹罗/橘白/三花）风格一致性对照图
```

---

## 📐 设计规范（动手前必看）

PurrClack 沿用极简扁平绘本风，所有猫咪共享同一套轻量几何比例，确保换肤不破形：

1. **标准画布与构图**：基准逻辑画布 **`440 × 392`**，猫咪端坐于键盘正后方中央，鼠标位于左侧，尾巴自然向右侧翘起。
2. **Hex 色板体系（以三花猫 `calico` 为例）**：
   - `body` / `legs` / `belly` / `paws`：`#F9F3E3`（奶油暖白，避免刺眼纯白 `#FFFFFF`）
   - `earOuter` / 主色块：`#EB8F46`（暖杏橘）
   - 对比色块 / `tailTip`：`#2C2B30`（柔和炭黑，避免死黑 `#000000`）
   - `nose`：`#9C7A6B`（低饱和暖灰粉小三角鼻）
   - `outline`：`#8C7E7280`（半透明柔和暖灰细描边，绝不使用粗黑描边）
   - `whiskers`：`#5A4F48CC` / `crease`：`#8C7E7299`
3. **风格红线**：无粗黑描边、无卡通大嘴（极简小鼻点即可）、无大面积亮粉耳廓、瞳孔大而圆润且保持高辨识度。

---

## 🛠️ 3 步打造你的专属猫咪

### 第 1 步：用 AI 生成定妆参考图

1. 打开 [`prompts/cat_style_prompt.md`](./prompts/cat_style_prompt.md)；
2. 按你的目标猫咪品种替换其中的**品种色板变量槽位**（如英短蓝猫、布偶、奶牛猫、狸花猫）；
3. 放入任意支持参考图的 AI 生图工具（建议附带 `references/calico_prototype.png` 作为风格参考），生成 1 张干净的正面端坐定妆图。

### 第 2 步：转为矢量花纹或 `.kurocat` 皮肤

有两种路线，按需选择：

#### 路线 A：轻量外挂皮肤（无需编译，改 JSON 即可预览）
1. 复制 `templates/calico.kurocat` 为 `my_cat.kurocat`；
2. 修改 `name` 与 `palette` 中的 Hex 颜色；
3. 按坐标系调整 `marks` 里的多边形点集（支持 `space`: `body`、`head`、`rightEar`、`leftEar`、`tail`）；
4. 在应用菜单中导入 `.kurocat` 即可实时加载。

#### 路线 B：编译为内置原生猫咪（推荐，支持完整物理与贴纸白边联动）
1. 编辑 `scripts/generate-coat-patterns.py`：
   - 定义色板常量与花纹函数（参考 `calico_artwork()`，用贝塞尔曲线 `shape(...)` 绘制头/身斑块）；
   - 在 `outputs()` 与 `PALETTES` 中注册你的新皮肤名称；
2. 运行生成器自动同步三端代码与模板：
   ```bash
   python3 scripts/generate-coat-patterns.py
   ```
   该脚本会自动更新：
   - `Sources/CoatPatterns.swift`（macOS Swift 渲染器）
   - `shared/CoatPatterns.hpp`（Windows/Linux 共享头文件）
   - `skins/<your_cat>.kurocat`（独立皮肤模板）
3. 在 `Sources/CatPhysics.swift`、`Sources/CatRenderer.swift` 与 `Sources/AppDelegate.swift` 中为新皮肤注册枚举项、瞳色与睡眠蜷缩联动。

### 第 3 步：一键编译与实机验证

在仓库根目录执行单架构快速编译（无需 `cmake`）：

```bash
KUROCAT_ARM64_ONLY=1 bash build.sh
codesign --verify --deep --strict KuroCat.app
open KuroCat.app
```

**推荐自检清单**：
- [ ] 待机态：耳朵、胡须、胸前双爪、尾巴颜色与比例协调；
- [ ] 握鼠标态：触发 3/4 侧身时，花纹随 `cylindricalBodyX` 自然产生圆柱面透视，无穿帮白缝；
- [ ] 敲键盘态：双爪拍打动作自然，描边无锯齿与溢色。
