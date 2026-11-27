-- 计算器/大写数字 输入辅助 processor
-- 背景：数字 0-9 与 - . 等字符不在 speller/alphabet 中（避免影响数字选重、
-- 标点顶屏），speller 会拒绝这些按键（librime 只放行 alphabet 内字符），
-- 导致 =1-2、S123 之类的编码拼不出来。
-- 本 processor 仅在 = 开头（计算器表达式）或 S 开头（大写数字）模式下工作：
-- 1. 放行数字与运算符写入编码；
-- 2. 表达式输入过程中按 = 直接上屏当前候选（计算结果），不做翻页等其它动作。
-- 其余模式一律放行，不影响正常输入。
-- 必须注册在 key_binder 之前：否则 - . 会被 paging_with_minus_equal /
-- paging_with_comma_period 转成翻页键吞掉，= 会被转成翻页键而非上屏。
local kNoop = 2
local kAccepted = 1

-- 计算器表达式允许的字符：数字 0-9 与 + - * / % ( ) , . ! ^
local calc_char = "^[%d%+%-%*/%%%(%)%,%.!%^]$"
-- 大写数字允许的字符：数字 0-9 与小数点
local digit_char = "^[%d%.]$"
-- equal 键
local key_equal = 0x3d

-- 上屏当前选中的候选（默认为计算结果首选）
local function commit_selected(context, env)
  local seg = context.composition:back()
  local cand = seg and seg:get_selected_candidate()
  if cand and cand.text and cand.text ~= "" then
    env.engine:commit_text(cand.text)
    context:clear()
    return true
  end
  return false
end

local function processor(key_event, env)
  if key_event:release() or key_event:ctrl() or key_event:alt() or key_event:super() then
    return kNoop
  end
  local context = env.engine.context
  local input = context.input or ""
  local first = input:sub(1, 1)
  if first ~= "=" and first ~= "S" then
    return kNoop -- 非表达式/数字模式，走原按键流程
  end
  local ch = key_event.keycode
  -- 表达式模式下按 =：直接上屏当前候选（计算结果），无候选时吞掉按键不泄漏到应用
  if first == "=" and ch == key_equal then
    if #input > 1 and context:has_menu() then
      commit_selected(context, env)
    end
    return kAccepted
  end
  -- 主键盘可打印字符
  if ch >= 0x20 and ch < 0x7f then
    local c = string.char(ch)
    local pattern = first == "=" and calc_char or digit_char
    if c:match(pattern) then
      context:push_input(c)
      return kAccepted
    end
    return kNoop
  end
  -- 小键盘数字 KP_0 ~ KP_9
  if ch >= 0xffb0 and ch <= 0xffb9 then
    context:push_input(tostring(ch - 0xffb0))
    return kAccepted
  end
  return kNoop
end

return processor
