const IDENTICAL = 99;

/** Same definition as serum-build/psnr.blood, so gallery and gate thresholds mean the same. */
export function psnr(a: Uint8Array, b: Uint8Array): number {
  if (a.length !== b.length || a.length % 4 !== 0) throw new Error(`image sizes differ: ${a.length} vs ${b.length} bytes`);
  let sum = 0;
  let n = 0;
  for (let i = 0; i < a.length; i++) {
    if (i % 4 === 3) continue;
    const d = a[i]! - b[i]!;
    sum += d * d;
    n++;
  }
  if (n === 0 || sum === 0) return IDENTICAL;
  return Math.min(IDENTICAL, 10 * Math.log10((255 * 255) / (sum / n)));
}
