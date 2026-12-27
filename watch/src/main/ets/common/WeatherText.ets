/** WMO weather codes in words, grouped the way Open-Meteo documents them. */
export function weatherText(code: number | undefined): Resource {
  if (code === undefined) { return $r('app.string.no_weather_data'); }
  if (code === 0) { return $r('app.string.wx_clear'); }
  if (code <= 2) { return $r('app.string.wx_partly_cloudy'); }
  if (code === 3) { return $r('app.string.wx_cloudy'); }
  if (code <= 48) { return $r('app.string.wx_fog'); }
  if (code === 56 || code === 57 || code === 66 || code === 67) { return $r('app.string.wx_freezing_rain'); }
  if (code <= 55) { return $r('app.string.wx_drizzle'); }
  if (code <= 65) { return $r('app.string.wx_rain'); }
  if (code <= 77) { return $r('app.string.wx_snow'); }
  if (code <= 82) { return $r('app.string.wx_showers'); }
  return code <= 86 ? $r('app.string.wx_snow_showers') : $r('app.string.wx_thunderstorm');
}
