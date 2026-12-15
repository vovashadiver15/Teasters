# -*- coding: utf-8 -*-
"""Reads an XInput controller and mirrors it into a JSON file for the game.

Usage: python pad_bridge.py <output.json> <game_pid>
"""
import ctypes
import json
import os
import sys
import time
from ctypes import wintypes

if len(sys.argv) < 3:
    sys.exit(1)

OUT = sys.argv[1]
GAME_PID = int(sys.argv[2])
TMP = OUT + ".tmp"

xi = None
for name in ("XInput1_4.dll", "XInput1_3.dll", "xinput9_1_0.dll"):
    try:
        xi = ctypes.WinDLL(name)
        break
    except OSError:
        continue
if xi is None:
    sys.exit(1)


class XINPUT_GAMEPAD(ctypes.Structure):
    _fields_ = [
        ("wButtons", wintypes.WORD),
        ("bLeftTrigger", ctypes.c_ubyte),
        ("bRightTrigger", ctypes.c_ubyte),
        ("sThumbLX", ctypes.c_short),
        ("sThumbLY", ctypes.c_short),
        ("sThumbRX", ctypes.c_short),
        ("sThumbRY", ctypes.c_short),
    ]


class XINPUT_STATE(ctypes.Structure):
    _fields_ = [("dwPacketNumber", wintypes.DWORD), ("Gamepad", XINPUT_GAMEPAD)]


xi.XInputGetState.argtypes = [wintypes.DWORD, ctypes.POINTER(XINPUT_STATE)]
xi.XInputGetState.restype = wintypes.DWORD

BTN = {
    0x1000: 0,   # A
    0x2000: 1,   # B
    0x4000: 2,   # X
    0x8000: 3,   # Y
    0x0020: 4,   # Back
    0x0010: 6,   # Start
    0x0040: 7,   # L3
    0x0080: 8,   # R3
    0x0100: 9,   # LB
    0x0200: 10,  # RB
    0x0001: 11,  # D-Up
    0x0002: 12,  # D-Down
    0x0004: 13,  # D-Left
    0x0008: 14,  # D-Right
}

kernel32 = ctypes.windll.kernel32
PROCESS_QUERY_LIMITED_INFORMATION = 0x1000


def game_alive():
    h = kernel32.OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, False, GAME_PID)
    if not h:
        return False
    kernel32.CloseHandle(h)
    return True


def read_state():
    for slot in range(4):
        st = XINPUT_STATE()
        if xi.XInputGetState(slot, ctypes.byref(st)) == 0:
            gp = st.Gamepad
            buttons = {}
            for bit, idx in BTN.items():
                buttons[str(idx)] = bool(gp.wButtons & bit)
            axes = {
                "0": max(-1.0, gp.sThumbLX / 32767.0),
                "1": max(-1.0, -gp.sThumbLY / 32767.0),
                "2": max(-1.0, gp.sThumbRX / 32767.0),
                "3": max(-1.0, -gp.sThumbRY / 32767.0),
                "4": gp.bLeftTrigger / 255.0,
                "5": gp.bRightTrigger / 255.0,
            }
            return {
                "connected": True,
                "slot": slot,
                "packet": st.dwPacketNumber,
                "buttons": buttons,
                "axes": axes,
                "ts": time.time(),
            }
    return {"connected": False, "buttons": {}, "axes": {}, "ts": time.time()}


last_alive = time.time()
while True:
    if time.time() - last_alive > 0.5:
        if not game_alive():
            break
        last_alive = time.time()
    payload = read_state()
    try:
        with open(TMP, "w", encoding="utf-8") as f:
            json.dump(payload, f)
        os.replace(TMP, OUT)
    except OSError:
        pass
    time.sleep(1.0 / 60.0)
