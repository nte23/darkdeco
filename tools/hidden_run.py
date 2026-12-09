#!/usr/bin/env python3
"""Run a program on a hidden Windows desktop, so its windows never appear on the user's
screen and can never take focus (e.g. kick them out of a fullscreen game).

The process is created on a separate desktop ("WinSta0\\darkdeco_render") that is never
switched to; its children (e.g. Godot's console wrapper starting the real exe) inherit it.
Output (stdout + stderr) is captured through a temp file.

As a module:  code, log = run_hidden([exe, arg, ...], timeout=180)
As a tool:    python tools/hidden_run.py [--timeout S] -- EXE ARG ...

Render queue: the owner plays fullscreen on this machine while many agents render, so every
call takes one of 4 machine-wide slots first (4 renders = 8 Godot processes, console wrapper
plus real exe). A slot is a folder slot0..slot3 in <main checkout>/screenshots/_tools/slots,
made with an atomic mkdir; the main checkout is worked out from the .git file of a worktree,
so all checkouts of this clone share the same folders. The holder refreshes the folder's time
stamp every 5 s; a folder not refreshed for 60 s belonged to a caller that died and is taken
over. Time spent waiting does not count against 'timeout'. After 120 s without a slot, or if
anything about the queue fails, the render runs without a slot (the queue never fails one).
Environment: DARKDECO_RENDER_SLOTS_DIR (another folder), DARKDECO_RENDER_SLOT=held (a wrapper
that already holds a slot sets this for its children: take none), DARKDECO_RENDER_QUEUE=0 or
off (no queue), DARKDECO_RENDER_STALE (seconds, default 60), DARKDECO_RENDER_WAIT (seconds,
default 120). screenshots/_tools/godot_slot.py uses the same folders (it calls a slot dead
after 480 s, this module after 60 s; both refresh every 5 s).
"""
import ctypes
import ctypes.wintypes as wt
import msvcrt
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import time

DESKTOP = "darkdeco_render"
GENERIC_ALL = 0x10000000
CREATE_NO_WINDOW = 0x08000000
STARTF_USESTDHANDLES = 0x00000100
WAIT_TIMEOUT = 0x00000102


class STARTUPINFOW(ctypes.Structure):
    _fields_ = [
        ("cb", wt.DWORD), ("lpReserved", wt.LPWSTR), ("lpDesktop", wt.LPWSTR), ("lpTitle", wt.LPWSTR),
        ("dwX", wt.DWORD), ("dwY", wt.DWORD), ("dwXSize", wt.DWORD), ("dwYSize", wt.DWORD),
        ("dwXCountChars", wt.DWORD), ("dwYCountChars", wt.DWORD), ("dwFillAttribute", wt.DWORD),
        ("dwFlags", wt.DWORD), ("wShowWindow", wt.WORD), ("cbReserved2", wt.WORD), ("lpReserved2", ctypes.c_void_p),
        ("hStdInput", wt.HANDLE), ("hStdOutput", wt.HANDLE), ("hStdError", wt.HANDLE),
    ]


class PROCESS_INFORMATION(ctypes.Structure):
    _fields_ = [("hProcess", wt.HANDLE), ("hThread", wt.HANDLE), ("dwProcessId", wt.DWORD), ("dwThreadId", wt.DWORD)]


_user32 = ctypes.WinDLL("user32", use_last_error=True)
_kernel32 = ctypes.WinDLL("kernel32", use_last_error=True)
_user32.CreateDesktopW.restype = wt.HANDLE
_user32.CreateDesktopW.argtypes = [wt.LPCWSTR, wt.LPCWSTR, ctypes.c_void_p, wt.DWORD, wt.DWORD, ctypes.c_void_p]
_user32.CloseDesktop.argtypes = [wt.HANDLE]
_kernel32.CreateProcessW.argtypes = [wt.LPCWSTR, wt.LPWSTR, ctypes.c_void_p, ctypes.c_void_p, wt.BOOL, wt.DWORD,
                                     ctypes.c_void_p, wt.LPCWSTR, ctypes.POINTER(STARTUPINFOW), ctypes.POINTER(PROCESS_INFORMATION)]
_kernel32.WaitForSingleObject.argtypes = [wt.HANDLE, wt.DWORD]
_kernel32.WaitForSingleObject.restype = wt.DWORD
_kernel32.GetExitCodeProcess.argtypes = [wt.HANDLE, ctypes.POINTER(wt.DWORD)]
_kernel32.CloseHandle.argtypes = [wt.HANDLE]


SLOT_COUNT = 4


def _slots_dir():
    """The slot folder: <main checkout>/screenshots/_tools/slots, found without starting git."""
    if os.environ.get("DARKDECO_RENDER_SLOTS_DIR"):
        return os.environ["DARKDECO_RENDER_SLOTS_DIR"]
    root = main = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    git = os.path.join(root, ".git")
    if os.path.isfile(git):   # a worktree: "gitdir: <main>/.git/worktrees/<name>"
        try:
            with open(git, encoding="utf-8") as f:
                line = f.readline().strip()
        except OSError:
            line = ""
        if line.startswith("gitdir:"):
            gitdir = os.path.normpath(os.path.join(root, line[7:].strip().replace("\\", "/")))
            common = os.path.dirname(os.path.dirname(gitdir))
            if os.path.basename(common).lower() == ".git":
                main = os.path.dirname(common)
    return os.path.normpath(os.path.join(main, "screenshots", "_tools", "slots"))


def _keep_fresh(slot, token, stop):
    # refresh the slot's time stamp every 5 s, so nobody takes it over as stale
    while not stop.wait(5.0) and os.path.exists(token):
        try:
            os.utime(slot, None)
        except OSError:
            pass


def _take_slot():
    """Wait for a free slot. Returns (folder, token file, stop event), or None to render without one."""
    if os.environ.get("DARKDECO_RENDER_SLOT") == "held" or os.environ.get("DARKDECO_RENDER_QUEUE") in ("0", "off"):
        return None
    try:
        base = _slots_dir()
        os.makedirs(base, exist_ok=True)
        stale = float(os.environ.get("DARKDECO_RENDER_STALE", 60))
        wait = float(os.environ.get("DARKDECO_RENDER_WAIT", 120))
        name = "%d_%s.token" % (os.getpid(), os.urandom(4).hex())   # unique to this call
        t_end = time.time() + wait
        told = False
        while True:
            for k in range(SLOT_COUNT):
                slot = os.path.join(base, "slot%d" % k)
                for _ in range(2):   # second try after removing a stale folder
                    try:
                        os.mkdir(slot)
                    except FileExistsError:
                        if time.time() - os.path.getmtime(slot) > stale:   # its caller died
                            shutil.rmtree(slot, ignore_errors=True)
                            continue
                        break
                    token = os.path.join(slot, name)
                    try:
                        with open(token, "w") as f:
                            f.write("pid %d\n" % os.getpid())
                    except OSError:
                        shutil.rmtree(slot, ignore_errors=True)
                        raise
                    stop = threading.Event()
                    threading.Thread(target=_keep_fresh, args=(slot, token, stop), daemon=True).start()
                    return slot, token, stop
            if time.time() >= t_end:
                print("hidden_run: no free render slot after %.0f s, rendering without one" % wait,
                      file=sys.stderr, flush=True)
                return None
            if not told:
                print("hidden_run: waiting for a free render slot (%d at once on this machine)" % SLOT_COUNT,
                      file=sys.stderr, flush=True)
                told = True
            time.sleep(2.0)
    except (OSError, ValueError):
        return None


def _free_slot(held):
    if held is None:
        return
    slot, token, stop = held
    stop.set()
    if os.path.exists(token):   # still ours: not taken over by another caller as stale
        shutil.rmtree(slot, ignore_errors=True)


def run_hidden(cmd, timeout=180.0, cwd=None):
    """Run cmd (list) on the hidden desktop. Returns (exit code or "TIMEOUT", output text)."""
    held = _take_slot()   # may wait; the wait does not count against timeout
    try:
        return _run(cmd, timeout, cwd)
    finally:
        _free_slot(held)


def _run(cmd, timeout, cwd):
    hdesk = _user32.CreateDesktopW(DESKTOP, None, None, 0, GENERIC_ALL, None)   # opens it if it exists
    if not hdesk:
        raise OSError(ctypes.get_last_error(), "CreateDesktopW failed")
    out = tempfile.TemporaryFile()
    h_out = msvcrt.get_osfhandle(out.fileno())
    os.set_handle_inheritable(h_out, True)
    si = STARTUPINFOW()
    si.cb = ctypes.sizeof(STARTUPINFOW)
    si.lpDesktop = "WinSta0\\" + DESKTOP
    si.dwFlags = STARTF_USESTDHANDLES
    si.hStdOutput = h_out
    si.hStdError = h_out
    pi = PROCESS_INFORMATION()
    cmdline = ctypes.create_unicode_buffer(subprocess.list2cmdline([str(c) for c in cmd]))
    try:
        if not _kernel32.CreateProcessW(None, cmdline, None, None, True, CREATE_NO_WINDOW, None, cwd,
                                        ctypes.byref(si), ctypes.byref(pi)):
            raise OSError(ctypes.get_last_error(), "CreateProcessW failed")
        try:
            if _kernel32.WaitForSingleObject(pi.hProcess, int(timeout * 1000)) == WAIT_TIMEOUT:
                # kill the whole tree (the console wrapper starts the real exe as a child)
                subprocess.run(["taskkill", "/T", "/F", "/PID", str(pi.dwProcessId)], capture_output=True)
                _kernel32.WaitForSingleObject(pi.hProcess, 5000)
                code = "TIMEOUT"
            else:
                ec = wt.DWORD()
                _kernel32.GetExitCodeProcess(pi.hProcess, ctypes.byref(ec))
                code = ec.value
        finally:
            _kernel32.CloseHandle(pi.hThread)
            _kernel32.CloseHandle(pi.hProcess)
    finally:
        _user32.CloseDesktop(hdesk)
    out.seek(0)
    log = out.read().decode("utf-8", "replace")
    out.close()
    return code, log


if __name__ == "__main__":
    args = sys.argv[1:]
    timeout = 180.0
    if args[:1] == ["--timeout"]:
        timeout = float(args[1])
        args = args[2:]
    if args[:1] == ["--"]:
        args = args[1:]
    code, log = run_hidden(args, timeout)
    sys.stdout.write(log)
    print("exit=%s" % code)
    sys.exit(0 if code == 0 else 1)
