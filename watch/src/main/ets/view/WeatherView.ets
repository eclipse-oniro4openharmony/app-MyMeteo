import { i18n } from '@kit.LocalizationKit';
import { City, Current, WeatherData } from '@mymeteo/data';
import { DayItem, HourItem, SunEvent, clockAt, comingDays, nextHours, nextSun } from '../common/Outlook';
import { Hint, PillButton, WatchUi, u } from '../common/WatchUi';
import { weatherText } from '../common/WeatherText';
import { WeatherIcon } from './ui/WeatherIcon';

/** A forecast older than this is marked with the time it was made. */
const OLD_MS: number = 30 * 60 * 1000;

/** A component and not a builder: a builder would keep showing the values it was first called with. */
@Component
struct Fact {
  @Prop icon: Resource;
  @Prop text: string = '';

  build() {
    Column({ space: u(2) }) {
      SymbolGlyph(this.icon).fontSize(u(15)).fontColor([WatchUi.DIM])
      Text(this.text).fontSize(u(11)).fontColor(WatchUi.TEXT).maxLines(1)
    }
  }
}

@Component
export struct WeatherView {
  @Prop city: City;
  @Prop weather: WeatherData;
  /** Why the weather could not be refreshed; empty when it is up to date. */
  @Prop problem: string = '';
  @Prop busy: boolean = false;
  onRefresh: () => void = () => {};
  onChangeCity: () => void = () => {};

  private now(): Current {
    return this.weather.currentWeather?.current ?? {};
  }

  private hours(): HourItem[] {
    return this.weather.forecast ? nextHours(this.weather.forecast, Date.now(), 24) : [];
  }

  private days(): DayItem[] {
    return this.weather.forecast ? comingDays(this.weather.forecast, Date.now(), i18n.System.getSystemLocale()) : [];
  }

  private sun(): SunEvent | null {
    return this.weather.forecast ? nextSun(this.weather.forecast, Date.now()) : null;
  }

  private degrees(value: number | undefined): string {
    return value === undefined ? '–' : `${Math.round(value)}°`;
  }

  private range(): string {
    const today: DayItem | undefined = this.days().find((d: DayItem) => d.daysAhead === 0);
    return today === undefined ? '' : `${today.max}° / ${today.min}°`;
  }

  private madeAt(): string {
    const at: number = this.weather.lastUpdated?.getTime() ?? 0;
    return at === 0 || Date.now() - at < OLD_MS ? '' :
      clockAt(at / 1000, -new Date().getTimezoneOffset() * 60);
  }

  build() {
    List({ space: u(7) }) {
      ListItem() {
        Text(this.city.name)
          .fontSize(u(16)).fontWeight(FontWeight.Bold).fontColor(WatchUi.TEXT)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
          .width(WatchUi.round ? '56%' : '80%')
      }
      ListItem() {
        Row({ space: u(8) }) {
          WeatherIcon({ weatherCode: this.now().weather_code, isDay: this.now().is_day === 1 })
            .width(u(58)).height(u(50))
          Text(this.degrees(this.now().temperature_2m)).fontSize(u(40)).fontColor(WatchUi.TEXT)
        }
      }
      ListItem() {
        Column({ space: u(2) }) {
          Text(weatherText(this.now().weather_code)).fontSize(u(14)).fontWeight(FontWeight.Medium)
            .fontColor(WatchUi.TEXT)
          Row({ space: u(12) }) {
            if (this.now().apparent_temperature !== undefined) {
              Text($r('app.string.feels_like', this.degrees(this.now().apparent_temperature)))
                .fontSize(u(11.5)).fontColor(WatchUi.DIM)
            }
            Text(this.range()).fontSize(u(11.5)).fontColor(WatchUi.DIM)
          }
        }
      }
      if (this.problem !== '' || this.madeAt() !== '') {
        ListItem() {
          Column({ space: u(5) }) {
            if (this.madeAt() !== '') {
              Hint({ text: $r('app.string.from_time', this.madeAt()) })
            }
            if (this.problem !== '') {
              Hint({ text: this.problem })
              PillButton({ text: this.busy ? $r('app.string.loading') : $r('app.string.retry'),
                press: () => this.onRefresh() })
            }
          }
        }
      }
      if (this.hours().length > 0) {
        ListItem() {
          List({ space: u(11) }) {
            ForEach(this.hours(), (h: HourItem) => {
              ListItem() {
                Column({ space: u(1) }) {
                  Text(h.label).fontSize(u(10.5)).fontColor(WatchUi.DIM)
                  WeatherIcon({ weatherCode: h.code, isDay: h.isDay }).width(u(24)).height(u(22))
                  Text(`${h.temperature}°`).fontSize(u(12)).fontColor(WatchUi.TEXT)
                }
              }
            }, (h: HourItem) => `${h.key}/${h.code}/${h.temperature}`)
          }
          .listDirection(Axis.Horizontal)
          .contentStartOffset(u(12))
          .contentEndOffset(u(12))
          .scrollBar(BarState.Off)
          .width('94%')
          .height(u(62))
          .padding({ top: u(6), bottom: u(6) })
          .borderRadius(u(16))
          .backgroundColor(WatchUi.GLASS)
        }
      }
      ListItem() {
        Row() {
          Fact({ icon: $r('sys.symbol.drop_fill'), text: `${this.now().relative_humidity_2m ?? '–'}%` }).layoutWeight(1)
          Fact({ icon: $r('sys.symbol.wind'), text: `${Math.round(this.now().wind_speed_10m ?? 0)} ` +
            (this.weather.currentWeather?.current_units?.wind_speed_10m ?? 'km/h') }).layoutWeight(1)
          if (this.sun() !== null) {
            Fact({ icon: this.sun()?.rise ? $r('sys.symbol.sunrise_fill') : $r('sys.symbol.sunset_fill'),
              text: this.sun()?.clock ?? '' }).layoutWeight(1)
          }
        }
        .width(WatchUi.round ? '82%' : '94%')
      }
      ListItem() {
        Column({ space: u(4) }) {
          ForEach(this.days(), (d: DayItem) => {
            Row() {
              Text(d.daysAhead === 0 ? $r('app.string.today') : d.label)
                .fontSize(u(12)).fontColor(WatchUi.TEXT).width(u(36)).maxLines(1)
              WeatherIcon({ weatherCode: d.code, isDay: true }).width(u(24)).height(u(20))
              Text(d.rain >= 10 ? `${d.rain}%` : '').fontSize(u(10)).fontColor(WatchUi.RAIN).layoutWeight(1).maxLines(1)
                .margin({ left: u(3), right: u(2) })
              Text(`${d.max}°`).fontSize(u(12)).fontColor(WatchUi.TEXT)
              Text(`${d.min}°`).fontSize(u(12)).fontColor(WatchUi.DIM).width(u(27)).textAlign(TextAlign.End)
            }
            .height(u(22))
          }, (d: DayItem) => `${d.key}/${d.daysAhead}/${d.code}/${d.max}/${d.min}/${d.rain}`)
        }
        .width(WatchUi.round ? '80%' : '94%')
        .padding({ left: u(8), right: u(8), top: u(6), bottom: u(6) })
        .borderRadius(u(16))
        .backgroundColor(WatchUi.GLASS)
      }
      ListItem() {
        PillButton({ text: $r('app.string.change_city'), press: () => this.onChangeCity() })
      }
      ListItem() {
        Hint({ text: $r('app.string.credits') })
      }
    }
    .alignListItem(ListItemAlign.Center)
    .contentStartOffset(WatchUi.top())
    .contentEndOffset(WatchUi.bottom())
    .scrollBar(BarState.Off)
    .defaultFocus(true)
    .width('100%')
    .height('100%')
  }
}
