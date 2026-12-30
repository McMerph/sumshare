import './theme.css';
import { getSavedLanguage } from './lib/language';
import { getLocale, overwriteGetLocale } from './paraglide/runtime';

const language = getSavedLanguage() ?? getLocale();
overwriteGetLocale(() => language);
document.documentElement.lang = language;
