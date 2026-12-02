

@Builder
export function uiIcon(name: string, size: number, color: () => string) {
  Image($rawfile(name))
    .width(size)
    .height(size)
    .fillColor(color())
    .supportSvg2(true);
}
