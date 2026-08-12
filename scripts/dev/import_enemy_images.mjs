import fs from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const SCRIPT_DIR = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(SCRIPT_DIR, "../..");
const SOURCE = path.resolve(process.argv[2] ?? "/Users/tozawa/Desktop/seisei");
const DATA_FILES = ["data/enemies.json", "data/enemies_expansion.json", "data/bosses.json"];
const TIER_ORDER = { common: 0, elite: 1, boss: 2, final: 3 };
const EXPECTED_SIZE = { common: 512, elite: 640, boss: 1024, final: 1280 };

async function readJson(relativePath) {
  return JSON.parse(await fs.readFile(path.join(ROOT, relativePath), "utf8"));
}

function pngSize(buffer) {
  const signature = buffer.subarray(0, 8).toString("hex");
  if (signature !== "89504e470d0a1a0a" || buffer.subarray(12, 16).toString("ascii") !== "IHDR") {
    throw new Error("not a PNG file");
  }
  return { width: buffer.readUInt32BE(16), height: buffer.readUInt32BE(20) };
}

const fileEntries = await fs.readdir(SOURCE, { withFileTypes: true });
const numberedFiles = new Map();
for (const entry of fileEntries) {
  if (!entry.isFile()) continue;
  const match = /^(\d{2})_.+\.png$/i.exec(entry.name);
  if (!match) continue;
  const number = Number(match[1]);
  if (numberedFiles.has(number)) throw new Error(`duplicate image number ${number}`);
  numberedFiles.set(number, path.join(SOURCE, entry.name));
}

const dataSets = await Promise.all(DATA_FILES.map(readJson));
const enemies = dataSets.flat().sort((a, b) =>
  (TIER_ORDER[a.tier] ?? 9) - (TIER_ORDER[b.tier] ?? 9) || String(a.id).localeCompare(String(b.id))
);
if (enemies.length !== 63) throw new Error(`expected 63 enemy records, got ${enemies.length}`);
if (numberedFiles.size !== enemies.length) throw new Error(`expected ${enemies.length} numbered images, got ${numberedFiles.size}`);

const imagePathById = new Map();
for (const [index, enemy] of enemies.entries()) {
  const number = index + 1;
  const sourcePath = numberedFiles.get(number);
  if (!sourcePath) throw new Error(`missing image number ${String(number).padStart(2, "0")}`);
  const buffer = await fs.readFile(sourcePath);
  const size = pngSize(buffer);
  const expected = EXPECTED_SIZE[enemy.tier];
  if (size.width !== expected || size.height !== expected) {
    throw new Error(`${path.basename(sourcePath)} is ${size.width}x${size.height}; expected ${expected}x${expected} for ${enemy.tier}`);
  }
  const folder = ["boss", "final"].includes(enemy.tier) ? "bosses" : "enemies";
  const relativeImagePath = `assets/images/${folder}/${enemy.id}.png`;
  const destination = path.join(ROOT, relativeImagePath);
  await fs.mkdir(path.dirname(destination), { recursive: true });
  await fs.writeFile(destination, buffer);
  imagePathById.set(enemy.id, `res://${relativeImagePath}`);
}

for (const [index, relativePath] of DATA_FILES.entries()) {
  const updated = dataSets[index].map((enemy) => ({
    ...enemy,
    image_path: imagePathById.get(enemy.id),
  }));
  await fs.writeFile(path.join(ROOT, relativePath), `${JSON.stringify(updated, null, 2)}\n`);
}

console.log(`Imported ${enemies.length} enemy images from ${SOURCE}`);
console.log(`Updated image_path in ${DATA_FILES.join(", ")}`);
