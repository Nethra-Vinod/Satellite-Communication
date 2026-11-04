import React, { useEffect, useRef } from 'react';
import { Image as ImageIcon } from 'lucide-react';

export default function ImageDigitalTwin({ telemetry = {} }) {
  const origRef   = useRef(null);
  const noisyRef  = useRef(null);
  const amcRef    = useRef(null);
  const diffRef   = useRef(null);

  const ber_amc    = telemetry.ber_amc    ?? 1e-5;
  const ber_fixed3 = telemetry.ber_fixed3 ?? 0.05;
  const psnrVal    = telemetry.psnr_amc   ?? 38;
  const ssimVal    = telemetry.ssim_amc   ?? 0.98;

  useEffect(() => {
    const SZ = 64;

    const generate = ctx => {
      const img = ctx.createImageData(SZ, SZ);
      for (let y = 0; y < SZ; y++) {
        for (let x = 0; x < SZ; x++) {
          const i = (y * SZ + x) * 4;
          const d = Math.sqrt((x - 32) ** 2 + (y - 32) ** 2);
          const v = Math.min(255, Math.max(0,
            (d < 18 ? 200 : (x % 8 === 0 || y % 8 === 0) ? 140 : 50) + (x + y) * 2
          ));
          img.data[i] = img.data[i+1] = img.data[i+2] = v;
          img.data[i+3] = 255;
        }
      }
      ctx.putImageData(img, 0, 0);
      return img;
    };

    const applyNoise = (ctx, base, ber) => {
      const out = ctx.createImageData(SZ, SZ);
      const clampedBer = Math.min(0.5, ber);
      for (let i = 0; i < base.data.length; i += 4) {
        let v = base.data[i];
        if (Math.random() < clampedBer) v = Math.random() < 0.5 ? 255 : 0;
        out.data[i] = out.data[i+1] = out.data[i+2] = v;
        out.data[i+3] = 255;
      }
      ctx.putImageData(out, 0, 0);
      return out;
    };

    const origCtx = origRef.current?.getContext('2d');
    if (!origCtx) return;
    const base = generate(origCtx);

    const noisyCtx = noisyRef.current?.getContext('2d');
    if (noisyCtx) applyNoise(noisyCtx, base, ber_fixed3);

    const amcCtx  = amcRef.current?.getContext('2d');
    let amcImg;
    if (amcCtx) amcImg = applyNoise(amcCtx, base, ber_amc);

    const diffCtx = diffRef.current?.getContext('2d');
    if (diffCtx && amcImg) {
      const diff = diffCtx.createImageData(SZ, SZ);
      for (let i = 0; i < base.data.length; i += 4) {
        const d = Math.abs(base.data[i] - amcImg.data[i]);
        diff.data[i]   = Math.min(255, d * 6);
        diff.data[i+1] = 20;
        diff.data[i+2] = 60;
        diff.data[i+3] = 255;
      }
      diffCtx.putImageData(diff, 0, 0);
    }
  }, [ber_amc, ber_fixed3]);

  return (
    <div className="card">
      <div className="card-header">
        <div className="card-title">
          <ImageIcon size={11} color="var(--green)" />
          Image DT
        </div>
        <div className="psnr-row" style={{ margin: 0 }}>
          <span className="psnr-chip">PSNR <strong>{psnrVal.toFixed(1)} dB</strong></span>
          <span className="psnr-chip">SSIM <strong className="sky">{ssimVal.toFixed(3)}</strong></span>
        </div>
      </div>
      <div className="card-body">
        <div className="img-dt-grid">
          <div className="img-dt-cell">
            <canvas ref={origRef} width={64} height={64} />
            <span className="img-dt-label">Original (Tx)</span>
          </div>
          <div className="img-dt-cell">
            <canvas ref={noisyRef} width={64} height={64} style={{ border: '1px solid rgba(255,92,122,0.3)' }} />
            <span className="img-dt-label rose">No FEC</span>
          </div>
          <div className="img-dt-cell">
            <canvas ref={amcRef} width={64} height={64} style={{ border: '1px solid rgba(107,240,180,0.3)' }} />
            <span className="img-dt-label emerald">AMC (Rx)</span>
          </div>
          <div className="img-dt-cell">
            <canvas ref={diffRef} width={64} height={64} />
            <span className="img-dt-label">Error Map</span>
          </div>
        </div>
      </div>
    </div>
  );
}
