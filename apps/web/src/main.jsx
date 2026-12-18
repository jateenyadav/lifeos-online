import { StrictMode } from 'react';
import { createRoot } from 'react-dom/client';
import App from './App.jsx';
import { applyLookEarly } from './ui/prefs.js';
import './tokens.css';
import './looks/palettes.css';
import './styles.css';
import './looks/looks.css';
import './looks/tokens-looks.css';
import './looks/beast.css';
import './looks/arcade.css';
import './looks/fx.css';
import './looks/picker.css';
import './looks/beast-light.css';
import './looks/arcade-light.css';
import './ui/motion/motion.css';

applyLookEarly();

createRoot(document.getElementById('root')).render(
  <StrictMode>
    <App />
  </StrictMode>,
);
