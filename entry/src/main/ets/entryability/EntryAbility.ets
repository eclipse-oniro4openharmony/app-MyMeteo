import { UIAbility } from '@kit.AbilityKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { display, window } from '@kit.ArkUI';
import { CityDAORdb, MyMeteoDB, WeatherAPI, WeatherDAORdb, ForecastDAORdb,
  WeatherLocalDataSource, WeatherRemoteDataSource, WeatherRepository, LocationProvider } from '@mymeteo/data';
import { weatherViewModel } from '../viewmodel/WeatherViewModel';

const WINDOW_WIDTH: number = 790;
const WINDOW_HEIGHT: number = 680;

export default class EntryAbility extends UIAbility {
  private mainWindow?: window.Window;
  private windowed: boolean = false;
  private updateInsets = (): void => {
    if (!this.mainWindow) { return; }
    const system = this.mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
    const indicator = this.mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
    const cutout = this.mainWindow.getWindowAvoidArea(window.AvoidAreaType.TYPE_CUTOUT);
    AppStorage.setOrCreate('myMeteoTopPx', this.windowed ? 0 : Math.max(system.topRect.height, cutout.topRect.height));
    AppStorage.setOrCreate('myMeteoBottomPx', this.windowed ? 0 :
      Math.max(system.bottomRect.height, indicator.bottomRect.height));
    AppStorage.setOrCreate('myMeteoLeftPx', this.windowed ? 0 : Math.max(system.leftRect.width, cutout.leftRect.width));
    AppStorage.setOrCreate('myMeteoRightPx', this.windowed ? 0 : Math.max(system.rightRect.width, cutout.rightRect.width));
  };

  async onWindowStageCreate(windowStage: window.WindowStage): Promise<void> {
    try {
      this.mainWindow = windowStage.getMainWindowSync();
      const deviceType: string = deviceInfo.deviceType;
      // Phones and the watch stay full screen; tablets and 2in1 desktops get a decorated floating window.
      this.windowed = deviceType === 'tablet' || deviceType === '2in1';
      if (this.windowed) {
        await this.setupWindowedWindow(this.mainWindow);
      } else {
        await this.mainWindow.setWindowLayoutFullScreen(true);
      }
      await this.mainWindow.setWindowBackgroundColor('#FFDCE8F5');
      await this.applySystemBarStyle();
      this.updateInsets();
      this.mainWindow.on('avoidAreaChange', this.updateInsets);
    } catch (error) {
      hilog.warn(0x0000, 'EntryAbility', 'Window styling failed: %{public}s', JSON.stringify(error));
    }
    try {
      const db = await MyMeteoDB.getInstance(this.context);
      const repository = new WeatherRepository(
        new WeatherRemoteDataSource(new WeatherAPI()),
        new WeatherLocalDataSource(new CityDAORdb(db), new WeatherDAORdb(db), new ForecastDAORdb(db)),
        new LocationProvider()
      );
      weatherViewModel.setRepository(repository);
    } catch (error) {
      hilog.error(0x0000, 'EntryAbility', 'Repository initialization failed: %{public}s', JSON.stringify(error));
    }
    // Load the page even when initialization fails, so it can display an error.
    windowStage.loadContent('pages/Index', (error) => {
      if (error.code) {
        hilog.error(0x0000, 'EntryAbility', 'Cannot load main page: %{public}s', JSON.stringify(error));
      }
      if (this.windowed) {
        try {
          this.mainWindow?.setWindowDecorVisible(true);
        } catch (decorError) {
          hilog.warn(0x0000, 'EntryAbility', 'Window decoration failed: %{public}s',
            JSON.stringify(decorError));
        }
      }
      this.updateInsets();
      // Loading the page restores the default bar style, so apply ours again.
      this.applySystemBarStyle().catch((styleError: Error) => {
        hilog.warn(0x0000, 'EntryAbility', 'System bar styling failed: %{public}s', JSON.stringify(styleError));
      });
    });
  }

  private async setupWindowedWindow(mainWindow: window.Window): Promise<void> {
    try {
      // recover() leaves full screen and maximized windows for floating mode.
      await mainWindow.recover();
    } catch (error) {
      hilog.info(0x0000, 'EntryAbility', 'Window already floating: %{public}s', JSON.stringify(error));
    }
    await mainWindow.setWindowLayoutFullScreen(false);
    await mainWindow.resize(WINDOW_WIDTH, WINDOW_HEIGHT);
    const screen = display.getDefaultDisplaySync();
    const x = Math.max(0, Math.floor((screen.width - WINDOW_WIDTH) / 2));
    const y = Math.max(0, Math.floor((screen.height - WINDOW_HEIGHT) / 2));
    await mainWindow.moveWindowTo(x, y);
  }

  /** Transparent bars; white status-bar text over the weather backgrounds. */
  private async applySystemBarStyle(): Promise<void> {
    await this.mainWindow?.setWindowSystemBarProperties({ statusBarColor: '#00000000',
      navigationBarColor: '#00000000', statusBarContentColor: '#FFFFFF', navigationBarContentColor: '#182F48' });
  }

  onWindowStageDestroy(): void {
    this.mainWindow?.off('avoidAreaChange', this.updateInsets);
    this.mainWindow = undefined;
  }
}
