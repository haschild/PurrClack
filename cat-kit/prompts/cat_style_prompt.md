# PurrClack AI 造猫提示词模板（中英对照）

> 用于生成与 PurrClack（及 KuroCat / Clack Clack）完全一致的**极简扁平绘本风桌宠猫咪**定妆图。生成后可直接作为描摹参考，转入 `scripts/generate-coat-patterns.py` 或 `.kurocat` 皮肤。

---

## 1. 通用可复用模板（含变量槽位）

将 `{{...}}` 替换为你的目标猫咪特征即可直接复制使用。

### English Prompt (Recommended for Best Style Consistency)

```text
Minimalist flat 2D vector illustration of a cute chubby {{BREED_NAME}} cat sitting upright behind a compact mechanical keyboard with a small wireless mouse on the left, matching the exact clean sticker-art aesthetic of a macOS desktop typing pet.
Canvas framing: centered full-body front view, 440x392 proportion, generous clean solid off-white background (#ECEEE8).
Coat & Colors:
- Base fur: {{BASE_COLOR_NAME}} ({{BASE_HEX}})
- Primary markings: {{PRIMARY_MARK_DESC}} in {{PRIMARY_HEX}}
- Secondary markings: {{SECONDARY_MARK_DESC}} in {{SECONDARY_HEX}}
- Ears: {{EAR_DESC}}
- Eyes: large round expressive {{EYE_COLOR_NAME}} eyes ({{EYE_HEX}}) with vertical oval black pupils
- Nose: tiny subtle muted triangle dot ({{NOSE_HEX}}), no drawn mouth
- Tail: curving gently to the right, {{TAIL_DESC}}
Line & Shading style:
- Ultra-clean soft thin warm-gray outline ({{OUTLINE_HEX}}), zero harsh black borders
- Pure flat color blocks with crisp smooth vector curves, no painterly texture, no 3D gradients, no realistic fur strands
- Cute stubby front legs resting neatly on the top edge of the compact white-and-charcoal keyboard with yellow accent keys (ESC and Enter)
- Three short minimal whisker lines on each cheek
```

### 中文提示词（适合国内生图模型或双语理解模型）

```text
极简扁平 2D 矢量插画，一只圆润可爱的{{品种名称}}端坐在紧凑型机械键盘正后方，键盘左侧放着一只白色无线鼠标，严格保持 macOS 桌面打字猫（贴纸绘本风）的干净视觉风格。
构图比例：正面居中全身端坐，440x392 横版构图，四周留白，纯色浅米灰背景（#ECEEE8）。
毛色与特征：
- 底色毛发：{{底色描述}}（{{BASE_HEX}}）
- 主斑块/花纹：{{主斑块位置与形状}}，颜色 {{PRIMARY_HEX}}
- 次斑块/花纹：{{次斑块位置与形状}}，颜色 {{SECONDARY_HEX}}
- 耳朵：{{耳朵配色描述}}
- 眼睛：大而圆润的{{瞳色}}眼睛（{{EYE_HEX}}），黑色竖椭圆瞳孔
- 鼻子：极小、低饱和的倒三角小鼻点（{{NOSE_HEX}}），不画嘴巴
- 尾巴：自然向右侧翘起，{{尾巴配色描述}}
线条与上色规范：
- 极细、柔和的暖灰色外轮廓线（{{OUTLINE_HEX}}），禁止粗黑描边
- 纯扁平色块 + 顺滑矢量曲线，无厚涂笔触、无 3D 立体阴影、无写实毛发细节
- 两只圆润小前爪搭在紧凑白灰机械键盘上沿（键盘带暖黄色 ESC 与 Enter 点缀键）
- 脸颊两侧各三条极简短胡须
```

---

## 2. 负面避坑清单（Negative Prompt / Guardrails）

务必在生图时加入以下负面约束，否则极易偏离原生桌宠风格：

### English Negative Prompt
```text
thick black outline, bold comic ink border, cartoon wide open mouth, smiling cat mouth, big bright pink inner ears, 3D render, realistic fur texture, photorealistic, anime cel-shading gradients, heavy drop shadow, cluttered desk background, text, watermark, extra paws, deformed keyboard
```

### 中文负面约束要点
- ❌ **无粗黑描边**：粗黑漫画外框会破坏轻盈感，与原生细描边格格不入；
- ❌ **无卡通大嘴 / 微笑猫嘴（`:3` / `ω`）**：保留极简小鼻点即可，表情靠眼睛与微倾姿态传达；
- ❌ **无大面积亮粉耳廓**：内耳不要画刺眼荧光粉或超大粉色三角形；
- ❌ **无写实毛发与复杂光影**：拒绝 3D 渲染、毛绒笔刷、复杂高光与杂乱桌面背景。

---

## 3. 完整示范：三花猫（Calico）实战 Prompt

> 对应参考图：[`../references/calico_prototype.png`](../references/calico_prototype.png)

```text
Minimalist flat 2D vector illustration of a cute chubby Japanese calico cat sitting upright behind a compact mechanical keyboard with a small wireless mouse on the left, clean macOS desktop typing-pet sticker aesthetic.
Canvas framing: centered full-body front view, 440x392 proportion, clean solid off-white background (#ECEEE8).
Coat & Colors:
- Base fur: warm cream white (#F9F3E3)
- Primary markings: asymmetric warm amber-orange patch (#EB8F46) covering the left forehead, left ear, and a rounded spot on the left flank
- Secondary markings: deep charcoal-black patch (#2C2B30) covering the right forehead, right ear, and a rounded patch on the right hip
- Ears: mismatched ears — left ear amber-orange (#EB8F46), right ear charcoal-black (#2C2B30), no bright pink inner ears
- Eyes: large round expressive golden-amber eyes (#F5B82E) with vertical oval black pupils
- Nose: tiny subtle warm taupe triangle dot (#9C7A6B), no drawn mouth
- Tail: curving gently to the right, amber-orange base (#EB8F46) transitioning cleanly to a charcoal-black tip (#2C2B30)
Line & Shading style:
- Soft thin warm-gray outline (#8C7E72), zero harsh black borders
- Pure flat color blocks, smooth vector curves, no realistic fur texture, no 3D shading
- Stubby cream front paws resting neatly on the compact white-and-charcoal keyboard with yellow ESC and Enter accent keys
- Three short minimal dark-taupe whisker lines on each cheek
```

---

## 4. 热门品种色板替换速查表（直接套槽位）

| 猫咪品种 | `BASE_HEX` | `PRIMARY_HEX` | `SECONDARY_HEX` | `EYE_HEX` | 特征提示词补充 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **三花猫 (Calico)** | `#F9F3E3` 奶油白 | `#EB8F46` 暖杏橘 | `#2C2B30` 柔和炭黑 | `#F5B82E` 琥珀金 | 鸳鸯耳（左橘右黑）、不对称额头/腰臀斑块、橘黑双色尾 |
| **英短蓝猫 (British Shorthair)** | `#7C8794` 柔和蓝灰 | `#66707D` 深蓝灰背影 | `#A8B1BC` 浅灰胸腹 | `#E8A838` 铜金色 | 脸颊更圆润（发腮感）、耳朵略小间距宽 |
| **奶牛猫 (Tuxedo)** | `#F7F6F2` 暖白 | `#2B2B30` 炭黑头罩/燕尾背 | `#2B2B30` 黑色尾巴 | `#A8D84E` 橄榄绿 | 正面倒 V 白脸、黑背白胸（燕尾服效果）、白手套爪 |
| **布偶猫 (Ragdoll)** | `#F7F3EC` 象牙白 | `#8C7462` 暖海豹棕重点色 | `#B8A494` 浅棕过渡 | `#5AB2F5` 冰蓝色 | 双耳/脸周倒 V 重点色、蓬松暖棕尾、清澈蓝眼 |
| **中华狸花 (Dragon Li)** | `#B8A896` 暖棕灰 | `#4B433B` 深褐虎斑条纹 | `#EFEAE0` 浅米白胸腹 | `#8CC63F` 翠绿色 | 额头经典 “M” 字纹、背部与尾巴等距深褐环纹 |
