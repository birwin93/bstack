type Shape = { kind: "circle"; radius: number } | { kind: "square"; side: number };

export function area(shape: Shape): number {
  switch (shape.kind) {
    case "circle":
      return Math.PI * shape.radius ** 2;
    case "square":
      return shape.side ** 2;
  }
}

function isCount(value: unknown): value is { count: number } {
  return typeof value === "object" && value !== null && "count" in value && typeof value.count === "number";
}

export function load(raw: string): number {
  const data: unknown = JSON.parse(raw);
  if (!isCount(data)) throw new Error("expected { count: number }");
  return data.count;
}

export function first(values: number[]): number | undefined {
  return values[0];
}

export const DIRECTIONS = ["north", "south"] as const;

export function describe(value: unknown): string {
  return typeof value === "string" ? value : JSON.stringify(value);
}
