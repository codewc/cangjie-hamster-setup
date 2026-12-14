# iOS 仓输入法 (Hamster) + macOS 鼠须管 (Squirrel) 仓颉5 配置记录

> 记录本次为 iPhone（仓输入法/Hamster）和 Mac（鼠须管/Squirrel）配置仓颉5 输入方案的改动，便于人和 AI 后续复用、排错、恢复。  
> 日期：2026-12-14  
> 状态：**可用（手机+Mac 已同步）**  
> 说明：**不包含皮肤包背景图**（仅包含配色方案、键盘布局、Rime 方案配置）。

---

## 目录

- [1. 最终效果](#1-最终效果)
- [2. 仓库文件说明](#2-仓库文件说明)
- [3. 核心配置（可直接复用）](#3-核心配置可直接复用)
- [4. 恢复步骤（Mac / iPhone）](#4-恢复步骤mac--iphone)
- [5. 验证清单](#5-验证清单)
- [6. 维护与复用（进阶）](#6-维护与复用进阶)
- [7. 排错记录（本次实际踩坑）](#7-排错记录本次实际踩坑)
- [8. AI 快速恢复指令](#8-ai-快速恢复指令)

---

## 1. 最终效果

### 1.1 输入方案（Rime / 仓颉5）
- 方案：`cangjie5`（仓颉五代）
- 词典：`cangjie5_8105.dict.yaml`
  - 基于通用规范汉字（8105）筛选
  - 单字条目：`8773`
  - `sort: by_weight`（按大陆字频权重固定排序）
- 通配（漏码）：使用 `z` 作为通配符（`speller/algebra` derive 规则）
  - 支持 1 个漏码位（中间位，不替首码）
  - 同方案内联生效（输入时直接混合候选）
- 反查：**关闭** `reverse_lookup_translator`（避免拼音反查混入候选、影响字序）
- 注释显示（Lua）：
  - 输入**包含 `z`**：显示 `后续字根提示〔完整字根〕`（或完整字根）
  - 输入**不包含 `z`**：保留 Rime 默认后续字根提示

### 1.2 iOS 仓输入法（Hamster）键盘
- 布局名：`仓颉`
- 按键：主显仓颉字根，字母副显在下方
- 风格：紧凑清晰（小间距、底行职责明确）
- 底行：`123 / 空格(左滑=左移,右滑=右移) / ，(上滑=。) / ABC / 换行`
- 退格：上滑“重输”
- 配色：包含多套浅色方案 + `仓颉·森林探险(男生)`（森林绿配色，无背景图）

---

## 2. 仓库文件说明

| 文件 | 用途 | 目标位置 |
|---|---|---|
| `files/rime/cangjie5.custom.yaml` | 仓颉5 方案补丁（词典/通配/排序/注释/关反查） | Mac: `~/Library/Rime/`；iOS: `Rime/` |
| `files/rime/cangjie5_8105.dict.yaml` | 8105 子集仓颉码表（按字频） | Mac: `~/Library/Rime/`；iOS: `Rime/` |
| `files/rime/lua/cangjie5_comment.lua` | 含 z 时显示完整字根注释（Lua filter） | Mac: `~/Library/Rime/lua/`；iOS: `Rime/lua/` |
| `files/hamster/hamster_keyboards.yaml` | 仓颉键盘布局（iOS Hamster） | iOS: `Rime/hamster_keyboards.yaml` |
| `files/hamster/hamster_color_schemas.yaml` | 配色方案（iOS Hamster） | iOS: `Rime/hamster_color_schemas.yaml` |
| `files/hamster/hamster.custom.yaml` | Hamster 综合配置快照（含配色+键盘+useKeyboardType） | iOS: `Rime/hamster.custom.yaml` |

> 注意：`hamster.*` 文件是 iOS 仓输入法专用，Mac（Squirrel）不需要。

---

## 3. 核心配置（可直接复用）

### 3.1 `cangjie5.custom.yaml`（关键点）

- 使用 8105 词典：`translator/dictionary: cangjie5_8105`
- 关闭动态调频：`enable_sentence/user_dict/encoder/encode_commit_history = false`
- 保留补全：`enable_completion: true`
- 开启提示：`spelling_hints: 5`
- 注释字根映射：`comment_format`（a~z -> 日月金木…）
- z 通配（6 条 derive 规则）
- Lua 过滤器：`lua_filter@*cangjie5_comment`
- 关闭反查（关键）：

```yaml
engine/translators:
  - punct_translator
  - table_translator
```

### 3.2 z 通配规则（当前版本）

```yaml
speller/algebra:
  - 'derive/^([^z]{1})[^z]+([^z]{1})$/$1z$2/'
  - 'derive/^([^z]{1})[^z]+([^z]{2})$/$1z$2/'
  - 'derive/^([^z]{1})[^z]+([^z]{3})$/$1z$2/'
  - 'derive/^([^z]{2})[^z]+([^z]{1})$/$1z$2/'
  - 'derive/^([^z]{2})[^z]+([^z]{2})$/$1z$2/'
  - 'derive/^([^z]{3})[^z]+([^z]{1})$/$1z$2/'
```

### 3.3 Lua 注释逻辑（`cangjie5_comment.lua`）
- 读取 `cangjie5_8105.dict.yaml`（找不到则回退 `cangjie5.dict.yaml`）建立“字 -> 编码”映射
- 仅当输入包含 `z` 时改写注释为：`后续提示〔完整字根〕`
- 不含 `z` 时原样放行候选（保留默认后续字根提示）

---

## 4. 恢复步骤（Mac / iPhone）

## 4.1 Mac（Squirrel / 鼠须管）

### 复制文件
```bash
cp files/rime/cangjie5.custom.yaml ~/Library/Rime/
cp files/rime/cangjie5_8105.dict.yaml ~/Library/Rime/
mkdir -p ~/Library/Rime/lua
cp files/rime/lua/cangjie5_comment.lua ~/Library/Rime/lua/
```

### 清理旧构建缓存（建议）
```bash
cd ~/Library/Rime/build
rm -f cangjie5.prism.bin cangjie5.reverse.bin cangjie5.schema.yaml cangjie5.table.bin \
      cangjie5_8105.prism.bin cangjie5_8105.reverse.bin cangjie5_8105.table.bin cangjie5_8105.schema.yaml
```

### 重新部署
```bash
"/Library/Input Methods/Squirrel.app/Contents/MacOS/Squirrel" --reload
```

## 4.2 iPhone（仓输入法 / Hamster）

### 复制文件（到手机 `Rime/`）
- `files/rime/cangjie5.custom.yaml` -> `Rime/cangjie5.custom.yaml`
- `files/rime/cangjie5_8105.dict.yaml` -> `Rime/cangjie5_8105.dict.yaml`
- `files/rime/lua/cangjie5_comment.lua` -> `Rime/lua/cangjie5_comment.lua`
- （可选）`files/hamster/hamster_keyboards.yaml` -> `Rime/hamster_keyboards.yaml`
- （可选）`files/hamster/hamster_color_schemas.yaml` -> `Rime/hamster_color_schemas.yaml`
- （可选）`files/hamster/hamster.custom.yaml` -> `Rime/hamster.custom.yaml`

### 清理构建缓存（建议）
删除 `Rime/build/` 中：
- `cangjie5_8105.prism.bin`
- `cangjie5_8105.reverse.bin`
- `cangjie5_8105.table.bin`
- `cangjie5.schema.yaml`

### 重新部署
- 在仓输入法 App 内执行：**RIME 重新部署**
- 如使用本仓库键盘布局，确认键盘方案选择为 **“仓颉”**

---

## 5. 验证清单

### 5.1 方案/码表
- [ ] 输入 `a z`（含 z）可出候选，且候选注释显示完整字根（如 `日月`）
- [ ] 输入不含 `z` 时仍有后续字根提示（不被清空）
- [ ] `k` 的精确码首位应为 `大`（而不是反查混入的繁体杂项）
- [ ] 不应出现拼音反查导致的繁体混入（如“输入 k 出现 開”这类异常）

### 5.2 8105 子集效果
- [ ] 常用简体字可正常输入
- [ ] 生僻字/非常用繁体明显减少（符合 8105 子集预期）

### 5.3 Hamster 键盘（如已同步）
- [ ] 键盘显示“仓颉”布局（字根主显、字母下方副显）
- [ ] 空格左右滑动可移动光标
- [ ] 逗号上滑输出句号
- [ ] 退格上滑“重输”

---

## 6. 维护与复用（进阶）

### 6.1 重新生成 8105 子集词典（思路）
当你想更新词典来源或改用其他字集时：
1. 准备基础仓颉5码表（含 `字<TAB>编码`）
2. 准备目标字集（如 8105 字表）
3. 按“单字 + 在字集中”过滤
4. 写入词典头：`name: cangjie5_8105`、`sort: by_weight`、`columns: [text, code, weight]`
5. 按权重降序写入

> 本次结果：`8060` 个字符 / `8773` 条编码记录（同一字可能有多编码/记录）。

### 6.2 z 通配的边界（当前规则）
- 只支持 **1 个漏码位**
- 不替代首码（避免候选爆炸）
- 只覆盖 2~5 码的中间漏码模式（见 3.2）
- 不支持“多个 z 同时漏码”

### 6.3 已尝试但未启用
- **自动上屏/顶字上屏（无匹配时提交首选）**：在 Mac 上试过 `speller/auto_select` + `max_code_length`，对“续码无匹配即顶上屏”场景未生效；为避免误顶，已回滚未启用。

### 6.4 手机 Wi‑Fi 上传（本次实际方式）
- 在仓输入法中开启“Wi‑Fi 上传方案”
- 通过局域网地址访问（本次示例：`http://192.168.101.4/`，地址会变）
- 上传/覆盖 `Rime/` 下文件后，需在 App 内执行“RIME 重新部署”

---

## 7. 排错记录（本次实际踩坑）

### 6.1 `speller/wildcard` 原生方案不可用
- 尝试：在 schema 里配置 `wildcard: '*'` / `z`
- 现象：可部署但无候选
- 结论：当前方案/引擎组合下不可用，改用 `speller/algebra + derive` 替代

### 6.2 Lua 过滤器一开始不生效
- 现象：测试 `TEST` 注释不出现
- 原因：Lua 写法/挂载方式不匹配 Hamster 当前环境
- 解决：改为 `lua_filter@*cangjie5_comment` + 模块式 `M.init / M.func`

### 6.3 Mac 出现繁体混入/字序异常
- 现象：`k` 出现 `開` 等候选，且字序与手机不一致
- 原因：`reverse_lookup_translator`（拼音反查）启用，混入候选
- 解决：在 `cangjie5.custom.yaml` 中显式只保留 `punct_translator` + `table_translator`

### 6.4 Mac 配置被误回滚（本次真实失误）
- 现象：刚修好又“乱了”
- 原因：回滚自动上屏测试时误用了旧备份，把反查又打开了
- 解决：重新关闭反查并更新备份文件

### 6.5 Hamster 自定义键盘高度 `rowHeight` 不稳定
- 现象：改了 `rowHeight` 但视觉无明显变化
- 结论：该版本对自定义键盘高度字段支持不稳定（不作为可靠开关）

---

## 8. AI 快速恢复指令

给 AI 的一句话版本：

> “请恢复仓颉5这套配置：8105 子集词典 + z 漏码 derive 通配 + 固定字频排序 + 含 z 显示完整字根 Lua 注释 + 关闭 reverse_lookup 反查；同步到 Mac ~/Library/Rime 和 iOS Rime，并清理 build 后重新部署。”

AI 检查重点：
- `cangjie5.custom.yaml` 是否有 `translator/dictionary: cangjie5_8105`
- 是否有 6 条 z `derive` 规则
- 是否关闭了反查（`engine/translators` 只有 punct/table）
- 是否挂了 `lua_filter@*cangjie5_comment`
- `lua/cangjie5_comment.lua` 是否为 `M.init/M.func` 模块式
- 是否清理了旧 `cangjie5*` build 产物后重新部署
