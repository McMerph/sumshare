<script lang="ts">
  import { pageTitle } from '../../lib/page-title';

  const heading = 'Groups';
</script>

<svelte:head>
  <title>{pageTitle(heading)}</title>
</svelte:head>

<main>
  <h1>{heading}</h1>
  <p>People in a group track shared costs, like meals and hotels on a trip.</p>
</main>

<style>
  main {
    max-width: 36rem;
    margin-inline: auto;
    padding: 1rem;
    font:
      1rem/1.5 system-ui,
      sans-serif;
  }
</style>
