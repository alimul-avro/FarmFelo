@echo off
title FarmFelo (Concept 06) - Interactive UI/UX Prototype Server
echo Starting local FarmFelo UI/UX Prototype server at http://127.0.0.1:8765/Design/Prototype/
echo Press Ctrl+C to stop.
start "" "http://127.0.0.1:8765/Design/Prototype/"
cd /d "d:\Projects\FarmFelo"
python -m http.server 8765 --bind 127.0.0.1
