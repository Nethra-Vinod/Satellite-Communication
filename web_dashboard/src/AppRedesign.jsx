import React, { useEffect, useMemo, useState, useRef } from 'react';
import EarthVisualizer from './components/EarthVisualizer';
import {
  Activity, Bell, CloudRain, Globe2, Pause, Play, Plus,
  RotateCcw, Satellite, Search, Settings, Signal, Zap, Radio
} from 'lucide-react';
import { computeChannelStep, computeOrbitalGeometry } from './engine/physicsEngine';

/* ─────────────────────────────────────────────────────────────────────────────
   Sub-components
───────────────────────────────────────────────────────────────────────────── */

function InsightCard({ title, subtitle, statusColor, active, icon: Icon, onClick }) {
  return (
    <div className={`insight-card${active ? ' insight-card--active' : ''}`} onClick={onClick}>
      <div className="insight-card__thumb" style={{ borderColor: `${statusColor}44` }}>
        {Icon ? <Icon size={18} color={statusColor} /> : <Satellite size={18} color={statusColor} />}
      </div>
      <div className="insight-card__body">
        <div className="insight-card__eyebrow">Satellite</div>
        <div className="insight-card__title">{title}</div>
        <div className="insight-card__status">
          <span className="insight-card__dot" style={{ background: statusColor, boxShadow: `0 0 6px ${statusColor}` }} />
          <span style={{ color: statusColor }}>{subtitle}</span>
        </div>
      </div>
      <button className="insight-card__arrow">↗</button>
    </div>
  );
}

function MetricPill({ label, value, unit, color = 'var(--text)' }) {
  return (
    <div className="metric-pill">
      <div className="metric-pill__value" style={{ color }}>
        {value ?? '—'}
        {unit && <span className="metric-pill__unit">{unit}</span>}
      </div>
      <div className="metric-pill__label">{label}</div>
    </div>
  );
}

function SimulationMetric({ label, value, unit, color = 'var(--text)' }) {
  return (
    <div className="cat-bar active">
      <div className="cat-bar__label">{label}</div>
      <div className="cat-bar__track">
        <div className="cat-bar__fill" style={{ width: '100%', background: color }} />
      </div>
      <div className="cat-bar__value">{value ?? '—'}{unit && ` ${unit}`}</div>
    </div>
  );
}

function RadarPing() {
  return (
    <div className="radar">
      <div className="radar__ring radar__ring--1" />
      <div className="radar__ring radar__ring--2" />
      <div className="radar__ring radar__ring--3" />
      <div className="radar__center" />
      <div className="radar__sweep" />
      <div className="radar__blip radar__blip--a" />
      <div className="radar__blip radar__blip--b" />
    </div>
  );
}

function OrbitView({ telemetry, amc, trueAnomaly, params, isPlaying, setIsPlaying }) {
  return (
    <section className="orbit-page">
      <div className="orbit-stage">
        <div className="orbit-stage__header">
          <div>
            <span className="orbit-stage__eyebrow">Dynamic Simulation / Orbital Mechanics</span>
            <div className="orbit-stage__title">Orbital Trajectory &amp; Link Geometry</div>
          </div>
          <span className="orbit-stage__chip"><span className="live-dot" /> DYNAMIC SIMULATION</span>
        </div>
        <div className="orbit-canvas">
          <EarthVisualizer
            telemetry={telemetry}
            amcState={amc}
            trueAnomalyDeg={trueAnomaly}
            rainCellActive={params.rain_mmhr > 0}
          />
        </div>
        <div className="orbit-stage__footer">
          <button className="explore-btn" onClick={() => setIsPlaying(value => !value)}>
            {isPlaying ? <Pause size={14} /> : <Globe2 size={14} />}
            {isPlaying ? 'Pause' : 'Explore'}
          </button>
          <div className="chat-input-fake" onClick={() => alert('Input chat not wired')}>
            <span>Tell me what you want to know...</span>
            <Signal size={13} color="var(--text3)" />
          </div>
          <div className="orbit-stage__stats">
            <span><Zap size={11} /> {telemetry.Prx_dBW?.toFixed(1)} dBW</span>
            <span><Globe2 size={11} /> 35.6° N Ground Station</span>
            <span>Ku-band 12 GHz</span>
          </div>
        </div>
      </div>
    </section>
  );
}

function DetailRow({ label, value }) {
  return (
    <div className="nav-view__row">
      <span>{label}</span>
      <strong>{value ?? '—'}</strong>
    </div>
  );
}

function SatelliteView({ telemetry, params, amc }) {
  return (
    <section className="nav-view">
      <div className="nav-view__header">
        <div>
          <span className="orbit-stage__eyebrow">Dynamic Simulation / Link State</span>
          <h1>Satellite &amp; Link Details</h1>
        </div>
        <span className="orbit-stage__chip"><span className="live-dot" /> CURRENT SIMULATION STATE</span>
      </div>
      <div className="nav-view__grid">
        <div className="nav-view__panel">
          <div className="nav-view__panel-title"><Satellite size={14} /> Orbital State</div>
          <DetailRow label="Altitude" value={`${params.altitude_km.toFixed(0)} km`} />
          <DetailRow label="Velocity" value={`${(telemetry.v_orb_kms ?? 0).toFixed(2)} km/s`} />
          <DetailRow label="Distance" value={`${(telemetry.dist_km ?? 0).toFixed(1)} km`} />
          <DetailRow label="Elevation" value={`${(telemetry.elevation_deg ?? 0).toFixed(1)}°`} />
        </div>
        <div className="nav-view__panel">
          <div className="nav-view__panel-title"><Signal size={14} /> Channel State</div>
          <DetailRow label="Doppler" value={`${((telemetry.fd_Hz ?? 0) / 1000).toFixed(2)} kHz`} />
          <DetailRow label="Frequency" value="12 GHz Ku-band" />
          <DetailRow label="FSPL" value={`${(telemetry.fspl_dB ?? 0).toFixed(1)} dB`} />
          <DetailRow label="Rician K-factor" value={`${(telemetry.rician_k_factor_dB ?? 0).toFixed(1)} dB`} />
        </div>
        <div className="nav-view__panel nav-view__panel--accent">
          <div className="nav-view__panel-title"><Activity size={14} /> Link Performance</div>
          <DetailRow label="SNR" value={`${(telemetry.actual_SNR_dB ?? 0).toFixed(1)} dB`} />
          <DetailRow label="AMC mode" value={`M-0${amc.mode_idx} · ${amc.name}`} />
          <DetailRow label="Rain attenuation" value={`${(telemetry.atten_dB ?? 0).toFixed(2)} dB`} />
          <DetailRow label="Throughput" value={`${(telemetry.thru_amc_Mbps ?? 0).toFixed(1)} Mbps`} />
        </div>
      </div>
    </section>
  );
}

function ReleasesView() {
  return (
    <section className="nav-view">
      <div className="nav-view__header">
        <div>
          <span className="orbit-stage__eyebrow">Project Information</span>
          <h1>SatLink-DT Releases</h1>
        </div>
        <span className="badge badge-mode3">VALIDATED</span>
      </div>
      <div className="nav-view__release-grid">
        <div className="nav-view__panel nav-view__panel--accent">
          <div className="nav-view__panel-title"><Radio size={14} /> Current Release</div>
          <div className="release-version">Phase 15</div>
          <p>Satellite Communication Digital Twin</p>
          <DetailRow label="Validation status" value="ALL PASSED" />
          <DetailRow label="Dynamic timeline" value="25 steps" />
        </div>
        <div className="nav-view__panel">
          <div className="nav-view__panel-title"><Zap size={14} /> Implemented Modules</div>
          <div className="release-list">
            <span>Link budget and Friis FSPL</span>
            <span>ITU-R P.838 rain attenuation</span>
            <span>Rician fading and K-factor</span>
            <span>Doppler compensation and equalization</span>
            <span>Rule-based AMC with DSP/FEC</span>
            <span>BER, FER, PSNR and SSIM metrics</span>
          </div>
        </div>
      </div>
    </section>
  );
}

/* ─────────────────────────────────────────────────────────────────────────────
   Main App
───────────────────────────────────────────────────────────────────────────── */
const NAV_ITEMS = ['Home', 'Satellite', 'Orbits', 'Releases'];

export default function AppRedesign() {
  const [activeTab, setActiveTab] = useState('Home');
  const [scenario, setScenario] = useState('leo_pass');
  const [isPlaying, setIsPlaying] = useState(false);
  const [trueAnomaly, setTrueAnomaly] = useState(0); // Starts at 0 (overhead)
  
  // Custom params for MANUAL mode
  const [params, setParams] = useState({
    altitude_km: 1900,
    rain_mmhr: 0,
  });

  // Apply scenario defaults
  useEffect(() => {
    if (scenario === 'leo_pass') {
      setParams({ altitude_km: 450, rain_mmhr: 0 });
    } else if (scenario === 'storm') {
      setParams({ altitude_km: 450, rain_mmhr: 25 });
    }
  }, [scenario]);

  /* Animation loop ─────────────────────────────────────────────────────── */
  const requestRef = useRef();
  const previousTimeRef = useRef();

  const animate = time => {
    if (previousTimeRef.current != undefined && isPlaying) {
      const deltaTime = time - previousTimeRef.current;
      // Advance true anomaly (orbit). Adjust speed factor for visual appeal.
      // 1 deg per frame is fast, let's do based on actual time.
      const timeScale = 0.05; // speed multiplier
      setTrueAnomaly(prev => (prev + deltaTime * timeScale) % 360);
    }
    previousTimeRef.current = time;
    if (isPlaying) {
      requestRef.current = requestAnimationFrame(animate);
    }
  };

  useEffect(() => {
    if (isPlaying) {
      requestRef.current = requestAnimationFrame(animate);
    } else {
      cancelAnimationFrame(requestRef.current);
    }
    return () => cancelAnimationFrame(requestRef.current);
  }, [isPlaying]);

  /* Physics calculations ─────────────────────────────────────────────────── */
  const telemetry = useMemo(() => {
    // 1. Calculate orbital geometry based on trueAnomaly and altitude
    const geom = computeOrbitalGeometry(trueAnomaly, params.altitude_km);
    
    // 2. Feed geometry into physics engine to get link metrics
    const step = computeChannelStep(geom.dist_km, params.rain_mmhr, geom.v_rel_mps);
    
    return {
      ...geom,
      ...step,
      actual_SNR_dB: step.actual_SNR_dB
    };
  }, [trueAnomaly, params]);

  const amc = telemetry.amcState;

  /* Derived display values ─────────────────────────────────────────────── */
  const snr = telemetry.actual_SNR_dB ?? 0;
  const linkState = snr >= 11
    ? { label: 'Nominal',  color: '#6bf0b4' }
    : snr >= 5
    ? { label: 'Degraded', color: '#ffca72' }
    : { label: 'Critical', color: '#ff5c7a' };

  const altKm    = params.altitude_km.toFixed(0);
  const velKms   = (telemetry.v_orb_kms ?? 0).toFixed(1);
  const snrDb    = snr.toFixed(1);
  const berVal   = telemetry.ber_amc?.toExponential(1) ?? '—';
  const thruput  = (telemetry.thru_amc_Mbps ?? 0).toFixed(1);
  const elapsed  = trueAnomaly / 360 * (telemetry.v_orb_kms ? (2*Math.PI*(6371+params.altitude_km))/telemetry.v_orb_kms : 5400); 

  const SCENARIOS = [
    { id: 'leo_pass', label: 'LEO PASS',  date: 'T+0s',    desc: 'LEO Zenith Pass'     },
    { id: 'storm',    label: 'RAIN CELL', date: 'T+60s',   desc: 'Rain Cell Intercept' },
    { id: 'custom',   label: 'MANUAL',    date: 'Live',    desc: 'Manual Link Test'    },
  ];

  const AMC_MODES = [
    { id: 'mode1_demo', label: 'M-01', description: 'BPSK + FEC 1/2 (<5 dB)', altitude_km: 5000, rain_mmhr: 75 },
    { id: 'mode2_demo', label: 'M-02', description: 'QPSK + FEC 1/2 (5–<11 dB)', altitude_km: 5000, rain_mmhr: 50 },
    { id: 'mode3_demo', label: 'M-03', description: 'QPSK uncoded (≥11 dB)', altitude_km: 450, rain_mmhr: 0 },
  ];

  function selectScenario(id) {
    setScenario(id);
    if (id === 'leo_pass') setParams({ altitude_km: 450, rain_mmhr: 0 });
    if (id === 'storm') setParams({ altitude_km: 450, rain_mmhr: 25 });
    if (id === 'custom') setParams({ altitude_km: 1900, rain_mmhr: 0 });
  }

  function selectAmcDemo(mode) {
    setScenario(mode.id);
    setTrueAnomaly(0);
    setParams({ altitude_km: mode.altitude_km, rain_mmhr: mode.rain_mmhr });
  }

  function resetSim() {
    setTrueAnomaly(0);
    setIsPlaying(false);
  }

  /* ── RENDER ─────────────────────────────────────────────────────────────── */
  return (
    <div className="app-shell">

      {/* ── TOP BAR ──────────────────────────────────────────────────────── */}
      <header className="topbar">
        <div className="brand">
          <div className="brand-icon"><Radio size={16} color="#020d16" strokeWidth={2.5} /></div>
          <span className="brand-name">SatLink<span>-DT</span></span>
        </div>

        <nav className="topbar-nav">
          {NAV_ITEMS.map(item => (
            <button
              key={item}
              className={`nav-btn${activeTab === item ? ' active' : ''}`}
              onClick={() => setActiveTab(item)}
            >
              {item}
            </button>
          ))}
        </nav>

        <div className="topbar-right">
          <button className="icon-btn" onClick={() => alert('Search clicked')}><Search size={14} /></button>
          <button className="icon-btn" onClick={() => alert('Notifications clicked')}><Bell size={14} /></button>
          <button className="icon-btn" onClick={() => alert('Settings clicked')}><Settings size={14} /></button>
          <div className="avatar-btn">DT</div>
        </div>
      </header>

      {activeTab === 'Orbits' ? (
        <OrbitView
          telemetry={telemetry}
          amc={amc}
          trueAnomaly={trueAnomaly}
          params={params}
          isPlaying={isPlaying}
          setIsPlaying={setIsPlaying}
        />
      ) : activeTab === 'Satellite' ? (
        <SatelliteView telemetry={telemetry} params={params} amc={amc} />
      ) : activeTab === 'Releases' ? (
        <ReleasesView />
      ) : <>

      {/* ── MAIN 3-COLUMN GRID ──────────────────────────────────────────── */}
      <div className="main-grid">

        {/* LEFT: Link Insights ────────────────────────────────────────── */}
        <aside className="left-panel">
          <div className="panel-heading">
            <Activity size={13} color="var(--cyan)" />
            Link Insights
          </div>

          <div className="section-label">Link Status</div>
          <InsightCard
            title="SatLink Primary"
            subtitle={`${linkState.label} · SNR ${snrDb} dB`}
            statusColor={linkState.color}
            active={scenario !== 'custom'}
            onClick={() => selectScenario('leo_pass')}
          />
          <InsightCard
            title="James Webb Monitor"
            subtitle={`Doppler: ${((telemetry.fd_Hz ?? 0) / 1000).toFixed(2)} kHz`}
            statusColor="#5b8dff"
            icon={Signal}
            onClick={() => selectScenario('custom')}
          />

          <div className="section-label" style={{ marginTop: 4 }}>Channel Conditions</div>
          <InsightCard
            title="Rain Cell Alert"
            subtitle={`Attenuation ${(telemetry.atten_dB ?? 0).toFixed(2)} dB`}
            statusColor={telemetry.atten_dB > 3 ? '#ffca72' : '#6bf0b4'}
            icon={CloudRain}
            onClick={() => selectScenario('storm')}
          />

          <div className="section-label" style={{ marginTop: 4 }}>System Status</div>
          <InsightCard
            title="AMC Controller"
            subtitle={`${amc.name} active`}
            statusColor={amc.color}
          />
          <InsightCard
            title="Image Recovery"
            subtitle={`PSNR ${(telemetry.psnr_amc ?? 0).toFixed(1)} dB · SSIM ${(telemetry.ssim_amc ?? 0).toFixed(3)}`}
            statusColor="#65e6ff"
            icon={Zap}
          />

          {/* Simulation controls ─────────────────────────────────────── */}
          <div className="sim-controls">
            <div className="section-label">Simulation</div>
            <div className="scenario-tab-row">
              {SCENARIOS.map(s => (
                <button
                  key={s.id}
                  className={`scenario-tab${scenario === s.id ? ' scenario-tab--active' : ''}`}
                  onClick={() => selectScenario(s.id)}
                >
                  {s.label}
                </button>
              ))}
            </div>
            <div className="section-label" style={{ marginTop: 10 }}>AMC Modes</div>
            <div className="amc-mode-legend">
              {AMC_MODES.map(mode => (
                <button
                  key={mode.id}
                  className={`scenario-tab${amc.mode_idx === Number(mode.label.slice(-1)) ? ' scenario-tab--active' : ''}`}
                  onClick={() => selectAmcDemo(mode)}
                  title={mode.description}
                >
                  <strong>{mode.label}</strong> {mode.description}
                </button>
              ))}
            </div>
            <div className="playback-row">
              <button className="play-btn" onClick={() => setIsPlaying(v => !v)}>
                {isPlaying ? <Pause size={13} /> : <Play size={13} />}
                {isPlaying ? 'Pause' : 'Run Simulation'}
              </button>
              <button className="reset-btn" onClick={resetSim} title="Reset Simulation">
                <RotateCcw size={13} />
              </button>
            </div>
            {scenario === 'custom' && (
              <div className="slider-group">
                {[
                  ['altitude_km', 'Altitude',  'km',   300,  5000,  50 ],
                  ['rain_mmhr', 'Rain Rate', 'mm/h', 0,    150,   1  ],
                ].map(([key, label, unit, min, max, step]) => (
                  <div key={key} className="slider-row">
                    <div className="slider-header">
                      <span className="slider-label">{label}</span>
                      <span className="slider-val">{params[key]} {unit}</span>
                    </div>
                    <input
                      type="range" min={min} max={max} step={step} value={params[key]}
                      onChange={e => setParams(p => ({ ...p, [key]: Number(e.target.value) }))}
                    />
                  </div>
                ))}
              </div>
            )}
          </div>
        </aside>

        {/* CENTER: Orbit Stage ────────────────────────────────────────── */}
        <section className="orbit-stage">
          <div className="orbit-stage__header">
            <div>
              <span className="orbit-stage__eyebrow">Interactive Orbit & Link Visualizer</span>
              <div className="orbit-stage__title">Earth / Satellite Geometry</div>
            </div>
            <span className="orbit-stage__chip">
              <span className="live-dot" /> DYNAMIC SIMULATION
            </span>
          </div>

          <div className="orbit-canvas">
            <EarthVisualizer 
              telemetry={telemetry} 
              amcState={amc} 
              trueAnomalyDeg={trueAnomaly} 
              rainCellActive={params.rain_mmhr > 0} 
            />
          </div>

          <div className="orbit-stage__footer">
            <button className="explore-btn" onClick={() => setIsPlaying(v => !v)}>
              {isPlaying ? <Pause size={14} /> : <Globe2 size={14} />}
              {isPlaying ? 'Pause' : 'Explore'}
            </button>
            <div className="chat-input-fake" onClick={() => alert('Input chat not wired')}>
              <span>Tell me what you want to know...</span>
              <Signal size={13} color="var(--text3)" />
            </div>
            <div className="orbit-stage__stats">
              <span><Zap size={11} /> {telemetry.Prx_dBW?.toFixed(1)} dBW</span>
              <span><Globe2 size={11} /> 35.6° N Ground Station</span>
              <span>Ku-band 12 GHz</span>
            </div>
          </div>
        </section>

        {/* RIGHT: SAT Info Card ───────────────────────────────────────── */}
        <aside className="sat-card">
          <div className="sat-card__top">
            <div>
              <div className="sat-card__eyebrow">Code</div>
              <div className="sat-card__code">SAT-DT</div>
            </div>
            <button className="sat-close-btn" onClick={() => alert('Close clicked')}>✕</button>
          </div>

          <div className="sat-metrics">
            <MetricPill label="Current altitude"  value={altKm}   unit="KM"    color="var(--text)"  />
            <MetricPill label="Orbital velocity"  value={velKms}  unit="KM/S"  color="var(--text)"  />
            <MetricPill label="Channel SNR"       value={snrDb}   unit="dB"    color={linkState.color} />
            <MetricPill label="Throughput"        value={thruput} unit="Mbps"  color="var(--cyan)"  />
            <MetricPill label="Type of orbit"     value="LEO"               color="var(--text)"  />
            <MetricPill label="AMC Mode"          value={`M-0${amc.mode_idx}`} color={amc.color} />
          </div>

          <div className="sat-rows">
            {[
              ['Bit Error Rate', berVal,                     amc.color           ],
              ['Modulation',     amc.modulation,             'var(--text)'       ],
              ['FEC Coding',     amc.fec ? 'Viterbi 1/2' : 'Uncoded', 'var(--text2)'],
              ['Path Loss',      `${(telemetry.fspl_dB ?? 0).toFixed(1)} dB`, 'var(--blue)'],
              ['Purpose',        'Earth Observe',            'var(--text)'       ],
            ].map(([label, value, color]) => (
              <div key={label} className="sat-row">
                <span className="sat-row__label">{label}</span>
                <span className="sat-row__value" style={{ color }}>{value}</span>
              </div>
            ))}
          </div>

          <button className="sat-plus-btn" onClick={() => alert('Plus clicked')}><Plus size={15} /></button>

          <div className="sat-radar-wrap">
            <RadarPing />
          </div>

          <div className="sat-link-state" style={{ borderColor: `${linkState.color}44` }}>
            <span className="sat-ls-dot" style={{ background: linkState.color, boxShadow: `0 0 8px ${linkState.color}` }} />
            <span style={{ color: linkState.color, fontWeight: 600 }}>{linkState.label}</span>
            <span className="sat-ls-mode">{amc.name}</span>
          </div>
        </aside>

      </div>

      {/* ── BOTTOM ROW ──────────────────────────────────────────────────── */}
      <div className="bottom-grid">

        {/* Upcoming Scenarios / Launches ─────────────────────────────── */}
        <div className="bottom-card">
          <div className="bottom-card__header">
            <span className="bottom-card__title">Upcoming Scenarios</span>
            <button className="bottom-card__btn">↗</button>
          </div>
          <div className="launch-tabs">
            {SCENARIOS.map(s => (
              <button
                key={s.id}
                className={`launch-tab${scenario === s.id ? ' launch-tab--active' : ''}`}
                onClick={() => setScenario(s.id)}
              >
                <span className="launch-tab__date">{s.date}</span>
                <span className="launch-tab__label">{s.label}</span>
              </button>
            ))}
          </div>
          <div className="launch-detail">
            <div className="launch-detail__name">
              {SCENARIOS.find(s => s.id === scenario)?.desc ?? '—'}
            </div>
            <div className="launch-detail__meta">
              <span className="launch-detail__tag">
                {scenario === 'leo_pass' ? '▲ LEO' : scenario === 'storm' ? '🌧 Rain' : '⚙ Custom'}
              </span>
              <span>{scenario === 'leo_pass' ? '12 GHz Ku-Band' : scenario === 'storm' ? 'ITU-R P.838' : 'Manual'}</span>
            </div>
            <div className="launch-bar-row">
              <span className="launch-bar-label">Throughput</span>
              <div className="launch-bar-track">
                <div className="launch-bar-fill" style={{ width: `${Math.min(100, (telemetry.thru_amc_Mbps ?? 0) / 20 * 100)}%`, background: amc.color }} />
              </div>
              <span className="launch-bar-val">{thruput} Mbps</span>
            </div>
            <div className="launch-bar-row">
              <span className="launch-bar-label">PSNR</span>
              <div className="launch-bar-track">
                <div className="launch-bar-fill" style={{ width: `${Math.min(100, ((telemetry.psnr_amc ?? 0) / 50) * 100)}%`, background: 'var(--cyan)' }} />
              </div>
              <span className="launch-bar-val">{(telemetry.psnr_amc ?? 0).toFixed(1)} dB</span>
            </div>
          </div>
        </div>

        {/* Simulation metrics ────────────────────────────────────────── */}
        <div className="bottom-card">
          <div className="bottom-card__header">
            <span className="bottom-card__title">Dynamic Simulation Metrics</span>
            <span className="bottom-card__btn">T+{elapsed.toFixed(0)}s</span>
          </div>
          <div className="cat-bars">
            <SimulationMetric label="SNR" value={snrDb} unit="dB" color={linkState.color} />
            <SimulationMetric label="BER" value={berVal} color={amc.color} />
            <SimulationMetric label="FER" value={telemetry.fer_amc?.toExponential(1)} color={amc.color} />
            <SimulationMetric label="Doppler" value={((telemetry.fd_Hz ?? 0) / 1000).toFixed(2)} unit="kHz" color="var(--blue)" />
            <SimulationMetric label="Rain Attenuation" value={(telemetry.atten_dB ?? 0).toFixed(2)} unit="dB" color="var(--amber)" />
            <SimulationMetric label="Rician K-factor" value={(telemetry.rician_k_factor_dB ?? 0).toFixed(1)} unit="dB" color="var(--cyan)" />
            <SimulationMetric label="Throughput" value={thruput} unit="Mbps" color="var(--green)" />
          </div>
        </div>

      </div>
      </>}
    </div>
  );
}
