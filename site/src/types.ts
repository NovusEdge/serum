export interface IndexEntry {
  id: string;
  name: string;
  about: string;
  tier: "useful" | "showpiece";
  category: string;
  period: number | null;
  frames: number;
  /** Reads frame.pointer (d28). Offline renders, including still.png and the loops, use the centre. */
  interactive: boolean;
}

export interface Index {
  fps: number;
  width: number;
  height: number;
  shaders: IndexEntry[];
}

/** One entry of controls.json `params[]`. `lanes` holds the resolved default. */
export interface Param {
  key: string;
  type: string;
  offset: number;
  control: string;
  label: string;
  folder: string;
  min: number;
  max: number;
  step: number;
  lanes: number[];
  options: string[];
  hint: string;
}

export interface Controls {
  shader: string;
  animated: boolean;
  size: number;
  params: Param[];
}

export interface LayoutField {
  key: string;
  type: string;
  offset: number;
}

export interface Runtime {
  shader: string;
  size: number;
  layout: LayoutField[];
  wgsl: string;
}

export interface Gates {
  controls: number;
  seamPsnr: number | null;
  errors: string[];
}
