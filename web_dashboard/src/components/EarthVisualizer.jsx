import React, { useEffect, useRef } from 'react';
import * as THREE from 'three';

export default function EarthVisualizer({ telemetry, amcState, trueAnomalyDeg, rainCellActive }) {
  const mountRef = useRef(null);
  const stateRef = useRef({ telemetry, amcState, trueAnomalyDeg, rainCellActive });

  useEffect(() => {
    stateRef.current = { telemetry, amcState, trueAnomalyDeg, rainCellActive };
  }, [telemetry, amcState, trueAnomalyDeg, rainCellActive]);

  useEffect(() => {
    if (!mountRef.current) return;

    const mount = mountRef.current;
    const scene = new THREE.Scene();
    scene.scale.setScalar(0.70);
    scene.position.y = 0.85;
    const camera = new THREE.PerspectiveCamera(42, mount.clientWidth / mount.clientHeight, 0.1, 1000);
    camera.position.set(0, 0, 18.5);
    camera.lookAt(0, 0, 0);

    const renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
    renderer.setSize(mount.clientWidth, mount.clientHeight);
    renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
    renderer.outputColorSpace = THREE.SRGBColorSpace;
    mount.appendChild(renderer.domElement);

    const createEarthTexture = () => {
      const canvas = document.createElement('canvas');
      canvas.width = 2048;
      canvas.height = 1024;
      const ctx = canvas.getContext('2d');

      const gradient = ctx.createRadialGradient(700, 320, 180, 1024, 512, 960);
      gradient.addColorStop(0, '#7ad4ff');
      gradient.addColorStop(0.35, '#1f8ed6');
      gradient.addColorStop(0.7, '#0e4a7f');
      gradient.addColorStop(1, '#031d36');
      ctx.fillStyle = gradient;
      ctx.fillRect(0, 0, canvas.width, canvas.height);

      const continents = [
        { x: 410, y: 290, r: 180, color: '#2fbf6a' },
        { x: 590, y: 440, r: 210, color: '#2fbf6a' },
        { x: 980, y: 300, r: 175, color: '#38c97a' },
        { x: 1180, y: 520, r: 190, color: '#2aa765' },
        { x: 1480, y: 330, r: 160, color: '#35b76e' },
        { x: 1700, y: 630, r: 170, color: '#2d9d63' },
      ];

      continents.forEach(({ x, y, r, color }) => {
        ctx.beginPath();
        ctx.fillStyle = color;
        ctx.ellipse(x, y, r * 1.15, r * 0.8, 0, 0, Math.PI * 2);
        ctx.fill();
      });

      ctx.globalAlpha = 0.28;
      ctx.fillStyle = '#cde7d6';
      for (let i = 0; i < 120; i += 1) {
        const x = Math.random() * canvas.width;
        const y = Math.random() * canvas.height;
        const size = 12 + Math.random() * 18;
        ctx.beginPath();
        ctx.ellipse(x, y, size, size * 0.55, Math.random() * Math.PI, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.globalAlpha = 1;

      const texture = new THREE.CanvasTexture(canvas);
      texture.colorSpace = THREE.SRGBColorSpace;
      return texture;
    };

    const createCloudTexture = () => {
      const canvas = document.createElement('canvas');
      canvas.width = 2048;
      canvas.height = 1024;
      const ctx = canvas.getContext('2d');

      ctx.clearRect(0, 0, canvas.width, canvas.height);
      ctx.fillStyle = 'rgba(255,255,255,0.0)';
      ctx.fillRect(0, 0, canvas.width, canvas.height);

      for (let i = 0; i < 90; i += 1) {
        const x = Math.random() * canvas.width;
        const y = Math.random() * canvas.height;
        const radius = 40 + Math.random() * 140;
        const glow = ctx.createRadialGradient(x, y, 0, x, y, radius);
        glow.addColorStop(0, 'rgba(255,255,255,0.9)');
        glow.addColorStop(0.3, 'rgba(255,255,255,0.55)');
        glow.addColorStop(1, 'rgba(255,255,255,0)');
        ctx.fillStyle = glow;
        ctx.beginPath();
        ctx.arc(x, y, radius, 0, Math.PI * 2);
        ctx.fill();
      }

      const texture = new THREE.CanvasTexture(canvas);
      texture.colorSpace = THREE.SRGBColorSpace;
      return texture;
    };

    const earthDiffuse = createEarthTexture();
    const earthClouds = createCloudTexture();

    const ambientLight = new THREE.AmbientLight(0x8fb8d9, 0.35);
    scene.add(ambientLight);
    const dirLight = new THREE.DirectionalLight(0xffffff, 1.8);
    dirLight.position.set(7, 5, 8);
    scene.add(dirLight);

    const earthGroup = new THREE.Group();
    scene.add(earthGroup);

    const earthGeo = new THREE.SphereGeometry(4, 64, 64);
    const earthMat = new THREE.MeshStandardMaterial({
      map: earthDiffuse,
      roughness: 0.95,
      metalness: 0.08,
      emissive: new THREE.Color(0x0b233c),
      emissiveIntensity: 0.2
    });
    const earthMesh = new THREE.Mesh(earthGeo, earthMat);
    earthGroup.add(earthMesh);

    // CLOUDS MESH
    const cloudGeo = new THREE.SphereGeometry(4.05, 64, 64);
    const cloudMat = new THREE.MeshStandardMaterial({
      map: earthClouds,
      transparent: true,
      opacity: 0.82,
      roughness: 1,
      metalness: 0,
      side: THREE.DoubleSide,
      depthWrite: false
    });
    const cloudMesh = new THREE.Mesh(cloudGeo, cloudMat);
    earthGroup.add(cloudMesh);

    const atmosGeo = new THREE.SphereGeometry(4.2, 64, 64);
    const atmosMat = new THREE.MeshBasicMaterial({
      color: 0x65e6ff,
      transparent: true,
      opacity: 0.15,
      blending: THREE.AdditiveBlending,
      side: THREE.BackSide
    });
    const atmosMesh = new THREE.Mesh(atmosGeo, atmosMat);
    earthGroup.add(atmosMesh);

    const orbitRadius = 5.2;
    const inclination = THREE.MathUtils.degToRad(38);
    const orbitPoint = anomaly => new THREE.Vector3(
      orbitRadius * Math.cos(anomaly),
      orbitRadius * Math.sin(anomaly) * Math.sin(inclination),
      orbitRadius * Math.sin(anomaly) * Math.cos(inclination)
    );

    const orbitPoints = Array.from({ length: 257 }, (_, index) => orbitPoint((index / 256) * Math.PI * 2));
    const orbitGeo = new THREE.BufferGeometry().setFromPoints(orbitPoints);
    const orbitMat = new THREE.LineDashedMaterial({ color: 0x65e6ff, transparent: true, opacity: 0.55, dashSize: 0.16, gapSize: 0.12 });
    const orbitMesh = new THREE.LineLoop(orbitGeo, orbitMat);
    orbitMesh.computeLineDistances();
    scene.add(orbitMesh);

    const satellite = new THREE.Group();
    const satBus = new THREE.Mesh(
      new THREE.BoxGeometry(0.42, 0.28, 0.34),
      new THREE.MeshStandardMaterial({ color: 0xc7d5df, metalness: 0.75, roughness: 0.3 })
    );
    satellite.add(satBus);
    const panelMat = new THREE.MeshStandardMaterial({ color: 0x245b85, metalness: 0.35, roughness: 0.28, emissive: 0x071d31 });
    [-1, 1].forEach(side => {
      const panel = new THREE.Mesh(new THREE.BoxGeometry(0.72, 0.04, 0.3), panelMat);
      panel.position.x = side * 0.58;
      satellite.add(panel);
    });
    const antenna = new THREE.Mesh(
      new THREE.ConeGeometry(0.17, 0.22, 24, 1, true),
      new THREE.MeshStandardMaterial({ color: 0xdce8ed, metalness: 0.8, roughness: 0.2, side: THREE.DoubleSide })
    );
    antenna.rotation.z = -Math.PI / 2;
    antenna.position.set(0, -0.25, 0);
    satellite.add(antenna);
    const beacon = new THREE.PointLight(0x6bf0b4, 1.3, 1.6);
    satellite.add(beacon);
    scene.add(satellite);

    const groundNormal = new THREE.Vector3(0, Math.sin(THREE.MathUtils.degToRad(35.6)), Math.cos(THREE.MathUtils.degToRad(35.6)));
    const groundPosition = groundNormal.clone().multiplyScalar(4.03);
    const station = new THREE.Group();
    station.position.copy(groundPosition);
    station.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), groundNormal);
    const stationBase = new THREE.Mesh(new THREE.CylinderGeometry(0.13, 0.18, 0.12, 16), new THREE.MeshStandardMaterial({ color: 0x687d88, metalness: 0.6 }));
    station.add(stationBase);
    const dish = new THREE.Mesh(new THREE.SphereGeometry(0.22, 24, 12, 0, Math.PI * 2, 0, Math.PI / 2), new THREE.MeshStandardMaterial({ color: 0xd6e3e6, metalness: 0.7, roughness: 0.25, side: THREE.DoubleSide }));
    dish.rotation.x = Math.PI;
    dish.position.y = 0.18;
    station.add(dish);
    const stationLight = new THREE.PointLight(0xffca72, 1.2, 1.3);
    stationLight.position.y = 0.1;
    station.add(stationLight);
    earthGroup.add(station);

    const coverage = new THREE.Mesh(
      new THREE.RingGeometry(0.62, 0.68, 64),
      new THREE.MeshBasicMaterial({ color: 0xffca72, transparent: true, opacity: 0.28, side: THREE.DoubleSide })
    );
    coverage.position.copy(groundPosition.clone().multiplyScalar(1.002));
    coverage.quaternion.setFromUnitVectors(new THREE.Vector3(0, 0, 1), groundNormal);
    earthGroup.add(coverage);

    const linkMat = new THREE.LineBasicMaterial({ color: 0x6bf0b4, transparent: true, opacity: 0.9 });
    const linkGeo = new THREE.BufferGeometry();
    const linkMesh = new THREE.Line(linkGeo, linkMat);
    scene.add(linkMesh);

    const rainMesh = new THREE.Mesh(
      new THREE.SphereGeometry(0.78, 32, 20),
      new THREE.MeshBasicMaterial({ color: 0xffca72, transparent: true, opacity: 0.14, wireframe: true })
    );
    rainMesh.scale.set(1.2, 0.65, 1.2);
    scene.add(rainMesh);

    const animationFrame = { current: 0 };
    const animate = () => {
      animationFrame.current = requestAnimationFrame(animate);
      const state = stateRef.current;
      const currentAnomaly = THREE.MathUtils.degToRad(state.trueAnomalyDeg || 0);
      const satPosition = orbitPoint(currentAnomaly);
      const groundWorld = new THREE.Vector3();
      station.getWorldPosition(groundWorld);
      satellite.position.copy(satPosition);
      satellite.lookAt(0, 0, 0);
      linkGeo.setFromPoints([satPosition, groundWorld]);
      const color = state.amcState?.color ? new THREE.Color(state.amcState.color) : new THREE.Color(0x6bf0b4);
      linkMat.color.copy(color);
      linkMat.opacity = 0.68 + Math.min(0.25, Math.abs(state.telemetry?.fd_Hz || 0) / 1200000);
      coverage.material.color.copy(state.rainCellActive ? new THREE.Color(0xffca72) : color);
      const attenuation = state.telemetry?.atten_dB || 0;
      rainMesh.visible = Boolean(state.rainCellActive);
      rainMesh.position.copy(groundWorld).add(satPosition).multiplyScalar(0.5);
      rainMesh.scale.setScalar(0.8 + Math.min(1.2, attenuation / 8));
      coverage.scale.setScalar(0.85 + Math.min(0.55, Math.max(0, state.telemetry?.elevation_deg || 0) / 180));
      beacon.color.copy(color);
      renderer.render(scene, camera);
    };

    animate();

    const handleResize = () => {
      if (!mount) return;
      camera.aspect = mount.clientWidth / mount.clientHeight;
      camera.updateProjectionMatrix();
      renderer.setSize(mount.clientWidth, mount.clientHeight);
    };
    window.addEventListener('resize', handleResize);

    return () => {
      cancelAnimationFrame(animationFrame.current);
      window.removeEventListener('resize', handleResize);
      renderer.dispose();
      if (mount.contains(renderer.domElement)) mount.removeChild(renderer.domElement);
    };
  }, []);

  const distance = telemetry?.dist_km == null ? '—' : `${telemetry.dist_km.toFixed(0)} km`;
  const doppler = telemetry?.fd_Hz == null ? '—' : `${(telemetry.fd_Hz / 1000).toFixed(2)} kHz`;
  const attenuation = telemetry?.atten_dB == null ? '—' : `${telemetry.atten_dB.toFixed(2)} dB`;
  const kFactor = telemetry?.rician_k_factor_dB == null ? '—' : `${telemetry.rician_k_factor_dB.toFixed(1)} dB`;
  const fspl = telemetry?.fspl_dB == null ? '—' : `${telemetry.fspl_dB.toFixed(1)} dB`;
  const snr = telemetry?.actual_SNR_dB == null ? '—' : `${telemetry.actual_SNR_dB.toFixed(1)} dB`;
  const elevation = telemetry?.elevation_deg == null ? '—' : `${telemetry.elevation_deg.toFixed(1)}°`;

  return (
    <div className="earth-twin" ref={mountRef}>
      <div className="earth-twin__badge">
        <span className="earth-twin__badge-dot" />
        PHYSICS-BASED DIGITAL TWIN
      </div>
      <div className="earth-twin__telemetry earth-twin__telemetry--top">
        <div><span>Satellite range</span><strong>{distance}</strong></div>
        <div><span>Elevation</span><strong>{elevation}</strong></div>
        <div><span>AMC</span><strong style={{ color: amcState?.color }}>{amcState?.name || '—'}</strong></div>
      </div>
      <div className="earth-twin__telemetry earth-twin__telemetry--bottom">
        <div><span>Doppler</span><strong>{doppler}</strong></div>
        <div><span>Rain attenuation</span><strong>{attenuation}</strong></div>
        <div><span>Rician K-factor</span><strong>{kFactor}</strong></div>
        <div><span>FSPL</span><strong>{fspl}</strong></div>
        <div><span>SNR</span><strong>{snr}</strong></div>
      </div>
      <div className="earth-twin__legend">
        <span><i className="earth-twin__legend-line earth-twin__legend-line--orbit" /> Orbit</span>
        <span><i className="earth-twin__legend-line earth-twin__legend-line--link" /> Link path</span>
        <span><i className="earth-twin__legend-dot" /> Ground station</span>
        {rainCellActive && <span><i className="earth-twin__legend-line earth-twin__legend-line--rain" /> Rain cell</span>}
      </div>
    </div>
  );
}
