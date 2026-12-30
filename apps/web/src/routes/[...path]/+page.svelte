<script lang="ts">
  import { mdiCogOutline } from '@mdi/js';
  import IconButton from '../../lib/IconButton.svelte';
  import { formatPageTitle } from '../../lib/page-title';
  import * as messages from '../../paraglide/messages';
</script>

<svelte:head>
  <title>{formatPageTitle(messages.groups())}</title>
</svelte:head>

<main>
  <header>
    <span>SumShare</span>
    <IconButton
      href="/settings"
      icon={mdiCogOutline}
      label={messages.appSettings()}
    />
  </header>
  <h1>{messages.groups()}</h1>
  <p>{messages.noGroups()}</p>
</main>

<style>
  header {
    justify-content: space-between;
    font-size: 1.375rem;
    font-weight: 500;
  }

  h1 {
    margin-top: 1rem;
  }

  p {
    color: var(--m3c-on-surface-variant);
    margin: 0.75rem 0;
  }
</style>
