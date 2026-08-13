import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import Ajv2020 from "ajv/dist/2020.js";
import addFormats from "ajv-formats";
import { catalogSchemas } from "./data_contract_manifest.mjs";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const schemaDir = path.join(root, "schemas");
const readJson = (file) => JSON.parse(fs.readFileSync(file, "utf8"));
const schemaFiles = fs.readdirSync(schemaDir).filter((name) => name.endsWith(".schema.json")).sort();
const ajv = new Ajv2020({ allErrors: true, strict: true, strictRequired: false });
addFormats(ajv);
for (const name of schemaFiles) ajv.addSchema(readJson(path.join(schemaDir, name)));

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
