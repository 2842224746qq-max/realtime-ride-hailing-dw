#!/usr/bin/env python3
"""Generate deployable Flink SQL files from templates and .env."""

import os
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ENV_FILE = ROOT / ".env"
SQL_DIR = ROOT / "sql"
OUTPUT_DIR = ROOT / "runtime" / "sql"

SQL_GROUPS = ("01_ods", "02_dim", "03_dwd", "04_dws", "05_ads")

REQUIRED_VARS = (
    "MYSQL_HOST",
    "MYSQL_PORT",
    "MYSQL_DATABASE",
    "MYSQL_CDC_USER",
    "MYSQL_CDC_PASSWORD",
    "PAIMON_WAREHOUSE",
    "DORIS_FE_USER",
    "DORIS_FE_PASSWORD",
    "DORIS_HTTP_PORT",
)

PLACEHOLDER = re.compile(r"\$\{([A-Z][A-Z0-9_]*)\}")


def load_env(path: Path) -> dict:
    if not path.is_file():
        raise RuntimeError(f"配置文件不存在：{path}")

    values = {}
    for line_number, raw_line in enumerate(
        path.read_text(encoding="utf-8").splitlines(), 1
    ):
        line = raw_line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("export "):
            line = line[7:].strip()
        if "=" not in line:
            continue

        key, value = line.split("=", 1)
        key = key.strip()
        value = value.strip()

        if value.startswith(("'", '"')) and value.endswith(value[0]):
            value = value[1:-1]

        if not re.fullmatch(r"[A-Z][A-Z0-9_]*", key):
            continue
        values[key] = value

    return values


def sql_escape(value: str) -> str:
    if "\n" in value or "\r" in value:
        raise RuntimeError("环境变量不能包含换行符")
    return value.replace("'", "''")


def main() -> int:
    try:
        env = load_env(ENV_FILE)
        if not env.get("DORIS_FLINK_HOST", "").strip():
            env["DORIS_FLINK_HOST"] = "doris-fe"

        missing = [
            key for key in REQUIRED_VARS
            if not env.get(key, "").strip()
        ]
        if missing:
            raise RuntimeError(
                "以下环境变量未配置：" + ", ".join(missing)
            )

        replacements = {
            key: sql_escape(env[key])
            for key in (*REQUIRED_VARS, "DORIS_FLINK_HOST")
        }

        generated = []
        for group in SQL_GROUPS:
            source_dir = SQL_DIR / group
            if not source_dir.is_dir():
                continue

            for source in sorted(source_dir.glob("*.sql")):
                content = source.read_text(encoding="utf-8")

                content = PLACEHOLDER.sub(
                    lambda match: replacements.get(
                        match.group(1), match.group(0)
                    ),
                    content,
                )

                unresolved = sorted(set(PLACEHOLDER.findall(content)))
                if unresolved:
                    raise RuntimeError(
                        f"{source.relative_to(ROOT)} 存在未处理变量："
                        + ", ".join(unresolved)
                    )

                relative = source.relative_to(SQL_DIR)
                destination = OUTPUT_DIR / relative
                destination.parent.mkdir(parents=True, exist_ok=True)
                destination.write_text(content, encoding="utf-8")
                os.chmod(destination, 0o600)
                generated.append(destination)

        if not generated:
            raise RuntimeError("没有找到可生成的 SQL 文件")

        for directory in sorted(
            {path.parent for path in generated},
            key=lambda path: len(path.parts),
            reverse=True,
        ):
            os.chmod(directory, 0o700)
        os.chmod(OUTPUT_DIR, 0o700)

        print(f"SQL 生成成功，共 {len(generated)} 个文件。")
        print("输出目录：runtime/sql/")
        return 0

    except (OSError, RuntimeError) as exc:
        print(f"SQL 生成失败：{exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
