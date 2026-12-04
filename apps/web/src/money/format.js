/** Money is integer paise everywhere. Rupees appear only on screen. */

/** "118640" → "1,18,640" (Indian digit groups). */
export function groupIndian(digits) {
  const text = String(digits);
  if (text.length <= 3) return text;
  const last = text.slice(-3);
  const rest = text.slice(0, -3).replace(/\B(?=(\d{2})+(?!\d))/g, ',');
  return `${rest},${last}`;
}

/**
 * Formats paise as rupees: 11864000 → "₹1,18,640"; 118640 → "₹1,186.40".
 * Paise are shown only when they are not zero (or always with { paise: true }).
 * sign: true adds + / − ; negative numbers always get "−".
 */
export function inr(
  minor,
  { sign = false, paise = 'auto', symbol = true } = {},
) {
  const value = Math.round(Number(minor) || 0);
  const abs = Math.abs(value);
  const rupees = Math.floor(abs / 100);
  const rest = abs % 100;
  const showPaise = paise === true || (paise === 'auto' && rest !== 0);
  const body = `${symbol ? '₹' : ''}${groupIndian(rupees)}${showPaise ? `.${String(rest).padStart(2, '0')}` : ''}`;
  if (value < 0) return `−${body}`;
  if (sign && value > 0) return `+${body}`;
  return body;
}

/** Short form for chart axes: ₹1.2L, ₹45K, ₹900. */
export function inrShort(minor) {
  const rupees = Math.abs(Math.round(minor / 100));
  const sign = minor < 0 ? '−' : '';
  if (rupees >= 1e7) return `${sign}₹${trim(rupees / 1e7)}Cr`;
  if (rupees >= 1e5) return `${sign}₹${trim(rupees / 1e5)}L`;
  if (rupees >= 1e3) return `${sign}₹${trim(rupees / 1e3)}K`;
  return `${sign}₹${rupees}`;
}
const trim = (number) =>
  (number >= 10 ? Math.round(number) : Math.round(number * 10) / 10).toString();

/**
 * Reads what a person typed: "1,186.40", "₹ 1186.4", "1,18,640" → paise.
 * Returns null when it is not a valid amount. allowZero lets 0 through (opening balances, budgets).
 */
export function parseRupees(
  text,
  { allowZero = false, allowNegative = false } = {},
) {
  let value = String(text ?? '')
    .replace(/[₹,\s]/g, '')
    .replace(/^rs\.?/i, '')
    .replace(/[−–]/g, '-');
  let negative = false;
  if (value.startsWith('-')) {
    if (!allowNegative) return null;
    negative = true;
    value = value.slice(1);
  }
  if (!/^\d{1,10}(?:\.\d{1,2})?$/.test(value) && !/^\.\d{1,2}$/.test(value))
    return null;
  const [whole, fraction = ''] = value.split('.');
  const minor = Number(whole || 0) * 100 + Number(fraction.padEnd(2, '0'));
  if (!Number.isSafeInteger(minor) || minor > 99999999999) return null;
  if (minor === 0 && !allowZero) return null;
  return negative ? -minor : minor;
}

/** Paise → text for an input box: 118640 → "1186.40", 50000 → "500". */
export const toInput = (minor) =>
  minor == null
    ? ''
    : minor % 100 === 0
      ? String(minor / 100)
      : (minor / 100).toFixed(2);

export const monthKey = (date = new Date()) =>
  `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}`;
export const shiftMonth = (month, delta) => {
  const [year, number] = month.split('-').map(Number);
  return monthKey(new Date(year, number - 1 + delta, 1));
};
export const monthLabel = (month, style = 'long') =>
  new Date(`${month}-01T12:00:00`).toLocaleDateString('en-IN', {
    month: style,
    year: 'numeric',
  });
export const shortMonth = (month) =>
  new Date(`${month}-01T12:00:00`).toLocaleDateString('en-IN', {
    month: 'short',
  });
export const dayLabel = (date) =>
  new Date(`${date}T12:00:00`).toLocaleDateString('en-IN', {
    day: 'numeric',
    month: 'short',
  });
export const longDay = (date) =>
  new Date(`${date}T12:00:00`).toLocaleDateString('en-IN', {
    weekday: 'short',
    day: 'numeric',
    month: 'short',
    year: 'numeric',
  });
export const lastDay = (month) => {
  const [year, number] = month.split('-').map(Number);
  return `${month}-${String(new Date(year, number, 0).getDate()).padStart(2, '0')}`;
};

export const expenseCategories = [
  'Food',
  'Groceries',
  'Travel',
  'Fuel',
  'Shopping',
  'Bills',
  'Rent',
  'Health',
  'Entertainment',
  'Education',
  'Investments',
  'Other',
];
export const incomeCategories = [
  'Salary',
  'Refund',
  'Interest',
  'Gift',
  'Other income',
];
export const allCategories = [...expenseCategories, ...incomeCategories];
export const purposes = [
  'Flight',
  'Train',
  'Cab',
  'Food',
  'Groceries',
  'Rent',
  'Fuel',
  'Bills',
  'Gift',
  'Medicine',
  'Shopping',
  'Fees',
  'Trip',
  'Other',
];
export const channels = [
  'UPI',
  'Card',
  'NetBanking',
  'Wallet',
  'Cash',
  'Other',
];
export const sources = [
  'manual',
  'sms',
  'notification',
  'screenshot',
  'khata',
  'import',
  'legacy',
];
export const sourceLabels = {
  manual: 'Added by hand',
  sms: 'Bank SMS',
  notification: 'Notification',
  screenshot: 'Screenshot',
  khata: 'Khata',
  import: 'Import',
  legacy: 'Old tracker',
};
export const accountTypes = {
  savings: 'Savings',
  current: 'Current',
  salary: 'Salary',
  credit_card: 'Credit card',
  cash: 'Cash',
  wallet: 'Wallet',
  other: 'Other',
};

/** Categorical chart palette, in order (docs/DESIGN.md). */
export const chartPalette = [
  'var(--chart-1)',
  'var(--chart-2)',
  'var(--chart-3)',
  'var(--chart-4)',
  'var(--chart-5)',
  'var(--chart-6)',
  'var(--chart-7)',
  'var(--chart-8)',
  'var(--chart-9)',
];
/** Stable colour per category, so Food is the same colour on every chart. */
export const categoryColor = (category) => {
  const index = allCategories.indexOf(category);
  return chartPalette[
    (index < 0 ? allCategories.length : index) % chartPalette.length
  ];
};

/** A synced phone payment with no category. Allowed on payments, never on budgets. */
export const UNCATEGORIZED = 'Uncategorized';

const fixedItems = [
  ...expenseCategories.map((name, index) => ({
    id: null,
    name,
    kind: 'expense',
    color: null,
    sortOrder: index,
  })),
  ...incomeCategories.map((name, index) => ({
    id: null,
    name,
    kind: 'income',
    color: null,
    sortOrder: expenseCategories.length + index,
  })),
];
const hexColor = /^#[0-9a-f]{6}$/i;

/**
 * The user's categories from GET /money/categories ({ source, items }): the phone's own
 * list (with colours) for a synced account, the fixed list otherwise. Falls back to the
 * fixed list while loading or when the call fails.
 *   expense / income: names for budgets and pickers; forTxn(direction) adds Uncategorized
 *   for a synced account; colorOf(name): the phone colour, else a stable chart colour.
 */
export function categoryBook(result) {
  const items = Array.isArray(result?.items)
    ? result.items.filter((item) => item?.name)
    : [];
  const synced = result?.source === 'records' && items.length > 0;
  const list = items.length ? items : fixedItems;
  const expense = list
    .filter((item) => item.kind !== 'income')
    .map((item) => item.name);
  const income = list
    .filter((item) => item.kind === 'income')
    .map((item) => item.name);
  const all = [...expense, ...income];
  const colors = new Map(
    list
      .filter((item) => hexColor.test(item.color ?? ''))
      .map((item) => [item.name.toLowerCase(), item.color]),
  );
  const extra = synced ? [UNCATEGORIZED] : [];
  return {
    source: synced ? 'records' : 'fixed',
    synced,
    items: list,
    expense,
    income,
    all,
    forTxn: (direction) => [
      ...(direction === 'credit' ? income : expense),
      ...extra,
    ],
    filterList: [...all, ...extra],
    canBudget: (name) =>
      expense.some((item) => item.toLowerCase() === String(name).toLowerCase()),
    recordColor: (name) => colors.get(String(name ?? '').toLowerCase()) ?? null,
    colorOf(name) {
      const own = colors.get(String(name ?? '').toLowerCase());
      if (own) return own;
      const index = all.indexOf(name);
      return chartPalette[
        (index < 0 ? all.length : index) % chartPalette.length
      ];
    },
    /** A sensible starting category for a new payment or khata entry. */
    pick(direction, wanted) {
      const names = direction === 'credit' ? income : expense;
      if (wanted && [...names, ...extra].includes(wanted)) return wanted;
      return (
        names.find((name) =>
          direction === 'credit' ? /^salary/i.test(name) : /^food/i.test(name),
        ) ??
        names.find((name) => /^other/i.test(name)) ??
        names[0] ??
        extra[0] ??
        ''
      );
    },
  };
}
