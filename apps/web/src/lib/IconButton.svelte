<script lang="ts">
  import { Button } from 'm3-svelte';

  let {
    label,
    icon,
    ...action
  }: { label: string; icon: string } & (
    { href: string } | { onclick: () => void }
  ) = $props();
</script>

<Button
  {...action}
  variant="text"
  iconType="full"
  aria-label={label}
  title={label}
>
  <svg
    width="24"
    height="24"
    viewBox="0 0 24 24"
    fill="currentColor"
    aria-hidden="true"
  >
    <path d={icon} />
  </svg>
</Button>
