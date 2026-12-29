#!/usr/bin/env python3
"""Lays out the window you see when you open Dito.dmg: Dito on the left, Applications on the right.

Writes Resources/dmg.DS_Store, the file Finder reads it from. Run it again only to change the layout:
pip install ds_store && python3 scripts/draw-dmg-window.py
"""
import os
from pathlib import Path

from ds_store import DSStore

target = Path(__file__).resolve().parent.parent / "Resources" / "dmg.DS_Store"
if target.exists():
    os.remove(target)
with DSStore.open(str(target), "w+") as store:
    store["."]["bwsp"] = {
        "ShowStatusBar": False, "ShowPathbar": False, "ShowToolbar": False, "ShowTabView": False, "ShowSidebar": False,
        "ContainerShowSidebar": False, "WindowBounds": "{{300, 300}, {520, 320}}",
    }
    store["."]["icvp"] = {
        "viewOptionsVersion": 1, "backgroundType": 0, "arrangeBy": "none", "iconSize": 112.0, "textSize": 13.0,
        "gridSpacing": 100.0, "gridOffsetX": 0.0, "gridOffsetY": 0.0, "labelOnBottom": True, "showIconPreview": True,
        "showItemInfo": False, "backgroundColorRed": 1.0, "backgroundColorGreen": 1.0, "backgroundColorBlue": 1.0,
    }
    store["."]["vSrn"] = ("long", 1)
    store["Dito.app"]["Iloc"] = (145, 130)
    store["Applications"]["Iloc"] = (375, 130)
