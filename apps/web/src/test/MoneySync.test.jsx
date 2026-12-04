import { afterEach, beforeEach, expect, test, vi } from 'vitest';
import {
  act,
  fireEvent,
  render,
  screen,
  waitFor,
  within,
} from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import Money from '../money/Money.jsx';
import { SYNC_POLL_MS } from '../money/client.js';
import { categoryBook } from '../money/format.js';
import { syncedAgo } from '../money/SyncStatus.jsx';
import { appFixture } from './money-fixture.js';
import { dateKey } from '../workspaces/utils.js';

const today = dateKey();
const month = today.slice(0, 7);
const store = { data: { trips: [], tripItems: [] }, saving: false };
let fixture;

function setup({ synced = true } = {}) {
  fixture = appFixture({ synced });
  vi.stubGlobal('fetch', fixture.fetch);
}
function addTxn(values) {
  const { body } = fixture.money.handle('POST', '/api/money/txns', {
    date: today,
    direction: 'debit',
    category: 'Other',
    ...values,
  });
  return Object.assign(
    fixture.money.state.txns.find((t) => t.id === body.txn.id),
    values,
  );
}
const addContact = (name) =>
  fixture.money.handle('POST', '/api/money/khata/contacts', { name }).body
    .contact;
const show = (path = []) => render(<Money path={path} store={store} />);

beforeEach(() => {
  window.history.replaceState({}, '', '/');
  vi.spyOn(window, 'confirm').mockReturnValue(true);
});
afterEach(() => {
  vi.useRealTimers();
  vi.restoreAllMocks();
  vi.unstubAllGlobals();
});

test('categoryBook: phone categories with colours, fixed list as fallback', () => {
  const fixed = categoryBook(null);
  expect(fixed.source).toBe('fixed');
  expect(fixed.expense).toContain('Food');
  expect(fixed.forTxn('debit')).not.toContain('Uncategorized');
  const book = categoryBook({
    source: 'records',
    items: [
      { name: 'Food & Dining', kind: 'expense', color: '#ff5722' },
      { name: 'Salary', kind: 'income', color: '#4caf50' },
    ],
  });
  expect(book.expense).toEqual(['Food & Dining']);
  expect(book.forTxn('debit')).toEqual(['Food & Dining', 'Uncategorized']);
  expect(book.forTxn('credit')).toEqual(['Salary', 'Uncategorized']);
  expect(book.canBudget('Uncategorized')).toBe(false);
  expect(book.colorOf('food & dining')).toBe('#ff5722');
  expect(book.colorOf('Unknown')).toMatch(/^var\(--chart-/);
  expect(book.pick('debit')).toBe('Food & Dining');
  expect(syncedAgo(new Date(Date.now() - 2 * 60000).toISOString())).toBe(
    '2 min ago',
  );
  expect(syncedAgo(new Date().toISOString())).toBe('just now');
});

test('categories come from the server: pickers, filter and colours use the phone list', async () => {
  setup();
  const interactions = userEvent.setup();
  addTxn({ title: 'Zomato', amountMinor: 45000, category: 'Food & Dining' });
  show(['txns']);
  const list = await screen.findByRole('region', { name: 'Payments' });
  await within(list).findByText('Zomato');
  await waitFor(() =>
    expect(
      list.querySelector('.txn-icon').style.getPropertyValue('--cat'),
    ).toBe('#ff5722'),
  );
  expect(fixture.calls('GET', /\/money\/categories$/).length).toBe(1);

  await interactions.click(screen.getByRole('button', { name: 'Filters' }));
  const filter = screen.getByLabelText('Category');
  expect(
    within(filter).getByRole('option', { name: 'Bills & Utilities' }),
  ).toBeInTheDocument();
  expect(
    within(filter).getByRole('option', { name: 'Uncategorized' }),
  ).toBeInTheDocument();
  expect(
    within(filter).queryByRole('option', { name: 'Bills' }),
  ).not.toBeInTheDocument();

  await interactions.click(screen.getByRole('button', { name: 'Add' }));
  const dialog = screen.getByRole('dialog', { name: 'Add a payment' });
  const picker = within(dialog).getByLabelText('Category');
  expect(picker).toHaveValue('Food & Dining');
  await interactions.type(within(dialog).getByLabelText('Amount (₹)'), '250');
  await interactions.type(
    within(dialog).getByLabelText('What was it?'),
    'Cab home',
  );
  await interactions.selectOptions(picker, 'Transport');
  await interactions.click(
    within(dialog).getByRole('button', { name: 'Save' }),
  );
  await within(list).findByText('Cab home');
  expect(fixture.calls('POST', /\/money\/txns$/)[0].body.category).toBe(
    'Transport',
  );
});

test('status line: linked shows "Phone synced 2 min ago" in the overview and header', async () => {
  setup();
  show();
  expect(await screen.findByTestId('sync-line')).toHaveTextContent(
    'Phone synced 2 min ago',
  );
  expect(screen.getByTestId('sync-badge')).toHaveTextContent(
    'Phone synced 2 min ago',
  );
  expect(
    screen.queryByText(/Turn on Money sync in the LifeOS phone app/),
  ).not.toBeInTheDocument();
});

test('status line: not linked shows how to turn on Money sync', async () => {
  setup({ synced: false });
  show();
  expect(await screen.findByTestId('sync-line')).toHaveTextContent(
    "Turn on Money sync in the LifeOS phone app (More → Money sync) to see your phone's payments here.",
  );
  expect(screen.queryByTestId('sync-badge')).not.toBeInTheDocument();
});

test('a new sync seq reloads the money data (on focus and on the 30 s poll)', async () => {
  setup();
  vi.useFakeTimers({ shouldAdvanceTime: true });
  show();
  const hero = await screen.findByRole('region', { name: /^Summary for/ });
  expect(within(hero).getByTestId('spent')).toHaveTextContent('₹0');
  const overviews = () => fixture.calls('GET', /\/money\/overview/).length;
  const before = overviews();

  // Focus with nothing new: status is checked, nothing reloads.
  await act(async () => window.dispatchEvent(new Event('focus')));
  await waitFor(() =>
    expect(fixture.calls('GET', /\/sync\/status/).length).toBe(2),
  );
  expect(overviews()).toBe(before);

  // The phone syncs a payment: focus → new seq → reload.
  fixture.money.phoneSync({
    txn: { date: today, amountMinor: 50000, title: 'Swiggy' },
  });
  await act(async () => window.dispatchEvent(new Event('focus')));
  await waitFor(() =>
    expect(within(hero).getByTestId('spent')).toHaveTextContent('₹500'),
  );
  expect(overviews()).toBeGreaterThan(before);

  // Another phone sync, picked up by the poll.
  fixture.money.phoneSync({
    txn: { date: today, amountMinor: 25000, title: 'Zepto' },
  });
  await act(async () => {
    vi.advanceTimersByTime(SYNC_POLL_MS + 10);
  });
  await waitFor(() =>
    expect(within(hero).getByTestId('spent')).toHaveTextContent('₹750'),
  );
});

test('budgets read "every month" and Uncategorized cannot get a budget', async () => {
  setup();
  addTxn({ title: 'Big Bazaar', amountMinor: 80000, category: 'Groceries' });
  addTxn({ title: 'UPI 1234', amountMinor: 20000, category: 'Uncategorized' });
  fixture.money.handle('PUT', '/api/money/budgets', {
    month: '2026-01',
    category: 'Groceries',
    limitMinor: 500000,
  });
  expect(
    fixture.money.handle('PUT', '/api/money/budgets', {
      month,
      category: 'Uncategorized',
      limitMinor: 100000,
    }).status,
  ).toBe(400);
  show(['insights']);
  expect(
    await screen.findByText(
      'Budgets repeat every month, like in the phone app.',
    ),
  ).toBeInTheDocument();
  // A budget saved for another month shows in this month too.
  expect(await screen.findByText(/of ₹5,000 every month/)).toBeInTheDocument();
  expect(
    screen.getByRole('button', { name: 'Edit Groceries budget' }),
  ).toBeInTheDocument();
  expect(screen.getByText('Uncategorized')).toBeInTheDocument();
  expect(
    screen.queryByRole('button', { name: /Uncategorized budget/ }),
  ).not.toBeInTheDocument();
  expect(screen.getByText('Budgets need a category')).toBeInTheDocument();
});

test('overview budget box says every month for a linked account', async () => {
  setup();
  show();
  const interactions = userEvent.setup();
  await interactions.click(
    await screen.findByRole('button', { name: 'Set a budget for every month' }),
  );
  await interactions.type(
    screen.getByLabelText('Budget for every month'),
    '30000',
  );
  await interactions.click(screen.getByRole('button', { name: 'Save budget' }));
  expect(
    await screen.findByRole('button', {
      name: 'Edit budget · ₹30,000 every month',
    }),
  ).toBeInTheDocument();
});

test('split payments show a Split chip and their lines in the drawer', async () => {
  setup();
  const interactions = userEvent.setup();
  addTxn({
    title: 'DMart',
    amountMinor: 345000,
    category: 'Groceries',
    splits: [
      { category: 'Groceries', amountMinor: 260000 },
      { category: 'Personal Care', amountMinor: 85000 },
    ],
  });
  addTxn({
    title: 'Myntra refund',
    direction: 'credit',
    amountMinor: 129900,
    category: 'Shopping',
    isRefund: true,
  });
  show(['txns']);
  const list = await screen.findByRole('region', { name: 'Payments' });
  const row = (await within(list).findByText('DMart')).closest('button');
  expect(within(row).getByText('Split')).toBeInTheDocument();
  expect(
    within(row).getByText(/Groceries \+ Personal Care/),
  ).toBeInTheDocument();
  const refund = within(list).getByText('Myntra refund').closest('button');
  expect(within(refund).getByText('Refund')).toBeInTheDocument();

  await interactions.click(row);
  const dialog = await screen.findByRole('dialog', { name: 'DMart' });
  const lines = within(dialog).getByRole('heading', {
    name: 'Split into 2 categories',
  }).parentElement;
  expect(within(lines).getByText('Personal Care')).toBeInTheDocument();
  expect(within(lines).getByText('₹850')).toBeInTheDocument();
  expect(within(lines).getByText('₹2,600')).toBeInTheDocument();
  // The category chips are replaced: the split is changed in the phone app.
  expect(
    within(dialog).queryByRole('group', { name: 'Category' }),
  ).not.toBeInTheDocument();

  // Overview counts each part in its own category, like the phone.
  const { body } = fixture.money.handle(
    'GET',
    `/api/money/overview?month=${month}`,
  );
  expect(body.byCategory).toEqual(
    expect.arrayContaining([
      { category: 'Groceries', minor: 260000 },
      { category: 'Personal Care', minor: 85000 },
    ]),
  );
});

test('khata: Settle up posts to the settle route and lists the settlement', async () => {
  setup();
  const interactions = userEvent.setup();
  const contact = addContact('Rahul Verma');
  fixture.money.handle(
    'POST',
    `/api/money/khata/contacts/${contact.id}/entries`,
    { direction: 'gave', amountMinor: 150000, date: today, note: 'Dinner' },
  );
  show(['khata', contact.id]);
  await interactions.click(
    await screen.findByRole('button', { name: 'Settle up' }),
  );
  const sheet = screen.getByRole('dialog', { name: 'Settle up with Rahul' });
  expect(
    within(sheet).getByText(
      'Rahul owes you ₹1,500. Save that Rahul paid you back.',
    ),
  ).toBeInTheDocument();
  expect(within(sheet).getByLabelText('Amount (₹)')).toHaveValue('1500');
  await interactions.type(
    within(sheet).getByLabelText('Note (optional)'),
    'GPay',
  );
  await interactions.click(
    within(sheet).getByRole('button', { name: 'Settle up' }),
  );
  expect(
    await screen.findByText('Settled. Rahul Verma and you are all square.'),
  ).toBeInTheDocument();
  const posts = fixture.calls('POST', /\/khata\/contacts\/[^/]+\/settle$/);
  expect(posts).toHaveLength(1);
  expect(posts[0].body).toEqual({ date: today, note: 'GPay' });
  const settled = await screen.findByRole('region', { name: 'Settlements' });
  expect(within(settled).getByText('Rahul paid you')).toBeInTheDocument();
  expect(within(settled).getByText('Balance ₹1,500 → ₹0')).toBeInTheDocument();
  expect(screen.getByText('All settled')).toBeInTheDocument();
  expect(
    screen.queryByRole('button', { name: 'Settle up' }),
  ).not.toBeInTheDocument();
});

test('khata: a part settlement sends the amount; more than the balance is refused', async () => {
  setup();
  const interactions = userEvent.setup();
  const contact = addContact('Priya Nair');
  fixture.money.handle(
    'POST',
    `/api/money/khata/contacts/${contact.id}/entries`,
    { direction: 'got', amountMinor: 100000, date: today, note: 'Loan' },
  );
  show(['khata', contact.id]);
  await interactions.click(
    await screen.findByRole('button', { name: 'Settle up' }),
  );
  const sheet = screen.getByRole('dialog', { name: 'Settle up with Priya' });
  expect(
    within(sheet).getByText(
      'You owe Priya ₹1,000. Save that you paid Priya back.',
    ),
  ).toBeInTheDocument();
  const amount = within(sheet).getByLabelText('Amount (₹)');
  await interactions.clear(amount);
  await interactions.type(amount, '2000');
  await interactions.click(
    within(sheet).getByRole('button', { name: 'Settle up' }),
  );
  expect(within(sheet).getByRole('alert')).toHaveTextContent(
    'Enter up to ₹1,000.',
  );
  await interactions.clear(amount);
  await interactions.type(amount, '400');
  await interactions.click(
    within(sheet).getByRole('button', { name: 'Settle up' }),
  );
  expect(
    await screen.findByText('Saved. Balance now ₹600.'),
  ).toBeInTheDocument();
  const [post] = fixture.calls('POST', /\/settle$/);
  expect(post.body.amountMinor).toBe(40000);
});

test('a photo the phone has not uploaded yet shows a placeholder', async () => {
  setup();
  const contact = addContact('Neha Gupta');
  fixture.money.state.photos.push({
    id: 'p-pending',
    ownerType: 'khata_contact',
    ownerId: contact.id,
    mime: 'image/jpeg',
    data: null,
    caption: '',
  });
  expect(
    fixture.money.handle('GET', '/api/money/photos/p-pending').status,
  ).toBe(404);
  show(['khata', contact.id]);
  const button = await screen.findByRole('button', { name: 'View photo 1' });
  fireEvent.error(button.querySelector('img'));
  expect(
    within(button).getByRole('img', { name: 'Photo still on the phone' }),
  ).toHaveTextContent('Still on the phone');
});
