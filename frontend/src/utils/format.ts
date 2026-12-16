const kes = new Intl.NumberFormat('en-KE', { maximumFractionDigits: 0 });

/** 1250000 cents → "KES 12,500" */
export function money(cents: number | null | undefined): string {
  if (cents === null || cents === undefined) return '—';
  const sign = cents < 0 ? '-' : '';
  return `KES ${sign}${kes.format(Math.abs(cents) / 100)}`;
}

export const toCents = (shillings: number | null | undefined) => Math.round((shillings ?? 0) * 100);
export const toShillings = (cents: number | null | undefined) => (cents ?? 0) / 100;

export function dateTime(iso: string | null | undefined): string {
  return iso ? new Date(iso).toLocaleString('en-KE', { dateStyle: 'medium', timeStyle: 'short' }) : '—';
}

export function date(iso: string | null | undefined): string {
  return iso ? new Date(iso).toLocaleDateString('en-KE', { dateStyle: 'medium' }) : '—';
}

/** Positive balance = owes; negative = credit. */
export function balanceColor(cents: number | null | undefined): string | undefined {
  if (!cents) return undefined;
  return cents > 0 ? '#cf1322' : '#389e0d';
}
