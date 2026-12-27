import { City } from '@mymeteo/data';
import { whereabouts } from '../common/Outlook';
import { Hint, PillButton, WatchUi, u } from '../common/WatchUi';
import { weatherViewModel } from '../viewmodel/WeatherViewModel';

@Component
export struct PlaceChooser {
  @State found: City[] = [];
  @State saved: City[] = [];
  @State busy: boolean = false;
  @State note: ResourceStr = '';
  onHere: () => void = () => {};
  onCity: (city: City) => void = () => {};
  private query: string = '';
  private asked: number = 0;

  aboutToAppear(): void {
    weatherViewModel.getSavedCities().then((cities: City[]) => {
      this.saved = cities.slice(0, 8);
    }).catch((error: Error) => {
      this.note = error.message;
    });
  }

  private async search(): Promise<void> {
    const text: string = this.query.trim();
    if (text.length < 2) {
      return;
    }
    const asked: number = ++this.asked;
    this.busy = true;
    this.note = '';
    try {
      const cities: City[] = await weatherViewModel.searchCity(text);
      if (asked === this.asked) {
        this.found = cities;
        this.note = cities.length === 0 ? $r('app.string.nothing_found') : '';
      }
    } catch (error) {
      if (asked === this.asked) {
        this.found = [];
        this.note = (error as Error).message;
      }
    }
    if (asked === this.asked) {
      this.busy = false;
    }
  }

  @Builder
  row(city: City) {
    Column({ space: u(1) }) {
      Text(city.name).fontSize(u(13)).fontColor(WatchUi.TEXT)
        .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      if (whereabouts(city.display_name) !== '') {
        Text(whereabouts(city.display_name)).fontSize(u(10)).fontColor(WatchUi.DIM)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }
    .alignItems(HorizontalAlign.Start)
    .justifyContent(FlexAlign.Center)
    .width('94%')
    .height(u(40))
    .padding({ left: u(16), right: u(14) })
    .borderRadius(u(20))
    .backgroundColor(WatchUi.GLASS)
    .onClick(() => this.onCity(city))
  }

  build() {
    List({ space: u(6) }) {
      ListItem() {
        Text($r('app.string.choose_city')).fontSize(u(15)).fontWeight(FontWeight.Bold).fontColor(WatchUi.TEXT)
      }
      ListItem() {
        TextInput({ placeholder: $r('app.string.search') })
          .fontSize(u(13))
          .fontColor(WatchUi.TEXT)
          .placeholderColor(WatchUi.DIM)
          .caretColor(WatchUi.TEXT)
          .backgroundColor(WatchUi.GLASS)
          .width(u(136))
          .height(u(34))
          .padding({ left: u(14), right: u(14), top: 0, bottom: 0 })
          .enterKeyType(EnterKeyType.Search)
          .defaultFocus(false)
          .onChange((text: string) => {
            this.query = text;
          })
          .onSubmit(() => {
            this.search();
          })
      }
      if (this.busy) {
        ListItem() {
          LoadingProgress().width(u(28)).height(u(28)).color(WatchUi.TEXT)
        }
      } else if (this.note !== '') {
        ListItem() {
          Hint({ text: this.note })
        }
      }
      ForEach(this.found, (city: City) => {
        ListItem() {
          this.row(city)
        }
      }, (city: City) => `found ${city.place_id}`)
      ListItem() {
        PillButton({ text: $r('app.string.use_location'), color: WatchUi.BUTTON, press: () => this.onHere() })
      }
      if (this.found.length === 0) {
        ForEach(this.saved, (city: City) => {
          ListItem() {
            this.row(city)
          }
        }, (city: City) => `saved ${city.place_id}`)
      }
    }
    .alignListItem(ListItemAlign.Center)
    .contentStartOffset(WatchUi.top())
    .contentEndOffset(WatchUi.bottom())
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
  }
}
