#!/usr/bin/env python3
"""Lua 5.1 -> Lua 5.0 source converter for WoW addons (3.3.5a -> 1.12).

A full parser, so comments and layout survive and precedence is respected.
  #t            -> _len(t)
  a % b         -> _mod(a, b)
  ...           -> _va(arg)      (parameter lists keep "...")
  s:gsub(...)   -> _str.gsub(s, ...)          (1.12 strings have no methods)
  f:SetScript() -> _M.SetScript(f, ...)       (widget methods 1.12 lacks or does differently)
  loop variables captured by a closure get a fresh local (5.0 shares one per loop)
  0xFF          -> 255
Running it on its own output changes nothing.
"""
import re, sys

STRING_METHODS = {"format", "gsub", "sub", "find", "lower", "upper", "match", "gmatch", "len", "rep", "byte"}
WIDGET_METHODS = set("""
SetWordWrap SetFontObject SetIndentedWordWrap SetMotionScriptsWhileDisabled SetDrawEdge SetScrollOffset GetOwner SetOwner GetTexCoord GetUnit
SetScript HookScript GetScript SetAttribute GetAttribute RegisterEvent UnregisterEvent UnregisterAllEvents
SetFrameRef WrapScript Execute SetSize SetShown SetTexture GetPoint GetNumPoints IsProtected
SetHitRectInsets SetClampRectInsets SetNormalFontObject SetHighlightFontObject SetDisabledFontObject
SetFormattedText SetUnitAura SetUnitBuff SetUnitDebuff SetHyperlink SetInventoryItem SetBagItem
SetCooldown SetReverse SetDrawEdge RegisterForClicks CreateTexture CreateFontString GetRegions
SetHighlightTexture SetNormalTexture SetPushedTexture SetCheckedTexture SetDisabledTexture
SetGradientAlpha SetDesaturated IsMouseOver SetWordWrap SetFontObject SetNonSpaceWrap SetIndentedWordWrap SetPoint
GetStringWidth GetStringHeight CreateAnimationGroup SetDepth EnableKeyboard SetPropagateKeyboardInput
GetTextWidth SetSpellByID GetSpell GetItem GetUnit SetAutoFocus SetMaxLines GetFrameLevel
HasFocus SetSpell SetTalent SetAction SetQuestLogItem SetQuestItem SetQuestLogRewardSpell SetTradeSkillItem
SetMultilineIndent SetText GetText SetUnit SetCreature RefreshUnit SetFontObject SetTextInsets
Click Raise SetToplevel SetBlendMode SetButtonState SetID SetTexCoord SetCursorPosition
GetChecked SetRotation SetCurrencyToken SetBackpackToken SetEquipmentSet SetGlyph SetPossession
IsObjectType IsEnabled LockHighlight UnlockHighlight SetAllPoints SetParent SetBackdrop
SetFont SetValue SetMinMaxValues SetStatusBarTexture GetStatusBarTexture SetMovable
SetDrawLayer GetChildren GetEffectiveScale IsVisible IsShown SetClampedToScreen SetResizable
SetMinResize SetMaxResize SetTextHeight GetCursorPosition HighlightText SetHorizTile SetVertTile
AppendText GetOwner SetOwner GetName SetLootItem SetTrainerService SetShapeshift SetPetAction
SetScrollChild GetVerticalScrollRange UpdateScrollChildRect SetVerticalScroll GetVerticalScroll GetWidth GetHeight
""".split())
# Listed for documentation, but 1.12 has them with the same behaviour: called directly.
DIRECT = set("""SetAllPoints SetParent SetBackdrop SetFont SetValue SetMinMaxValues IsVisible IsShown GetName SetScrollChild
SetVerticalScroll GetVerticalScroll UpdateScrollChildRect GetVerticalScrollRange SetID SetTexCoord GetChildren SetMinResize
SetMaxResize SetResizable SetMovable SetTextHeight HighlightText SetOwner GetFrameLevel SetText
SetPoint SetTextInsets SetDrawLayer SetBlendMode GetStringWidth GetTextWidth Click SetHighlightTexture
SetToplevel EnableKeyboard SetAutoFocus LockHighlight UnlockHighlight SetPushedTexture SetNormalTexture SetCheckedTexture
SetDisabledTexture SetButtonState GetText SetTrainerService SetShapeshift SetLootItem SetPetAction SetStatusBarTexture
SetHyperlink SetInventoryItem SetBagItem SetAction SetQuestItem SetUnit SetSpell RefreshUnit SetCreature SetTalent
SetTradeSkillItem GetChecked SetHitRectInsets AppendText SetQuestLogItem SetQuestLogRewardSpell""".split())
WRAPPED = WIDGET_METHODS - DIRECT

TOKEN = re.compile(r"""
 (?P<ws>\s+)
|(?P<lcom>--\[(?P<ceq>=*)\[.*?\](?P=ceq)\])
|(?P<com>--[^\n]*)
|(?P<lstr>\[(?P<seq>=*)\[.*?\](?P=seq)\])
|(?P<str>"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')
|(?P<hex>0[xX][0-9a-fA-F]+)
|(?P<num>(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)
|(?P<name>[A-Za-z_]\w*)
|(?P<op>\.\.\.|\.\.|==|~=|<=|>=|[-+*/%^\#<>=(){}\[\];:,.])
""", re.X | re.S)
KEYWORDS = set("and break do else elseif end false for function if in local nil not or repeat return then true until while".split())
BINARY = {"or": (1, 1), "and": (2, 2), "<": (3, 3), ">": (3, 3), "<=": (3, 3), ">=": (3, 3), "~=": (3, 3), "==": (3, 3),
          "..": (5, 4), "+": (6, 6), "-": (6, 6), "*": (7, 7), "/": (7, 7), "%": (7, 7), "^": (10, 9)}
UNARY = 8


class T:
    __slots__ = ("k", "v", "pre", "line")

    def __init__(s, k, v, pre, line):
        s.k, s.v, s.pre, s.line = k, v, pre, line


def lex(src, name):
    out, pos, pre, line = [], 0, "", 1
    while pos < len(src):
        m = TOKEN.match(src, pos)
        if not m:
            raise SyntaxError(f"{name}:{line}: bad character {src[pos]!r}")
        k, v = m.lastgroup, m.group()
        for g in ("ws", "lcom", "com", "lstr", "str", "hex", "num", "name", "op"):
            if m.group(g) is not None:
                k = g
                break
        start = line
        line += v.count("\n")
        pos = m.end()
        if k == "ws" or k == "com":
            pre += v
        elif k == "lcom":
            pre += "--[[" + v[4 + len(m.group("ceq")):-(2 + len(m.group("ceq")))].replace("[[", "[ [").replace("]]", "] ]") + "]]"
        else:
            if k == "lstr":
                eq = len(m.group("seq"))
                if eq:
                    body = v[2 + eq:-(2 + eq)]
                    if body.startswith("\n"):
                        body = body[1:]
                    v = '"' + body.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'
                k = "str"
            elif k == "hex":
                k, v = "num", str(int(v, 16))
            elif k == "name" and v in KEYWORDS:
                k = "kw"
            out.append(T(k, v, pre, start))
            pre = ""
    out.append(T("eof", "", pre, line))
    return out


class Scope:
    """names used as free variables by closures, to find captured loop variables"""


class Converter:
    def __init__(s, src, name="?"):
        s.name = name
        s.t = lex(src, name)
        s.i = 0
        s.vararg = [False]
        s.depth = 0           # function nesting
        s.uses = []           # (name, function depth) of every name read or written
        s.warnings = []

    # -- helpers
    @property
    def c(s):
        return s.t[s.i]

    def take(s, v=None):
        t = s.t[s.i]
        if v is not None and t.v != v:
            raise SyntaxError(f"{s.name}:{t.line}: expected {v!r}, got {t.v!r}")
        s.i += 1
        return t.pre + t.v

    def raw(s):
        t = s.t[s.i]
        s.i += 1
        return t.pre, t.v

    def isv(s, *v):
        return s.c.v in v and s.c.k != "str"

    # -- statements
    def chunk(s):
        out = s.block()
        if s.c.k != "eof":
            raise SyntaxError(f"{s.name}:{s.c.line}: unexpected {s.c.v!r}")
        return out + s.c.pre

    def block(s):
        out = []
        while not (s.c.k == "eof" or s.isv("end", "else", "elseif", "until")):
            last = s.isv("return", "break")
            out.append(s.statement())
            if s.isv(";"):
                out.append(s.take())
            if last:
                break
        return "".join(out)

    def statement(s):
        if s.c.k == "kw":
            v = s.c.v
            if v == "if":
                o = s.take() + s.expr() + s.take("then") + s.block()
                while s.isv("elseif"):
                    o += s.take() + s.expr() + s.take("then") + s.block()
                if s.isv("else"):
                    o += s.take() + s.block()
                return o + s.take("end")
            if v == "while":
                return s.take() + s.expr() + s.take("do") + s.block() + s.take("end")
            if v == "do":
                return s.take() + s.block() + s.take("end")
            if v == "for":
                return s.loop()
            if v == "repeat":
                o = s.take() + s.block() + s.take("until")
                return o + s.expr()
            if v == "function":
                o = s.take() + s.name_tok()
                while s.isv(".", ":"):
                    o += s.take() + s.name_tok()
                return o + s.body()
            if v == "local":
                o = s.take()
                if s.isv("function"):
                    return o + s.take() + s.name_tok() + s.body()
                o += s.name_tok()
                while s.isv(","):
                    o += s.take() + s.name_tok()
                if s.isv("="):
                    o += s.take() + s.exprlist()
                return o
            if v == "return":
                o = s.take()
                if not (s.c.k == "eof" or s.isv("end", "else", "elseif", "until", ";")):
                    o += s.exprlist()
                return o
            if v == "break":
                return s.take()
        o = s.suffixed()
        if s.isv("=", ","):
            while s.isv(","):
                o += s.take() + s.suffixed()
            o += s.take("=") + s.exprlist()
        return o

    def name_tok(s):
        if s.c.k != "name":
            raise SyntaxError(f"{s.name}:{s.c.line}: name expected, got {s.c.v!r}")
        if s.c.v == "arg":
            s.warnings.append(f"{s.name}:{s.c.line}: a variable is called arg")
        return s.take()

    def loop(s):
        o = s.take("for")
        names = [s.c.v]
        o += s.name_tok()
        while s.isv(","):
            o += s.take()
            names.append(s.c.v)
            o += s.name_tok()
        o += s.take()          # = or in
        o += s.exprlist()
        o += s.take("do")
        mark = len(s.uses)
        body = s.block()
        captured = [n for n in names if any(u == n and d > s.depth for u, d in s.uses[mark:])]
        fresh = " local %s = %s;" % (", ".join(captured), ", ".join(captured)) if captured else ""
        if fresh and body.startswith(fresh):
            fresh = ""
        return o + fresh + body + s.take("end")

    def body(s):
        o = s.take("(")
        va = False
        while not s.isv(")"):
            if s.isv("..."):
                va = True
            o += s.take()
        o += s.take(")")
        s.vararg.append(va)
        s.depth += 1
        o += s.block() + s.take("end")
        s.depth -= 1
        s.vararg.pop()
        return o

    # -- expressions
    def exprlist(s):
        o = s.expr()
        while s.isv(","):
            o += s.take() + s.expr()
        return o

    def expr(s, limit=0):
        if s.isv("not", "-"):
            o = s.take() + s.expr(UNARY)
        elif s.isv("#"):
            pre, _ = s.raw()
            o = pre + "_len(" + s.expr(UNARY).lstrip() + ")"
        else:
            o = s.simple()
        while s.c.k in ("op", "kw") and s.c.v in BINARY and BINARY[s.c.v][0] > limit:
            v = s.c.v
            if v == "%":
                s.raw()
                right = s.expr(BINARY[v][1])
                left = o.lstrip() if not o.lstrip().startswith("--") else o
                pre = o[: len(o) - len(left)]
                o = f"{pre}_mod({left}, {right.strip()})"
            else:
                o += s.take()
                o += s.expr(BINARY[v][1])
        return o

    def simple(s):
        if s.c.k in ("num", "str") or s.isv("nil", "true", "false"):
            return s.take()
        if s.isv("..."):
            if len(s.vararg) == 1:
                s.warnings.append(f"{s.name}:{s.c.line}: ... in the main chunk")
            pre, _ = s.raw()
            return pre + "_va(arg)"
        if s.isv("{"):
            return s.table()
        if s.isv("function"):
            return s.take() + s.body()
        return s.suffixed()

    def table(s):
        o = s.take("{")
        while not s.isv("}"):
            if s.isv("["):
                o += s.take() + s.expr() + s.take("]") + s.take("=") + s.expr()
            elif s.c.k == "name" and s.t[s.i + 1].v == "=" and s.t[s.i + 1].k == "op":
                o += s.take() + s.take("=") + s.expr()
            else:
                o += s.expr()
            if s.isv(",", ";"):
                o += s.take()
        return o + s.take("}")

    def args(s):
        """returns (text before the arguments, arguments, text after)"""
        if s.c.k == "str":
            return "(", s.take().strip(), ")"
        if s.isv("{"):
            return "(", s.table(), ")"
        a = s.take("(")
        inner = "" if s.isv(")") else s.exprlist()
        return a, inner, s.take(")")

    def suffixed(s):
        if s.isv("("):
            o = s.take() + s.expr() + s.take(")")
        else:
            s.uses.append((s.c.v, s.depth))
            if s.c.k != "name":
                raise SyntaxError(f"{s.name}:{s.c.line}: unexpected {s.c.v!r}")
            o = s.take()
        while True:
            if s.isv("."):
                o += s.take() + s.take()
            elif s.isv("["):
                o += s.take() + s.expr() + s.take("]")
            elif s.isv(":"):
                colon = s.take()
                pre, method = s.raw()
                a, inner, b = s.args()
                target = "_str" if method in STRING_METHODS else "_M" if method in WRAPPED else None
                if target:
                    # leading trivia (newlines, comments) stays in front of the call
                    m = re.match(r"(?:\s+|--\[\[.*?\]\]|--[^\n]*\n)*", o, re.S)
                    head, obj = o[:m.end()], o[m.end():]
                    sep = ", " if inner.strip() else ""
                    o = f"{head}{target}.{method}({obj}{sep}{inner}{b}"
                else:
                    o += colon + pre + method + a + inner + b
            elif s.isv("(", "{") or s.c.k == "str":
                a, inner, b = s.args()
                o += a + inner + b
            else:
                return o


def convert(src, name="?"):
    if src.startswith("\ufeff"):
        src = src[1:]
    c = Converter(src.replace("\r\n", "\n"), name)
    return c.chunk(), c.warnings


if __name__ == "__main__":
    text, warnings = convert(open(sys.argv[1], encoding="utf-8").read(), sys.argv[1])
    for w in warnings:
        print(w, file=sys.stderr)
    sys.stdout.write(text)
