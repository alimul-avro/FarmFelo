/* FarmFelo (ফার্মফেলো) — Unified 20x20 Monoline Icon Library (stroke-width 1.75) */
window.FFIcons = (function () {
  const paths = {
    home: '<path d="M3 10.5L10 4l7 6.5"/><path d="M5 9v7.5a1 1 0 0 0 1 1h3v-4.5h2v4.5h3a1 1 0 0 0 1-1V9"/>',
    farm: '<path d="M2.5 17h15"/><path d="M4 17V9l6-4.5L16 9v8"/><path d="M8 17v-5h4v5"/>',
    livestock: '<path d="M4 7c-1-1.5-1-3 0-4 1 .5 2 1.5 2.5 2.5h7C14 4.5 15 3.5 16 3c1 1 1 2.5 0 4"/><rect x="4.5" y="6.5" width="11" height="8" rx="3"/><circle cx="8" cy="10" r=".8" fill="currentColor"/><circle cx="12" cy="10" r=".8" fill="currentColor"/><path d="M8 13h4"/>',
    poultry: '<path d="M5 13c0-3.5 2.5-6.5 6-6.5 2.5 0 4.5 1.5 5 4.5l1.5 1-1.5 1c-.6 2.5-2.6 4-5.5 4H7a2 2 0 0 1-2-2v-2z"/><path d="M10 6.5L9 4l2 .8L12.5 3.5 13 6.5"/><circle cx="13" cy="10" r=".7" fill="currentColor"/>',
    pet: '<circle cx="6.5" cy="7.5" r="1.5"/><circle cx="10" cy="5.5" r="1.5"/><circle cx="13.5" cy="7.5" r="1.5"/><path d="M6.5 13.5c0-2 1.8-3.5 3.5-3.5s3.5 1.5 3.5 3.5c0 1.4-1.1 2.5-3.5 2.5s-3.5-1.1-3.5-2.5z"/>',
    ops: '<rect x="4" y="3" width="12" height="14" rx="2"/><path d="M7.5 8l1.3 1.3L11.5 6.8"/><path d="M7.5 12.5h5"/>',
    vet: '<path d="M5 4v5a4 4 0 0 0 8 0V4"/><path d="M9 13v2a3 3 0 0 0 6 0v-2.5"/><circle cx="15" cy="11" r="1.5"/><path d="M3.5 4h3M11.5 4h3"/>',
    inventory: '<path d="M3.5 7L10 3.5 16.5 7v6.5L10 17l-6.5-3.5V7z"/><path d="M3.5 7L10 10.5 16.5 7"/><path d="M10 10.5V17"/>',
    sales: '<path d="M4 5h12l-1 8H5L4 5z"/><path d="M7 5V4a3 3 0 0 1 6 0v1"/><circle cx="7.5" cy="16" r="1"/><circle cx="13.5" cy="16" r="1"/>',
    finance: '<rect x="3" y="4.5" width="14" height="11" rx="2"/><path d="M3 8.5h14"/><path d="M7 12h3"/>',
    employees: '<circle cx="8" cy="7" r="2.5"/><path d="M3.5 16c0-2.5 2-4 4.5-4s4.5 1.5 4.5 4"/><circle cx="14" cy="8" r="1.8"/><path d="M14 12c1.7 0 3 1 3 3"/>',
    reports: '<path d="M4 16V4h8l4 4v8H4z"/><path d="M7.5 13v-3M10 13V8.5M12.5 13v-2"/>',
    library: '<path d="M3.5 5.5C3.5 4.7 4.2 4 5 4h4.5c.8 0 1.5.7 1.5 1.5V16c0-.8-.7-1.5-1.5-1.5H5c-.8 0-1.5.7-1.5 1.5V5.5z"/><path d="M16.5 5.5c0-.8-.7-1.5-1.5-1.5h-4c-.8 0-1.5.7-1.5 1.5V16c0-.8.7-1.5 1.5-1.5h4c.8 0 1.5.7 1.5 1.5V5.5z"/>',
    backup: '<path d="M12 4.5a5 5 0 0 1 4.5 7.2"/><path d="M8 15.5a5 5 0 0 1-4.5-7.2"/><path d="M10 7v6"/><path d="M7.5 10.5L10 13l2.5-2.5"/><rect x="4" y="14" width="12" height="3" rx="1"/>',
    settings: '<circle cx="10" cy="10" r="2.7"/><path d="M10 3v2M10 15v2M3 10h2M15 10h2M5.1 5.1l1.4 1.4M13.5 13.5l1.4 1.4M14.9 5.1l-1.4 1.4M6.5 13.5l-1.4 1.4"/>',
    more: '<circle cx="5" cy="10" r="1.4" fill="currentColor"/><circle cx="10" cy="10" r="1.4" fill="currentColor"/><circle cx="15" cy="10" r="1.4" fill="currentColor"/>',
    search: '<circle cx="9" cy="9" r="5.5"/><path d="M13.5 13.5L17 17"/>',
    plus: '<path d="M10 4v12M4 10h12"/>',
    sun: '<circle cx="10" cy="10" r="3.5"/><path d="M10 2.5v2M10 15.5v2M2.5 10h2M15.5 10h2M4.7 4.7l1.4 1.4M13.9 13.9l1.4 1.4M15.3 4.7l-1.4 1.4M6.1 13.9l-1.4 1.4"/>',
    moon: '<path d="M15.5 12.2A6 6 0 0 1 7.8 4.5a6.2 6.2 0 1 0 7.7 7.7z"/>',
    bell: '<path d="M10 3a4.5 4.5 0 0 0-4.5 4.5v3L4 13h12l-1.5-2.5v-3A4.5 4.5 0 0 0 10 3z"/><path d="M8.5 15.5a1.5 1.5 0 0 0 3 0"/>',
    wifiOff: '<path d="M3 3l14 14"/><path d="M6.5 10.8a5 5 0 0 1 5.8-1"/><path d="M3.5 8a9 9 0 0 1 11.7-.7"/><circle cx="10" cy="15.2" r="1" fill="currentColor"/>',
    wifi: '<path d="M3.5 8a9.5 9.5 0 0 1 13 0"/><path d="M6.3 11a5.5 5.5 0 0 1 7.4 0"/><circle cx="10" cy="14.8" r="1.1" fill="currentColor"/>',
    check: '<path d="M4.5 10.5l3.5 3.5 7.5-8"/>',
    alert: '<path d="M10 3.5L2.8 16h14.4L10 3.5z"/><path d="M10 8.5v3.5"/><circle cx="10" cy="14" r=".7" fill="currentColor"/>',
    info: '<circle cx="10" cy="10" r="7"/><path d="M10 9v4.5"/><circle cx="10" cy="6.6" r=".7" fill="currentColor"/>',
    close: '<path d="M5 5l10 10M15 5L5 15"/>',
    chevronLeft: '<path d="M12.5 5L7.5 10l5 5"/>',
    chevronRight: '<path d="M7.5 5l5 5-5 5"/>',
    menu: '<path d="M3.5 6h13M3.5 10h13M3.5 14h13"/>',
    download: '<path d="M10 3.5v9"/><path d="M6.5 9.5L10 13l3.5-3.5"/><path d="M4 16h12"/>',
    upload: '<path d="M10 13V4"/><path d="M6.5 7L10 3.5 13.5 7"/><path d="M4 16h12"/>',
    shield: '<path d="M10 2.5l6 2.5v4.5c0 3.8-2.6 6.8-6 8-3.4-1.2-6-4.2-6-8V5l6-2.5z"/><path d="M7.5 10l1.8 1.8 3.4-3.6"/>',
    qr: '<rect x="3.5" y="3.5" width="5" height="5" rx=".8"/><rect x="11.5" y="3.5" width="5" height="5" rx=".8"/><rect x="3.5" y="11.5" width="5" height="5" rx=".8"/><path d="M11.5 11.5h2v2h-2zM14.5 14.5h2v2h-2zM14.5 11.5h2M11.5 14.5v2"/>',
    palette: '<circle cx="10" cy="10" r="7"/><circle cx="7.5" cy="8.5" r=".9" fill="currentColor"/><circle cx="10.5" cy="6.8" r=".9" fill="currentColor"/><circle cx="13" cy="9" r=".9" fill="currentColor"/><circle cx="12" cy="12.5" r="1.2" fill="currentColor"/>',
    play: '<polygon points="6.5,4.5 15.5,10 6.5,15.5" fill="currentColor" stroke="none"/>',
    lock: '<rect x="4.5" y="9" width="11" height="7.5" rx="1.5"/><path d="M7 9V6.5a3 3 0 0 1 6 0V9"/>',
    phone: '<rect x="5.5" y="2.5" width="9" height="15" rx="1.8"/><path d="M9 14.5h2"/>',
    desktop: '<rect x="2.5" y="3.5" width="15" height="10" rx="1.5"/><path d="M7 16.5h6M10 13.5v3"/>'
  };

  function get(name, size) {
    const s = size || 18;
    const p = paths[name] || paths.info;
    return `<svg width="${s}" height="${s}" viewBox="0 0 20 20" fill="none" stroke="currentColor" stroke-width="1.75" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${p}</svg>`;
  }

  return { get };
})();
