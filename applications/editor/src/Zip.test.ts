import { describe, expect, it } from '@effect/vitest';

import * as Zip from '#src/Zip';

describe('Zip', () => {
  it('gives the CRC-32 of the check value of the format', () => {
    expect(Zip.crc32(new TextEncoder().encode('123456789'))).toBe(0xcbf43926);
  });

  it('archives files as a ZIP file that names every file once in its central directory, the place of its header, and its size', () => {
    const entries = [
      { path: 'Package/README.md', text: '# Package\n' },
      { path: 'Package/src/Coalgebra.ts', text: 'export const é = 1;\n' },
    ];
    const bytes = Zip.zipOf(entries);
    const view = new DataView(bytes.buffer);
    const decoder = new TextDecoder();
    // The end of the central directory closes the file, with the count of the files, the size of the directory and where it starts.
    const end = bytes.length - 22;
    expect(view.getUint32(end, true)).toBe(0x06054b50);
    expect(view.getUint16(end + 10, true)).toBe(2);
    const size = view.getUint32(end + 12, true);
    const start = view.getUint32(end + 16, true);
    expect(start + size).toBe(end);
    // Every record of the directory points at the local header of its file, whose name and bytes follow it.
    let at = start;
    const read = entries.map(() => {
      expect(view.getUint32(at, true)).toBe(0x02014b50);
      const nameLength = view.getUint16(at + 28, true);
      const dataLength = view.getUint32(at + 24, true);
      const crc = view.getUint32(at + 16, true);
      const offset = view.getUint32(at + 42, true);
      const name = decoder.decode(bytes.subarray(at + 46, at + 46 + nameLength));
      at += 46 + nameLength;
      expect(view.getUint32(offset, true)).toBe(0x04034b50);
      const localName = view.getUint16(offset + 26, true);
      const data = bytes.subarray(offset + 30 + localName, offset + 30 + localName + dataLength);
      expect(Zip.crc32(data)).toBe(crc);
      return { path: name, text: decoder.decode(data) };
    });
    expect(read).toStrictEqual(entries);
  });
});
