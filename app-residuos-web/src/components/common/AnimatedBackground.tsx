import { useEffect, useRef } from 'react';
import './AnimatedBackground.css';

/**
 * Fondo animado con orbes de color — espejo de AnimatedBackground (Flutter).
 * Usa 4 orbes radiales con movimiento suave vía requestAnimationFrame.
 */
export default function AnimatedBackground() {
  const canvasRef = useRef<HTMLCanvasElement>(null);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    let raf = 0;
    let t1 = 0;
    let t2 = 0;
    let t3 = 0;

    const draw = () => {
      if (!canvas || !ctx) return;
      const w = canvas.width;
      const h = canvas.height;

      ctx.clearRect(0, 0, w, h);
      // Color base
      ctx.fillStyle = '#0D0D1A';
      ctx.fillRect(0, 0, w, h);

      const orbs: Array<{
        cx: number;
        cy: number;
        r: number;
        color: string;
        op: number;
      }> = [
        {
          cx: w * (0.15 + t1 * 0.35),
          cy: h * (0.08 + t1 * 0.18),
          r: w * 0.6,
          color: '#6B21A8',
          op: 0.38,
        },
        {
          cx: w * (0.75 - t2 * 0.25),
          cy: h * (0.55 + t2 * 0.22),
          r: w * 0.65,
          color: '#312E81',
          op: 0.45,
        },
        {
          cx: w * (0.82 + t3 * 0.12),
          cy: h * (0.22 - t3 * 0.12),
          r: w * 0.38,
          color: '#064E3B',
          op: 0.3,
        },
        {
          cx: w * (0.05 - t1 * 0.05),
          cy: h * (0.75 + t3 * 0.15),
          r: w * 0.4,
          color: '#7C1E6A',
          op: 0.22,
        },
      ];

      for (const orb of orbs) {
        const grad = ctx.createRadialGradient(orb.cx, orb.cy, 0, orb.cx, orb.cy, orb.r);
        const hex = orb.color;
        // Parsea hex a rgba
        const r = parseInt(hex.slice(1, 3), 16);
        const g = parseInt(hex.slice(3, 5), 16);
        const b = parseInt(hex.slice(5, 7), 16);
        grad.addColorStop(0, `rgba(${r}, ${g}, ${b}, ${orb.op})`);
        grad.addColorStop(0.5, `rgba(${r}, ${g}, ${b}, ${orb.op * 0.5})`);
        grad.addColorStop(1, `rgba(${r}, ${g}, ${b}, 0)`);
        ctx.fillStyle = grad;
        ctx.beginPath();
        ctx.arc(orb.cx, orb.cy, orb.r, 0, Math.PI * 2);
        ctx.fill();
      }

      raf = requestAnimationFrame(draw);
    };

    const resize = () => {
      if (!canvas) return;
      canvas.width = window.innerWidth;
      canvas.height = window.innerHeight;
    };

    // Movimiento lentísimo (equivalente a 9s/13s/7s reversibles)
    let start = performance.now();
    const updateTime = (now: number) => {
      const elapsed = (now - start) / 1000;
      t1 = (Math.sin(elapsed / 9) + 1) / 2; // 9s
      t2 = (Math.sin(elapsed / 13) + 1) / 2; // 13s
      t3 = (Math.sin(elapsed / 7) + 1) / 2; // 7s
    };

    const loop = (now: number) => {
      updateTime(now);
      draw();
      raf = requestAnimationFrame(loop);
    };

    resize();
    window.addEventListener('resize', resize);
    raf = requestAnimationFrame(loop);

    return () => {
      cancelAnimationFrame(raf);
      window.removeEventListener('resize', resize);
    };
  }, []);

  return <canvas ref={canvasRef} className="animated-background" />;
}