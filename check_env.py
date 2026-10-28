import os
import subprocess
import sys

edge_paths = [
    r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    r"C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    os.path.expandvars(r"%LOCALAPPDATA%\Microsoft\Edge\Application\msedge.exe")
]

found_edge = None
for p in edge_paths:
    if os.path.exists(p):
        found_edge = p
        break

print(f"Edge Path: {found_edge}")

dest_dir = r"C:\Users\arati\Downloads\CLOUDCOMPUTING"
os.makedirs(dest_dir, exist_ok=True)
print(f"Destination Directory exists: {os.path.exists(dest_dir)}")
