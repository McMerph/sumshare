import { isLocale, type Locale } from '../paraglide/runtime';

const LANGUAGE_KEY = 'language';

export function getSavedLanguage() {
  try {
    const savedLanguage = localStorage.getItem(LANGUAGE_KEY);
    return isLocale(savedLanguage) ? savedLanguage : undefined;
  } catch {
    return undefined;
  }
}

export function saveLanguage(language: Locale | undefined) {
  try {
    if (language) {
      localStorage.setItem(LANGUAGE_KEY, language);
    } else {
      localStorage.removeItem(LANGUAGE_KEY);
    }
    return true;
  } catch {
    return false;
  }
}
