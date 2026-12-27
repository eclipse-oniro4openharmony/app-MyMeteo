import { common, Permissions } from '@kit.AbilityKit';
import { PermissionManager, backgroundForWeather, WeatherBackground } from '@mymeteo/common';
import { AppError, City, CityWeatherData, CurrentWeather, WeatherData } from '@mymeteo/data';
import { Place, PlaceStore } from '../common/PlaceStore';
import { Hint, PillButton, WatchUi, leave, u } from '../common/WatchUi';
import { PlaceChooser } from '../view/PlaceChooser';
import { WeatherView } from '../view/WeatherView';
import { weatherViewModel } from '../viewmodel/WeatherViewModel';

@Entry
@Component
struct Index {
  @State @Watch('onWeatherChange') currentWeather: CurrentWeather | null = null;
  @State city: City | null = null;
  @State weather: WeatherData | null = null;
  @State loading: boolean = true;
  @State choosing: boolean = false;
  @State error: string = '';
  @State currentBackground: WeatherBackground = WeatherBackground.NONE;
  @State previousBackground: WeatherBackground = WeatherBackground.NONE;
  @State backgroundOpacity: number = 0;
  private backgroundPending: boolean = false;
  private backgroundGeneration: number = 0;
  private place: Place | null = null;
  /** Counts the refreshes, so that a late answer cannot replace a newer one. */
  private turn: number = 0;

  aboutToAppear(): void {
    this.place = PlaceStore.read();
    this.choosing = this.place === null;
  }

  /** Also when the app comes back; the repository keeps a forecast for 15 minutes. */
  onPageShow(): void {
    this.refresh();
  }

  aboutToDisappear(): void {
    this.backgroundGeneration++;
  }

  onWeatherChange(): void {
    const next = backgroundForWeather(this.currentWeather?.current?.weather_code);
    if (next === this.currentBackground) { return; }
    this.backgroundGeneration++;
    this.previousBackground = this.currentBackground;
    this.currentBackground = next;
    this.backgroundOpacity = 0;
    this.backgroundPending = true;
    if (next === WeatherBackground.NONE) { this.fadeInBackground(); }
  }

  fadeInBackground(): void {
    if (!this.backgroundPending) { return; }
    this.backgroundPending = false;
    const generation = this.backgroundGeneration;
    this.getUIContext().animateTo({ duration: 2400, curve: Curve.EaseInOut, onFinish: () => {
      if (generation === this.backgroundGeneration) {
        this.previousBackground = WeatherBackground.NONE;
      }
    } }, () => { this.backgroundOpacity = 1; });
  }

  weatherBackgroundResource(background: WeatherBackground): Resource {
    switch (background) {
      case WeatherBackground.CLEAR: return $r('app.media.weather_bg_clear');
      case WeatherBackground.RAIN: return $r('app.media.weather_bg_rain');
      case WeatherBackground.SNOW: return $r('app.media.weather_bg_snow');
      default: return $r('app.media.weather_bg_cloudy');
    }
  }

  build() {
    Stack() {
      Column() {}.width('100%').height('100%')
        .linearGradient({ direction: GradientDirection.RightBottom,
          colors: [['#ffcad8ea', 0.0], ['#ff2f6ba7', 1.0]] })

      if (this.previousBackground !== WeatherBackground.NONE) {
        Image(this.weatherBackgroundResource(this.previousBackground)).width('100%').height('100%')
          .objectFit(ImageFit.Cover).opacity(1 - (this.currentBackground === WeatherBackground.NONE ? this.backgroundOpacity : 0))
          .hitTestBehavior(HitTestMode.None)
      }
      if (this.currentBackground !== WeatherBackground.NONE) {
        Image(this.weatherBackgroundResource(this.currentBackground)).id('weather-background').width('100%').height('100%')
          .objectFit(ImageFit.Cover).opacity(this.backgroundOpacity)
          .onComplete((event) => { if (event?.loadingStatus === 1) { this.fadeInBackground(); } })
          .hitTestBehavior(HitTestMode.None)
      }
      // Soft blue glass keeps small white labels legible over the pastel sky.
      Column() {}.width('100%').height('100%').backgroundColor(this.choosing ? '#99102A43' : '#66102A43')
        .hitTestBehavior(HitTestMode.None)
    if (this.choosing) {
      PlaceChooser({
        onHere: () => this.choose({ here: true }),
        onCity: (city: City) => this.choose({ here: false, city: city })
      })
    } else if (this.weather && this.city) {
      WeatherView({
        city: this.city, weather: this.weather, problem: this.error, busy: this.loading,
        onRefresh: () => { this.refresh(); },
        onChangeCity: () => { this.choosing = true; }
      })
    } else if (this.error !== '') {
      Column({ space: u(8) }) {
        Hint({ text: this.error })
        PillButton({ text: $r('app.string.retry'), color: WatchUi.BUTTON, press: () => { this.refresh(); } })
        PillButton({ text: $r('app.string.choose_city'), press: () => { this.choosing = true; } })
      }
    } else {
      Column({ space: u(6) }) {
        LoadingProgress().width(u(36)).height(u(36)).color(WatchUi.TEXT)
        Hint({ text: $r('app.string.loading') })
      }
    }
    }.width('100%').height('100%')
    .gesture(SwipeGesture({ direction: SwipeDirection.Horizontal }).onAction((event: GestureEvent) => {
      // An angle of 0 is a finger that moves to the right.
      if (Math.abs(event.angle) < 45 && !this.goBack()) {
        leave(this.getUIContext().getHostContext() as common.UIAbilityContext);
      }
    }))
  }

  onBackPress(): boolean {
    return this.goBack();
  }

  private goBack(): boolean {
    if (this.choosing && this.place) {
      this.choosing = false;
      return true;
    }
    return false;
  }

  private choose(place: Place): void {
    this.place = place;
    PlaceStore.write(place);
    this.choosing = false;
    this.weather = null;
    this.city = null;
    this.refresh();
  }

  /** Shows the stored weather at once and replaces it when the new forecast arrives. */
  private async refresh(): Promise<void> {
    const place: Place | null = this.place;
    if (!place) {
      return;
    }
    const turn: number = ++this.turn;
    this.loading = true;
    try {
      if (!this.weather) {
        await this.showStored(place, turn);
      }
      const city: City = place.here || !place.city ? await this.locate() : place.city;
      const weather: WeatherData = await weatherViewModel.getWeatherData(city);
      if (!weather.currentWeather?.current) {
        throw new AppError(1003, 'Weather data is unavailable. Try again.');
      }
      if (turn === this.turn) {
        this.show(city, weather);
        this.error = '';
      }
    } catch (error) {
      if (turn === this.turn) {
        this.error = (error as Error).message || 'Unable to load weather. Try again.';
      }
    }
    if (turn === this.turn) {
      this.loading = false;
    }
  }

  private async showStored(place: Place, turn: number): Promise<void> {
    let city: City | undefined = place.city;
    let weather: WeatherData | null = null;
    if (place.here || !city) {
      const last: CityWeatherData | null = await weatherViewModel.getLastSaved();
      city = last?.city;
      weather = last?.weather ?? null;
    } else {
      weather = await weatherViewModel.getSavedWeatherData(city);
    }
    if (turn === this.turn && city && weather?.currentWeather?.current) {
      this.show(city, weather);
    }
  }

  private show(city: City, weather: WeatherData): void {
    this.city = city;
    this.weather = weather;
    this.currentWeather = weather.currentWeather;
  }

  private async locate(): Promise<City> {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const permissions: Permissions[] = ['ohos.permission.APPROXIMATELY_LOCATION', 'ohos.permission.LOCATION'];
    if (!await new PermissionManager().requestPermissions(context, permissions)) {
      throw new AppError(1200, 'Allow location access, or choose a city.');
    }
    return weatherViewModel.getLocation();
  }
}
