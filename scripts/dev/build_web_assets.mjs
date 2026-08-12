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
const projectRoot = process.env.COGAME_PROJECT_ROOT
  ? path.resolve(process.env.COGAME_PROJECT_ROOT)
  : path.resolve(scriptDir, "../..");
const sourceRoot = path.join(projectRoot, "assets/images");
const assetsWebRoot = path.join(projectRoot, "assets_web");
const stagingRoot = await fs.mkdtemp(path.join(projectRoot, ".assets_web-staging-"));
const outputRoot = path.join(stagingRoot, "images");
const generatedOutputRoot = path.join(stagingRoot, "generated");

const defaultSupplementalAssets = [
  "pixel_runtime/images/ui/day/home_interactive_pixel_v2.png",
  "pixel_runtime/images/ui/day/hospital_ward_interactive_pixel_v2.png",
  "pixel_runtime/images/ui/night/dream_route_map_pixel_v2.png",
  "title/memory_night_logo.png",
  "title/title_bg_night.png",
  "title/title_bg_hospital.png",
  "title/title_bg_courtyard.png",
];
const supplementalAssets = process.env.COGAME_WEB_SUPPLEMENTAL_ASSETS !== undefined
  ? process.env.COGAME_WEB_SUPPLEMENTAL_ASSETS.split(",").map((entry) => entry.trim()).filter(Boolean)
  : defaultSupplementalAssets;
const failAfter = Number.parseInt(process.env.COGAME_WEB_ASSET_FAIL_AFTER ?? "0", 10);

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

async function buildSupplementalImage(relativePath) {
  const sourcePath = path.join(projectRoot, "assets/generated", relativePath);
  const outputPath = path.join(generatedOutputRoot, relativePath.replace(/\.png$/i, ".webp"));
  const sourceStat = await fs.stat(sourcePath);

  await fs.mkdir(path.dirname(outputPath), { recursive: true });
  await sharp(sourcePath, { failOn: "warning" })
    .rotate()
    .webp({ lossless: true, effort: 6 })
    .toFile(outputPath);

  const outputStat = await fs.stat(outputPath);
  return { sourceBytes: sourceStat.size, outputBytes: outputStat.size };
}

async function validateGeneratedTree(expectedCount) {
  const outputFiles = (await walkWebp(stagingRoot)).sort();
  if (outputFiles.length !== expectedCount) {
    throw new Error(`Web asset validation failed: expected ${expectedCount} files, found ${outputFiles.length}`);
  }
  for (const outputPath of outputFiles) {
    const metadata = await sharp(outputPath, { failOn: "error" }).metadata();
    if (metadata.format !== "webp" || !metadata.width || !metadata.height) {
      throw new Error(`Web asset validation failed: invalid WebP ${outputPath}`);
    }
  }
}

async function walkWebp(directory) {
  const result = [];
  for (const entry of await fs.readdir(directory, { withFileTypes: true })) {
    const absolutePath = path.join(directory, entry.name);
    if (entry.isDirectory()) {
      result.push(...(await walkWebp(absolutePath)));
    } else if (entry.isFile() && entry.name.toLowerCase().endsWith(".webp")) {
      result.push(absolutePath);
    }
  }
  return result;
}

async function preserveMatchingImportMetadata() {
  async function visit(directory) {
    let entries = [];
    try {
      entries = await fs.readdir(directory, { withFileTypes: true });
    } catch (error) {
      if (error.code === "ENOENT") return;
      throw error;
    }
    for (const entry of entries) {
      const sourcePath = path.join(directory, entry.name);
      if (entry.isDirectory()) {
        await visit(sourcePath);
      } else if (entry.isFile() && entry.name.endsWith(".webp.import")) {
        const relativePath = path.relative(assetsWebRoot, sourcePath);
        const stagedWebp = path.join(stagingRoot, relativePath.slice(0, -".import".length));
        try {
          await fs.access(stagedWebp);
        } catch {
          continue;
        }
        const stagedImport = path.join(stagingRoot, relativePath);
        await fs.mkdir(path.dirname(stagedImport), { recursive: true });
        await fs.copyFile(sourcePath, stagedImport);
      }
    }
  }
  await visit(assetsWebRoot);
}

async function replaceGeneratedTree() {
  const backupRoot = `${assetsWebRoot}.backup-${process.pid}-${Date.now()}`;
  let hadPreviousOutput = false;
  try {
    await fs.rename(assetsWebRoot, backupRoot);
    hadPreviousOutput = true;
  } catch (error) {
    if (error.code !== "ENOENT") throw error;
  }
  try {
    await fs.rename(stagingRoot, assetsWebRoot);
  } catch (error) {
    if (hadPreviousOutput) await fs.rename(backupRoot, assetsWebRoot);
    throw error;
  }
  if (hadPreviousOutput) await fs.rm(backupRoot, { recursive: true, force: true });
}

let converted = 0;
let skipped = 0;
let sourceBytes = 0;
let outputBytes = 0;

try {
  const sourceFiles = await walk(sourceRoot);
  for (const sourcePath of sourceFiles) {
    const result = await buildImage(sourcePath);
    if (result.skipped) {
      skipped += 1;
      continue;
    }
    converted += 1;
    sourceBytes += result.sourceBytes;
    outputBytes += result.outputBytes;
    if (failAfter > 0 && converted >= failAfter) {
      throw new Error(`Injected Web asset failure after ${converted} conversions`);
    }
  }

  for (const relativePath of supplementalAssets) {
    const result = await buildSupplementalImage(relativePath);
    converted += 1;
    sourceBytes += result.sourceBytes;
    outputBytes += result.outputBytes;
    if (failAfter > 0 && converted >= failAfter) {
      throw new Error(`Injected Web asset failure after ${converted} conversions`);
    }
  }

  await validateGeneratedTree(converted);
  await preserveMatchingImportMetadata();
  await replaceGeneratedTree();
} catch (error) {
  await fs.rm(stagingRoot, { recursive: true, force: true });
  throw error;
}

const mib = (bytes) => (bytes / 1024 / 1024).toFixed(1);
const ratio = sourceBytes > 0 ? ((outputBytes / sourceBytes) * 100).toFixed(1) : "0.0";
console.log(`Web assets: ${converted} converted, ${skipped} unused character images skipped.`);
console.log(`Image payload: ${mib(sourceBytes)} MiB -> ${mib(outputBytes)} MiB (${ratio}%).`);
