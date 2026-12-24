/*
 * Render's free server sleeps after 15 quiet minutes and needs up to a minute to wake up.
 * That is slow for an AI app (docs/CONNECT_AI.md), so Netlify visits it every 10 minutes from
 * 6:30 to 00:20 India time. It uses about 570 of Render's 750 free hours a month.
 * Delete this file to stop it.
 */
export const api = 'https://lifeos-api-fuj5.onrender.com/api/health';

export default async function keepAwake() {
  try {
    const response = await fetch(api, { signal: AbortSignal.timeout(25_000) });
    console.log(`LifeOS server answered ${response.status}`);
  } catch (error) {
    // The first visit of the day can take longer. It still wakes the server.
    console.log(`LifeOS server is waking up (${error.name})`);
  }
}

export const config = { schedule: '*/10 1-18 * * *' }; // UTC
