/**
 * The whole Money API suite again, with both users linked to phone sync: every call goes through
 * the record store (docs/MONEY_SYNC.md §7). The tests themselves are in money-api.test.js.
 */
process.env.LIFEOS_TEST_MONEY_STORE = 'records';
await import('./money-api.test.js');
