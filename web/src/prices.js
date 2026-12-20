// shared by the app and the server, so both read price filters the same way
// which $ levels are ok: a list like [1,2], or an older "up to" number. empty = any
export function priceList(body) {
  if (Array.isArray(body.prices)) return body.prices.map(Number).filter(n => n >= 1 && n <= 4);
  const max = +body.maxPrice; return max >= 1 && max < 4 ? [1, 2, 3, 4].filter(n => n <= max) : [];
}
