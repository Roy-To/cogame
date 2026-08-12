import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import Ajv2020 from "ajv/dist/2020.js";
import addFormats from "ajv-formats";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const schemaDir = path.join(root, "schemas");
const readJson = (file) => JSON.parse(fs.readFileSync(file, "utf8"));
const schemaFiles = fs.readdirSync(schemaDir).filter((name) => name.endsWith(".schema.json")).sort();
const ajv = new Ajv2020({ allErrors: true, strict: true, strictRequired: false });
addFormats(ajv);
for (const name of schemaFiles) ajv.addSchema(readJson(path.join(schemaDir, name)));

const catalogSchemas = {
  "bgm_tracks.json": "bgm-catalog.schema.json",
  "cards.json": "card-catalog.schema.json",
  "cards_expansion.json": "card-catalog.schema.json",
  "curses.json": "card-catalog.schema.json",
  "enemies.json": "enemy-catalog.schema.json",
  "enemies_expansion.json": "enemy-catalog.schema.json",
  "bosses.json": "enemy-catalog.schema.json",
  "encounter_templates.json": "encounter-catalog.schema.json",
  "encounter_templates_expansion.json": "encounter-catalog.schema.json",
  "boss_encounter_templates.json": "encounter-catalog.schema.json",
  "events_day.json": "event-catalog.schema.json",
  "events_night.json": "event-catalog.schema.json",
  "relics.json": "relic-catalog.schema.json"
};
const objectCatalogs = [
  "backflow_events.json", "books.json", "day_schedule.json", "encounter_template_gates.json",
  "ending_rules.json", "ending_texts.json", "fixed_day_night_events.json", "memory_choices.json",
  "run_config.json", "statuses.json"
];
for (const name of objectCatalogs) catalogSchemas[name] = "object-catalog.schema.json";

const failures = [];
for (const [catalog, schemaName] of Object.entries(catalogSchemas)) {
  const dataFile = path.join(root, "data", catalog);
  const schemaId = `https://cogame.local/schemas/${schemaName}`;
  const validate = ajv.getSchema(schemaId);
  if (!validate) throw new Error(`Schema was not registered: ${schemaId}`);
  let data;
  try {
    data = readJson(dataFile);
  } catch (error) {
    failures.push(`${catalog}: invalid JSON: ${error.message}`);
    continue;
  }
  if (!validate(data)) {
    for (const error of validate.errors ?? []) {
      failures.push(`${catalog}${error.instancePath || "/"}: ${error.message}`);
    }
  }
}

const effectSchema = ajv.getSchema("https://cogame.local/schemas/common.schema.json#/$defs/effect");
const invalidEffectAccepted = effectSchema({ op: "hp_damage", target: "target" });
if (invalidEffectAccepted) failures.push("schema self-test: hp_damage without amount was accepted");
const invalidOperationAccepted = effectSchema({ op: "unregistered_op" });
if (invalidOperationAccepted) failures.push("schema self-test: unknown effect operation was accepted");

if (failures.length > 0) {
  console.error(`Data schema validation failed (${failures.length} errors):`);
  for (const failure of failures) console.error(`- ${failure}`);
  process.exit(1);
}
console.log(`Data schema validation: ok (${Object.keys(catalogSchemas).length} catalogs, ${schemaFiles.length} schemas)`);
