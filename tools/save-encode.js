// Re-encode JSON into a Crime Boss .sav, using an existing .sav as the template
// for the GVAS header. Usage:
//   node tools/save-encode.js <template.sav> <input.json> <output.sav>
// Writes only <output.sav>. Never point it at the live Saved Games folder.
const fs = require("fs");
const zlib = require("zlib");

const PROP = "SaveDataCompressedBuffer";

function findBuffer(data) {
    const prop = data.indexOf(PROP);
    const byteProp = data.indexOf("ByteProperty\0", prop);
    // Layout: "ArrayProperty\0", int64 size, int32 length, "ByteProperty\0", guid flag, int32 count.
    const sizeOffset = byteProp - 4 - 8;
    const countOffset = byteProp + "ByteProperty\0".length + 1; // skip the GUID flag byte
    const count = data.readUInt32LE(countOffset);
    return { sizeOffset, countOffset, end: countOffset + 4 + count };
}

function encode(template, jsonText) {
    const { sizeOffset, countOffset, end } = findBuffer(template);
    const text = Buffer.from(jsonText + "\0", "utf8");
    const inner = Buffer.alloc(4 + text.length);
    inner.writeInt32LE(text.length, 0);
    text.copy(inner, 4);
    const packed = zlib.deflateSync(inner);
    const payload = Buffer.alloc(4 + packed.length);
    payload.writeUInt32LE(inner.length, 0);
    packed.copy(payload, 4);

    const head = Buffer.from(template.subarray(0, countOffset + 4));
    head.writeUInt32LE(payload.length, countOffset);
    head.writeBigInt64LE(BigInt(payload.length + 4), sizeOffset);
    return Buffer.concat([head, payload, template.subarray(end)]);
}

if (require.main === module) {
    const [templatePath, jsonPath, outPath] = process.argv.slice(2);
    const template = fs.readFileSync(templatePath);
    // Keep the text as is: re-stringifying would change float formatting.
    const json = fs.readFileSync(jsonPath, "utf8").trim();
    JSON.parse(json);
    fs.writeFileSync(outPath, encode(template, json));
}

module.exports = { encode, findBuffer };
