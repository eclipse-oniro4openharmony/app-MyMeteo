let storage = new LocalStorage();

const OVERLAY_STANDARD: string = '#66102A43';
const OVERLAY_DARK: string = '#CC102A43';
const PANEL_STANDARD: string = '#40102A43';
const PANEL_DARK: string = '#80102A43';
const TOGGLE_BACKGROUND: string = '#33000000';

@Entry(storage)
@Component
struct WeatherCard {
  @LocalStorageProp('cityName') cityName: string = '';
  @LocalStorageProp('tempText') tempText: string = '';
  @LocalStorageProp('weatherCode') weatherCode: number = 3;
  @LocalStorageProp('isDay') isDay: boolean = true;
  @LocalStorageProp('feelsText') feelsText: string = '';
  @LocalStorageProp('rangeText') rangeText: string = '';
  @LocalStorageProp('humidityText') humidityText: string = '';
  @LocalStorageProp('windText') windText: string = '';
  @LocalStorageProp('dayCount') dayCount: number = 0;
  @LocalStorageProp('day1Label') day1Label: string = '';
  @LocalStorageProp('day1Code') day1Code: number = 3;
  @LocalStorageProp('day1High') day1High: string = '';
  @LocalStorageProp('day1Low') day1Low: string = '';
  @LocalStorageProp('day2Label') day2Label: string = '';
  @LocalStorageProp('day2Code') day2Code: number = 3;
  @LocalStorageProp('day2High') day2High: string = '';
  @LocalStorageProp('day2Low') day2Low: string = '';
  @LocalStorageProp('day3Label') day3Label: string = '';
  @LocalStorageProp('day3Code') day3Code: number = 3;
  @LocalStorageProp('day3High') day3High: string = '';
  @LocalStorageProp('day3Low') day3Low: string = '';
  @LocalStorageProp('layout') layout: string = 'wide';
  @LocalStorageProp('darkBackground') darkBackground: boolean = false;

  private backgroundResource(code: number): Resource {
    if (code === 0 || code === 1) {
      return $r('app.media.weather_bg_clear');
    }
    if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82) ||
      code === 95 || code === 96 || code === 99) {
      return $r('app.media.weather_bg_rain');
    }
    if ((code >= 71 && code <= 77) || code === 85 || code === 86) {
      return $r('app.media.weather_bg_snow');
    }
    return $r('app.media.weather_bg_cloudy');
  }

  private weatherText(code: number): Resource {
    if (code === 0) {
      return $r('app.string.wx_clear');
    }
    if (code <= 2) {
      return $r('app.string.wx_partly_cloudy');
    }
    if (code === 3) {
      return $r('app.string.wx_cloudy');
    }
    if (code <= 48) {
      return $r('app.string.wx_fog');
    }
    if (code === 56 || code === 57 || code === 66 || code === 67) {
      return $r('app.string.wx_freezing_rain');
    }
    if (code <= 55) {
      return $r('app.string.wx_drizzle');
    }
    if (code <= 65) {
      return $r('app.string.wx_rain');
    }
    if (code <= 77) {
      return $r('app.string.wx_snow');
    }
    if (code <= 82) {
      return $r('app.string.wx_showers');
    }
    return code <= 86 ? $r('app.string.wx_snow_showers') : $r('app.string.wx_thunderstorm');
  }

  private iconFor(code: number, isDay: boolean): Resource {
    if (isDay) {
      if (code === 0) {
        return $r('app.media.ic_day_clear');
      }
      if (code === 1) {
        return $r('app.media.ic_day_clouds1');
      }
      if (code === 2) {
        return $r('app.media.ic_day_clouds2');
      }
      if (code === 3 || code === 45 || code === 48) {
        return $r('app.media.ic_clouds');
      }
      if (code === 80 || code === 81 || code === 82 || code === 85 || code === 86) {
        return $r('app.media.ic_rain');
      }
      if (code === 95) {
        return $r('app.media.ic_thunderstorm');
      }
      if (code === 96 || code === 99) {
        return $r('app.media.ic_rain_thunderstorm');
      }
      return $r('app.media.ic_day_rain');
    }
    if (code === 0) {
      return $r('app.media.ic_night_clear');
    }
    if (code === 1) {
      return $r('app.media.ic_night_clouds1');
    }
    if (code === 2) {
      return $r('app.media.ic_night_clouds2');
    }
    if (code === 3 || code === 45 || code === 48) {
      return $r('app.media.ic_clouds');
    }
    if (code === 80 || code === 81 || code === 82 || code === 85 || code === 86) {
      return $r('app.media.ic_rain');
    }
    if (code === 95) {
      return $r('app.media.ic_thunderstorm');
    }
    if (code === 96 || code === 99) {
      return $r('app.media.ic_rain_thunderstorm');
    }
    return $r('app.media.ic_night_rain');
  }

  private overlayColor(): string {
    return this.darkBackground ? OVERLAY_DARK : OVERLAY_STANDARD;
  }

  private panelColor(): string {
    return this.darkBackground ? PANEL_DARK : PANEL_STANDARD;
  }

  private toggleDark(): void {
    postCardAction(this, {
      action: 'message',
      params: {
        message: 'toggleDark'
      }
    });
  }

  private nextCity(): void {
    postCardAction(this, {
      action: 'message',
      params: {
        message: 'nextCity'
      }
    });
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Image(this.backgroundResource(this.weatherCode))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor(this.overlayColor())

      if (this.cityName === '') {
        if (this.layout === 'compact') {
          Row({ space: 6 }) {
            Image($r('app.media.ic_day_clouds1'))
              .width(24)
              .height(24)
              .objectFit(ImageFit.Contain)
            Text($r('app.string.widget_no_data'))
              .fontSize(10)
              .fontColor('#FFFFFF')
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
          }
          .width('100%')
          .height('100%')
          .alignItems(VerticalAlign.Center)
          .padding({ left: 8, right: 24, top: 4, bottom: 4 })
        } else {
          Column({ space: 8 }) {
            Image($r('app.media.ic_day_clouds1'))
              .width(this.layout === 'square' ? 48 : 56)
              .height(this.layout === 'square' ? 48 : 56)
              .objectFit(ImageFit.Contain)
            Text($r('app.string.widget_no_data'))
              .fontSize(13)
              .fontColor('#FFFFFF')
              .textAlign(TextAlign.Center)
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .width('100%')
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .padding(14)
        }
      } else if (this.layout === 'compact') {
        Row({ space: 6 }) {
          Image(this.iconFor(this.weatherCode, this.isDay))
            .width(30)
            .height(30)
            .objectFit(ImageFit.Contain)
          Column({ space: 0 }) {
            Text(this.cityName)
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .onClick(() => { this.nextCity(); })

            Text(this.weatherText(this.weatherCode))
              .fontSize(10)
              .fontColor('#E6FFFFFF')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .translate({ y: 1 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          Text(this.tempText)
            .fontSize(22)
            .fontColor('#FFFFFF')
            .fontWeight(FontWeight.Medium)
            .translate({ x: 2 })
        }
        .width('100%')
        .height('100%')
        .padding({ left: 8, right: 26, top: 5, bottom: 5 })
        .alignItems(VerticalAlign.Center)
      } else if (this.layout === 'square') {
        Column({ space: 2 }) {
          Text(this.cityName)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .translate({ y: -1 })
            .onClick(() => { this.nextCity(); })

          Row({ space: 6 }) {
            Image(this.iconFor(this.weatherCode, this.isDay))
              .width(44)
              .height(44)
              .objectFit(ImageFit.Contain)
            Text(this.tempText)
              .fontSize(32)
              .fontColor('#FFFFFF')
              .fontWeight(FontWeight.Medium)
          }
          .alignItems(VerticalAlign.Center)

          Text(this.weatherText(this.weatherCode))
            .fontSize(12.5)
            .fontWeight(FontWeight.Medium)
            .fontColor('#FFFFFF')
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })

          if (this.feelsText !== '' || this.rangeText !== '') {
            Row({ space: 8 }) {
              if (this.feelsText !== '') {
                Text($r('app.string.feels_like', this.feelsText))
                  .fontSize(10.5)
                  .fontColor('#CFE0EE')
                  .maxLines(1)
              }
              if (this.rangeText !== '') {
                Text(this.rangeText)
                  .fontSize(10.5)
                  .fontColor('#CFE0EE')
                  .maxLines(1)
              }
            }
          }

          if (this.humidityText !== '' || this.windText !== '') {
            Text(this.humidityText + '  ·  ' + this.windText)
              .fontSize(10.5)
              .fontColor('#CFE0EE')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
        }
        .width('100%')
        .height('100%')
        .padding({ left: 10, right: 10, top: 8, bottom: 8 })
        .alignItems(HorizontalAlign.Center)
        .justifyContent(FlexAlign.Center)
      } else {
        Row({ space: 12 }) {
          Column({ space: 3 }) {
            Text(this.cityName)
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .onClick(() => { this.nextCity(); })

            Row({ space: 8 }) {
              Image(this.iconFor(this.weatherCode, this.isDay))
                .width(54)
                .height(54)
                .objectFit(ImageFit.Contain)
                .translate({ x: -2 })
              Text(this.tempText)
                .fontSize(38)
                .fontColor('#FFFFFF')
                .fontWeight(FontWeight.Medium)
            }
            .alignItems(VerticalAlign.Center)

            Text(this.weatherText(this.weatherCode))
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor('#FFFFFF')
              .maxLines(1)

            Row({ space: 8 }) {
              if (this.feelsText !== '') {
                Text($r('app.string.feels_like', this.feelsText))
                  .fontSize(11)
                  .fontColor('#CFE0EE')
                  .maxLines(1)
              }
              if (this.rangeText !== '') {
                Text(this.rangeText)
                  .fontSize(11)
                  .fontColor('#CFE0EE')
                  .maxLines(1)
              }
            }

            if (this.humidityText !== '' || this.windText !== '') {
              Text(this.humidityText + '  ·  ' + this.windText)
                .fontSize(11)
                .fontColor('#CFE0EE')
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)

          if (this.dayCount > 0) {
            Column({ space: 4 }) {
              Row() {
                Text(this.day1Label === '' ? $r('app.string.today') : this.day1Label)
                  .fontSize(12)
                  .fontColor('#FFFFFF')
                  .width(42)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Image(this.iconFor(this.day1Code, true))
                  .width(22)
                  .height(22)
                  .objectFit(ImageFit.Contain)
                Text(this.day1High)
                  .fontSize(12)
                  .fontColor('#FFFFFF')
                  .width(34)
                  .textAlign(TextAlign.End)
                Text(this.day1Low)
                  .fontSize(12)
                  .fontColor('#CFE0EE')
                  .width(34)
                  .textAlign(TextAlign.End)
              }
              .width('100%')
              .alignItems(VerticalAlign.Center)
              .justifyContent(FlexAlign.SpaceBetween)

              if (this.dayCount > 1) {
                Row() {
                  Text(this.day2Label)
                    .fontSize(12)
                    .fontColor('#FFFFFF')
                    .width(42)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Image(this.iconFor(this.day2Code, true))
                    .width(22)
                    .height(22)
                    .objectFit(ImageFit.Contain)
                  Text(this.day2High)
                    .fontSize(12)
                    .fontColor('#FFFFFF')
                    .width(34)
                    .textAlign(TextAlign.End)
                  Text(this.day2Low)
                    .fontSize(12)
                    .fontColor('#CFE0EE')
                    .width(34)
                    .textAlign(TextAlign.End)
                }
                .width('100%')
                .alignItems(VerticalAlign.Center)
                .justifyContent(FlexAlign.SpaceBetween)
              }

              if (this.dayCount > 2) {
                Row() {
                  Text(this.day3Label)
                    .fontSize(12)
                    .fontColor('#FFFFFF')
                    .width(42)
                    .maxLines(1)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                  Image(this.iconFor(this.day3Code, true))
                    .width(22)
                    .height(22)
                    .objectFit(ImageFit.Contain)
                  Text(this.day3High)
                    .fontSize(12)
                    .fontColor('#FFFFFF')
                    .width(34)
                    .textAlign(TextAlign.End)
                  Text(this.day3Low)
                    .fontSize(12)
                    .fontColor('#CFE0EE')
                    .width(34)
                    .textAlign(TextAlign.End)
                }
                .width('100%')
                .alignItems(VerticalAlign.Center)
                .justifyContent(FlexAlign.SpaceBetween)
              }
            }
            .width('52%')
            .padding({ left: 8, right: 8, top: 8, bottom: 8 })
            .borderRadius(14)
            .backgroundColor(this.panelColor())
          }
        }
        .width('100%')
        .height('100%')
        .padding({ left: 32, right: 32, top: 14, bottom: 14 })
        .alignItems(VerticalAlign.Center)
      }

      Image($r('app.media.ic_widget_contrast'))
        .width(this.layout === 'compact' ? 10 : 16)
        .height(this.layout === 'compact' ? 10 : 16)
        .objectFit(ImageFit.Contain)
        .borderRadius(this.layout === 'compact' ? 5 : 8)
        .backgroundColor(TOGGLE_BACKGROUND)
        .margin({
          right: this.layout === 'compact' ? 7 : 6,
          bottom: 6
        })
        .accessibilityText($r('app.string.widget_dark_toggle'))
        .onClick(() => { this.toggleDark(); })
    }
    .width('100%')
    .height('100%')
    .borderRadius(20)
    .onClick(() => {
      postCardAction(this, { action: 'router', abilityName: 'EntryAbility', params: {} });
    })
  }
}
