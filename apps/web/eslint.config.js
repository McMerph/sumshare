import javascript from '@eslint/js';
import { defineConfig, globalIgnores } from 'eslint/config';
import prettier from 'eslint-config-prettier';
import compat from 'eslint-plugin-compat';
import svelte from 'eslint-plugin-svelte';
import globals from 'globals';
import typescript from 'typescript-eslint';

export default defineConfig(
  globalIgnores([
    '.svelte-kit/',
    '.vitest/',
    'build/',
    'src/paraglide/',
    'test-results/',
    'playwright-report/',
  ]),
  javascript.configs.recommended,
  typescript.configs.recommended,
  svelte.configs.recommended,
  {
    files: ['**/*.svelte', '**/*.svelte.ts'],
    languageOptions: {
      globals: globals.browser,
      parserOptions: { parser: typescript.parser },
    },
  },
  { files: ['src/**'], extends: [compat.configs['flat/recommended']] },
  prettier,
  svelte.configs.prettier,
);
