#!/usr/bin/env python3
"""작업을 끝내기 전에 도는 확인.

직접 실행: python3 .claude/hooks/check.py
Claude Code는 작업을 마칠 때(Stop 훅) 이걸 자동으로 돌립니다.
실패하면 Claude에게 고치라고 한 번 돌려보내고, 두 번째에도 실패하면 화면에 경고만 띄웁니다.
"""
import ast
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]

# 한 번의 node 실행으로 HTML 안의 <script>들을 실행하지 않고 문법만 검사합니다.
NODE_SYNTAX = r"""
const vm = require('vm');
const items = JSON.parse(require('fs').readFileSync(0, 'utf8'));
const bad = [];
for (const it of items) {
  try { new vm.Script(it.code, { filename: it.file, lineOffset: it.line - 1 }); }
  catch (e) {
    const m = (e.stack || '').match(/:(\d+)\n/);
    bad.push(`${it.file}:${m ? m[1] : it.line} ${e.message}`);
  }
}
if (bad.length) { console.log(bad.join('\n')); process.exit(1); }
"""
SCRIPT_RE = re.compile(r"<script(\s[^>]*)?>(.*?)</script>", re.S | re.I)


def inline_scripts(path):
    text = path.read_text(encoding="utf-8")
    for m in SCRIPT_RE.finditer(text):
        attrs = (m.group(1) or "").lower()
        if "src=" in attrs:
            continue
        kind = re.search(r'type=["\']?([^"\'\s>]+)', attrs)
        kind = kind.group(1) if kind else "text/javascript"
        line = text.count("\n", 0, m.start(2)) + 1
        yield kind, m.group(2), line


def check_inline(files):
    items, errors = [], []
    for path in files:
        rel = str(path.relative_to(ROOT))
        for kind, code, line in inline_scripts(path):
            if "json" in kind:
                try:
                    json.loads(code)
                except ValueError as e:
                    errors.append(f"{rel}:{line} JSON 오류: {e}")
            elif kind in ("text/javascript", "application/javascript"):
                items.append({"file": rel, "line": line, "code": code})
    out = subprocess.run(["node", "-e", NODE_SYNTAX], input=json.dumps(items),
                         capture_output=True, text=True)
    if out.returncode:
        errors.append("HTML 안 스크립트 문법 오류:\n" + (out.stdout or out.stderr).strip())
    return errors


def check_js_files(files):
    errors = []
    for path in files:
        out = subprocess.run(["node", "--check", str(path)], capture_output=True, text=True)
        if out.returncode:
            lines = [l for l in out.stderr.splitlines()
                     if l.strip() and not l.startswith("    at ") and not l.startswith("Node.js v")]
            errors.append(f"{path.relative_to(ROOT)} 문법 오류:\n" + "\n".join(lines))
    return errors


def check_python(files):
    errors = []
    for path in files:
        try:
            ast.parse(path.read_text(encoding="utf-8"), str(path))
        except SyntaxError as e:
            errors.append(f"{path.relative_to(ROOT)}:{e.lineno} 파이썬 문법 오류: {e.msg}")
    return errors


# ---- 이 저장소에서 확인할 것 -------------------------------------------------

def checks():
    errors = []
    errors += check_js_files([ROOT / "web-admin.js"])
    errors += check_inline([ROOT / "index.html", ROOT / "quote.html"])
    if not re.search(r"DISPLAY_VERSION='v\d+'", (ROOT / "index.html").read_text(encoding="utf-8")):
        errors.append("index.html: DISPLAY_VERSION='vNNN' 표기를 찾지 못했습니다.")
    return errors

# ---------------------------------------------------------------------------


def main():
    hook = {}
    if "--hook" in sys.argv:  # Claude Code가 훅 정보를 stdin으로 넘김
        try:
            hook = json.loads(sys.stdin.read() or "{}") or {"hook": True}
        except ValueError:
            hook = {"hook": True}
    errors = checks()
    if not errors:
        if not hook:
            print("확인 통과")
        return 0
    report = "완료 전 확인 실패:\n\n" + "\n\n".join(errors)
    if not hook:
        print(report)
        return 1
    if hook.get("stop_hook_active"):
        # 이미 한 번 돌려보냈는데도 실패: 무한 반복을 막고 사람에게 알림
        print(json.dumps({"systemMessage": report}, ensure_ascii=False))
        return 0
    print(report + "\n\n고친 뒤 다시 확인하세요. 고칠 수 없으면 무엇이 실패했는지 그대로 알려 주세요.",
          file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main())
