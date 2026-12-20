type Shape = { kind: "circle"; radius: number } | { kind: "square"; side: number };

export function area(shape: Shape): number {
  switch (shape.kind) {
    case "circle":
      return Math.PI * shape.radius ** 2;
    default:
      return 0;
  }
}

export function load(raw: string): number {
  const data = JSON.parse(raw);
  return data.count;
}

export function first(values: number[]): number {
  return values[0]!;
}

export function widen(value: unknown): string {
  return value as string;
}

export function loose(value: any): void {
  void value;
}

export function unused(): void {
  const leftover = 1;
}
