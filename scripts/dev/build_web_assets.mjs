#!/usr/bin/env node

import fs from "node:fs/promises";
import path from "node:path";
import { createRequire } from "node:module";
import { fileURLToPath } from "node:url";

const localRequire = createRequire(import.meta.url);
const dependencyRoot = process.env.COGAME_NODE_MODULES;
const dependencyRequire = dependencyRoot
  ? createRequire(path.join(dependencyRoot, "package.json"))
  : localRequire;
let sharp;
try {
  sharp = localRequire("sharp");
} catch {
  sharp = dependencyRequire("sharp");
}

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const projectRoot = path.resolve(scriptDir, "../..");
const sourceRoot = path.join(projectRoot, "assets/images");
const outputRoot = path.join(projectRoot, "assets_web/images");

const folderProfiles = {
  cards: { maxSize: 640, quality: 72 },
  events: { maxSize: 960, quality: 72 },
  backgrounds: { maxSize: 1280, quality: 74 },
  endings: { maxSize: 1280, quality: 74 },
  key: { maxSize: 1280, quality: 76 },
  ui: { maxSize: 1280, quality: 76 },
  bosses: { maxSize: 768, quality: 74 },
  enemies: { maxSize: 512, quality: 74 },
  card_frames: { lossless: true },
  relics: { lossless: true },
};

async function walk(directory) {
  const result = [];
  for (const entry of await fs.readdir(directory, { withFileTypes: true })) {
    const absolutePath = path.join(directory, entry.name);
    if (entry.isDirectory()) {
      result.push(...(await walk(absolutePath)));
    } else if (entry.isFile() && entry.name.toLowerCase().endsWith(".png")) {
      result.push(absolutePath);
    }
  }
  return result;
}

function profileFor(relativePath) {
  const topLevelFolder = relativePath.split(path.sep)[0];
  return folderProfiles[topLevelFolder] ?? { maxSize: 1024, quality: 74 };
}

async function buildImage(sourcePath) {
  const relativePath = path.relative(sourceRoot, sourcePath);
  if (relativePath.startsWith(`character${path.sep}`)) {
    return { skipped: true, sourceBytes: 0, outputBytes: 0 };
  }

  const outputPath = path.join(outputRoot, relativePath.replace(/\.png$/i, ".webp"));
  const profile = profileFor(relativePath);
  const sourceStat = await fs.stat(sourcePath);
  let pipeline = sharp(sourcePath, { failOn: "warning" }).rotate();

  if (profile.maxSize) {
    pipeline = pipeline.resize({
      width: profile.maxSize,
      height: profile.maxSize,
      fit: "inside",
      withoutEnlargement: true,
    });
  }

  pipeline = profile.lossless
    ? pipeline.webp({ lossless: true, effort: 6 })
    : pipeline.webp({ quality: profile.quality, alphaQuality: 90, effort: 6, smartSubsample: true });

  await fs.mkdir(path.dirname(outputPath), { recursive: true });
  await pipeline.toFile(outputPath);
  const outputStat = await fs.stat(outputPath);
  return { skipped: false, sourceBytes: sourceStat.size, outputBytes: outputStat.size };
}

await fs.rm(outputRoot, { recursive: true, force: true });
const sourceFiles = await walk(sourceRoot);
let converted = 0;
let skipped = 0;
let sourceBytes = 0;
let outputBytes = 0;

for (const sourcePath of sourceFiles) {
  const result = await buildImage(sourcePath);
  if (result.skipped) {
    skipped += 1;
    continue;
  }
  converted += 1;
  sourceBytes += result.sourceBytes;
  outputBytes += result.outputBytes;
}

const mib = (bytes) => (bytes / 1024 / 1024).toFixed(1);
console.log(`Web assets: ${converted} converted, ${skipped} unused character images skipped.`);
console.log(`Image payload: ${mib(sourceBytes)} MiB -> ${mib(outputBytes)} MiB (${((outputBytes / sourceBytes) * 100).toFixed(1)}%).`);
