import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(SCRIPT_DIR, "../..");
const SOURCE = path.resolve(process.argv[2] ?? "/Users/tozawa/Desktop/seisei");

const CATEGORIES = [
  { source: "backgrounds", destination: "assets/images/backgrounds", count: 25, size: [1920, 1080], alpha: false },
  { source: "card_illustrations", destination: "assets/images/cards", count: 52, size: [1280, 832], alpha: false },
  { source: "endings", destination: "assets/images/endings", count: 9, size: [1920, 1080], alpha: false },
];

function pngInfo(buffer) {
  if (buffer.subarray(0, 8).toString("hex") !== "89504e470d0a1a0a" || buffer.subarray(12, 16).toString("ascii") !== "IHDR") {
    throw new Error("not a PNG file");
  }
  const colorType = buffer[25];
  return {
    width: buffer.readUInt32BE(16),
    height: buffer.readUInt32BE(20),
    alpha: colorType === 4 || colorType === 6,
  };
}

function idFromNumberedFile(fileName) {
  const match = /^\d{3}_(.+)\.png$/i.exec(fileName);
  if (!match) throw new Error(`invalid numbered file name: ${fileName}`);
  return match[1];
}

async function pngFiles(directory) {
  const entries = await fs.readdir(directory, { withFileTypes: true });
  return entries.filter((entry) => entry.isFile() && entry.name.toLowerCase().endsWith(".png")).map((entry) => entry.name).sort();
}

async function validateAndCopy(sourceFile, destinationFile, expectedSize, expectedAlpha) {
  const buffer = await fs.readFile(sourceFile);
  const info = pngInfo(buffer);
  if (info.width !== expectedSize[0] || info.height !== expectedSize[1]) {
    throw new Error(`${sourceFile} is ${info.width}x${info.height}; expected ${expectedSize.join("x")}`);
  }
  if (info.alpha !== expectedAlpha) {
    throw new Error(`${sourceFile} alpha=${info.alpha}; expected alpha=${expectedAlpha}`);
  }
  await fs.mkdir(path.dirname(destinationFile), { recursive: true });
  await fs.copyFile(sourceFile, destinationFile);
}

let imported = 0;

for (const category of CATEGORIES) {
  const sourceDirectory = path.join(SOURCE, category.source);
  const files = await pngFiles(sourceDirectory);
  if (files.length !== category.count) {
    throw new Error(`${category.source}: expected ${category.count} images, got ${files.length}`);
  }
  for (const fileName of files) {
    const id = idFromNumberedFile(fileName);
    await validateAndCopy(
      path.join(sourceDirectory, fileName),
      path.join(ROOT, category.destination, `${id}.png`),
      category.size,
      category.alpha,
    );
    imported += 1;
  }
}

const frameFiles = await pngFiles(path.join(SOURCE, "card_frames"));
if (frameFiles.length !== 6) throw new Error(`card_frames: expected 6 images, got ${frameFiles.length}`);
for (const fileName of frameFiles) {
  const id = idFromNumberedFile(fileName);
  const sourceFile = path.join(SOURCE, "card_frames", fileName);
  await validateAndCopy(sourceFile, path.join(ROOT, "assets/images/card_frames", `${id}.png`), [384, 512], true);
  if (id === "card_back") {
    await validateAndCopy(sourceFile, path.join(ROOT, "assets/images/ui/ui_card_back.png"), [384, 512], true);
  }
  imported += 1;
}

const eventFiles = await pngFiles(path.join(SOURCE, "events"));
if (eventFiles.length !== 45) throw new Error(`events: expected 45 images, got ${eventFiles.length}`);
for (const fileName of eventFiles) {
  const id = idFromNumberedFile(fileName);
  const eventKind = id.startsWith("ev_night_") || ["ev_mirror_front", "ev_white_corridor", "ev_key_dream", "ev_breath_returns"].includes(id) ? "night" : "day";
  await validateAndCopy(
    path.join(SOURCE, "events", fileName),
    path.join(ROOT, "assets/images/events", eventKind, `${id}.png`),
    [1920, 1080],
    false,
  );
  imported += 1;
}

const uiFiles = await pngFiles(path.join(SOURCE, "ui_key"));
if (uiFiles.length !== 8) throw new Error(`ui_key: expected 8 images, got ${uiFiles.length}`);
for (const fileName of uiFiles) {
  const id = idFromNumberedFile(fileName);
  const sourceFile = path.join(SOURCE, "ui_key", fileName);
  const info = pngInfo(await fs.readFile(sourceFile));
  const destinationFolder = id.startsWith("ui_") ? "ui" : "key";
  await validateAndCopy(sourceFile, path.join(ROOT, "assets/images", destinationFolder, `${id}.png`), [info.width, info.height], info.alpha);
  imported += 1;
}

console.log(`Imported ${imported} generated images from ${SOURCE}`);
console.log("Preserved the 38 card illustrations already present in assets/images/cards");
