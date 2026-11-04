import React from 'react';
import {
  Chart as ChartJS,
  CategoryScale, LinearScale, LogarithmicScale,
  PointElement, LineElement, Title, Tooltip, Legend, Filler
} from 'chart.js';
import { Line } from 'react-chartjs-2';

ChartJS.register(
  CategoryScale, LinearScale, LogarithmicScale,
  PointElement, LineElement, Title, Tooltip, Legend, Filler
);

const GRID_COLOR  = 'rgba(101,180,255,0.07)';
const TICK_COLOR  = '#4a6070';
const LEGEND_FONT = { family: "'DM Mono', monospace", size: 9 };

function baseOptions(yLabel, yColor, extra = {}) {
  return {
    responsive: true,
    maintainAspectRatio: false,
    animation: false,
    plugins: {
      legend: {
        display: true,
        labels: { color: TICK_COLOR, font: LEGEND_FONT, boxWidth: 10, padding: 8 }
      },
      tooltip: { mode: 'index', intersect: false }
    },
    scales: {
      x: {
        grid: { color: GRID_COLOR },
        ticks: { color: TICK_COLOR, font: LEGEND_FONT, maxRotation: 0, maxTicksLimit: 6 }
      },
      y: {
        title: { display: true, text: yLabel, color: yColor, font: LEGEND_FONT },
        grid: { color: GRID_COLOR },
        ticks: { color: TICK_COLOR, font: LEGEND_FONT },
        ...extra
      }
    }
  };
}

export default function LiveCharts({ scenarioData, currentStep = 0 }) {
  if (!scenarioData?.time?.length) return null;

  const labels = scenarioData.time.map(t => `${(t ?? 0).toFixed(0)}s`);
  const stepLine = {
    id: 'stepLine',
    afterDraw(chart) {
      if (currentStep == null) return;
      const { ctx, chartArea, scales } = chart;
      const x = scales.x.getPixelForValue(currentStep);
      if (!x || x < chartArea.left || x > chartArea.right) return;
      ctx.save();
      ctx.beginPath();
      ctx.moveTo(x, chartArea.top);
      ctx.lineTo(x, chartArea.bottom);
      ctx.strokeStyle = 'rgba(101,230,255,0.55)';
      ctx.lineWidth = 1.5;
      ctx.setLineDash([3, 3]);
      ctx.stroke();
      ctx.setLineDash([]);
      ctx.restore();
    }
  };

  /* ── Chart 1: SNR + AMC Mode ──────────────────────────── */
  const snrData = {
    labels,
    datasets: [
      {
        label: 'SNR (dB)',
        data: scenarioData.SNR_dB || [],
        borderColor: '#65e6ff',
        backgroundColor: 'rgba(101,230,255,0.08)',
        fill: true,
        tension: 0.35,
        pointRadius: 0,
        borderWidth: 2,
        yAxisID: 'y'
      },
      {
        label: 'AMC Mode',
        data: scenarioData.mode_amc || [],
        borderColor: '#ffca72',
        borderDash: [4, 4],
        pointRadius: 3,
        pointBackgroundColor: '#ffca72',
        borderWidth: 1.5,
        tension: 0,
        yAxisID: 'y1'
      }
    ]
  };

  const snrOptions = {
    ...baseOptions('SNR (dB)', '#65e6ff'),
    plugins: {
      ...baseOptions('SNR (dB)', '#65e6ff').plugins,
    },
    scales: {
      x: { grid: { color: GRID_COLOR }, ticks: { color: TICK_COLOR, font: LEGEND_FONT, maxRotation: 0, maxTicksLimit: 6 } },
      y: {
        type: 'linear', position: 'left',
        title: { display: true, text: 'SNR (dB)', color: '#65e6ff', font: LEGEND_FONT },
        grid: { color: GRID_COLOR }, ticks: { color: TICK_COLOR, font: LEGEND_FONT }
      },
      y1: {
        type: 'linear', position: 'right',
        min: 0, max: 4,
        ticks: { stepSize: 1, color: '#ffca72', font: LEGEND_FONT },
        title: { display: true, text: 'Mode', color: '#ffca72', font: LEGEND_FONT },
        grid: { drawOnChartArea: false }
      }
    }
  };

  /* ── Chart 2: BER ─────────────────────────────────────── */
  const berData = {
    labels,
    datasets: [
      {
        label: 'No FEC (Fixed)',
        data: (scenarioData.ber_fixed3 || []).map(b => Math.max(1e-6, b ?? 1e-6)),
        borderColor: '#ff5c7a',
        tension: 0.3, pointRadius: 0, borderWidth: 1.5
      },
      {
        label: 'Dynamic AMC',
        data: (scenarioData.ber_amc || []).map(b => Math.max(1e-6, b ?? 1e-6)),
        borderColor: '#6bf0b4',
        borderWidth: 2, tension: 0.3, pointRadius: 0
      },
      {
        label: 'BPSK+FEC (Fixed)',
        data: (scenarioData.ber_fixed1 || []).map(b => Math.max(1e-6, b ?? 1e-6)),
        borderColor: '#5b8dff',
        tension: 0.3, pointRadius: 0, borderWidth: 1.5
      }
    ]
  };

  const berOptions = {
    ...baseOptions('BER', '#94a3b8'),
    scales: {
      x: { grid: { color: GRID_COLOR }, ticks: { color: TICK_COLOR, font: LEGEND_FONT, maxRotation: 0, maxTicksLimit: 6 } },
      y: {
        type: 'logarithmic',
        title: { display: true, text: 'BER (log)', color: '#94a3b8', font: LEGEND_FONT },
        grid: { color: GRID_COLOR }, ticks: { color: TICK_COLOR, font: LEGEND_FONT },
        min: 1e-6, max: 1
      }
    }
  };

  /* ── Chart 3: Throughput ──────────────────────────────── */
  const thruData = {
    labels,
    datasets: [
      {
        label: 'Fixed QPSK (20 Mbps)',
        data: scenarioData.thru_fixed3_Mbps || [],
        borderColor: '#ff5c7a', borderDash: [4, 4],
        tension: 0.2, pointRadius: 0, borderWidth: 1.5
      },
      {
        label: 'Dynamic AMC',
        data: scenarioData.thru_amc_Mbps || [],
        borderColor: '#6bf0b4',
        backgroundColor: 'rgba(107,240,180,0.10)',
        fill: true, borderWidth: 2, tension: 0.3, pointRadius: 0
      },
      {
        label: 'BPSK+FEC (5 Mbps)',
        data: scenarioData.thru_fixed1_Mbps || [],
        borderColor: '#5b8dff', borderDash: [4, 4],
        tension: 0.2, pointRadius: 0, borderWidth: 1.5
      }
    ]
  };

  const thruOptions = baseOptions('Throughput (Mbps)', '#6bf0b4', { min: 0, max: 25 });

  /* ── Chart 4: PSNR & SSIM ─────────────────────────────── */
  const psnrData = {
    labels,
    datasets: [
      {
        label: 'PSNR (dB)',
        data: scenarioData.psnr_amc || [],
        borderColor: '#5b8dff',
        backgroundColor: 'rgba(91,141,255,0.08)',
        fill: true, tension: 0.35, pointRadius: 0, borderWidth: 2,
        yAxisID: 'y'
      },
      {
        label: 'SSIM',
        data: scenarioData.ssim_amc || [],
        borderColor: '#a78bfa',
        borderDash: [3, 3],
        tension: 0.35, pointRadius: 0, borderWidth: 1.5,
        yAxisID: 'y1'
      }
    ]
  };

  const psnrOptions = {
    responsive: true,
    maintainAspectRatio: false,
    animation: false,
    plugins: {
      legend: { display: true, labels: { color: TICK_COLOR, font: LEGEND_FONT, boxWidth: 10, padding: 8 } },
      tooltip: { mode: 'index', intersect: false }
    },
    scales: {
      x: { grid: { color: GRID_COLOR }, ticks: { color: TICK_COLOR, font: LEGEND_FONT, maxRotation: 0, maxTicksLimit: 6 } },
      y: {
        type: 'linear', position: 'left',
        title: { display: true, text: 'PSNR (dB)', color: '#5b8dff', font: LEGEND_FONT },
        grid: { color: GRID_COLOR }, ticks: { color: TICK_COLOR, font: LEGEND_FONT },
        min: 0, max: 55
      },
      y1: {
        type: 'linear', position: 'right',
        min: 0, max: 1.05,
        title: { display: true, text: 'SSIM', color: '#a78bfa', font: LEGEND_FONT },
        ticks: { color: '#a78bfa', font: LEGEND_FONT },
        grid: { drawOnChartArea: false }
      }
    }
  };

  const charts = [
    { id: 'snr',  title: 'SNR · AMC Mode',      color: '#65e6ff', data: snrData,  options: snrOptions },
    { id: 'ber',  title: 'BER Reliability',      color: '#ff5c7a', data: berData,  options: berOptions },
    { id: 'thru', title: 'Throughput (Mbps)',    color: '#6bf0b4', data: thruData, options: thruOptions },
    { id: 'psnr', title: 'PSNR · SSIM (Image)', color: '#5b8dff', data: psnrData, options: psnrOptions },
  ];

  return (
    <>
      {charts.map(({ id, title, color, data, options }) => (
        <div key={id} className="chart-card">
          <div className="chart-title">
            <svg width="6" height="6" viewBox="0 0 6 6">
              <circle cx="3" cy="3" r="3" fill={color} />
            </svg>
            {title}
          </div>
          <div className="chart-area">
            <Line data={data} options={options} plugins={[stepLine]} />
          </div>
        </div>
      ))}
    </>
  );
}
