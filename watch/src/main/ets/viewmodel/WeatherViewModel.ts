import { AppError, City, CityWeatherData, WeatherData, WeatherRepository } from '@mymeteo/data';

export class WeatherViewModel {
  private repository?: WeatherRepository;

  setRepository(repository: WeatherRepository): void {
    this.repository = repository;
  }

  private get store(): WeatherRepository {
    if (!this.repository) {
      throw new AppError(1100, 'Unable to initialize the weather database. Restart the app.');
    }
    return this.repository;
  }

  async getLocation(): Promise<City> {
    const location = await this.store.getCurrentLocation();
    return this.store.searchCityByCoordinates(location.latitude, location.longitude, 13);
  }

  async getWeatherData(city: City): Promise<WeatherData> {
    return this.store.getWeatherData(city);
  }

  /** The weather that was stored last, to show while a new forecast is on its way. */
  async getLastSaved(): Promise<CityWeatherData | null> {
    return this.store.getLastSavedWeatherData();
  }

  async getSavedWeatherData(city: City): Promise<WeatherData | null> {
    return city.place_id === undefined ? null : this.store.getSavedWeatherData(city.place_id);
  }

  async getSavedCities(): Promise<City[]> {
    return this.store.getSavedCities();
  }

  async searchCity(query: string): Promise<City[]> {
    return this.store.searchCity(query);
  }
}

export const weatherViewModel: WeatherViewModel = new WeatherViewModel();
