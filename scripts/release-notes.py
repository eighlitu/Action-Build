#!/usr/bin/env python3
"""Describe the dispatched inputs and explicit kernel settings for this build."""
import json
import os
import re
import shutil
from pathlib import Path
from textwrap import indent


def read_config(path):
    values = {}
    for line in path.read_text().splitlines():
        if line.startswith('CONFIG_') and '=' in line:
            key, value = line.split('=', 1)
            values[key] = value
        elif match := re.fullmatch(r'# (CONFIG_\w+) is not set', line):
            values[match[1]] = 'n'
    return values


def main():
    env = os.environ
    inputs = json.loads(env['BUILD_INPUTS'])
    output = Path('release-info')
    output.mkdir(exist_ok=True)
    common = Path('kernel_workspace/kernel_platform/common')
    requested = read_config(Path(env['RUNNER_TEMP']) / 'requested.config')
    # Prefer the actual build config. Some options in the embedded copy can be masked.
    config = common / 'out/.config'
    source = '编译目录 .config'
    if not config.is_file():
        config = Path(env['RUNNER_TEMP']) / 'image.config'
        source = '镜像内嵌配置'
    actual = {}
    if config.is_file() and config.stat().st_size:
        actual = read_config(config)
        shutil.copyfile(config, output / 'kernel.config')
    else:
        source = '未提取到配置'
    raw = json.dumps(inputs, ensure_ascii=False, indent=2, sort_keys=True)
    (output / 'build-inputs.json').write_text(raw + '\n')
    base = f"{env['GITHUB_SERVER_URL']}/{env['GITHUB_REPOSITORY']}"
    sha = env['GITHUB_SHA']
    notes = [
        f"## {env['FILE_BASE']} · Android {env['ANDROID_VERSION']} · {env['CKERNEL_VERSION']}",
        '',
        f"[构建 #{env['GITHUB_RUN_NUMBER']}]({base}/actions/runs/{env['GITHUB_RUN_ID']})"
        f" · [工作流提交 {sha[:10]}]({base}/commit/{sha}) · SukiSU Nova {env['KSUVER']}",
        '',
        f"- 清单 {env['MANIFEST_REPO']}/{env['MANIFEST_REPO_NAME']} @ {env['MANIFEST_BRANCH']}",
        f"- 平台 {env['CPU']} · {env['KMI']} · {env['BUILD_METHOD']}",
    ]
    if patches := env.get('OKI_PATCHES'):
        notes.extend(['- 已应用兼容补丁 ' + patches,
                      '- 已检查镜像配置。原厂模块兼容性和开机情况仍需实机验证，请保留可恢复的 boot 镜像。'])
    notes.extend(['', '## 全部工作流输入', '', indent(raw, '    '), '',
                  f'## 自定义内核选项（{source}）', '',
                  '| 配置 | 请求值 | 构建值 |', '| --- | --- | --- |'])
    for key, value in sorted(requested.items()):
        result = actual.get(key, '未列出' if actual else '未知')
        notes.append(f'| `{key}` | `{value}` | `{result}` |')
    (output / 'notes.md').write_text('\n'.join(notes) + '\n')


if __name__ == '__main__':
    main()
