# 3rd/ 第三方库登记表

> 目标（见 issue #2）：第三方库统一收口到本目录，与 DuiLib 核心源码解耦；
> 每库一目录 + `LOCAL_CHANGES.md` 差异记录，便于日后评估回归标准版本
> 或与上游（xfcanyue/DuiLib_DuiEditor）对照合并。
> 现阶段**不追求**换用 xmake-repo 标准包——魔改/接入方式先原样记录。

## 核心库构建实际依赖（根 xmake.lua）

| 目录 | 库 | 版本 | 接入方式 | target |
| --- | --- | --- | --- | --- |
| `pugixml/` | pugixml | 1.11 | **独立编译单元**：`pugixml.cpp` 由本 target 编译（Windows 用 `PUGIXML_WCHAR_MODE`，SDL 用 UTF-8），`StdAfx.h` 只 include 头 | static |
| `nanosvg/` | nanosvg + raster | 上游 2013-14 快照 | header-only（IRender.cpp 单 TU 实现） | DuiLib |
| `stb/` | stb_image / stb_image_write | v2.28 / v1.16 | header-only（IRender.cpp 单 TU 实现） | DuiLib |

pugixml 自 2026-09 起为独立 TU（`DuiLib/**.cpp` glob 不含它，实现不进
DuiLib 库文件）；独立构建保留 `pugixml` 库名，嵌入宿主时改用 `duilib_pugixml`，
避免与宿主的 pugixml 冲突。nanosvg/stb 由 `IRender.cpp` 相对路径引用，不另建全局 target。

## 构建门控（2026-09，含文档更正登记）

核心库支持无 ATL 组件构建（详见 `docs/KNOWN_ISSUES.md` #20）：

- `DUILIB_NO_IMAGEBOXEX`：剔除 `CImageBoxExUI`（atlimage.h 依赖）；
- `DUILIB_NO_ACTIVEX`：剔除 `CFlashUI` / `CWebBrowserUI`（atlconv/atlcomcli 依赖）。

**文档更正**：原 04 号架构文档/KNOWN_ISSUES #20 备注认为仅
`DUILIB_NO_IMAGEBOXEX` 即可无 ATL 全量构建——实测不成立（Flash/WebBrowser
同样依赖 ATL，且 ImageBoxEx 门控暴露 UIMsgWnd/UIFile/UIApplicationWin32
等处的隐藏传递依赖），已按实际情况一并落地。xmake 开关
`--no_imageboxex=y` / `--no_activex=y`（默认全关，行为与既往一致）。

## xrepo 化核对结论（2026-09-11，逐项带证据）

### nanosvg —— 裁决 (b)：保留 vendored + 差异登记（换包=回归安全修复）

- 仓内 memcpy 边界修复（`nsvg__createGradient`：`memcpy(grad->stops,…)` 前加
  `if (nstops > 0)`，源自上游 DuiLib 仓库 PR#11）经 git 核实为仓内副本相对
  继承快照的**唯一**改动（逐字节 diff 仅此 1 处 hunk）。
- 上游 memononen/nanosvg **master 分支（2026-09-11 抓取）该处 memcpy 无
  任何 bounds check**；xrepo `nanosvg` 包唯一版本 `2022.07.09`
  （钉 commit `7e37e00`）**同样无该检查**（同日抓取核对）。
- ⇒ 换 xrepo 会丢失安全修复；且上游久未发版，无升级收益。保留 vendored。

### stb —— 裁决 (c)：暂缓换包（内容已与 xrepo 对齐，换包零内容风险，但改构建模型）

- 仓内 `stb_image.h` v2.28 / `stb_image_write.h` v1.16 与
  nothings/stb@`5736b15` **逐字节一致**（仅 CRLF 行尾差异；该 commit 即
  xrepo `stb` 包 `2023.01.30` 版本所钉 commit，2026-09-11 本地 clone 核对）。
- 换 xrepo 无任何内容收益（字节一致）；但会引入 configure 期网络依赖并
  改变包含路径约定，与 mlaunch 经 submodule 源码编译的消费方式冲突，
  超出本次"内容保持"重构边界。**暂缓**，留待集成后由使用方独立评估。
- 届时核对要点已注销于 `stb/LOCAL_CHANGES.md`。

### 编码登记更正（本次核对顺带发现）

三库 LOCAL_CHANGES 原记载"仅 UTF-8 BOM"**不实**：实测 pugixml /
nanosvg / stb 各源文件**均无 BOM**，实际差异为 **CRLF 行尾**
（继承自仓库 34cf1e3 前后的历史处理）。各 LOCAL_CHANGES.md 已更正。

## 上游合并策略（各库一节，随差异登记更新）

| 库 | 库文件魔改 | fork 侧偏移点（与上游/宿主合并时的全部触点） |
| --- | --- | --- |
| `pugixml/` | **命名空间重命名 `pugi`→`ui_pugi`**（~16 处标识符，见 `pugixml/LOCAL_CHANGES.md`；归零路径亦登记） | ① `DuiLib/StdAfx.h` 接入段（去 `PUGIXML_HEADER_ONLY`，约 5 行）；② 根 `xmake.lua` `target("pugixml")`（static + `PUGIXML_WCHAR_MODE`）。库文件整体替换时需重放重命名 |
| `nanosvg/` | **memcpy 边界检查修复**（上游 DuiLib 仓库 PR#11 继承，见 `nanosvg/LOCAL_CHANGES.md`） | `Render/IRender.cpp` 的 `NANOSVG*_IMPLEMENTATION` 单 TU 接入段 |
| `stb/` | 零魔改（与上游 5736b15 逐字节一致，见「xrepo 化核对结论」） | 同上（`STB_IMAGE*_IMPLEMENTATION` 单 TU 接入段） |

## 构建排除清单（单一事实源）

> 本节是"哪些源码/目录被核心构建排除"的**唯一权威清单**。
> 根 `xmake.lua` 的 `remove_files` 与注释只保留一句话理由 + 指回本节；
> 宿主（mlaunch `DuiLibLite`）同步 `remove_files` 时**以本节为准**。

**维护规则**（双向约束）：

1. 变更根 `xmake.lua` 的 `remove_files` / 门控开关 ⇒ **同一提交**内更新本节；
2. 变更本节 ⇒ 同一提交内核对 `xmake.lua` 与 `docs/KNOWN_ISSUES.md`；
3. 宿主侧（mlaunch）增删排除项时，先比对本节确认 fork 侧是否同步变更；
4. 涉及 `3rd/` 目录分类变化的，同步更新上方登记表与对应 `LOCAL_CHANGES.md`。

| 排除项（`xmake.lua` remove_files） | 性质 | 理由 |
| --- | --- | --- |
| `DuiLib/**/*Sdl.cpp`、`DuiLib/**/*SDL.cpp` | 真排除（不编译） | SDL 后端源码：头文件在 `#ifdef DUILIB_SDL` 之外无条件包含 SDL 头，非 SDL 构建必须整组排除 |
| `DuiLib/**/*Win32.cpp`、`DuiLib/Render/*_gdi.cpp`、`*_gdiplus.cpp` | SDL 构建排除 | Linux/macOS/Android 使用 SDL 实现，不编译 Win32 与 GDI 后端；同时关闭下列两组 ATL 控件 |
| `DuiLib/Utils/UIDataExchange.cpp` | 真排除（不编译） | 依赖旧式数据绑定组件与 ATL `CString`，核心渲染不需要；宿主按需自带 |
| `DuiLib/Utils/unzip.cpp` | **仅防双编译**（代码实际在库里） | 事实更正（2026-09）：该文件被 `Core/UIFile.cpp` **文本 `#include`**，随 UIFile TU 一起编译进库——它是 repackaged zlib 子集、自包含，并无外部 zlib 依赖；remove_files 仅防止 glob 把它再编译一遍造成符号冲突。原注释"宿主按需自带 zlib"有误 |
| `DuiLib/Control/UIImageBoxEx.cpp`（SDL 或 `--no_imageboxex=y`） | 条件排除 | ATL 门控，见上方「构建门控」与 KNOWN_ISSUES #20 |
| `DuiLib/Control/UIFlash.cpp`、`UIWebBrowser.cpp`（SDL 或 `--no_activex=y`） | 条件排除 | 同上 |

`3rd/` 目录与核心构建的关系分类（核心依赖 / 应用层自取 / 暂不迁移）
见前文三张登记表，与此处排除清单互为补充：前者管"库在哪、谁用"，
本节管"哪些文件不进核心编译单元"。



| 目录 | 库 | 使用方 | 说明 |
| --- | --- | --- | --- |
| `CxImage/` | CxImage | DuiEditor / Demos（VS 工程） | 核心 Render/Control/Utils 零引用；VS vcxproj 路径绑定，暂不动 |
| `scintilla/` | Scintilla | DuiEditor 编辑器（VS 工程） | 同上 |
| `SDL/` `SDL_gfx/` `SDL_image/` `SDL_ttf/` | SDL3 全家 | SDL 后端 / DuiPreviewer | Win32 构建整体排除；externals 由脚本拉取（`SDL编译说明.txt`） |

## 应用目录内嵌、暂不迁移

- `DuiScript/angelscript/` — AngelScript 脚本引擎，仅 DuiScript 插件 DLL
  使用（VS 工程路径绑定），与核心库无关。迁移应随 DuiScript 的现代化
  一起做，此处仅登记。

## 迁移历史

- 2026-08：pugixml / nanosvg / stb 自 `DuiLib/Utils/` 迁入（PR #3，
  issue #2）。此前 `3rd/SDL*`、`CxImage`、`scintilla` 为上游原有布局。
- 2026-09：pugixml 由 header-only（StdAfx.h 全 TU 内联）转为独立编译
  单元（本目录 `pugixml.cpp` 经根 `xmake.lua` target 编译）。**宿主以
  glob 方式编 DuiLib 源码的，必须同步编译 `3rd/pugixml/pugixml.cpp`**，
  详见 `pugixml/LOCAL_CHANGES.md`。
