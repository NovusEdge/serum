import { Config } from "@remotion/cli/config";

Config.setEntryPoint("src/index.ts");
Config.setVideoImageFormat("png");
Config.setCodec("h264");
Config.setPixelFormat("yuv420p");
Config.setCrf(16);
Config.setAudioBitrate("320k");
// 15 GB laptop with most of it in use: more tabs than this swaps.
Config.setConcurrency(3);
