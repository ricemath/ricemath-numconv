import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";

/** One data row of a fixture file. */
export interface FixtureRow {
  readonly fn: string;
  readonly args: readonly string[];
  readonly error: string;
  readonly value: string;
}

const FIXTURES = fileURLToPath(new URL("../../../tests/fixtures/values.tsv", import.meta.url));

/** Rows of a tab-separated fixture text: `#` lines and the header line are skipped. */
export function parseFixtureText(text: string): FixtureRow[] {
  const rows: FixtureRow[] = [];
  let header = true;
  for (const line of text.split("\n")) {
    if (line === "" || line.startsWith("#")) {
      continue;
    }
    if (header) {
      header = false;
      continue;
    }
    const fields = line.split("\t");
    rows.push({
      fn: fields[0] ?? "",
      args: (fields[1] ?? "").split(";"),
      error: fields[2] ?? "",
      value: fields[3] ?? "",
    });
  }
  return rows;
}

/** Rows of `tests/fixtures/values.tsv`. */
export function readValues(): FixtureRow[] {
  return parseFixtureText(readFileSync(FIXTURES, "utf8"));
}

/** Bits of a double as a 64-bit number, read through a DataView. */
export function doubleBits(value: number): bigint {
  const view = new DataView(new ArrayBuffer(8));
  view.setFloat64(0, value);
  return view.getBigUint64(0);
}
