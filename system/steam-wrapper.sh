#!/bin/sh
# Reference Steam wrapper for NVIDIA + Wayland (Hyprland) + Proton
# Save as ~/.local/bin/steam (chmod +x) and point your steam.desktop Exec= to it.
export __GL_GSYNC_ALLOWED=1
export __GL_VRR_ALLOWED=1
export MANGOHUD=0
export DXVK_CONFIG="${DXVK_CONFIG:+$DXVK_CONFIG;}dxvk.maxFrameRate=60;dxgi.maxFrameRate=60;d3d9.maxFrameRate=60"
export VKD3D_FRAME_RATE=60
exec /usr/bin/steam -cef-disable-gpu "$@"
