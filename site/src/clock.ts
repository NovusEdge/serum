// Loop time accumulates real time x speed, so a speed change never jumps the picture, and wraps at
// the period, so the loop stays seamless at any speed.
export class Clock {
  speed = 1;
  private time = 0;
  private tickedAt: number | null = null;

  restart(): void {
    this.time = 0;
    this.tickedAt = null;
  }

  /** Call when the frame loop stops, or the time spent stopped would be added on the next tick. */
  stop(): void {
    this.tickedAt = null;
  }

  tick(now: number, period: number): number {
    const dt = this.tickedAt === null ? 0 : (now - this.tickedAt) / 1000;
    this.tickedAt = now;
    this.time = (this.time + dt * this.speed) % period;
    return this.time;
  }
}
