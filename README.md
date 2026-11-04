# Satellite Communication Digital Twin

A simulation and visualization project for satellite communication links, orbit geometry, channel effects, and digital-twin-style monitoring.

## Project structure

- `matlab/` — MATLAB simulation and analysis scripts
- `web_dashboard/` — React + Vite dashboard for the interactive orbit and link visualizer
- `dataset/` — scenario and output data
- `documentation/` — supporting documentation
- `server.py` — local server entry point
- `validate_end_to_end.py` — end-to-end validation script

## Features

- Satellite orbit and link geometry visualization
- Rain attenuation, Doppler, and Rician fading effects
- AMC / modulation behavior simulation
- Web dashboard for exploring the digital twin

## Local setup

### 1) Frontend dashboard

```bash
cd web_dashboard
npm install
npm run dev -- --host 0.0.0.0
```

Then open the local URL shown by Vite, typically:

```text
http://localhost:5173/
```

### 2) Backend / validation

From the project root:

```bash
python server.py
python validate_end_to_end.py
```

## GitHub setup

After creating the GitHub repository, run:

```bash
git init
git add .
git commit -m "Initial project import"
git branch -M main
git remote add origin <your-github-repo-url>
git push -u origin main
```

## Notes

This project includes both MATLAB-based analysis and a browser-based dashboard. The frontend is the most interactive way to inspect the orbit, channel behavior, and telemetry overlays.
