# iOS 仓输入法 (Hamster) + macOS 鼠须管 (Squirrel) 仓颉5 配置记录

> 目的：记录本次为 iPhone（仓输入法/Hamster）配置仓颉5输入方案与键盘的全过程改动，便于人和 AI 后续复用、排错、恢复。  
> 日期：2026-12-14（会话整理）  
> 范围：**不包含皮肤包背景图同步**（仅保留配色方案与键盘/方案配置）。

---

## 1. 最终状态（当前生效目标）

### 1.1 输入方案（手机 + Mac 同步）
- 方案：`cangjie5`（仓颉五代）
- 词典：`cangjie5_8105.dict.yaml`（通用规范汉字 8105 子集，按大陆字频排序）
- 排序：固定按字频（`sort: by_weight`），关闭用户词动态调频
- 通配（漏码）：使用 `z` 作为通配符（`derive` 规则），支持 1 个缺失码位（不含首码）
- 反查：**已关闭** `reverse_lookup_translator`（避免拼音反查混入候选、影响字序）
- 注释：输入包含 `z` 时显示 `后续字根提示〔完整字根〕`；不含 `z` 时保持原有后续字根提示

### 1.2 iOS 仓输入法键盘（Hamster）
- 自定义键盘名：`仓颉`
- 按键显示：主显示仓颉字根，字母小号显示在下方（`swipe down display: true`）
- 布局风格：紧凑清晰（`buttonInsets` 缩小、底行职责明确）
- 底行：`123 / 空格(左滑=左移,右滑=右移) / ，(上滑=。) / ABC / 换行`
- 退格：上滑“重输”
- 配色：已配置多套（含 `cangjie_forest_male` 森林男生风配色）

---

## 2. 关键改动清单（What changed）

### 2.1 手机（Hamster / Rime）
- 新增/替换 `Rime/cangjie5_8105.dict.yaml`（8105 子集 + 频率权重）
- 修改 `Rime/cangjie5.custom.yaml`（词典、通配、排序、注释、关闭反查、挂 lua filter）
- 新增 `Rime/lua/cangjie5_comment.lua`（含 z 时显示完整字根）
- 修改 `Rime/hamster_keyboards.yaml`（仓颉键盘布局）
- 修改 `Rime/hamster_color_schemas.yaml`（配色方案，含森林男生风）
- 修改 `Rime/hamster.custom.yaml`（`keyboard.useKeyboardType: "仓颉"`、配色、键盘）

### 2.2 Mac（Squirrel / Rime）
- 复制到 `~/Library/Rime/`：
  - `cangjie5_8105.dict.yaml`
  - `cangjie5.custom.yaml`
  - `lua/cangjie5_comment.lua`
- 清理 `~/Library/Rime/build/` 中 cangjie5 旧构建产物后重新部署

---

## 3. 最终文件（本仓库快照）

```text
files/
  rime/
    cangjie5.custom.yaml          # Rime 方案补丁（手机/Mac 通用）
    cangjie5_8105.dict.yaml       # 8105 仓颉5码表（按字频）
    lua/
      cangjie5_comment.lua        # 含 z 时显示完整字根注释
  hamster/
    hamster_keyboards.yaml        # iOS 仓输入法键盘布局（仓颉）
    hamster_color_schemas.yaml    # iOS 仓输入法配色方案
    hamster.custom.yaml           # iOS 仓输入法综合配置快照
```

---

## 4. 核心配置说明（Why / How）

### 4.1 为什么用 8105 子集
- 全量仓颉5单字很多（约 7.5 万字级别），通配展开后 prism 体积会明显膨胀。
- 用户目标是“漏码可查到常用字”，因此采用 **通用规范汉字 8105** 子集（实现上由 8105 词表字符集过滤得到 8,060 字 / 8,773 条编码记录）。
- 效果（手机实测）：`cangjie5_8105.prism.bin` 从约 7.46MB 降到约 1.03MB（同方案开启 z 通配时）。

### 4.2 通配（z）规则
在 `cangjie5.custom.yaml` 中通过 `speller/algebra` 添加 derive 规则（只替换 1 个中间码段，非首码）：

- 2码：`x z`
- 3码：`x z x` / `x x z`
- 4码：`x z x x` / `x x z x` / `x x x z`
- 5码：`x z x x x` / `x x z x x` / `x x x z x` / `x x x x z`（按当前规则覆盖情况）

当前实际规则（与仓库文件一致）：
- `derive/^([^z]{1})[^z]+([^z]{1})$/$1z$2/`
- `derive/^([^z]{1})[^z]+([^z]{2})$/$1z$2/`
- `derive/^([^z]{1})[^z]+([^z]{3})$/$1z$2/`
- `derive/^([^z]{2})[^z]+([^z]{1})$/$1z$2/`
- `derive/^([^z]{2})[^z]+([^z]{2})$/$1z$2/`
- `derive/^([^z]{3})[^z]+([^z]{1})$/$1z$2/`

说明：这是“同方案内联通配”方案（用户选的 1 号方案），不是独立 `cangjie5_wildcard` 前缀方案。

### 4.3 排序策略（固定字频）
- `translator/enable_sentence: false`
- `translator/enable_user_dict: false`
- `translator/enable_encoder: false`
- `translator/encode_commit_history: false`
- 词典 `sort: by_weight`，候选按大陆字频权重固定排序

### 4.4 含 z 时显示完整字根
- 通过 `lua_filter@*cangjie5_comment` 实现
- 含 `z`：注释显示 `后续字根提示〔完整字根〕`（若有后续提示）
- 不含 `z`：不改写注释（保留 Rime 原本后续字根提示）
- 依赖：`rime_api.get_user_data_dir()` 可读取 `cangjie5_8105.dict.yaml`（或回退 `cangjie5.dict.yaml`）

### 4.5 反查关闭（重要排错点）
现象：Mac 上出现“繁体字混入/字序看起来不对”。  
根因：仓颉5原生 `reverse_lookup_translator`（拼音反查）仍启用，导致候选混入反查结果。  
处理：在 `cangjie5.custom.yaml` 显式覆盖：

```yaml
engine/translators:
  - punct_translator
  - table_translator
```

（不包含 `reverse_lookup_translator`）

---

## 5. 恢复/复用步骤（Recovery）

### 5.1 Mac（Squirrel）
1. 备份 `~/Library/Rime/`
2. 复制本仓库 `files/rime/` 下文件到 `~/Library/Rime/`
3. 删除 `~/Library/Rime/build/` 中旧的 `cangjie5*` 构建产物（至少 cangjie5 / cangjie5_8105）
4. 重新部署（可用命令）：
   ```bash
   "/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel" --reload
   ```
5. 验证：输入 `a z`（含 z）应显示完整字根注释；输入 `k` 不应混入拼音反查繁体候选

### 5.2 iPhone（仓输入法 Hamster）
1. 备份 Rime 目录（Hamster 内置备份或 Wi‑Fi 拷贝）
2. 复制本仓库 `files/rime/` 到手机 `Rime/`
3. （如需同款键盘/配色）再复制 `files/hamster/` 对应文件到手机 `Rime/`
4. 清理 `Rime/build/` 中 `cangjie5*` / `cangjie5_8105*` 构建产物
5. 在仓输入法中执行“RIME 重新部署”
6. 键盘布局选择“仓颉”（`keyboard.useKeyboardType: "仓颉"`）

---

## 6. 手机端操作备注（本次实际方式）

- 通过仓输入法 Wi‑Fi 上传（FileBrowser 风格接口）访问手机 `Rime/` 目录进行上传/删除。
- 本次会话中手机地址示例：`http://192.168.101.4/`（局域网临时地址，可能变化）。
- 若 Wi‑Fi 上传端口/页面关闭，需在手机上重新打开“Wi‑Fi 上传方案”。

---

## 7. 已知问题与结论（Troubleshooting）

### 7.1 `speller/wildcard` 原生方案（失败）
- 尝试过在 schema 中启用 `speller/wildcard: '*'/'z'` 并重建。
- 结果：可部署，但输入 `a*` 无候选。
- 结论：当前方案/引擎组合下不可用（与 rime-cangjie 相关 issue 结论一致：需 prism lookup 层支持）。

### 7.2 Lua 过滤器不生效（Hamster）
- 现象：`TEST` 注释不出现。
- 原因：Lua 写法/挂载方式不匹配。
- 解决：改为 `lua_filter@*cangjie5_comment` + 模块式 `M.init / M.func`（与 flypy 风格一致），生效。

### 7.3 “码表乱了/繁体混入”（Mac）
- 现象：`k` 出现 `開` 等不该出现的繁体候选，且字序异常。
- 原因：误回滚配置后重新启用了 `reverse_lookup_translator`（拼音反查混入）。
- 解决：再次关闭反查并重新部署。

### 7.4 键盘高度（Hamster 自定义键盘）
- 现象：修改 `rowHeight` 后视觉变化不明显/无效。
- 结论：该版本对自定义键盘 `rowHeight` 支持不稳定（按内置格式试过仍不生效）；键盘布局已加载，但高度可能由 App 默认规则控制。

### 7.5 真背景图皮肤包（未采用）
- 尝试过基于手机现有皮肤包结构做“森林背景图”皮肤包，背景生效但会引入原皮肤布局/版权信息，不适合当前仓颉布局。
- 当前采用：**仓颉森林男生风配色方案**（无背景图）。

---

## 8. 给 AI 的快速恢复提示（Short prompt）

当用户说“恢复我那套仓颉 z 通配 + 8105 固定字频 + 含 z 显示完整字根 + 关闭反查”时，优先检查：
- `cangjie5.custom.yaml` 是否包含：`translator/dictionary: cangjie5_8105`、6 条 z derive、`engine/translators` 仅 `punct_translator/table_translator`、`lua_filter@*cangjie5_comment`
- `lua/cangjie5_comment.lua` 是否为模块式 `M.init/M.func`
- `cangjie5_8105.dict.yaml` 是否为 `sort: by_weight`
- 是否清理了 `build/` 中旧的 `cangjie5*` 后重新部署

