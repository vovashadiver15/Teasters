# -*- coding: utf-8 -*-
"""Brings the Teasters window to the foreground so the gamepad works."""
import ctypes
import sys
import time
from ctypes import wintypes

u = ctypes.windll.user32
k = ctypes.windll.kernel32

if len(sys.argv) < 2:
    sys.exit(1)
pid = int(sys.argv[1])


def windows_for_pid():
    found = []
    proc = ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)

    def cb(hwnd, _lparam):
        p = wintypes.DWORD()
        u.GetWindowThreadProcessId(hwnd, ctypes.byref(p))
        if p.value == pid and u.IsWindowVisible(hwnd):
            n = u.GetWindowTextLengthW(hwnd)
            if n > 0:
                buf = ctypes.create_unicode_buffer(n + 1)
                u.GetWindowTextW(hwnd, buf, n + 1)
                found.append((hwnd, buf.value))
        return True

    u.EnumWindows(proc(cb), 0)
    return found


u.AllowSetForegroundWindow(-1)

for _ in range(40):
    wins = windows_for_pid()
    if wins:
        hwnd, title = wins[0]
        fg = u.GetForegroundWindow()
        fg_tid = u.GetWindowThreadProcessId(fg, None)
        cur_tid = k.GetCurrentThreadId()
        attached = False
        if fg_tid and fg_tid != cur_tid:
            attached = bool(u.AttachThreadInput(cur_tid, fg_tid, True))
        u.ShowWindow(hwnd, 9)
        u.BringWindowToTop(hwnd)
        u.SetForegroundWindow(hwnd)
        u.SetFocus(hwnd)
        if attached:
            u.AttachThreadInput(cur_tid, fg_tid, False)
        if u.GetForegroundWindow() == hwnd:
            break
    time.sleep(0.2)
