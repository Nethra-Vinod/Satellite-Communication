import React from 'react';
import { Cpu } from 'lucide-react';

export default function AmcStateMonitor({ amcState = {}, actualSnr = 0 }) {
  const mode_idx = amcState.mode_idx ?? 1;
  const snrVal   = actualSnr ?? 0;

  const modes = [
    {
      idx: 1,
      short: 'BPSK + FEC (1/2)',
      full:  'BPSK + FEC (1/2)',
      thresh: '< 5 dB',
      eff:    '0.5 b/sym',
    },
    {
      idx: 2,
      short: 'QPSK + FEC (1/2)',
      full:  'QPSK + FEC (1/2)',
      thresh: '5 – < 11 dB',
      eff:    '1.0 b/sym',
    },
    {
      idx: 3,
      short: 'QPSK uncoded',
      full:  'QPSK uncoded',
      thresh: '≥ 11 dB',
      eff:    '2.0 b/sym',
    },
  ];

  // SNR gauge: -5 → +25 dB
  const SNR_MIN = -5, SNR_MAX = 25;
  const pct   = v => Math.max(0, Math.min(100, ((v - SNR_MIN) / (SNR_MAX - SNR_MIN)) * 100));
  const snrPct  = pct(snrVal);
  const th5pct  = pct(5);
  const th11pct = pct(11);

  return (
    <div className="card" style={{ display: 'flex', flexDirection: 'column' }}>
      <div className="card-header">
        <div className="card-title">
          <Cpu size={11} color="#a78bfa" />
          Adaptive Modulation &amp; Coding
        </div>
        <span className={`badge badge-mode${mode_idx}`}>Mode {mode_idx}</span>
      </div>

      <div className="card-body" style={{ display: 'flex', flexDirection: 'column', gap: 10 }}>
        {/* Mode Cards */}
        {modes.map(m => {
          const isActive = mode_idx === m.idx;
          return (
            <div key={m.idx} className={`mode-card${isActive ? ` active-${m.idx}` : ''}`}>
              <div className="mode-card-header">
                <span className="mode-card-name">Mode {m.idx}: {m.full}</span>
                {isActive && (
                  <span style={{
                    width: 6, height: 6, borderRadius: '50%',
                    background: m.idx === 1 ? 'var(--red)' : m.idx === 2 ? 'var(--amber)' : 'var(--green)',
                    boxShadow: `0 0 8px ${m.idx === 1 ? 'var(--red)' : m.idx === 2 ? 'var(--amber)' : 'var(--green)'}`,
                    display: 'inline-block',
                  }} />
                )}
              </div>
              <div className="mode-card-meta">
                <span>SNR {m.thresh}</span>
                <span>{m.eff}</span>
              </div>
            </div>
          );
        })}

        {/* SNR Gauge */}
        <div>
          <div className="snr-bar-labels">
            <span>-5 dB</span>
            <span style={{ color: 'var(--red)' }}>5</span>
            <span style={{ color: 'var(--green)' }}>11</span>
            <span>+25 dB</span>
          </div>
          <div className="snr-bar">
            {/* Region fills */}
            <div className="snr-bar-region" style={{
              left: 0, width: `${th5pct}%`, background: 'rgba(255,92,122,0.18)', borderRadius: '4px 0 0 4px'
            }} />
            <div className="snr-bar-region" style={{
              left: `${th5pct}%`, width: `${th11pct - th5pct}%`, background: 'rgba(255,202,114,0.18)'
            }} />
            <div className="snr-bar-region" style={{
              left: `${th11pct}%`, right: 0, background: 'rgba(107,240,180,0.18)', borderRadius: '0 4px 4px 0'
            }} />
            {/* Threshold ticks */}
            <div className="snr-bar-tick" style={{
              left: `${th5pct}%`, background: 'rgba(255,92,122,0.7)', boxShadow: '0 0 6px var(--red)'
            }} />
            <div className="snr-bar-tick" style={{
              left: `${th11pct}%`, background: 'rgba(107,240,180,0.7)', boxShadow: '0 0 6px var(--green)'
            }} />
            {/* Live marker */}
            <div className="snr-bar-marker" style={{ left: `calc(${snrPct}% - 1.5px)` }} />
          </div>
          <div className="snr-bar-value">
            SNR · <strong style={{ color: 'var(--text)', fontSize: 13 }}>{snrVal.toFixed(2)} dB</strong>
          </div>
        </div>
      </div>
    </div>
  );
}
