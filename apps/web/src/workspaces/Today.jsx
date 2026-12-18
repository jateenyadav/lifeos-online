import { useLook } from '../ui/prefs.js';
import TodayClassic from './TodayClassic.jsx';
import TodayLoud from './TodayLoud.jsx';

/** Beast Mode and Level Up keep their own Today; Classic and its colours get the editorial one. */
export default function Today(props) {
  return useLook() === 'classic' ? (
    <TodayClassic {...props} />
  ) : (
    <TodayLoud {...props} />
  );
}
