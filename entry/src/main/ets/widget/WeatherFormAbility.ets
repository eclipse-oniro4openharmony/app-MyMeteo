import { Want } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { FormExtensionAbility, formBindingData, formInfo, formProvider } from '@kit.FormKit';
import { i18n } from '@kit.LocalizationKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { City, CityWeatherData, CityDAORdb, Current, CurrentWeather, Forecast, ForecastDAORdb,
  LocationProvider, MyMeteoDB, WeatherAPI, WeatherDAORdb, WeatherData, WeatherLocalDataSource,
  WeatherRemoteDataSource, WeatherRepository } from '@mymeteo/data';

const DAY_SECONDS: number = 24 * 60 * 60;
const WEEKDAYS: string[] = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const PREFS_NAME: string = 'widget';
const KEY_DARK_BACKGROUND: string = 'darkBackground_';
const KEY_FORM_CITY: string = 'city_';
const KEY_FORM_DIMENSION: string = 'dimension_';
const TOGGLE_DARK_ACTION: string = 'toggleDark';
const NEXT_CITY_ACTION: string = 'nextCity';
const LAYOUT_WIDE: string = 'wide';
const LAYOUT_SQUARE: string = 'square';
const LAYOUT_COMPACT: string = 'compact';

interface CardDay {
  label: string;
  code: number;
  max: number;
  min: number;
}

interface WeatherCardData {
  cityName: string;
  tempText: string;
  weatherCode: number;
  isDay: boolean;
  feelsText: string;
  rangeText: string;
  humidityText: string;
  windText: string;
  dayCount: number;
  day1Label: string;
  day1Code: number;
  day1High: string;
  day1Low: string;
  day2Label: string;
  day2Code: number;
  day2High: string;
  day2Low: string;
  day3Label: string;
  day3Code: number;
  day3High: string;
  day3Low: string;
  layout: string;
  darkBackground: boolean;
}

function emptyData(layout: string, darkBackground: boolean): WeatherCardData {
  return {
    cityName: '',
    tempText: '',
    weatherCode: 3,
    isDay: true,
    feelsText: '',
    rangeText: '',
    humidityText: '',
    windText: '',
    dayCount: 0,
    day1Label: '',
    day1Code: 3,
    day1High: '',
    day1Low: '',
    day2Label: '',
    day2Code: 3,
    day2High: '',
    day2Low: '',
    day3Label: '',
    day3Code: 3,
    day3High: '',
    day3Low: '',
    layout: layout,
    darkBackground: darkBackground
  };
}

function normalizeDimension(dimension: number | undefined): number {
  if (dimension === formInfo.FormDimension.Dimension_1_2 ||
    dimension === formInfo.FormDimension.Dimension_2_2 ||
    dimension === formInfo.FormDimension.Dimension_2_4) {
    return dimension;
  }
  return formInfo.FormDimension.Dimension_2_4;
}

function layoutForDimension(dimension: number): string {
  if (dimension === formInfo.FormDimension.Dimension_1_2) {
    return LAYOUT_COMPACT;
  }
  if (dimension === formInfo.FormDimension.Dimension_2_2) {
    return LAYOUT_SQUARE;
  }
  return LAYOUT_WIDE;
}

export default class WeatherFormAbility extends FormExtensionAbility {
  private repository?: WeatherRepository;
  private prefs?: preferences.Preferences;
  private dimensions: Map<string, number> = new Map<string, number>();

  private getPreferences(): preferences.Preferences {
    if (!this.prefs) {
      this.prefs = preferences.getPreferencesSync(this.context, { name: PREFS_NAME });
    }
    return this.prefs;
  }

  private isDarkBackground(formId: string): boolean {
    try {
      return this.getPreferences().getSync(KEY_DARK_BACKGROUND + formId, false) as boolean;
    } catch (error) {
      hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot read dark background: %{public}s',
        JSON.stringify(error));
      return false;
    }
  }

  private setDarkBackground(formId: string, dark: boolean): void {
    try {
      const prefs: preferences.Preferences = this.getPreferences();
      prefs.putSync(KEY_DARK_BACKGROUND + formId, dark);
      prefs.flush().catch((error: Error) => {
        hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot save dark background: %{public}s', error.message);
      });
    } catch (error) {
      hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot save dark background: %{public}s',
        JSON.stringify(error));
    }
  }

  private forgetForm(formId: string): void {
    this.dimensions.delete(formId);
    try {
      const prefs: preferences.Preferences = this.getPreferences();
      prefs.deleteSync(KEY_FORM_DIMENSION + formId);
      prefs.deleteSync(KEY_DARK_BACKGROUND + formId);
      prefs.deleteSync(KEY_FORM_CITY + formId);
      prefs.flush().catch((error: Error) => {
        hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot remove form state: %{public}s', error.message);
      });
    } catch (error) {
      hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot remove form state: %{public}s',
        JSON.stringify(error));
    }
  }

  private selectedCityOf(formId: string): number | undefined {
    try {
      const cityId: number = this.getPreferences().getSync(KEY_FORM_CITY + formId, -1) as number;
      return cityId >= 0 ? cityId : undefined;
    } catch (error) {
      return undefined;
    }
  }

  private setSelectedCity(formId: string, cityId: number): void {
    try {
      const prefs: preferences.Preferences = this.getPreferences();
      prefs.putSync(KEY_FORM_CITY + formId, cityId);
      prefs.flush().catch((error: Error) => {
        hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot save widget city: %{public}s', error.message);
      });
    } catch (error) {
      hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot save widget city: %{public}s',
        JSON.stringify(error));
    }
  }

  private rememberDimension(formId: string, dimension: number): void {
    const normalized: number = normalizeDimension(dimension);
    this.dimensions.set(formId, normalized);
    try {
      const prefs: preferences.Preferences = this.getPreferences();
      prefs.putSync(KEY_FORM_DIMENSION + formId, normalized);
      prefs.flush().catch((error: Error) => {
        hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot save dimension: %{public}s', error.message);
      });
    } catch (error) {
      hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot save dimension: %{public}s', JSON.stringify(error));
    }
  }

  private dimensionOf(formId: string): number {
    const cached: number | undefined = this.dimensions.get(formId);
    if (cached !== undefined) {
      return cached;
    }
    let dimension: number = formInfo.FormDimension.Dimension_2_4;
    try {
      dimension = normalizeDimension(
        this.getPreferences().getSync(KEY_FORM_DIMENSION + formId, dimension) as number);
    } catch (error) {
      dimension = formInfo.FormDimension.Dimension_2_4;
    }
    this.dimensions.set(formId, dimension);
    return dimension;
  }

  private messageAction(message: string): string {
    if (message === TOGGLE_DARK_ACTION || message === NEXT_CITY_ACTION) {
      return message;
    }
    try {
      const parsed: Record<string, Object> = JSON.parse(message) as Record<string, Object>;
      const top: Object | undefined = parsed['message'];
      if (top === TOGGLE_DARK_ACTION || top === NEXT_CITY_ACTION) {
        return top as string;
      }
      const params: Object | undefined = parsed['params'];
      if (params !== undefined && params !== null) {
        const nested: Record<string, Object> = params as Record<string, Object>;
        const nestedMessage: Object | undefined = nested['message'];
        if (nestedMessage === TOGGLE_DARK_ACTION || nestedMessage === NEXT_CITY_ACTION) {
          return nestedMessage as string;
        }
        const nestedAction: Object | undefined = nested['action'];
        if (nestedAction === TOGGLE_DARK_ACTION || nestedAction === NEXT_CITY_ACTION) {
          return nestedAction as string;
        }
      }
    } catch (error) {
      return '';
    }
    return '';
  }

  private async getRepository(): Promise<WeatherRepository> {
    if (!this.repository) {
      const db = await MyMeteoDB.getInstance(this.context);
      this.repository = new WeatherRepository(
        new WeatherRemoteDataSource(new WeatherAPI()),
        new WeatherLocalDataSource(new CityDAORdb(db), new WeatherDAORdb(db), new ForecastDAORdb(db)),
        new LocationProvider()
      );
    }
    return this.repository;
  }

  onAddForm(want: Want): formBindingData.FormBindingData {
    const formId: string | undefined = want.parameters?.[formInfo.FormParam.IDENTITY_KEY] as string | undefined;
    const rawDimension: number | undefined =
      want.parameters?.[formInfo.FormParam.DIMENSION_KEY] as number | undefined;
    const dimension: number = normalizeDimension(rawDimension);
    const dark: boolean = formId !== undefined ? this.isDarkBackground(formId) : false;
    if (formId !== undefined) {
      this.rememberDimension(formId, dimension);
      this.refresh(formId);
    }
    return formBindingData.createFormBindingData(emptyData(layoutForDimension(dimension), dark));
  }

  onUpdateForm(formId: string): void {
    this.refresh(formId);
  }

  onSizeChanged(formId: string, newDimension: formInfo.FormDimension, newRect: formInfo.Rect): void {
    hilog.info(0x0000, 'WeatherFormAbility', 'Form %{public}s resized to %{public}d: %{public}s',
      formId, newDimension, JSON.stringify(newRect));
    this.rememberDimension(formId, newDimension);
    this.pushCurrent(formId);
  }

  onFormEvent(formId: string, message: string): void {
    hilog.info(0x0000, 'WeatherFormAbility', 'Form %{public}s event: %{public}s', formId, message);
    const action: string = this.messageAction(message);
    if (action === TOGGLE_DARK_ACTION) {
      this.setDarkBackground(formId, !this.isDarkBackground(formId));
      this.pushCurrent(formId);
      return;
    }
    if (action === NEXT_CITY_ACTION) {
      this.cycleCity(formId);
      return;
    }
    this.refresh(formId);
  }

  onRemoveForm(formId: string): void {
    this.forgetForm(formId);
  }

  private async resolveTarget(repository: WeatherRepository, formId: string): Promise<CityWeatherData | null> {
    const selectedId: number | undefined = this.selectedCityOf(formId);
    if (selectedId !== undefined) {
      try {
        const cities: City[] = await repository.getSavedCities();
        const city: City | undefined = cities.find((item: City) => item.place_id === selectedId);
        if (city !== undefined) {
          const weather: WeatherData = await repository.getSavedWeatherData(selectedId);
          const target: CityWeatherData = { city: city, weather: weather };
          return target;
        }
      } catch (error) {
        hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot read widget city: %{public}s', JSON.stringify(error));
      }
    }
    return repository.getLastSavedWeatherData();
  }

  private async cycleCity(formId: string): Promise<void> {
    try {
      const repository: WeatherRepository = await this.getRepository();
      const cities: City[] = await repository.getSavedCities();
      if (cities.length === 0) {
        await this.pushCurrent(formId);
        return;
      }
      const current: CityWeatherData | null = await this.resolveTarget(repository, formId);
      const currentId: number | undefined = current?.city.place_id;
      let index: number = -1;
      for (let i = 0; i < cities.length; i++) {
        if (cities[i].place_id === currentId) {
          index = i;
          break;
        }
      }
      const next: City = cities[(index + 1) % cities.length];
      if (next.place_id !== undefined) {
        this.setSelectedCity(formId, next.place_id);
      }
      await this.refresh(formId);
    } catch (error) {
      hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot change widget city: %{public}s', JSON.stringify(error));
    }
  }

  private async pushCurrent(formId: string): Promise<void> {
    const layout: string = layoutForDimension(this.dimensionOf(formId));
    const dark: boolean = this.isDarkBackground(formId);
    try {
      const repository: WeatherRepository = await this.getRepository();
      const latest: CityWeatherData | null = await this.resolveTarget(repository, formId);
      if (latest === null) {
        await this.update(formId, emptyData(layout, dark));
        return;
      }
      await this.update(formId, this.buildData(latest.city, latest.weather, layout, dark));
    } catch (error) {
      hilog.warn(0x0000, 'WeatherFormAbility', 'Cannot resize widget: %{public}s', JSON.stringify(error));
    }
  }

  private async refresh(formId: string): Promise<void> {
    const layout: string = layoutForDimension(this.dimensionOf(formId));
    const dark: boolean = this.isDarkBackground(formId);
    try {
      const repository: WeatherRepository = await this.getRepository();
      const latest: CityWeatherData | null = await this.resolveTarget(repository, formId);
      if (latest === null) {
        await this.update(formId, emptyData(layout, dark));
        return;
      }
      // Show the stored weather at once, then update it when the repository has fresh data.
      await this.update(formId, this.buildData(latest.city, latest.weather, layout, dark));
      try {
        const weather: WeatherData = await repository.getWeatherData(latest.city);
        if (weather.currentWeather?.current) {
          await this.update(formId, this.buildData(latest.city, weather,
            layoutForDimension(this.dimensionOf(formId)), this.isDarkBackground(formId)));
        }
      } catch (error) {
        // The stored forecast remains on the card when the network is unavailable.
        hilog.warn(0x0000, 'WeatherFormAbility', 'Weather refresh failed: %{public}s', JSON.stringify(error));
      }
    } catch (error) {
      hilog.error(0x0000, 'WeatherFormAbility', 'Cannot update widget: %{public}s', JSON.stringify(error));
      try {
        await this.update(formId, emptyData(layoutForDimension(this.dimensionOf(formId)),
          this.isDarkBackground(formId)));
      } catch (updateError) {
        hilog.error(0x0000, 'WeatherFormAbility', 'Cannot reset widget: %{public}s',
          JSON.stringify(updateError));
      }
    }
  }

  private async update(formId: string, data: WeatherCardData): Promise<void> {
    await formProvider.updateForm(formId, formBindingData.createFormBindingData(data));
  }

  private degrees(value: number | undefined): string {
    return value === undefined ? '–' : `${Math.round(value)}°`;
  }

  private weekdayLabel(noonSeconds: number): string {
    try {
      const locale: string = i18n.System.getSystemLocale();
      return new Intl.DateTimeFormat(locale, { weekday: 'short', timeZone: 'UTC' })
        .format(new Date(noonSeconds * 1000));
    } catch (error) {
      return WEEKDAYS[new Date(noonSeconds * 1000).getUTCDay()];
    }
  }

  private days(forecast: Forecast | null): CardDay[] {
    const daily = forecast?.daily;
    const times: number[] = daily?.time ?? [];
    if (!forecast || !daily || times.length === 0) {
      return [];
    }
    const offset: number = forecast.utc_offset_seconds ?? -new Date().getTimezoneOffset() * 60;
    const today: number = Math.floor((Date.now() / 1000 + offset) / DAY_SECONDS);
    const result: CardDay[] = [];
    for (let i = 0; i < times.length && result.length < 3; i++) {
      const noon: number = times[i] + offset + DAY_SECONDS / 2;
      const ahead: number = Math.floor(noon / DAY_SECONDS) - today;
      const max: number | undefined = daily.temperature_2m_max?.[i];
      const min: number | undefined = daily.temperature_2m_min?.[i];
      if (ahead < 0 || max === undefined || max === null || min === undefined || min === null) {
        continue;
      }
      result.push({
        label: ahead === 0 ? '' : this.weekdayLabel(noon),
        code: daily.weather_code?.[i] ?? 3,
        max: Math.round(max),
        min: Math.round(min)
      });
    }
    return result;
  }

  private buildData(city: City, weather: WeatherData, layout: string, darkBackground: boolean): WeatherCardData {
    const data: WeatherCardData = emptyData(layout, darkBackground);
    const current: Current = weather.currentWeather?.current ?? {};
    const currentWeather: CurrentWeather | null = weather.currentWeather;
    const days: CardDay[] = this.days(weather.forecast);
    data.cityName = city.name ?? '';
    data.tempText = this.degrees(current.temperature_2m);
    data.weatherCode = current.weather_code ?? 3;
    data.isDay = current.is_day === 1;
    data.feelsText = this.degrees(current.apparent_temperature);
    if (days.length > 0) {
      data.rangeText = `${days[0].max}° / ${days[0].min}°`;
    }
    if (current.relative_humidity_2m !== undefined) {
      data.humidityText = `${Math.round(current.relative_humidity_2m)}%`;
    }
    if (current.wind_speed_10m !== undefined) {
      const unit: string = currentWeather?.current_units?.wind_speed_10m ?? 'km/h';
      data.windText = `${Math.round(current.wind_speed_10m)} ${unit}`;
    }
    data.dayCount = days.length;
    if (days.length > 0) {
      data.day1Label = days[0].label;
      data.day1Code = days[0].code;
      data.day1High = `${days[0].max}°`;
      data.day1Low = `${days[0].min}°`;
    }
    if (days.length > 1) {
      data.day2Label = days[1].label;
      data.day2Code = days[1].code;
      data.day2High = `${days[1].max}°`;
      data.day2Low = `${days[1].min}°`;
    }
    if (days.length > 2) {
      data.day3Label = days[2].label;
      data.day3Code = days[2].code;
      data.day3High = `${days[2].max}°`;
      data.day3Low = `${days[2].min}°`;
    }
    return data;
  }
}
