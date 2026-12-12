#!/usr/bin/python3

"""Exports ODS spreadsheets to CSV via LibreOffice UNO with macros enabled.

Usage
-----
export_ods_to_csv.py [file1.ods] [file2.ods] ...
"""

import os
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

import uno
from com.sun.star.beans import PropertyValue
from com.sun.star.connection import NoConnectException

# Filter options: https://wiki.openoffice.org/wiki/Documentation/DevGuide/Spreadsheets/Filter_Options
CSV_FILTER_NAME = "Text - txt - csv (StarCalc)"
CSV_FILTER_OPTIONS = "44,34,0,1,"
# com.sun.star.document.MacroExecMode.ALWAYS_EXECUTE_NO_WARN
MACRO_EXEC_ALWAYS_NO_WARN = 4


def make_prop(name: str, value) -> PropertyValue:
    prop = PropertyValue()
    prop.Name = name
    prop.Value = value
    return prop


def prepare_user_profile(tmp_dir: Path) -> None:
    """Seed a temporary LibreOffice profile with the user's Basic macros and settings."""
    src_user = Path.home() / ".config" / "libreoffice" / "4" / "user"
    dst_user = tmp_dir / "user"
    dst_user.mkdir(parents=True, exist_ok=True)

    src_basic = src_user / "basic"
    if src_basic.is_dir():
        shutil.copytree(src_basic, dst_user / "basic", symlinks=False)

    src_reg = src_user / "registrymodifications.xcu"
    if src_reg.is_file():
        shutil.copy2(src_reg, dst_user / "registrymodifications.xcu")


def connect_uno(pipe_name: str, proc: subprocess.Popen, timeout: float = 15.0):
    """Connect to the headless LibreOffice UNO pipe with retries."""
    local_ctx = uno.getComponentContext()
    resolver = local_ctx.ServiceManager.createInstanceWithContext(
        "com.sun.star.bridge.UnoUrlResolver", local_ctx
    )
    url = f"uno:pipe,name={pipe_name};urp;StarOffice.ComponentContext"

    deadline = time.monotonic() + timeout
    while True:
        try:
            return resolver.resolve(url)
        except NoConnectException:
            if proc.poll() is not None:
                raise RuntimeError(
                    f"LibreOffice exited prematurely with code {proc.returncode}"
                )
            if time.monotonic() >= deadline:
                raise TimeoutError("Timed out waiting for LibreOffice UNO connection")
            time.sleep(0.1)


def export_files(ods_paths: list[Path]) -> None:
    pipe_name = f"export_sheets_{os.getpid()}"

    with tempfile.TemporaryDirectory(prefix="lo_export_") as tmp:
        tmp_dir = Path(tmp)
        prepare_user_profile(tmp_dir)

        cmd = [
            "soffice",
            "--headless",
            "--nologo",
            "--nodefault",
            "--norestore",
            f"-env:UserInstallation={tmp_dir.as_uri()}",
            f"--accept=pipe,name={pipe_name};urp;StarOffice.ComponentContext",
        ]
        proc = subprocess.Popen(
            cmd,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.PIPE,
        )
        desktop = None
        try:
            ctx = connect_uno(pipe_name, proc)
            smgr = ctx.ServiceManager
            desktop = smgr.createInstanceWithContext("com.sun.star.frame.Desktop", ctx)

            load_props = (
                make_prop("Hidden", True),
                make_prop("ReadOnly", True),
                make_prop("MacroExecutionMode", MACRO_EXEC_ALWAYS_NO_WARN),
            )
            store_props = (
                make_prop("FilterName", CSV_FILTER_NAME),
                make_prop("FilterOptions", CSV_FILTER_OPTIONS),
            )

            for ods_path in ods_paths:
                abs_ods = ods_path.resolve()
                abs_csv = abs_ods.with_suffix(".csv")
                doc = desktop.loadComponentFromURL(
                    abs_ods.as_uri(), "_blank", 0, load_props
                )
                if doc is None:
                    raise RuntimeError(f"Failed to load {abs_ods}")
                try:
                    doc.calculateAll()
                    doc.storeToURL(abs_csv.as_uri(), store_props)
                finally:
                    doc.close(True)
        finally:
            if desktop is not None:
                try:
                    desktop.terminate()
                except Exception:
                    pass
            try:
                proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                proc.terminate()
                try:
                    proc.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait()


def main(argv: list[str]) -> int:
    if len(argv) < 2:
        return 0
    ods_paths = [Path(arg) for arg in argv[1:]]
    export_files(ods_paths)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
