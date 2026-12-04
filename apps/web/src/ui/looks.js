/*
 * The three looks (docs/design/LOOKS.md): names for the picker and the words each
 * look uses (§4). Classic keeps today's words, so it has no entry here: callers pass
 * the Classic text as the fallback.
 */
export const lookNames = {
  beast: 'Beast Mode',
  arcade: 'Level Up',
  classic: 'Classic',
};
export const lookHints = {
  beast: 'Black and acid lime. Loud, fast, sporty.',
  arcade: 'Your life as a retro game. XP and levels.',
  classic: 'The calm midnight and mint look. Light or dark.',
};

const words = {
  beast: {
    loginTitle: 'NO ZERO DAYS.',
    loginSub: 'Your gym, your food, your steps. One app. Now go.',
    formTitle: 'GET IN',
    formSub: 'Email or ID, then go.',
    submit: "LET'S GO",
    busy: 'HOLD ON…',
    register: 'NEW HERE? JOIN',
    registerTitle: 'JOIN UP',
    registerSub: 'One account for the web and your phone.',
    registerSubmit: 'CREATE ACCOUNT',
    backToLogin: 'GOT AN ACCOUNT? GET IN',
    google: 'Continue with Google',
    demo: 'JUST LOOKING? TRY THE DEMO',
    marquee: 'NO ZERO DAYS · SHOW UP · ONE MORE REP · ',
    go: 'YOU SAID YOU WOULD.',
    goDone: 'DONE. SAME AGAIN NEXT TIME.',
    goLabel: 'TODAY',
    streak: (weeks) => `${weeks} WK STREAK. DON'T BREAK IT.`,
    streakShort: (weeks) => `${weeks} WK`,
    streakLine: "STREAK. DON'T BREAK IT.",
    steps: 'STEPS',
    food: 'FOOD',
    empty: 'NOTHING YET. FIX THAT.',
    cheer: 'BEAST.',
    pr: 'NEW PR.',
    set: 'BEAST.',
    ate: 'FUELLED.',
    finish: 'BEAST.',
    stepsGoal: 'GOAL HIT.',
    day: 'DAY',
    rank: 'RANK',
  },
  arcade: {
    loginTitle: 'PLAYER 1 READY?',
    loginSub: 'Daily quests: lift, eat, walk. Earn XP. Level up your life.',
    formTitle: '> LOG IN',
    formSub: 'Insert email. Press start.',
    submit: 'PRESS START',
    busy: 'LOADING…',
    register: 'NEW PLAYER',
    registerTitle: '> NEW PLAYER',
    registerSub: 'One save file for the web and your phone.',
    registerSubmit: 'CREATE PLAYER',
    backToLogin: '> CONTINUE SAVED GAME',
    google: 'GOOGLE',
    demo: 'FREE PLAY: TRY THE DEMO',
    go: "TODAY'S QUEST: SHOW UP",
    goDone: 'QUEST CLEAR!',
    goLabel: "TODAY'S QUEST",
    streak: (weeks) => `×${weeks} WEEK COMBO`,
    streakShort: (weeks) => `×${weeks}`,
    streakLine: 'WEEK COMBO',
    steps: 'STEPS',
    food: 'FUEL',
    empty: 'NO SAVE DATA. START A NEW GAME.',
    cheer: '+50 XP',
    pr: 'NEW PR!',
    set: 'COMBO +1',
    ate: '+30 XP',
    finish: 'QUEST CLEAR!',
    stepsGoal: '+40 XP',
    levelUp: 'LEVEL UP!',
    day: 'LVL',
    rank: 'LVL',
  },
};

/** The look's word for `key`, or `fallback` (Classic's text) when the look has none. */
export function lookWord(look, key, fallback) {
  const value = words[look]?.[key];
  return value === undefined ? fallback : value;
}

/** Empty states: the look's line as the title, Classic's title kept in the detail. */
export function emptyCopy(look, title, detail = '') {
  const line = words[look]?.empty;
  if (!line) return { title, detail };
  const lead = title.replace(/[.!]?$/, '.');
  return { title: line, detail: detail ? `${lead} ${detail}` : lead };
}
