import React, { useState, useEffect } from 'react';
import OrbitVisualizer from './components/OrbitVisualizer';
import AmcStateMonitor from './components/AmcStateMonitor';
import LiveCharts from './components/LiveCharts';
import ImageDigitalTwin from './components/ImageDigitalTwin';
import ScenarioControls from './components/ScenarioControls';
import { computeChannelStep } from './engine/physicsEngine';
import { Radio, RefreshCw, Activity, ShieldCheck, Navigation, CloudRain, Zap, Signal } from 'lucide-react';

export default function App() {
  const [activePreset, setActivePreset] = useState('leo_pass');
  const [isPlaying, setIsPlaying] = useState(true);
  const [currentStep, setCurrentStep] = useState(0);
  const [scenarioData, setScenarioData] = useState(null);

  const [customParams, setCustomParams] = useState({
    dist_km: 1200,
    rain_mmhr: 8,
    v_rel_mps: 4500,
    tx_power_W: 0.5
  });

  // Load pre-calculated dynamic scenario JSON dataset
  useEffect(() => {
    fetch('/dynamic_scenario_results.json')
      .then(res => res.json())
      .then(data => setScenarioData(data))
      .catch(() => {
        const N = 25;
        const times = Array.from({ length: N }, (_, i) => i * 12.5);
        const dists = times.map(t => 500 + 1500 * (1 - Math.cos((t / 300) * 2 * Math.PI)) / 2);
        const rains = times.map(t => 2 + 28 * Math.exp(-Math.pow((t - 180) / 60, 2)));
        const vels  = times.map(t => 7500 * Math.cos((t / 300) * Math.PI));
        const steps = times.map((_, i) => computeChannelStep(dists[i], rains[i], vels[i]));

        setScenarioData({
          time:            times,
          dist_km:         dists,
          rain_mmhr:       rains,
          v_rel_mps:       vels,
          SNR_dB:          steps.map(s => s.actual_SNR_dB),
          Prx_dBW:         steps.map(s => s.Prx_dBW),
          fspl_dB:         steps.map(s => s.fspl_dB),
          atten_dB:        steps.map(s => s.atten_dB),
          fd_Hz:           steps.map(s => s.fd_Hz),
          mode_amc:        steps.map(s => s.amcState.mode_idx),
          eff_amc:         steps.map(s => s.amcState.efficiency),
          ber_amc:         steps.map(s => s.ber_amc),
          fer_amc:         steps.map(s => s.fer_amc),
          thru_amc_Mbps:   steps.map(s => s.thru_amc_Mbps),
          ber_fixed1:      steps.map(s => s.ber_fixed1),
          fer_fixed1:      steps.map(s => s.ber_fixed1 * 12),
          thru_fixed1_Mbps:steps.map(s => s.thru_fixed1_Mbps),
          ber_fixed3:      steps.map(s => s.ber_fixed3),
          fer_fixed3:      steps.map(s => s.ber_fixed3 * 15),
          thru_fixed3_Mbps:steps.map(s => s.thru_fixed3_Mbps),
          psnr_amc:        steps.map(s => s.psnr_amc),
          ssim_amc:        steps.map(s => s.ssim_amc),
        });
      });
  }, []);

  // Animation loop
  useEffect(() => {
    if (!isPlaying || !scenarioData || activePreset === 'custom') return;
    const interval = setInterval(() => {
      setCurrentStep(prev => (prev + 1) % (scenarioData.time?.length || 25));
    }, 1200);
    return () => clearInterval(interval);
  }, [isPlaying, scenarioData, activePreset]);

  // Derive telemetry for current frame
  let telemetry = {};
  let amcState = { mode_idx: 1, name: 'BPSK + FEC (Rate 1/2)', efficiency: 0.5, color: '#ff5c7a' };

  if (activePreset === 'custom') {
    const step = computeChannelStep(
      customParams.dist_km,
      customParams.rain_mmhr,
      customParams.v_rel_mps
    );
    telemetry = {
      dist_km:       customParams.dist_km,
      rain_mmhr:     customParams.rain_mmhr,
      v_rel_mps:     customParams.v_rel_mps,
      fspl_dB:       step.fspl_dB,
      atten_dB:      step.atten_dB,
      Prx_dBW:       step.Prx_dBW,
      actual_SNR_dB: step.actual_SNR_dB,
      fd_Hz:         step.fd_Hz,
      ber_amc:       step.ber_amc,
      ber_fixed3:    step.ber_fixed3,
      psnr_amc:      step.psnr_amc,
      ssim_amc:      step.ssim_amc,
      thru_amc_Mbps: step.thru_amc_Mbps,
    };
    amcState = step.amcState;
  } else if (scenarioData?.time) {
    const idx = Math.min(currentStep, scenarioData.time.length - 1);
    const snr = scenarioData.SNR_dB[idx];
    if (snr < 5.0)       amcState = { mode_idx: 1, name: 'BPSK + FEC (Rate 1/2)', efficiency: 0.5, color: '#ff5c7a' };
    else if (snr < 11.0) amcState = { mode_idx: 2, name: 'QPSK + FEC (1/2)', efficiency: 1.0, color: '#ffca72' };
    else                 amcState = { mode_idx: 3, name: 'QPSK uncoded',          efficiency: 2.0, color: '#6bf0b4' };

    telemetry = {
      dist_km:       scenarioData.dist_km[idx],
      rain_mmhr:     scenarioData.rain_mmhr[idx],
      v_rel_mps:     scenarioData.v_rel_mps[idx],
      fspl_dB:       scenarioData.fspl_dB[idx],
      atten_dB:      scenarioData.atten_dB[idx],
      Prx_dBW:       scenarioData.Prx_dBW[idx],
      actual_SNR_dB: scenarioData.SNR_dB[idx],
      fd_Hz:         scenarioData.fd_Hz[idx],
      ber_amc:       scenarioData.ber_amc[idx],
      ber_fixed3:    scenarioData.ber_fixed3[idx],
      psnr_amc:      scenarioData.psnr_amc[idx],
      ssim_amc:      scenarioData.ssim_amc[idx],
      thru_amc_Mbps: scenarioData.thru_amc_Mbps?.[idx],
    };
  }

  const maxSteps = scenarioData?.time?.length || 25;
  const snr = telemetry.actual_SNR_dB;
  const snrColor = snr >= 11 ? 'green' : snr >= 5 ? 'amber' : 'red';
  const berColor = (telemetry.ber_amc ?? 1) <= 1e-4 ? 'green' : 'red';

  return (
    <div className="app-shell">
      {/* ── Top Bar ─────────────────────────────────────────── */}
      <header className="topbar">
        <div className="brand">
          <div className="brand-icon">
            <Radio size={16} color="#020d16" strokeWidth={2.5} />
          </div>
          <span className="brand-name">SatLink<span>DT</span></span>
        </div>

        <nav className="topbar-nav">
          {['Home', 'Satellite', 'Channel', 'Performance', 'Image QA'].map((item, i) => (
            <button key={item} className={`nav-btn${i === 0 ? ' active' : ''}`}>{item}</button>
          ))}
        </nav>

        <div className="topbar-right">
          <span className="status-dot">Link Active</span>
          <div style={{ width: 30, height: 30, borderRadius: 8, background: 'var(--panel)', border: '1px solid var(--line)', display: 'flex', alignItems: 'center', justifyContent: 'center', cursor: 'pointer' }}>
            <RefreshCw size={13} color="var(--text3)" />
          </div>
        </div>
      </header>

      {/* ── Main 3-column grid ──────────────────────────────── */}
      <div className="dashboard-grid" style={{ flex: 1, minHeight: 0 }}>

        {/* LEFT RAIL */}
        <div className="left-rail">

          {/* Link Insights */}
          <div className="card">
            <div className="card-header">
              <div className="card-title">
                <Activity size={11} color="var(--cyan)" />
                Link Insights
              </div>
              <span className="badge badge-mode3">12 GHz Ku</span>
            </div>
            <div className="card-body" style={{ display: 'flex', flexDirection: 'column', gap: 8 }}>
              {/* Distance — full width */}
              <div className="stat-block" style={{ gridColumn: '1/-1' }}>
                <div className="stat-label">Satellite Distance</div>
                <div className="stat-value cyan">{telemetry.dist_km ? telemetry.dist_km.toFixed(1) : '—'} <span style={{ fontSize: 11, color: 'var(--text3)' }}>km</span></div>
                <div className="stat-sub">LEO Slant Path</div>
              </div>

              <div className="stat-grid">
                <div className="stat-block">
                  <div className="stat-label">Doppler Shift</div>
                  <div className="stat-value sm" style={{ color: '#c4b5fd' }}>
                    {telemetry.fd_Hz ? (telemetry.fd_Hz / 1000).toFixed(2) : '—'}
                  </div>
                  <div className="stat-sub">kHz</div>
                </div>
                <div className="stat-block">
                  <div className="stat-label">Velocity</div>
                  <div className="stat-value sm" style={{ color: '#c4b5fd' }}>
                    {telemetry.v_rel_mps ? (telemetry.v_rel_mps / 1000).toFixed(2) : '—'}
                  </div>
                  <div className="stat-sub">km/s</div>
                </div>
                <div className="stat-block">
                  <div className="stat-label">Rain Rate</div>
                  <div className={`stat-value sm${telemetry.rain_mmhr > 5 ? ' amber' : ''}`}>
                    {telemetry.rain_mmhr ? telemetry.rain_mmhr.toFixed(1) : '0.0'}
                  </div>
                  <div className="stat-sub">mm/h</div>
                </div>
                <div className="stat-block">
                  <div className="stat-label">Rain Atten</div>
                  <div className={`stat-value sm${telemetry.atten_dB > 2 ? ' amber' : ''}`}>
                    {telemetry.atten_dB ? telemetry.atten_dB.toFixed(2) : '0.00'}
                  </div>
                  <div className="stat-sub">dB ITU-R P.838</div>
                </div>
                <div className="stat-block">
                  <div className="stat-label">Path Loss</div>
                  <div className="stat-value sm blue">
                    {telemetry.fspl_dB ? telemetry.fspl_dB.toFixed(1) : '—'}
                  </div>
                  <div className="stat-sub">dB Friis</div>
                </div>
                <div className="stat-block">
                  <div className="stat-label">Rx Power</div>
                  <div className="stat-value sm blue">
                    {telemetry.Prx_dBW ? telemetry.Prx_dBW.toFixed(1) : '—'}
                  </div>
                  <div className="stat-sub">dBW</div>
                </div>
              </div>
            </div>
          </div>

          {/* Scenario Controls */}
          <ScenarioControls
            isPlaying={isPlaying}
            setIsPlaying={setIsPlaying}
            currentStep={currentStep}
            setCurrentStep={setCurrentStep}
            maxSteps={maxSteps}
            activePreset={activePreset}
            setActivePreset={setActivePreset}
            customParams={customParams}
            setCustomParams={setCustomParams}
          />
        </div>

        {/* CENTER — Orbit Visualizer */}
        <div className="orbit-stage">
          <OrbitVisualizer telemetry={telemetry} amcState={amcState} />
        </div>

        {/* RIGHT RAIL */}
        <div className="right-rail">

          {/* Current Link Metrics */}
          <div className="card">
            <div className="card-header">
              <div className="card-title">
                <ShieldCheck size={11} color="var(--green)" />
                Current Link
              </div>
              <span className={`badge badge-mode${amcState.mode_idx}`}>
                {amcState.mode_idx === 1 ? 'BPSK' : 'QPSK'} {amcState.mode_idx < 3 ? '+FEC' : ''}
              </span>
            </div>
            <div className="card-body" style={{ display: 'flex', flexDirection: 'column', gap: 0 }}>
              <div className="link-row">
                <span className="link-key">Channel SNR</span>
                <span className={`link-val text-${snrColor}`}>{snr != null ? snr.toFixed(2) : '—'} dB</span>
              </div>
              <div className="link-row">
                <span className="link-key">AMC Mode</span>
                <span className="link-val" style={{ color: amcState.color }}>Mode {amcState.mode_idx}</span>
              </div>
              <div className="link-row">
                <span className="link-key">Efficiency</span>
                <span className="link-val text-cyan">{amcState.efficiency} b/sym</span>
              </div>
              <div className="link-row">
                <span className="link-key">Throughput</span>
                <span className="link-val text-cyan">
                  {telemetry.thru_amc_Mbps ? telemetry.thru_amc_Mbps.toFixed(1) : '—'} Mbps
                </span>
              </div>
              <div className="link-row">
                <span className="link-key">Bit Error Rate</span>
                <span className={`link-val text-${berColor}`}>
                  {telemetry.ber_amc ? telemetry.ber_amc.toExponential(2) : '—'}
                </span>
              </div>
              <div className="link-row">
                <span className="link-key">PSNR (Image)</span>
                <span className="link-val text-green">
                  {telemetry.psnr_amc ? telemetry.psnr_amc.toFixed(1) : '—'} dB
                </span>
              </div>
              <div className="link-row">
                <span className="link-key">SSIM (Image)</span>
                <span className="link-val text-green">
                  {telemetry.ssim_amc ? telemetry.ssim_amc.toFixed(3) : '—'}
                </span>
              </div>
            </div>
          </div>

          {/* AMC State Monitor */}
          <AmcStateMonitor amcState={amcState} actualSnr={telemetry.actual_SNR_dB || 0} />

          {/* Image DT compact */}
          <ImageDigitalTwin telemetry={telemetry} amcState={amcState} />
        </div>
      </div>

      {/* ── Bottom Charts Row ────────────────────────────────── */}
      <div className="lower-grid">
        <LiveCharts scenarioData={scenarioData} currentStep={currentStep} />
      </div>
    </div>
  );
}
