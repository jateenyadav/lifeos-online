import { fireEvent, render, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import ConnectAi, { ago, ConnectAiRow } from '../connect/ConnectAi.jsx';

afterEach(() => vi.restoreAllMocks());

const address = 'https://api.example.com/api/mcp';
const key = `lifeos_${'k'.repeat(43)}`;
const item = (values) => ({
  id: 'a'.repeat(24),
  name: 'Claude',
  access: 'edit',
  hint: 'kkkk',
  lastUsedAt: null,
  ...values,
});

/** A small fake of /api/connect that remembers keys. */
function fakeApi({ keys = [], changes = [], fail } = {}) {
  const calls = [];
  const state = { keys };
  const json = (status, body) =>
    new Response(body === null ? null : JSON.stringify(body), {
      status,
      headers: { 'Content-Type': 'application/json' },
    });
  vi.spyOn(globalThis, 'fetch').mockImplementation(async (url, init) => {
    const body = init.body ? JSON.parse(init.body) : undefined;
    calls.push([init.method, url, body]);
    const problem = fail?.(init.method, calls);
    if (problem) return json(problem.status, { message: problem.message });
    if (init.method === 'POST') {
      state.keys = [item({ name: body.name, access: body.access })];
      return json(201, { key, item: state.keys[0] });
    }
    if (init.method === 'DELETE') {
      state.keys = [];
      return json(204, null);
    }
    return json(200, { address, keys: state.keys, changes });
  });
  return calls;
}

describe('Connect your AI', () => {
  it('makes a key, shows it once with the steps, then lists the app without it', async () => {
    const calls = fakeApi();
    render(<ConnectAi onBack={() => {}} />);
    const name = await screen.findByLabelText(/^Name/);
    fireEvent.change(name, { target: { value: '  Claude on laptop ' } });
    fireEvent.click(screen.getByLabelText(/Look and add/));
    fireEvent.click(screen.getByRole('button', { name: 'Make a key' }));

    expect(await screen.findByLabelText('Key')).toHaveValue(key);
    expect(screen.getByLabelText('Address')).toHaveValue(address);
    expect(screen.getByText(/only this once/).parentElement).toHaveFocus();
    const [, url, body] = calls.find(([method]) => method === 'POST');
    expect(url).toMatch(/\/connect\/keys$/);
    expect(body).toEqual({
      name: 'Claude on laptop',
      access: 'add',
      timeZone: Intl.DateTimeFormat().resolvedOptions().timeZone,
    });

    fireEvent.click(screen.getByRole('button', { name: 'Claude Code' }));
    expect(screen.getByLabelText('Command')).toHaveValue(
      `claude mcp add --scope user --transport http lifeos ${address} --header "Authorization: Bearer ${key}"`,
    );

    fireEvent.click(screen.getByRole('button', { name: 'Done' }));
    expect(await screen.findByText('Connected apps')).toBeInTheDocument();
    expect(screen.getByText('Claude on laptop')).toBeInTheDocument();
    expect(document.body.innerHTML).not.toContain(key);
  });

  it('copies with one press, and selects the text when copying is blocked', async () => {
    fakeApi();
    const user = userEvent.setup();
    const write = vi
      .spyOn(navigator.clipboard, 'writeText')
      .mockResolvedValueOnce()
      .mockRejectedValueOnce(new Error('blocked'));
    render(<ConnectAi onBack={() => {}} />);
    await user.click(await screen.findByRole('button', { name: 'Make a key' }));
    await user.click(await screen.findByRole('button', { name: 'Copy key' }));
    expect(write).toHaveBeenCalledWith(key);
    expect(await screen.findByText('Copied')).toBeInTheDocument();
    await user.click(screen.getByRole('button', { name: 'Copy address' }));
    expect(await screen.findByText(/Selected. Press/)).toBeInTheDocument();
    const box = screen.getByLabelText('Address');
    expect(box.selectionEnd - box.selectionStart).toBe(address.length);
  });

  it('asks before switching an app off, then removes it', async () => {
    const calls = fakeApi({
      keys: [item({ lastUsedAt: new Date(Date.now() - 180000).toISOString() })],
    });
    render(<ConnectAi onBack={() => {}} />);
    expect(await screen.findByText(/Used 3 min ago/)).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Switch off Claude' }));
    fireEvent.click(screen.getByRole('button', { name: 'Keep' }));
    expect(calls.some(([method]) => method === 'DELETE')).toBe(false);
    fireEvent.click(screen.getByRole('button', { name: 'Switch off Claude' }));
    fireEvent.click(screen.getByRole('button', { name: 'Yes, switch off' }));
    await waitFor(() =>
      expect(screen.queryByText('Connected apps')).not.toBeInTheDocument(),
    );
    expect(calls.find(([method]) => method === 'DELETE')[1]).toMatch(
      new RegExp(`/connect/keys/${'a'.repeat(24)}$`),
    );
  });

  it('shows what AI saved, and marks what was taken back', async () => {
    fakeApi({
      keys: [item()],
      changes: [
        {
          id: '1',
          at: new Date().toISOString(),
          app: 'Claude',
          summary: 'Added expense: Lunch, ₹250 (Food, 2026-12-24)',
          takenBack: true,
        },
      ],
    });
    render(<ConnectAi onBack={() => {}} />);
    expect(await screen.findByText(/Added expense: Lunch/)).toHaveAttribute(
      'data-gone',
    );
    expect(screen.getByText('Taken back')).toBeInTheDocument();
    expect(screen.getByText('Claude, just now')).toBeInTheDocument();
  });

  it('explains a problem and lets the person try again', async () => {
    fakeApi({
      fail: (method, calls) =>
        calls.length === 1
          ? { status: 503, message: 'Not available yet.' }
          : method === 'POST'
            ? { status: 409, message: 'You already have 10 keys.' }
            : null,
    });
    render(<ConnectAi onBack={() => {}} />);
    expect(await screen.findByRole('alert')).toHaveTextContent(
      'Not available yet.',
    );
    fireEvent.click(screen.getByRole('button', { name: 'Try again' }));
    fireEvent.change(await screen.findByLabelText(/^Name/), {
      target: { value: '   ' },
    });
    const make = screen.getByRole('button', { name: 'Make a key' });
    fireEvent.click(make);
    expect(screen.getByRole('alert')).toHaveTextContent('Give the connection');
    fireEvent.change(screen.getByLabelText(/^Name/), {
      target: { value: 'Claude' },
    });
    fireEvent.click(make);
    expect(await screen.findByText(/already have 10 keys/)).toBeInTheDocument();
    expect(make).toBeEnabled();
  });

  it('opens from Settings and goes back', () => {
    const onOpen = vi.fn();
    render(<ConnectAiRow onOpen={onOpen} />);
    fireEvent.click(screen.getByRole('button', { name: 'Open' }));
    expect(onOpen).toHaveBeenCalled();
    fakeApi();
    const onBack = vi.fn();
    render(<ConnectAi onBack={onBack} />);
    fireEvent.click(screen.getByRole('button', { name: 'All settings' }));
    expect(onBack).toHaveBeenCalled();
  });

  it('says when something happened in plain words', () => {
    const now = Date.parse('2026-12-24T12:00:00Z');
    const back = (minutes) =>
      ago(new Date(now - minutes * 60000).toISOString(), now);
    expect([back(0.5), back(5), back(150), back(3000)]).toEqual([
      'just now',
      '5 min ago',
      '2 h ago',
      '22 Dec',
    ]);
  });

  it('connects Muse without a key: two messages to paste', async () => {
    fakeApi({ keys: [item({ name: 'Muse', hint: '' })] });
    render(<ConnectAi onBack={() => {}} />);
    expect(await screen.findByText(/Signed in, no key/)).toBeInTheDocument();
    fireEvent.click(screen.getByRole('button', { name: 'Connect Muse' }));
    const connect = screen.getByLabelText('Message 1: connect').value;
    expect(connect).toContain(address);
    expect(connect).not.toContain('lifeos_');
    expect(
      screen.getByLabelText('Message 2: payments every day').value,
    ).toContain('import_payments');
  });
});
