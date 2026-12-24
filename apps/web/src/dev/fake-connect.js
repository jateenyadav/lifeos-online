/** Fake "Connect your AI" routes for the dev mock API (mock-api.js). The keys do not work. */
export function createFakeConnect() {
  const ago = (minutes) => new Date(Date.now() - minutes * 60000).toISOString();
  let keys = [];
  let changes = [];
  let made = 0;
  return {
    handle(method, url, body) {
      const id = url.split('/')[4];
      if (method === 'DELETE') {
        keys = keys.filter((row) => row.id !== id);
        return { status: 204, body: null };
      }
      if (method === 'POST') {
        made += 1;
        const key = `lifeos_${'demo'.repeat(10)}${String(made).padStart(3, '0')}`;
        const item = {
          id: String(made).padStart(24, '0'),
          name: body.name,
          access: body.access,
          hint: key.slice(-4),
          createdAt: ago(0),
          lastUsedAt: ago(3),
          expiresAt: ago(-90 * 1440),
        };
        keys = [item, ...keys];
        changes = [
          {
            id: 'c3',
            at: ago(3),
            app: body.name,
            summary: 'Added expense: Lunch, ₹250 (Food, 2026-12-24)',
            takenBack: false,
          },
          {
            id: 'c2',
            at: ago(95),
            app: body.name,
            summary: 'Added note: Shopping lst',
            takenBack: true,
          },
          {
            id: 'c1',
            at: ago(3000),
            app: body.name,
            summary: 'Ticked routine: Vitamin D (2026-12-22)',
            takenBack: false,
          },
        ];
        return { status: 201, body: { key, item } };
      }
      return {
        status: 200,
        body: {
          address: 'https://lifeos-api.example.com/api/mcp',
          keys,
          changes,
        },
      };
    },
  };
}
