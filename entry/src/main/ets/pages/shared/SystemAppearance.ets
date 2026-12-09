import { window } from '@kit.ArkUI';

let mainWindow: window.Window | null = null;
let pendingUpdate: Promise<void> = Promise.resolve();

export function pageBackgroundColor(darkMode: boolean): string {
  return darkMode ? '#111418' : '#F1F3F5';
}

export function statusBarDimming(standardLayers: number, strongLayers: number): number {
  return Math.pow(0.6, standardLayers) * Math.pow(0.4, strongLayers);
}

function linearChannel(channel: number): number {
  const value = channel / 255;
  return value <= 0.04045 ? value / 12.92 : Math.pow((value + 0.055) / 1.055, 2.4);
}

export function statusBarProperties(darkMode: boolean, splash: boolean = false,
  remainingBrightness: number = 1): window.SystemBarProperties {
  const background = splash ? '#FFFFFF' : pageBackgroundColor(darkMode);
  const red = Math.round(parseInt(background.substring(1, 3), 16) * remainingBrightness);
  const green = Math.round(parseInt(background.substring(3, 5), 16) * remainingBrightness);
  const blue = Math.round(parseInt(background.substring(5, 7), 16) * remainingBrightness);
  const luminance = 0.2126 * linearChannel(red) + 0.7152 * linearChannel(green) + 0.0722 * linearChannel(blue);
  const color = `#${red.toString(16).padStart(2, '0')}${green.toString(16).padStart(2, '0')}${blue.toString(16).padStart(2, '0')}`.toUpperCase();
  return {
    statusBarColor: color,
    statusBarContentColor: luminance >= 0.179 ? '#000000' : '#FFFFFF'
  };
}

export function setStatusBarWindow(currentWindow: window.Window | null): void {
  mainWindow = currentWindow;
}

export function updateStatusBar(darkMode: boolean, splash: boolean = false,
  remainingBrightness: number = 1): Promise<void> {
  const targetWindow = mainWindow;
  const properties = statusBarProperties(darkMode, splash, remainingBrightness);
  pendingUpdate = pendingUpdate.then(async () => {
    if (targetWindow !== null && targetWindow === mainWindow) {
      await targetWindow.setWindowSystemBarProperties(properties);
    }
  }).catch((error: Error) => {
    console.error(`Unable to update status bar: ${JSON.stringify(error)}`);
  });
  return pendingUpdate;
}
