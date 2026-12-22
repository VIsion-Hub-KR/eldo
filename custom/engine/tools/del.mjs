import { ClassicLevel } from "classic-level";
const db = new ClassicLevel(process.argv[2], { keyEncoding: "utf8", valueEncoding: "buffer" });
const id = process.argv[3]; const dels = [];
for await (const [k, v] of db.iterator()) {
  if (k.startsWith(`REG:chrome-extension://${id}/`)) { const reg = k.split("\u0000")[1]; dels.push(k, `REGID_TO_ORIGIN:${reg}`); }
}
for (const k of dels) await db.del(k);
console.log("deleted", dels.map(k => JSON.stringify(k).slice(0, 90)));
await db.close();
