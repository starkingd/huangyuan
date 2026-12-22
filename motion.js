const dialog = document.querySelector('dialog');
const music = document.querySelector('audio');
const trailer = document.querySelector('#trailer video');
trailer.addEventListener('play', () => music.pause());
music.addEventListener('play', () => trailer.pause());
document.querySelector('.hero a[href="#trailer"]').addEventListener('click', () => {
  trailer.play().catch(() => {});
});
const sound = document.querySelector('#sound');
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');

function label(button, text, playing) {
  button.title = text;
  button.setAttribute('aria-label', text);
  button.toggleAttribute('data-playing', playing);
}

sound.hidden = false;
music.volume = 0.35;
music.addEventListener('play', () => label(sound, '暂停出征曲', true));
music.addEventListener('pause', () => label(sound, '播放出征曲', false));
sound.addEventListener('click', () => {
  if (music.paused) music.play().catch(() => label(sound, '重试播放出征曲', false));
  else music.pause();
});

function showMedia(media, onClose) {
  dialog.append(media);
  dialog.addEventListener('close', () => {
    media.remove();
    onClose?.();
  }, {once: true});
  dialog.showModal();
}

dialog.addEventListener('click', event => {
  if (event.target === dialog) dialog.close();
});

for (const link of document.querySelectorAll('.still')) {
  link.addEventListener('click', event => {
    if (event.ctrlKey || event.metaKey || event.shiftKey) return;
    event.preventDefault();
    showMedia(link.querySelector('img').cloneNode());
  });
}

for (const figure of document.querySelectorAll('.tactic figure')) {
  const clip = figure.querySelector('video');
  const toggle = figure.querySelector('.motion');
  const expand = figure.querySelector('.expand');
  let visible = false;
  let manual;
  const sync = () => {
    const enabled = manual ?? !reducedMotion.matches;
    if (enabled && visible && !document.hidden && !dialog.open) {
      clip.play().catch(() => label(toggle, '播放', false));
    } else {
      clip.pause();
    }
  };

  // Keep native controls when automatic visibility tracking isn't available.
  if (!('IntersectionObserver' in window)) continue;
  clip.controls = false;
  toggle.hidden = expand.hidden = false;
  clip.addEventListener('playing', () => label(toggle, '暂停', true));
  clip.addEventListener('pause', () => label(toggle, '播放', false));
  toggle.addEventListener('click', () => {
    manual = clip.paused;
    sync();
  });
  expand.addEventListener('click', () => {
    const player = clip.cloneNode();
    player.controls = true;
    player.muted = true;
    player.currentTime = clip.currentTime;
    showMedia(player, () => {
      clip.currentTime = player.currentTime;
      player.pause();
      sync();
    });
    clip.pause();
    player.play().catch(() => {});
  });

  const observer = new IntersectionObserver(([entry]) => {
    visible = entry.intersectionRatio >= 0.25;
    sync();
  }, {threshold: 0.25});
  observer.observe(clip);
  document.addEventListener('visibilitychange', sync);
  dialog.addEventListener('close', sync);
  reducedMotion.addEventListener('change', sync);
}
