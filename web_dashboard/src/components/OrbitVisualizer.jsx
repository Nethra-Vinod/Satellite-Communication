import React, { useEffect, useRef } from 'react';

export default function OrbitVisualizer({ telemetry = {}, amcState = {} }) {
  const canvasRef = useRef(null);
  const animRef   = useRef(null);
  const phaseRef  = useRef(0);

  const dist_km   = telemetry.dist_km   ?? 1000;
  const rain_mmhr = telemetry.rain_mmhr ?? 0;
  const mode_idx  = amcState.mode_idx   ?? 1;
  const snr_dB    = telemetry.actual_SNR_dB ?? 0;

  const BEAM_COLORS = { 1: '#ff5c7a', 2: '#ffca72', 3: '#6bf0b4' };
  const beamColor = BEAM_COLORS[mode_idx] || '#6bf0b4';

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');

    // Stable star positions computed once
    const STARS = Array.from({ length: 130 }, (_, i) => ({
      x: ((i * 97 + 13) % 1000) / 1000,
      y: ((i * 61 + 7)  % 1000) / 1000,
      r: ((i % 3) * 0.4 + 0.3),
      a: ((i * 37) % 100) / 100,
    }));

    const ro = new ResizeObserver(entries => {
      for (const e of entries) {
        canvas.width  = e.contentRect.width;
        canvas.height = e.contentRect.height;
      }
    });
    ro.observe(canvas.parentElement);

    const render = () => {
      const W = canvas.width  || 600;
      const H = canvas.height || 500;
      phaseRef.current += 0.022;
      const phase = phaseRef.current;

      ctx.clearRect(0, 0, W, H);

      /* ── Background ─────────────────────────────────── */
      const bgGrad = ctx.createRadialGradient(W * 0.5, H * 0.42, 0, W * 0.5, H * 0.5, Math.max(W, H) * 0.75);
      bgGrad.addColorStop(0, '#0a1628');
      bgGrad.addColorStop(0.5, '#060e1a');
      bgGrad.addColorStop(1, '#030810');
      ctx.fillStyle = bgGrad;
      ctx.fillRect(0, 0, W, H);

      /* ── Stars ─────────────────────────────────────── */
      STARS.forEach(s => {
        const twinkle = 0.3 + 0.7 * Math.abs(Math.sin(phase * 0.3 + s.a * Math.PI * 2));
        ctx.beginPath();
        ctx.arc(s.x * W, s.y * H, s.r, 0, Math.PI * 2);
        ctx.fillStyle = `rgba(200,230,255,${s.a * twinkle * 0.8})`;
        ctx.fill();
      });

      /* ── Earth ──────────────────────────────────────── */
      const cx = W * 0.50;
      const cy = H * 0.56;
      const R  = Math.min(W * 0.34, H * 0.42, 210);

      // Outer atmosphere glow (multiple layers)
      for (let layer = 4; layer >= 1; layer--) {
        const glowR = R + layer * 14;
        const alpha = 0.06 / layer;
        const glowGrad = ctx.createRadialGradient(cx, cy, R, cx, cy, glowR);
        glowGrad.addColorStop(0, `rgba(91,141,255,${alpha * 2.5})`);
        glowGrad.addColorStop(1, 'rgba(91,141,255,0)');
        ctx.beginPath();
        ctx.arc(cx, cy, glowR, 0, Math.PI * 2);
        ctx.fillStyle = glowGrad;
        ctx.fill();
      }

      // Atmosphere rim
      const rimGrad = ctx.createRadialGradient(cx - R * 0.25, cy - R * 0.3, R * 0.45, cx, cy, R * 1.05);
      rimGrad.addColorStop(0, 'rgba(41,80,180,0.85)');
      rimGrad.addColorStop(0.55, 'rgba(20,50,120,0.70)');
      rimGrad.addColorStop(0.85, 'rgba(10,25,65,0.80)');
      rimGrad.addColorStop(1, 'rgba(4,10,30,0.95)');
      ctx.beginPath();
      ctx.arc(cx, cy, R, 0, Math.PI * 2);
      ctx.fillStyle = rimGrad;
      ctx.fill();

      // Continent-like landmass blobs (deterministic)
      const LAND = [
        { dx: -0.18, dy: -0.15, rx: 0.28, ry: 0.18, rot: 0.3 },   // Eurasia
        { dx:  0.10, dy: -0.05, rx: 0.12, ry: 0.20, rot: -0.1 },  // Africa
        { dx: -0.30, dy:  0.05, rx: 0.18, ry: 0.13, rot: 0.5 },   // Americas
        { dx:  0.25, dy:  0.12, rx: 0.14, ry: 0.10, rot: -0.4 },  // Australia
        { dx: -0.05, dy:  0.22, rx: 0.08, ry: 0.06, rot: 0.2 },   // Antarctica
      ];

      ctx.save();
      ctx.beginPath();
      ctx.arc(cx, cy, R * 0.985, 0, Math.PI * 2);
      ctx.clip();

      LAND.forEach(({ dx, dy, rx, ry, rot }) => {
        ctx.save();
        ctx.translate(cx + dx * R, cy + dy * R);
        ctx.rotate(rot);
        ctx.beginPath();
        ctx.ellipse(0, 0, rx * R, ry * R, 0, 0, Math.PI * 2);
        const lg = ctx.createLinearGradient(-rx * R, 0, rx * R, 0);
        lg.addColorStop(0, 'rgba(34,90,55,0.55)');
        lg.addColorStop(0.5, 'rgba(48,110,68,0.50)');
        lg.addColorStop(1, 'rgba(28,75,45,0.45)');
        ctx.fillStyle = lg;
        ctx.fill();
        ctx.restore();
      });

      // Latitude grid lines
      ctx.strokeStyle = 'rgba(101,180,255,0.08)';
      ctx.lineWidth = 0.8;
      for (let lat = -3; lat <= 3; lat++) {
        const y0 = cy + lat * (R * 0.28);
        const halfW = Math.sqrt(Math.max(0, R * R - Math.pow(y0 - cy, 2)));
        if (halfW > 5) {
          ctx.beginPath();
          ctx.moveTo(cx - halfW, y0);
          ctx.lineTo(cx + halfW, y0);
          ctx.stroke();
        }
      }
      // Longitude grid
      for (let i = 0; i < 8; i++) {
        const ang = (i / 8) * Math.PI * 2;
        ctx.beginPath();
        ctx.moveTo(cx, cy - R);
        for (let t = 0; t <= 1; t += 0.02) {
          const a = (t - 0.5) * Math.PI;
          const lx = cx + Math.cos(ang) * Math.sin(a) * R * 0.8;
          const ly = cy + Math.cos(a) * R;
          t === 0 ? ctx.moveTo(lx, ly) : ctx.lineTo(lx, ly);
        }
        ctx.stroke();
      }

      ctx.restore();

      // Globe edge highlight ring
      ctx.beginPath();
      ctx.arc(cx, cy, R, 0, Math.PI * 2);
      ctx.strokeStyle = 'rgba(101,200,255,0.30)';
      ctx.lineWidth = 1.5;
      ctx.shadowColor = 'rgba(101,200,255,0.50)';
      ctx.shadowBlur = 18;
      ctx.stroke();
      ctx.shadowBlur = 0;

      // Specular highlight
      const specGrad = ctx.createRadialGradient(cx - R * 0.28, cy - R * 0.32, 0, cx - R * 0.28, cy - R * 0.32, R * 0.55);
      specGrad.addColorStop(0, 'rgba(180,220,255,0.12)');
      specGrad.addColorStop(1, 'rgba(180,220,255,0)');
      ctx.beginPath();
      ctx.arc(cx, cy, R, 0, Math.PI * 2);
      ctx.fillStyle = specGrad;
      ctx.fill();

      /* ── Ground Station ────────────────────────────────── */
      const gsX = cx;
      const gsY = cy - R;

      // Dish icon
      ctx.save();
      ctx.translate(gsX, gsY);
      ctx.strokeStyle = '#38bdf8';
      ctx.lineWidth = 1.5;
      ctx.shadowColor = '#38bdf8';
      ctx.shadowBlur = 10;
      // Dish arc
      ctx.beginPath();
      ctx.arc(0, 0, 8, Math.PI * 0.85, Math.PI * 2.15, false);
      ctx.stroke();
      // Mast
      ctx.beginPath();
      ctx.moveTo(0, 0);
      ctx.lineTo(0, 7);
      ctx.stroke();
      ctx.shadowBlur = 0;

      // Pulse ring
      const pulseR = 6 + 6 * Math.abs(Math.sin(phase * 1.2));
      ctx.beginPath();
      ctx.arc(0, 0, pulseR, 0, Math.PI * 2);
      ctx.strokeStyle = `rgba(56,189,248,${0.6 - pulseR / 30})`;
      ctx.lineWidth = 1;
      ctx.stroke();
      ctx.restore();

      ctx.font = '10px "DM Mono", monospace';
      ctx.fillStyle = 'rgba(147,197,220,0.8)';
      ctx.textAlign = 'center';
      ctx.fillText('GND STATION', gsX, gsY + 22);

      /* ── Orbit Ring ────────────────────────────────────── */
      const orbitR = R + 90;

      ctx.beginPath();
      ctx.ellipse(cx, cy, orbitR, orbitR * 0.28, 0, 0, Math.PI * 2);
      ctx.strokeStyle = 'rgba(91,141,255,0.18)';
      ctx.setLineDash([5, 7]);
      ctx.lineWidth = 1;
      ctx.stroke();
      ctx.setLineDash([]);

      /* ── Satellite Position ────────────────────────────── */
      const distNorm = Math.max(0, Math.min(1, (dist_km - 500) / 14500));
      // Orbit ellipse — angle goes from top-left to top-right across the arc
      const satAngle = Math.PI * 1.15 + distNorm * (Math.PI * 0.7);
      const satX = cx + orbitR * Math.cos(satAngle);
      const satY = cy + orbitR * 0.28 * Math.sin(satAngle);

      /* ── RF Beam ──────────────────────────────────────── */
      const blink = Math.abs(Math.sin(phase * 2.0)) * 0.35 + 0.45;

      // Beam fill cone
      ctx.beginPath();
      ctx.moveTo(satX, satY);
      ctx.lineTo(gsX - 10, gsY);
      ctx.lineTo(gsX + 10, gsY);
      ctx.closePath();
      const coneGrad = ctx.createLinearGradient(satX, satY, gsX, gsY);
      coneGrad.addColorStop(0, `${beamColor}70`);
      coneGrad.addColorStop(1, `${beamColor}08`);
      ctx.fillStyle = coneGrad;
      ctx.fill();

      // Beam core line
      ctx.beginPath();
      ctx.moveTo(satX, satY);
      ctx.lineTo(gsX, gsY);
      ctx.strokeStyle = beamColor;
      ctx.lineWidth = 1.5;
      ctx.shadowColor = beamColor;
      ctx.shadowBlur = 12 * blink;
      ctx.stroke();
      ctx.shadowBlur = 0;

      // Animated signal dashes travelling down beam
      const bLen = Math.hypot(gsX - satX, gsY - satY);
      const dashCount = 4;
      const dashStep = bLen / dashCount;
      const dashOffset = (phase * 18) % dashStep;
      const dx = (gsX - satX) / bLen;
      const dy = (gsY - satY) / bLen;

      for (let d = 0; d < dashCount; d++) {
        const t = dashOffset + d * dashStep;
        if (t > bLen) continue;
        const px = satX + dx * t;
        const py = satY + dy * t;
        ctx.beginPath();
        ctx.arc(px, py, 2, 0, Math.PI * 2);
        ctx.fillStyle = `${beamColor}cc`;
        ctx.shadowColor = beamColor;
        ctx.shadowBlur = 8;
        ctx.fill();
        ctx.shadowBlur = 0;
      }

      /* ── Rain Cloud ──────────────────────────────────── */
      if (rain_mmhr > 0) {
        const cloudFrac = 0.35;
        const cloudX = satX + (gsX - satX) * cloudFrac;
        const cloudY = satY + (gsY - satY) * cloudFrac;
        const opacity = Math.min(0.88, 0.25 + rain_mmhr / 35);

        ctx.save();
        ctx.globalAlpha = opacity;
        ctx.fillStyle = '#4a5e70';
        for (const [ox, oy, r] of [[-22, 4, 16], [0, -4, 22], [22, 4, 16]]) {
          ctx.beginPath();
          ctx.arc(cloudX + ox, cloudY + oy, r, 0, Math.PI * 2);
          ctx.fill();
        }
        ctx.globalAlpha = 1;

        // Rain drops
        const drops = Math.min(18, Math.ceil(rain_mmhr / 2));
        ctx.strokeStyle = 'rgba(101,230,255,0.65)';
        ctx.lineWidth = 1;
        for (let r = 0; r < drops; r++) {
          const rx = cloudX - 28 + ((r * 11 + Math.floor(phase * 18)) % 56);
          const ry = cloudY + 12 + ((r * 9  + Math.floor(phase * 14)) % 30);
          ctx.beginPath();
          ctx.moveTo(rx, ry);
          ctx.lineTo(rx - 1.5, ry + 7);
          ctx.stroke();
        }
        ctx.restore();

        ctx.font = '9px "DM Mono", monospace';
        ctx.fillStyle = '#67e8f9';
        ctx.textAlign = 'left';
        ctx.fillText(`Rain ${rain_mmhr.toFixed(1)} mm/h`, cloudX + 30, cloudY - 4);
      }

      /* ── Satellite Body ────────────────────────────────── */
      ctx.save();
      ctx.translate(satX, satY);

      // Solar panels
      const panelGrad = ctx.createLinearGradient(-28, 0, 28, 0);
      panelGrad.addColorStop(0, '#1e40af');
      panelGrad.addColorStop(0.5, '#3b82f6');
      panelGrad.addColorStop(1, '#1e40af');
      ctx.fillStyle = panelGrad;
      ctx.fillRect(-28, -3, 16, 6);
      ctx.fillRect(12, -3, 16, 6);
      // Panel grid lines
      ctx.strokeStyle = 'rgba(147,197,253,0.4)';
      ctx.lineWidth = 0.5;
      for (let g = -28; g < -12; g += 5) {
        ctx.beginPath(); ctx.moveTo(g, -3); ctx.lineTo(g, 3); ctx.stroke();
      }
      for (let g = 12; g < 28; g += 5) {
        ctx.beginPath(); ctx.moveTo(g, -3); ctx.lineTo(g, 3); ctx.stroke();
      }

      // Bus body
      const busGrad = ctx.createLinearGradient(-8, -6, 8, 6);
      busGrad.addColorStop(0, '#cbd5e1');
      busGrad.addColorStop(1, '#94a3b8');
      ctx.fillStyle = busGrad;
      ctx.shadowColor = beamColor;
      ctx.shadowBlur = 10;
      ctx.fillRect(-8, -6, 16, 12);
      ctx.shadowBlur = 0;

      // Antenna
      ctx.strokeStyle = '#e2e8f0';
      ctx.lineWidth = 1;
      ctx.beginPath();
      ctx.moveTo(0, -6);
      ctx.lineTo(0, -12);
      ctx.stroke();
      ctx.beginPath();
      ctx.arc(0, -14, 3, 0, Math.PI * 2);
      ctx.strokeStyle = '#38bdf8';
      ctx.lineWidth = 0.8;
      ctx.stroke();

      ctx.restore();

      // Distance label
      ctx.font = 'bold 9px "DM Mono", monospace';
      ctx.fillStyle = 'rgba(220,240,255,0.85)';
      ctx.textAlign = 'center';
      ctx.fillText(`SAT-LEO  ${dist_km.toFixed(0)} km`, satX, satY - 20);

      animRef.current = requestAnimationFrame(render);
    };

    render();
    return () => {
      cancelAnimationFrame(animRef.current);
      ro.disconnect();
    };
  }, [dist_km, rain_mmhr, mode_idx, beamColor]);

  const modeLabel = mode_idx === 3 ? 'QPSK Uncoded' : mode_idx === 2 ? 'QPSK + FEC' : 'BPSK + FEC';
  const modeClass = `stage-chip mode${mode_idx}`;

  return (
    <div style={{ position: 'relative', width: '100%', height: '100%', display: 'flex', flexDirection: 'column' }}>
      {/* Overlay chips */}
      <div className="stage-overlay">
        <div className="stage-chip">
          <span className="dot" />
          Interactive Orbit &amp; Link Visualizer
        </div>
        <div className={modeClass}>
          AMC · {modeLabel}
        </div>
      </div>

      {/* Canvas */}
      <canvas
        ref={canvasRef}
        className="orbit-canvas"
        style={{ flex: 1, width: '100%', display: 'block' }}
      />

      {/* Footer */}
      <div className="stage-footer">
        <span>Ku-band <strong>12 GHz</strong></span>
        <span>Symbol Rate <strong>10 Msym/s</strong></span>
        <span>Tx Power <strong>0.5 W</strong></span>
        <span>Mode <strong>{mode_idx}</strong></span>
      </div>
    </div>
  );
}
