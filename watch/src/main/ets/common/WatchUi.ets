import { common } from '@kit.AbilityKit';
import { display } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';

/** Sizes are written for a 160 vp wide square screen and scaled with u(), so that every watch gets the same layout. */
export class WatchUi {
  static readonly TEXT: string = '#FFFFFF';
  static readonly DIM: string = '#CFE0EE';
  static readonly GLASS: string = '#59102A43';
  static readonly BUTTON: string = '#E61F6FEB';
  static readonly RAIN: string = '#9BD3FF';
  static unit: number = 1;
  static round: boolean = false;

  static init(): void {
    const screen: display.Display = display.getDefaultDisplaySync();
    WatchUi.round = screen.screenShape === display.ScreenShape.ROUND;
    // The square inside a round screen is narrower than the screen.
    WatchUi.unit = Math.min(screen.width, screen.height) / screen.densityPixels / 160 * (WatchUi.round ? 0.8 : 1);
  }

  /** Room above and below a list, so that its first and last rows reach the wide part of a round screen. */
  static top(): number {
    return u(WatchUi.round ? 16 : 6);
  }

  static bottom(): number {
    return u(WatchUi.round ? 44 : 12);
  }
}

export function u(length: number): number {
  return length * WatchUi.unit;
}

export function logError(what: string, error: Error): void {
  hilog.error(0x0000, 'MyMeteoWatch', '%{public}s: %{public}s', what, error?.message ?? JSON.stringify(error));
}

/** Back to the watch face. */
export function leave(context: common.UIAbilityContext): void {
  context.moveAbilityToBackground().catch((error: Error) => logError('leave', error));
}

@Component
export struct PillButton {
  @Prop text: ResourceStr = '';
  @Prop color: ResourceColor = WatchUi.GLASS;
  press: () => void = () => {};

  build() {
    Text(this.text)
      .fontSize(u(13))
      .fontWeight(FontWeight.Medium)
      .fontColor(WatchUi.TEXT)
      .textAlign(TextAlign.Center)
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .width(u(136))
      .height(u(34))
      .padding({ left: u(10), right: u(10) })
      .borderRadius(u(17))
      .backgroundColor(this.color)
      .accessibilityRole(AccessibilityRoleType.BUTTON)
      .onClick(() => this.press())
  }
}

@Component
export struct Hint {
  @Prop text: ResourceStr = '';

  build() {
    Text(this.text)
      .fontSize(u(11.5))
      .fontColor(WatchUi.DIM)
      .textAlign(TextAlign.Center)
      .width('86%')
  }
}
