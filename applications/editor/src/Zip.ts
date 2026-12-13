// The archive of files that the browser keeps where the person keeps downloads, as the package of a library is a folder of files that a download of one file must hold: a ZIP file of the format of the APPNOTE of PKWARE, every file stored as it is, so that no compression is needed of the browser, every name in UTF-8, as the flag of the format says.

/** A file to archive: its path in the archive, its folders apart by `/`, and its text. */
export interface Entry {
  /** The path of the file in the archive, such as `Simulation/src/Coalgebra.ts`. */
  readonly path: string;
  /** The text of the file, which the archive holds in UTF-8. */
  readonly text: string;
}

/** The table of the CRC-32 of every byte, by the polynomial of the format, reflected, `0xEDB88320`. */
const crcTable = Uint32Array.from({ length: 256 }, (_, byte) => {
  let crc = byte;
  for (let bit = 0; bit < 8; bit += 1) crc = crc & 1 ? (crc >>> 1) ^ 0xedb88320 : crc >>> 1;
  return crc >>> 0;
});

/**
 * Gives the CRC-32 of bytes, as the format checks every file by.
 *
 * @param bytes The bytes.
 */
export const crc32 = (bytes: Uint8Array): number => {
  let crc = 0xffffffff;
  for (const byte of bytes) crc = (crcTable[(crc ^ byte) & 0xff] ?? 0) ^ (crc >>> 8);
  return (crc ^ 0xffffffff) >>> 0;
};

/** The day the format writes for every file, the first it can write, 1980-01-01, so that the archive of the same files is the same bytes on every day: the years since 1980, the month and the day in bits. */
const day = (0 << 9) | (1 << 5) | 1;

/** The flag of the format that says the names of the files are in UTF-8. */
const utf8 = 0x0800;

/**
 * Gives the bytes of the ZIP file that holds files, in their order: a local header and the bytes of every file, then the central directory, which names every file with the place of its header, then the end of the central directory.
 *
 * @param entries The files to archive.
 */
export const zipOf = (entries: ReadonlyArray<Entry>): Uint8Array<ArrayBuffer> => {
  const encoder = new TextEncoder();
  const files = entries.map((entry) => {
    const name = encoder.encode(entry.path);
    const data = encoder.encode(entry.text);
    return { name, data, crc: crc32(data) };
  });
  const localSize = files.reduce((sum, file) => sum + 30 + file.name.length + file.data.length, 0);
  const centralSize = files.reduce((sum, file) => sum + 46 + file.name.length, 0);
  const bytes = new Uint8Array(localSize + centralSize + 22);
  const view = new DataView(bytes.buffer);
  let at = 0;
  // A number of two or four bytes, the least significant first, as the format writes every number.
  const short = (value: number) => {
    view.setUint16(at, value, true);
    at += 2;
  };
  const long = (value: number) => {
    view.setUint32(at, value, true);
    at += 4;
  };
  const raw = (value: Uint8Array) => {
    bytes.set(value, at);
    at += value.length;
  };
  const offsets = files.map((file) => {
    const offset = at;
    long(0x04034b50);
    short(20);
    short(utf8);
    short(0);
    short(0);
    short(day);
    long(file.crc);
    long(file.data.length);
    long(file.data.length);
    short(file.name.length);
    short(0);
    raw(file.name);
    raw(file.data);
    return offset;
  });
  const central = at;
  files.forEach((file, index) => {
    long(0x02014b50);
    short(20);
    short(20);
    short(utf8);
    short(0);
    short(0);
    short(day);
    long(file.crc);
    long(file.data.length);
    long(file.data.length);
    short(file.name.length);
    short(0);
    short(0);
    short(0);
    short(0);
    long(0);
    long(offsets[index] ?? 0);
    raw(file.name);
  });
  const end = at;
  long(0x06054b50);
  short(0);
  short(0);
  short(files.length);
  short(files.length);
  long(end - central);
  long(central);
  short(0);
  return bytes;
};
