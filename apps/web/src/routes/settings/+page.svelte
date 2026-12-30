<script lang="ts">
  import { resolve } from '$app/paths';
  import { goto } from '$app/navigation';
  import { mdiArrowLeft, mdiCheck } from '@mdi/js';
  import IconButton from '../../lib/IconButton.svelte';
  import { getSavedLanguage, saveLanguage } from '../../lib/language';
  import { formatPageTitle } from '../../lib/page-title';
  import * as messages from '../../paraglide/messages';
  import { locales, type Locale } from '../../paraglide/runtime';

  const selectedLanguage = getSavedLanguage();
  const choices = [undefined, ...locales];
  let failedAttempts = $state(0);

  function leaveSettings() {
    // Safari before 26.2 has no `navigation`.
    if (window.navigation?.canGoBack) {
      history.back();
    } else {
      goto(resolve(''), { replaceState: true });
    }
  }

  function chooseLanguage(choice: Locale | undefined) {
    const isSaved = saveLanguage(choice);
    if (isSaved) {
      location.reload();
    } else {
      failedAttempts++;
    }
  }
</script>

<svelte:window
  onkeydown={(event) => {
    if (event.key === 'Escape' && !event.defaultPrevented) {
      leaveSettings();
    }
  }}
/>

<svelte:head>
  <title>{formatPageTitle(messages.appSettings())}</title>
</svelte:head>

<main>
  <header>
    <IconButton
      onclick={leaveSettings}
      icon={mdiArrowLeft}
      label={messages.back()}
    />
    <h1>{messages.appSettings()}</h1>
  </header>
  <fieldset>
    <legend>{messages.language()}</legend>
    {#each choices as choice (choice)}
      <button
        type="button"
        aria-pressed={selectedLanguage === choice}
        onclick={() => chooseLanguage(choice)}
      >
        {#if choice}
          <span lang={choice}>
            {messages.languageName({}, { locale: choice })}
          </span>
        {:else}
          {messages.defaultLanguage()}
        {/if}
        {#if selectedLanguage === choice}
          <svg
            width="20"
            height="20"
            viewBox="0 0 24 24"
            fill="currentColor"
            aria-hidden="true"
          >
            <path d={mdiCheck} />
          </svg>
        {/if}
      </button>
    {/each}
    {#if failedAttempts}
      {#key failedAttempts}
        <p role="alert">{messages.languageNotSaved()}</p>
      {/key}
    {/if}
  </fieldset>
</main>

<style>
  svg {
    flex: none;
  }

  fieldset {
    border: 0;
    min-width: 0;
    margin: 1rem 0 0;
    padding: 0;
  }
  legend {
    color: var(--m3c-on-surface-variant);
    font-weight: 500;
    padding: 0 0 0.5rem;
  }

  button {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 0.5rem;
    width: 100%;
    min-height: 3.5rem;
    padding: 0.5rem 1rem;
    border: none;
    border-radius: var(--m3-shape-medium);
    background: transparent;
    color: inherit;
    font: inherit;
    text-align: start;
    cursor: pointer;
  }

  button:hover {
    background: var(--m3c-surface-container-low);
  }

  button[aria-pressed='true'] {
    background: var(--m3c-surface-container-highest);
    color: var(--m3c-primary);
    font-weight: 500;
  }

  p {
    color: var(--m3c-error);
  }
</style>
