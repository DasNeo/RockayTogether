// Decode a Crime Boss .sav (GVAS + zlib + JSON) to pretty JSON on stdout.
// Read-only. Usage: node tools/save-decode.js <copy-of-save.sav>
// Run it on a copy, never on the live Saved Games folder.
const fs = require("fs");
const zlib = require("zlib");

const data = fs.readFileSync(process.argv[2]);
if (data.subarray(0, 4).toString("latin1") !== "GVAS") {
    throw new Error("not a GVAS file");
}
const prop = data.indexOf("SaveDataCompressedBuffer");
const start = data.indexOf(Buffer.from("789c", "hex"), prop);
const raw = zlib.inflateSync(data.subarray(start));
const json = raw.subarray(4).toString("utf8").replace(/\0+$/, "");
process.stdout.write(JSON.stringify(JSON.parse(json), null, 2) + "\n");
