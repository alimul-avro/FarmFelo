/* FarmFelo (ফার্মফেলো) — Crisp, Theme-Aware SVG Charts (Ink & Harvest Series) */
window.FFCharts = (function () {
  function barCompareChart(items, opts) {
    const w = 520, h = 195, padL = 44, padR = 14, padT = 16, padB = 32;
    const maxV = Math.max(...items.flatMap(i => [i.a, i.b]), 1) * 1.15;
    const plotW = w - padL - padR;
    const plotH = h - padT - padB;
    const groupW = plotW / items.length;
    const barW = Math.min(20, groupW * 0.28);

    let grid = '';
    for (let k = 0; k <= 3; k++) {
      const y = padT + plotH - (plotH * k / 3);
      const val = Math.round(maxV * k / 3);
      const lbl = opts.fmt ? opts.fmt(val) : val;
      grid += `<line x1="${padL}" y1="${y}" x2="${w - padR}" y2="${y}" stroke="var(--chart-grid)" stroke-width="1"/>`;
      grid += `<text x="${padL - 6}" y="${y + 4}" text-anchor="end" font-size="10" fill="var(--text-muted)" font-family="var(--font-mono)">${lbl}</text>`;
    }

    let bars = '';
    items.forEach((it, idx) => {
      const cx = padL + idx * groupW + groupW / 2;
      const ha = (it.a / maxV) * plotH;
      const hb = (it.b / maxV) * plotH;
      bars += `<rect x="${cx - barW - 2}" y="${padT + plotH - ha}" width="${barW}" height="${ha}" rx="3" fill="${opts.c1 || 'var(--chart-1)'}"/>`;
      bars += `<rect x="${cx + 2}" y="${padT + plotH - hb}" width="${barW}" height="${hb}" rx="3" fill="${opts.c2 || 'var(--chart-2)'}"/>`;
      bars += `<text x="${cx}" y="${h - 10}" text-anchor="middle" font-size="11" fill="var(--text-secondary)">${it.label}</text>`;
    });

    return `<svg viewBox="0 0 ${w} ${h}" style="width:100%;height:auto;display:block;" role="img" aria-label="${opts.title || 'Chart'}">${grid}${bars}</svg>`;
  }

  function lineTrendChart(points, opts) {
    const w = 520, h = 185, padL = 42, padR = 16, padT = 16, padB = 30;
    const vals = points.map(p => p.v);
    const refVals = points.map(p => p.ref || p.v);
    const maxV = Math.max(...vals, ...refVals, 1) * 1.15;
    const plotW = w - padL - padR;
    const plotH = h - padT - padB;

    let grid = '';
    for (let k = 0; k <= 3; k++) {
      const y = padT + plotH - (plotH * k / 3);
      const val = Math.round(maxV * k / 3);
      grid += `<line x1="${padL}" y1="${y}" x2="${w - padR}" y2="${y}" stroke="var(--chart-grid)" stroke-width="1"/>`;
      grid += `<text x="${padL - 6}" y="${y + 4}" text-anchor="end" font-size="10" fill="var(--text-muted)" font-family="var(--font-mono)">${opts.fmt ? opts.fmt(val) : val}</text>`;
    }

    const coords = points.map((p, i) => {
      const x = padL + (i / Math.max(points.length - 1, 1)) * plotW;
      const y = padT + plotH - (p.v / maxV) * plotH;
      const yr = p.ref !== undefined ? padT + plotH - (p.ref / maxV) * plotH : null;
      return { x, y, yr, label: p.label };
    });

    const lineD = coords.map((c, i) => `${i === 0 ? 'M' : 'L'}${c.x.toFixed(1)},${c.y.toFixed(1)}`).join(' ');
    const areaD = `${lineD} L${coords[coords.length - 1].x.toFixed(1)},${padT + plotH} L${coords[0].x.toFixed(1)},${padT + plotH} Z`;
    let refLine = '';
    if (points.some(p => p.ref !== undefined)) {
      const refD = coords.map((c, i) => `${i === 0 ? 'M' : 'L'}${c.x.toFixed(1)},${c.yr.toFixed(1)}`).join(' ');
      refLine = `<path d="${refD}" fill="none" stroke="var(--chart-3)" stroke-width="1.6" stroke-dasharray="4,4" opacity="0.65"/>`;
    }

    const dots = coords.map(c =>
      `<circle cx="${c.x.toFixed(1)}" cy="${c.y.toFixed(1)}" r="3.6" fill="var(--bg-surface)" stroke="${opts.color || 'var(--chart-1)'}" stroke-width="2.2"/>` +
      `<text x="${c.x.toFixed(1)}" y="${h - 9}" text-anchor="middle" font-size="10.5" fill="var(--text-secondary)">${c.label}</text>`
    ).join('');

    return `<svg viewBox="0 0 ${w} ${h}" style="width:100%;height:auto;display:block;" role="img" aria-label="${opts.title || 'Trend Chart'}">` +
      grid +
      `<path d="${areaD}" fill="${opts.color || 'var(--chart-1)'}" opacity="0.10"/>` +
      refLine +
      `<path d="${lineD}" fill="none" stroke="${opts.color || 'var(--chart-1)'}" stroke-width="2.4" stroke-linejoin="round"/>` +
      dots +
      `</svg>`;
  }

  return { barCompareChart, lineTrendChart };
})();
