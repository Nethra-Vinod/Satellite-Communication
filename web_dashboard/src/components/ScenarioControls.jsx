import React from 'react';
import { Play, Pause, RotateCcw, Sliders, Navigation, CloudRain } from 'lucide-react';

export default function ScenarioControls({
  isPlaying, setIsPlaying,
  currentStep, setCurrentStep,
  maxSteps,
  activePreset, setActivePreset,
  customParams, setCustomParams
}) {
  const presets = [
    { id: 'leo_pass', label: 'LEO Overhead Pass', Icon: Navigation },
    { id: 'storm',    label: 'Severe Rainstorm',   Icon: CloudRain },
    { id: 'custom',   label: 'Manual Sliders',     Icon: Sliders },
  ];

  return (
    <div className="scenario-card">
      {/* Header */}
      <div className="flex-between" style={{ marginBottom: 2 }}>
        <div className="card-title">
          <Sliders size={11} color="var(--cyan)" />
          Scenario Controls
        </div>
      </div>

      {/* Preset Buttons */}
      <div className="scenario-presets">
        {presets.map(({ id, label, Icon }) => (
          <button
            key={id}
            className={`preset-btn${activePreset === id ? ' active' : ''}`}
            onClick={() => {
              setActivePreset(id);
              if (id !== 'custom') setIsPlaying(true);
            }}
          >
            <Icon size={11} />
            {label}
          </button>
        ))}
      </div>

      <div className="divider" />

      {/* Playback Controls */}
      <div className="playback-row">
        <button
          className="play-btn"
          onClick={() => setIsPlaying(p => !p)}
        >
          {isPlaying
            ? <><Pause size={11} /> Pause</>
            : <><Play  size={11} /> Play</>}
        </button>
        <button
          className="reset-btn"
          title="Reset to step 0"
          onClick={() => { setIsPlaying(false); setCurrentStep(0); }}
        >
          <RotateCcw size={13} />
        </button>
      </div>

      {/* Timeline scrubber */}
      <div className="timeline-wrap">
        <div className="timeline-labels">
          <span>Step {(currentStep ?? 0) + 1}/{maxSteps ?? 25}</span>
          <span>T = {((currentStep ?? 0) * 12.5).toFixed(0)} s</span>
        </div>
        <input
          type="range"
          min={0}
          max={(maxSteps ?? 25) - 1}
          value={currentStep}
          onChange={e => {
            setIsPlaying(false);
            setCurrentStep(parseInt(e.target.value, 10));
          }}
        />
      </div>

      {/* Custom Sliders */}
      {activePreset === 'custom' && (
        <>
          <div className="divider" />
          <div className="slider-group">
            <div className="slider-row">
              <div className="slider-header">
                <span className="slider-label">Distance</span>
                <span className="slider-val">{customParams.dist_km} km</span>
              </div>
              <input
                type="range" min={500} max={15000} step={250}
                value={customParams.dist_km}
                onChange={e => setCustomParams(p => ({ ...p, dist_km: +e.target.value }))}
              />
            </div>

            <div className="slider-row">
              <div className="slider-header">
                <span className="slider-label">Rain Rate</span>
                <span className="slider-val amber">{customParams.rain_mmhr} mm/h</span>
              </div>
              <input
                className="amber"
                type="range" min={0} max={50} step={1}
                value={customParams.rain_mmhr}
                onChange={e => setCustomParams(p => ({ ...p, rain_mmhr: +e.target.value }))}
              />
            </div>

            <div className="slider-row">
              <div className="slider-header">
                <span className="slider-label">Velocity</span>
                <span className="slider-val green">{(customParams.v_rel_mps / 1000).toFixed(1)} km/s</span>
              </div>
              <input
                className="green"
                type="range" min={0} max={10000} step={100}
                value={customParams.v_rel_mps}
                onChange={e => setCustomParams(p => ({ ...p, v_rel_mps: +e.target.value }))}
              />
            </div>

            <div className="slider-row">
              <div className="slider-header">
                <span className="slider-label">Tx Power</span>
                <span className="slider-val">{customParams.tx_power_W} W</span>
              </div>
              <input
                type="range" min={0.1} max={10} step={0.1}
                value={customParams.tx_power_W}
                onChange={e => setCustomParams(p => ({ ...p, tx_power_W: +e.target.value }))}
              />
            </div>
          </div>
        </>
      )}
    </div>
  );
}
