#!/usr/bin/env python3
"""Regenerate Julia source files from eGrabber Python generated modules."""

from __future__ import annotations

import argparse
import ast
import glob
import os
import re
import sys
import zipfile
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable


ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "src"

MODULE_PATHS = {
    "constants": "egrabber/generated/constants.py",
    "pixelformats": "egrabber/generated/pixelformats.py",
    "errors": "egrabber/generated/errors.py",
    "info": "egrabber/generated/info.py",
}


HEADER_LINES = {
    "constants": [
        "# Auto-generated from egrabber/generated/constants.py",
        "# Do not edit manually.",
    ],
    "pixelformats": [
        "# Auto-generated from egrabber/generated/pixelformats.py",
        "# Do not edit manually.",
    ],
    "errors_generated": [
        "# Auto-generated from egrabber/generated/errors.py",
        "# Do not edit manually.",
    ],
    "errors_genapi_messages": [
        "# Auto-generated from egrabber/generated/errors.py",
        "# Do not edit manually.",
    ],
    "info": ["# Auto-generated from egrabber/generated/info.py"],
}


ASSIGNMENT_RE = re.compile(r"^([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.+?)(\s+#.*)?$")
PIXELFORMAT_NAME_RE = re.compile(r"^PFNC_[A-Za-z0-9_]+$")


@dataclass(frozen=True)
class Assignment:
    name: str
    expr: str
    comment: str


def _version_key(path: str) -> tuple[tuple[int, str | int], ...]:
    name = Path(path).name
    match = re.search(r"egrabber-([0-9A-Za-z._-]+?)-py2\.py3-none-any\.whl$", name)
    raw = match.group(1) if match else name
    parts: list[tuple[int, str | int]] = []
    for token in re.split(r"[._-]", raw):
        if token.isdigit():
            parts.append((0, int(token)))
        else:
            parts.append((1, token))
    return tuple(parts)


def find_default_wheel() -> Path:
    env_candidates = [
        os.environ.get("EGRABBER_PY_WHL"),
        os.environ.get("EGRABBER_WHL"),
    ]
    for candidate in env_candidates:
        if candidate:
            path = Path(candidate)
            if path.is_file():
                return path
            raise FileNotFoundError(f"Wheel not found at {path}")

    candidates = glob.glob("/opt/euresys/egrabber-linux-x86_64-*/python/egrabber-*.whl")
    if not candidates:
        raise FileNotFoundError(
            "No eGrabber wheel found under /opt/euresys/.../python/. "
            "Pass --wheel or set EGRABBER_PY_WHL."
        )
    candidates.sort(key=_version_key)
    return Path(candidates[-1])


def load_python_module_texts(wheel_path: Path) -> dict[str, str]:
    module_texts: dict[str, str] = {}
    with zipfile.ZipFile(wheel_path) as archive:
        for key, module_path in MODULE_PATHS.items():
            try:
                data = archive.read(module_path)
            except KeyError as exc:
                raise KeyError(f"{module_path} missing from {wheel_path}") from exc
            module_texts[key] = data.decode("utf-8")
    return module_texts


def parse_assignments(module_text: str, predicate=None) -> list[Assignment]:
    int_subclasses = parse_int_subclasses(module_text)
    assignments: list[Assignment] = []
    for line in module_text.splitlines():
        match = ASSIGNMENT_RE.match(line.strip())
        if match is None:
            continue
        name = match.group(1)
        if predicate is not None and not predicate(name):
            continue
        expr = strip_int_wrapper(match.group(2).strip(), int_subclasses)
        comment = match.group(3) or ""
        assignments.append(Assignment(name=name, expr=expr, comment=comment))
    return assignments


def parse_int_subclasses(module_text: str) -> set[str]:
    """Return names of the lightweight ``int`` wrappers used by generated constants."""
    tree = ast.parse(module_text)
    return {
        node.name
        for node in tree.body
        if isinstance(node, ast.ClassDef)
        and len(node.bases) == 1
        and isinstance(node.bases[0], ast.Name)
        and node.bases[0].id == "int"
    }


def strip_int_wrapper(expr: str, int_subclasses: set[str]) -> str:
    """Translate ``ENUM_TYPE(value)`` from Python into the underlying Julia value."""
    try:
        node = ast.parse(expr, mode="eval").body
    except SyntaxError:
        return expr
    if (
        isinstance(node, ast.Call)
        and isinstance(node.func, ast.Name)
        and node.func.id in int_subclasses
        and len(node.args) == 1
        and not node.keywords
    ):
        open_paren = expr.find("(")
        return expr[open_paren + 1 : -1].strip()
    return expr


def parse_info_version(info_text: str) -> str:
    tree = ast.parse(info_text)
    for node in tree.body:
        if not isinstance(node, ast.Assign):
            continue
        if len(node.targets) != 1:
            continue
        target = node.targets[0]
        if not isinstance(target, ast.Name) or target.id != "version":
            continue
        if isinstance(node.value, ast.Constant) and isinstance(node.value.value, str):
            return node.value.value
    raise ValueError("Unable to find `version = \"...\"` in info.py")


def _attribute_name(node: ast.AST) -> str:
    if isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name) and node.value.id == "c":
        return node.attr
    raise ValueError(f"Unsupported attribute expression: {ast.dump(node)}")


def _name(node: ast.AST) -> str:
    if isinstance(node, ast.Name):
        return node.id
    raise ValueError(f"Unsupported name expression: {ast.dump(node)}")


def parse_errors(errors_text: str) -> tuple[list[str], list[tuple[str, str]], list[tuple[str, str]]]:
    tree = ast.parse(errors_text)

    gentl_classes: list[str] = []
    gentl_map: list[tuple[str, str]] = []
    genapi_map: list[tuple[str, str]] = []

    for node in tree.body:
        if isinstance(node, ast.ClassDef):
            if any(isinstance(base, ast.Name) and base.id == "GenTLException" for base in node.bases):
                gentl_classes.append(node.name)
            continue

        if not isinstance(node, ast.Assign):
            continue
        if len(node.targets) != 1:
            continue
        target = node.targets[0]
        if not isinstance(target, ast.Name):
            continue

        if target.id == "_to_gentl_exception_type":
            if not isinstance(node.value, ast.Dict):
                raise ValueError("_to_gentl_exception_type is not a dict")
            for key_node, value_node in zip(node.value.keys, node.value.values):
                if key_node is None or value_node is None:
                    continue
                gentl_map.append((_attribute_name(key_node), _name(value_node)))
        elif target.id == "_to_genapi_error_msg":
            if not isinstance(node.value, ast.Dict):
                raise ValueError("_to_genapi_error_msg is not a dict")
            for key_node, value_node in zip(node.value.keys, node.value.values):
                if key_node is None or value_node is None:
                    continue
                key = _attribute_name(key_node)
                if not (isinstance(value_node, ast.Constant) and isinstance(value_node.value, str)):
                    raise ValueError(f"Unexpected GenApi message value for {key}")
                genapi_map.append((key, value_node.value))

    class_set = set(gentl_classes)
    ordered_classes: list[str] = []
    for _, class_name in gentl_map:
        if class_name in class_set and class_name not in ordered_classes:
            ordered_classes.append(class_name)
    if not ordered_classes:
        raise ValueError("No GenTL exception classes found in errors.py")

    return ordered_classes, gentl_map, genapi_map


def julia_string(text: str) -> str:
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"') + '"'


def _render_header(name: str) -> list[str]:
    return list(HEADER_LINES[name]) + [""]


def render_assignments_file(header_name: str, assignments: Iterable[Assignment]) -> str:
    lines = _render_header(header_name)
    for item in assignments:
        lines.append(f"export {item.name}")
    lines.append("")
    for item in assignments:
        lines.append(f"const {item.name} = {item.expr}{item.comment}")
    return "\n".join(lines) + "\n"


def render_info_file(version: str) -> str:
    lines = _render_header("info")
    lines.append(f"const EGRABBER_VERSION = {julia_string(version)}")
    return "\n".join(lines) + "\n"


def render_errors_generated(classes: list[str], gentl_map: list[tuple[str, str]]) -> str:
    lines = _render_header("errors_generated")
    for cls in classes:
        lines.append(f"struct {cls} <: EGrabberError")
        lines.append("    message::String")
        lines.append("    gc_err::Int32")
        lines.append("end")
        lines.append("")

    lines.append("const _GENTL_ERROR_TYPE_MAP = Dict{Int32, DataType}(")
    for key, value in gentl_map:
        lines.append(f"    {key} => {value},")
    lines.append(")")
    return "\n".join(lines) + "\n"


def render_errors_genapi_messages(genapi_map: list[tuple[str, str]]) -> str:
    lines = _render_header("errors_genapi_messages")
    lines.append("const _GENAPI_ERROR_MSG = Dict{Int32, String}(")
    for key, value in genapi_map:
        lines.append(f"    {key} => {julia_string(value)},")
    lines.append(")")
    return "\n".join(lines) + "\n"


def write_text(path: Path, text: str) -> None:
    path.write_text(text, encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--wheel",
        type=Path,
        default=None,
        help="Path to egrabber-*.whl (defaults to newest wheel under /opt/euresys).",
    )
    args = parser.parse_args()

    wheel_path = args.wheel if args.wheel is not None else find_default_wheel()
    if not wheel_path.is_file():
        raise FileNotFoundError(f"Wheel not found at {wheel_path}")

    module_texts = load_python_module_texts(wheel_path)
    constants = parse_assignments(module_texts["constants"])
    pixelformats = parse_assignments(module_texts["pixelformats"], predicate=PIXELFORMAT_NAME_RE.match)
    version = parse_info_version(module_texts["info"])
    classes, gentl_map, genapi_map = parse_errors(module_texts["errors"])

    outputs = {
        SRC_DIR / "constants.jl": render_assignments_file("constants", constants),
        SRC_DIR / "pixelformats.jl": render_assignments_file("pixelformats", pixelformats),
        SRC_DIR / "info.jl": render_info_file(version),
        SRC_DIR / "errors_generated.jl": render_errors_generated(classes, gentl_map),
        SRC_DIR / "errors_genapi_messages.jl": render_errors_genapi_messages(genapi_map),
    }

    for path, text in outputs.items():
        write_text(path, text)
        print(f"Wrote {path.relative_to(ROOT)}")
    print(f"Source wheel: {wheel_path}")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as exc:  # noqa: BLE001
        print(f"error: {exc}", file=sys.stderr)
        raise
