import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { City } from '@mymeteo/data';

/** Which weather the watch shows: that of a chosen city, or of wherever the watch is. */
export interface Place {
  here: boolean;
  city?: City;
}

const KEY: string = 'place';

export class PlaceStore {
  private static prefs?: preferences.Preferences;

  static init(context: common.Context): void {
    PlaceStore.prefs = preferences.getPreferencesSync(context, { name: 'watch' });
  }

  static read(): Place | null {
    const json: string = PlaceStore.prefs?.getSync(KEY, '') as string ?? '';
    try {
      return json === '' ? null : JSON.parse(json) as Place;
    } catch (error) {
      return null;
    }
  }

  static write(place: Place): void {
    PlaceStore.prefs?.putSync(KEY, JSON.stringify(place));
    PlaceStore.prefs?.flush().catch((error: Error) => console.error('Place not saved: ' + error.message));
  }
}
