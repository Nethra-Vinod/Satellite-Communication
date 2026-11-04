import React from 'react';
import { 
  Navigation, 
  Activity, 
  CloudRain, 
  Wifi, 
  Zap, 
  Signal, 
  ShieldAlert, 
  Gauge 
} from 'lucide-react';

export default function TelemetryGrid({ telemetry = {} }) {
  const dist_km = telemetry.dist_km ?? 1000;
  const fd_Hz = telemetry.fd_Hz ?? 0;
  const v_rel_mps = telemetry.v_rel_mps ?? 0;
  const rain_mmhr = telemetry.rain_mmhr ?? 0;
  const fspl_dB = telemetry.fspl_dB ?? 174;
  const atten_dB = telemetry.atten_dB ?? 0;
  const Prx_dBW = telemetry.Prx_dBW ?? -110;
  const actual_SNR_dB = telemetry.actual_SNR_dB ?? 10;
  const ber_amc = telemetry.ber_amc ?? 1e-5;

  const cards = [
    {
      title: 'Satellite Distance',
      value: `${dist_km.toFixed(1)} km`,
      icon: Navigation,
      color: 'text-sky-400',
      border: 'hover:border-sky-500/50',
      subtitle: dist_km < 1000 ? 'LEO Orbit Zenith' : 'Slant Path Orbit'
    },
    {
      title: 'Doppler Shift (fd)',
      value: `${(fd_Hz / 1000).toFixed(2)} kHz`,
      icon: Activity,
      color: 'text-purple-400',
      border: 'hover:border-purple-500/50',
      subtitle: `v = ${v_rel_mps.toFixed(0)} m/s`
    },
    {
      title: 'Atmospheric Rain',
      value: `${rain_mmhr.toFixed(1)} mm/h`,
      icon: CloudRain,
      color: rain_mmhr > 15 ? 'text-rose-400' : rain_mmhr > 5 ? 'text-amber-400' : 'text-emerald-400',
      border: 'hover:border-amber-500/50',
      subtitle: rain_mmhr > 20 ? 'Heavy Storm Cell' : rain_mmhr > 5 ? 'Moderate Rain' : 'Clear Sky'
    },
    {
      title: 'Free Space Path Loss',
      value: `${fspl_dB.toFixed(1)} dB`,
      icon: Wifi,
      color: 'text-indigo-400',
      border: 'hover:border-indigo-500/50',
      subtitle: 'Friis Model (12 GHz)'
    },
    {
      title: 'Rain Attenuation',
      value: `${atten_dB.toFixed(2)} dB`,
      icon: ShieldAlert,
      color: 'text-amber-400',
      border: 'hover:border-amber-500/50',
      subtitle: 'ITU-R P.838 Model'
    },
    {
      title: 'Received Power (Prx)',
      value: `${Prx_dBW.toFixed(1)} dBW`,
      icon: Zap,
      color: 'text-blue-400',
      border: 'hover:border-blue-500/50',
      subtitle: 'Link Budget End-Point'
    },
    {
      title: 'Channel SNR',
      value: `${actual_SNR_dB.toFixed(2)} dB`,
      icon: Signal,
      color: actual_SNR_dB >= 11 ? 'text-emerald-400' : actual_SNR_dB >= 5 ? 'text-amber-400' : 'text-rose-400',
      border: 'hover:border-emerald-500/50',
      subtitle: actual_SNR_dB >= 11 ? 'High SNR (Mode 3)' : actual_SNR_dB >= 5 ? 'Moderate (Mode 2)' : 'Low SNR (Mode 1)'
    },
    {
      title: 'Measured BER',
      value: ber_amc < 1e-5 ? '< 1e-5' : ber_amc.toExponential(2),
      icon: Gauge,
      color: ber_amc <= 1e-4 ? 'text-emerald-400' : 'text-rose-400',
      border: 'hover:border-rose-500/50',
      subtitle: `Target BER <= 1e-4 (${ber_amc <= 1e-4 ? 'PASSED' : 'STRESSED'})`
    }
  ];

  return (
    <div className="grid grid-cols-2 md:grid-cols-4 gap-3.5">
      {cards.map((card, idx) => {
        const Icon = card.icon;
        return (
          <div
            key={idx}
            className={`glass-panel p-3.5 flex flex-col justify-between ${card.border} transition-all cursor-default`}
          >
            <div className="flex items-center justify-between">
              <span className="text-xs font-medium text-slate-400 tracking-wide uppercase">
                {card.title}
              </span>
              <Icon className={`w-4 h-4 ${card.color}`} />
            </div>

            <div className="mt-2.5">
              <div className={`text-xl font-bold font-mono ${card.color}`}>
                {card.value}
              </div>
              <div className="text-[11px] text-slate-500 mt-0.5 truncate">
                {card.subtitle}
              </div>
            </div>
          </div>
        );
      })}
    </div>
  );
}
