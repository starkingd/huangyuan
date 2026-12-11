const toggle = document.querySelector('#motion-toggle');
const clips = [...document.querySelectorAll('.tactic video')];

if (toggle && clips.length && 'IntersectionObserver' in window) {
  const preference = matchMedia('(prefers-reduced-motion: reduce)');
  const visible = new Set();
  let override;
  const allowed = () => override ?? !preference.matches;
  const sync = () => {
    const enabled = allowed();
    toggle.querySelector('span').textContent = enabled ? '暂停动图' : '播放动图';
    toggle.querySelector('path').setAttribute('d', enabled ? 'M9 5H6v14h3zM18 5h-3v14h3z' : 'm9 5 11 7-11 7V5z');
    for (const clip of clips) {
      if (enabled && !document.hidden && visible.has(clip)) {
        clip.controls = false;
        clip.muted = true;
        clip.play().catch(() => { if (allowed()) clip.controls = true; });
      } else {
        clip.pause();
        clip.controls = false;
      }
    }
  };
  const observer = new IntersectionObserver(entries => {
    for (const {target, isIntersecting} of entries) {
      if (isIntersecting) visible.add(target);
      else visible.delete(target);
    }
    sync();
  }, {threshold: 0.35});
  for (const clip of clips) observer.observe(clip);
  toggle.hidden = false;
  toggle.addEventListener('click', () => { override = !allowed(); sync(); });
  preference.addEventListener('change', sync);
  document.addEventListener('visibilitychange', sync);
  sync();
}
