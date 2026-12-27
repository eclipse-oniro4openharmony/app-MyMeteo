import { Daily, DailyUnits, Forecast, Hourly } from '../../net/dto/WeatherDTO';
import { ForecastEntity } from '../entity/ForecastEntity';
import relationalStore from '@ohos.data.relationalStore';

export function entityToForecast(entity: ForecastEntity): Forecast {
  return {
    latitude: entity.latitude,
    longitude: entity.longitude,
    elevation: entity.elevation,
    daily_units: entity.dailyUnits ? JSON.parse(entity.dailyUnits) as DailyUnits : undefined,
    daily: entity.daily ? JSON.parse(entity.daily) as Daily : undefined,
    hourly: entity.hourly ? JSON.parse(entity.hourly) as Hourly : undefined,
    utc_offset_seconds: entity.utcOffsetSeconds,
  };
}

export function forecastToEntity(cityId: number, forecast: Forecast): ForecastEntity {
  return new ForecastEntity(
    cityId,
    forecast.latitude ?? 0,
    forecast.longitude ?? 0,
    forecast.elevation ?? 0,
    forecast.daily_units ? JSON.stringify(forecast.daily_units) : '',
    forecast.daily ? JSON.stringify(forecast.daily) : '',
    forecast.hourly ? JSON.stringify(forecast.hourly) : '',
    forecast.utc_offset_seconds
  );
}

export function entityToRecord(entity: ForecastEntity): relationalStore.ValuesBucket {
  return {
    city_id: entity.cityId,
    latitude: entity.latitude,
    longitude: entity.longitude,
    elevation: entity.elevation,
    daily_units: entity.dailyUnits,
    daily: entity.daily,
    hourly: entity.hourly,
    utc_offset_seconds: entity.utcOffsetSeconds ?? null
  };
}

export function resultSetToForecasts(resultSet: relationalStore.ResultSet): Forecast[] {
  const forecasts: Forecast[] = [];

  while (resultSet.goToNextRow()) {

    const dailyUnitsStr = resultSet.getString(resultSet.getColumnIndex('daily_units'));
    const dailyStr = resultSet.getString(resultSet.getColumnIndex('daily'));
    const hourlyIndex = resultSet.getColumnIndex('hourly');
    const hourlyStr = resultSet.isColumnNull(hourlyIndex) ? '' : resultSet.getString(hourlyIndex);
    const offsetIndex = resultSet.getColumnIndex('utc_offset_seconds');

    const forecast: Forecast = {
      latitude: resultSet.getDouble(resultSet.getColumnIndex('latitude')),
      longitude: resultSet.getDouble(resultSet.getColumnIndex('longitude')),
      elevation: resultSet.getDouble(resultSet.getColumnIndex('elevation')),
      daily_units: dailyUnitsStr ? JSON.parse(dailyUnitsStr) : undefined,
      daily: dailyStr ? JSON.parse(dailyStr) : undefined,
      hourly: hourlyStr ? JSON.parse(hourlyStr) : undefined,
      utc_offset_seconds: resultSet.isColumnNull(offsetIndex) ? undefined : resultSet.getLong(offsetIndex),
    };

    forecasts.push(forecast);
  }

  return forecasts;
}
