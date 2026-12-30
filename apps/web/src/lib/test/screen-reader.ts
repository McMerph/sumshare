import { virtual } from '@guidepup/virtual-screen-reader';

export async function listenToScreen(
  action: (reader: typeof virtual) => Promise<void>,
) {
  await virtual.start({ container: document.body });
  try {
    await action(virtual);
    return await virtual.spokenPhraseLog();
  } finally {
    await virtual.stop();
  }
}
