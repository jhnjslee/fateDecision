// CSS dimensions define the composition. Density only affects the backing store.
export const DESIGN = { width: 1920, height: 1080, header: 88, footer: 156, table: 580 };
const clamp = (low: number, value: number, high: number) => Math.min(high, Math.max(low, value));

export function layoutFor(width: number, height: number, count: number) {
  const portrait = width <= height;
  const mobile = !portrait && height <= 540;
  const unit = Math.min(width / DESIGN.width, height / DESIGN.height);
  const top = portrait ? clamp(46, height * .069, 76) : clamp(mobile ? 40 : 52, unit * DESIGN.header, 128);
  const tracks = portrait ? clamp(93, 20 + count * clamp(60, height * .099, 88), height * .36)
    : clamp(mobile ? 62 : 92, DESIGN.footer * unit, 216);
  const table = portrait ? height * (height < 710 ? .679 : .645)
    : mobile ? height * (count > 2 ? .67 : .58) : clamp(height * .50, unit * (DESIGN.table + (count > 2 ? 52 : 0)), height * .61);
  const cta = portrait ? clamp(48, height * .075, 78) : clamp(mobile ? 39 : 56, unit * 78, 106);
  return { top, tracks, table, cta };
}

export function bindViewport(root: HTMLElement) {
  let crew = 1;
  const update = () => {
    if (!root.clientWidth || !root.clientHeight) return;
    const sizes = layoutFor(root.clientWidth, root.clientHeight, crew);
    for (const [name, value] of Object.entries(sizes)) root.style.setProperty('--' + name, Math.round(value) + 'px');
  };
  const watcher = new ResizeObserver(update);
  watcher.observe(root);
  return (count: number) => { crew = count; update(); };
}

export function cameraFrame(width: number, height: number, planning: boolean, dpr = 1) {
  const referenceHeight = DESIGN.height - DESIGN.header - (planning ? DESIGN.table : DESIGN.footer);
  // Widescreen reveals the wings. Tall viewports gain headroom above the floor.
  const scale = Math.min(width / (planning ? 1050 : 1176), height / referenceHeight);
  const w = width / scale, h = height / scale;
  const span = Math.min(w, (planning ? 5.2 : 2.85) * h);
  const density = Math.min(Math.max(1, dpr), 2.5, 3840 / width, 2560 / height);
  const pixelWidth = Math.max(1, Math.round(width * density));
  const pixelHeight = Math.max(1, Math.round(height * density));
  return { w, h, scale, span, left: (w - span) / 2, pixelWidth, pixelHeight };
}

export function backdropFrame(w: number, h: number, imageW: number, imageH: number, floor: number, horizon: number, progress?: number) {
  // One uniform transform anchored where the wall meets the ground.
  const panorama = progress === undefined ? w : w + Math.min(w * .38, h * .56);
  const scale = Math.max(panorama / imageW, h * horizon / (imageH * floor), h * (1 - horizon) / (imageH * (1 - floor)));
  const width = imageW * scale, height = imageH * scale;
  const crop = progress === undefined ? .5 : .16 + .68 * clamp(0, progress, 1);
  return { x: (w - width) * crop, y: h * horizon - height * floor, width, height };
}
