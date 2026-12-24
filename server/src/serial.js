/**
 * Runs one task at a time per user, in the order they were asked for (single server process).
 * Used where two requests at once could mix: Gym syncs, and saves made by an AI app.
 */
export function createSerial() {
  const queues = new Map();
  return (userId, task) => {
    const key = String(userId);
    const previous = queues.get(key) ?? Promise.resolve();
    const run = previous.then(task);
    const tail = run.catch(() => {});
    queues.set(key, tail);
    void tail.then(() => {
      if (queues.get(key) === tail) queues.delete(key);
    });
    return run;
  };
}
