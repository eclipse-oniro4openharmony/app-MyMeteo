import { Forecast } from '@mymeteo/data';

/** What the watch shows of a forecast, with every time already in the time zone of the city. */
export interface HourItem {
  key: number;
  label: string;
  code: number;
  isDay: boolean;
  temperature: number;
}

export interface DayItem {
  key: number;
  /** 0 is today at the city, whatever the date is on the watch. */
  daysAhead: number;
  label: string;
  code: number;
  max: number;
  min: number;
  rain: number;
}

const HOUR: number = 3600;
const DAY: number = 24 * HOUR;

function offsetOf(forecast: Forecast): number {
  return forecast.utc_offset_seconds ?? -new Date().getTimezoneOffset() * 60;
}

function two(n: number): string {
  return n < 10 ? `0${n}` : `${n}`;
}

/** 07:05 at a place that is `offset` seconds ahead of UTC. */
export function clockAt(unix: number, offset: number): string {
  const wall: Date = new Date((unix + offset) * 1000);
  return `${two(wall.getUTCHours())}:${two(wall.getUTCMinutes())}`;
}

/** The hours that are still to come; an old forecast has fewer of them. */
export function nextHours(forecast: Forecast, nowMs: number, count: number): HourItem[] {
  const hourly = forecast.hourly;
  const times: number[] = hourly?.time ?? [];
  const offset: number = offsetOf(forecast);
  const items: HourItem[] = [];
  for (let i = 0; i < times.length && items.length < count; i++) {
    const temperature: number | undefined = hourly?.temperature_2m?.[i];
    if (times[i] * 1000 <= nowMs || temperature === undefined || temperature === null) {
      continue;
    }
    items.push({
      key: times[i], label: clockAt(times[i], offset).substring(0, 2), code: hourly?.weather_code?.[i] ?? 3,
      isDay: (hourly?.is_day?.[i] ?? 1) === 1, temperature: Math.round(temperature)
    });
  }
  return items;
}

/** Today and the days after it. Days that have passed since the forecast was made are left out. */
export function comingDays(forecast: Forecast, nowMs: number, locale: string): DayItem[] {
  const daily = forecast.daily;
  const times: number[] = daily?.time ?? [];
  const offset: number = offsetOf(forecast);
  const today: number = Math.floor((nowMs / 1000 + offset) / DAY);
  const weekday: Intl.DateTimeFormat = new Intl.DateTimeFormat(locale, { weekday: 'short', timeZone: 'UTC' });
  const items: DayItem[] = [];
  for (let i = 0; i < times.length; i++) {
    // Noon, because the clocks may change between now and that day.
    const noon: number = times[i] + offset + DAY / 2;
    const ahead: number = Math.floor(noon / DAY) - today;
    const max: number | undefined = daily?.temperature_2m_max?.[i];
    const min: number | undefined = daily?.temperature_2m_min?.[i];
    if (ahead < 0 || max === undefined || max === null || min === undefined || min === null) {
      continue;
    }
    items.push({
      key: times[i], daysAhead: ahead, label: weekday.format(new Date(noon * 1000)), code: daily?.weather_code?.[i] ?? 3,
      max: Math.round(max), min: Math.round(min), rain: Math.round(daily?.precipitation_probability_max?.[i] ?? 0)
    });
  }
  return items;
}

/** The next sunrise or sunset of today and tomorrow, whichever comes first. */
export interface SunEvent {
  rise: boolean;
  clock: string;
}

export function nextSun(forecast: Forecast, nowMs: number): SunEvent | null {
  const offset: number = offsetOf(forecast);
  const now: number = nowMs / 1000;
  let best: number = 0;
  let rise: boolean = false;
  (forecast.daily?.sunrise ?? []).forEach((t: number) => {
    if (t > now && (best === 0 || t < best)) {
      best = t;
      rise = true;
    }
  });
  (forecast.daily?.sunset ?? []).forEach((t: number) => {
    if (t > now && (best === 0 || t < best)) {
      best = t;
      rise = false;
    }
  });
  return best === 0 ? null : { rise: rise, clock: clockAt(best, offset) };
}

/** The part of a place's full name that tells it from others of the same name: region and country. */
export function whereabouts(displayName: string | undefined): string {
  const parts: string[] = (displayName ?? '').split(',').map((s: string) => s.trim()).filter((s: string) => s !== '');
  if (parts.length < 2) {
    return '';
  }
  const country: string = parts[parts.length - 1];
  // Postcodes sit between the region and the country.
  const region: string | undefined = parts.slice(1, -1).reverse().find((s: string) => !/\d/.test(s));
  return region === undefined ? country : `${region}, ${country}`;
}
